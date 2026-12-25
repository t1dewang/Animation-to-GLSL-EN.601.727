"""Run a framework on a case: reconstruct a shader from public frames, then score the submission."""
import argparse
import importlib
import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime
from getpass import getpass
from pathlib import Path

BENCH = Path(__file__).resolve().parent
PROJECT = BENCH.parent

if __name__ == "__main__":
    venv = PROJECT / ".venv"
    python = venv / "bin/python"
    if python.is_file() and Path(sys.prefix).resolve() != venv.resolve():
        os.execv(str(python), [str(python), str(Path(__file__).resolve()), *sys.argv[1:]])

import requests

from sampling import DEFAULT_CONFIG, default_duration
from shader_tools import MAX_FRAMES_PER_CALL, STARTER, TOOLS, BenchTools, text_item
from shadertoy_check import shadertoy_errors
from summarize import METRICS, headline

TOOL_NAMES = [tool["name"] for tool in TOOLS]
MAX_TOOL_CALLS_PER_TURN = 3
TOOL_RULES = f"""\
Make up to {MAX_TOOL_CALLS_PER_TURN} tool calls per turn. They execute in the order you list them.
Use only the tools offered this turn. You see all results on the next turn. When available,
you may write or edit and then render in one turn. Use submit_shader alone in a separate
turn. An oversized batch or mixed submission is rejected."""


def output_text(items):
    """The text of a model reply, joined from its message items."""
    return "".join(part.get("text", "") for item in items if item.get("type") == "message"
                   for part in item.get("content", []) if part.get("type") == "output_text")


def read_config(path):
    config = json.loads(path.read_text())
    fields = {"case", "framework", "model", "reasoning_effort", "max_calls"}
    if not isinstance(config, dict) or set(config) - {"default_duration_seconds"} != fields:
        raise ValueError("Expected case, framework, model, reasoning_effort, max_calls and optional default_duration_seconds.")
    if "default_duration_seconds" in config:
        default_duration(config)
    if not isinstance(config["case"], str) or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]*", config["case"]):
        raise ValueError("case must be a single case ID.")
    name = config["framework"]
    if (not isinstance(name, str) or not re.fullmatch(r"[A-Za-z]\w*", name)
            or not (BENCH / "frameworks" / f"{name}.py").is_file()):
        raise ValueError("framework must name a file in frameworks/.")
    for key in ("model", "reasoning_effort"):
        if not isinstance(config[key], str) or not config[key].strip():
            raise ValueError(f"{key} must be a nonempty string.")
    if type(config["max_calls"]) is not int or config["max_calls"] < 1:
        raise ValueError("max_calls must be a positive integer.")
    return config


def api_call(body):
    response = requests.post(
        "https://api.openai.com/v1/responses",
        headers={"Authorization": "Bearer " + os.environ["OPENAI_API_KEY"]},
        json=body, timeout=(15, 600), allow_redirects=False,
    )
    if response.status_code != 200:
        raise RuntimeError(f"API HTTP {response.status_code}, request ID {response.headers.get('x-request-id')}")
    return response.json()


def save_state(run, state):
    tmp = run / "run.json.tmp"
    tmp.write_text(json.dumps(state, indent=2) + "\n")
    tmp.replace(run / "run.json")


def say(text, end="\n"):
    print(text, end=end, flush=True)


def describe_call(name, arguments):
    """Short English label for a tool call, for terminal progress only."""
    try:
        args = json.loads(arguments)
        if "frame_ids" in args:
            view = f", {args['view']}" if "view" in args else ""
            return f"{name} (frames {','.join(map(str, args['frame_ids']))}{view})"
        if "source" in args and isinstance(args["source"], str):
            return f"{name} ({len(args['source'].splitlines())} lines)"
    except (ValueError, KeyError, TypeError):
        pass
    return name


def describe_result(texts):
    if not texts or not texts[0].startswith("Tool error:"):
        return "ok"
    lines = [line.strip() for line in texts[0].splitlines() if line.strip()]
    return " ".join(lines[:2])[:160]


class Session:
    """What a framework may use. Budget, token counts and trace are recorded here."""

    def __init__(self, config, bench, run, state, trace):
        self.bench, self.run, self.state, self.trace = bench, run, state, trace
        self.model, self.effort = config["model"], config["reasoning_effort"]
        self.max_calls = config["max_calls"]
        self.state.update(max_tool_calls_per_turn=MAX_TOOL_CALLS_PER_TURN,
                          tool_calls_executed=0, tool_instructions=TOOL_RULES)
        self.turn = 0
        self.event = None
        self.offered = set()

    @property
    def sampling_description(self):
        return self.bench.sampling_description

    @property
    def timeline_description(self):
        return self.bench.timeline_description

    @property
    def submitted(self):
        return self.bench.submitted

    @property
    def done(self):
        return self.state["status"] != "running" or self.submitted or self.turn >= self.max_calls

    def ask(self, history, instructions, tools=None, require_tool=None):
        """Spend one model request (every request counts against max_calls).

        tools: names of the tools offered this turn; None offers all six, [] makes a text-only turn.
        require_tool: require at least one call (default: whenever tools are offered).
        Returns (output items, ordered calls). An empty list is a text reply. None means
        an incomplete response and ends the run. Pass the whole list to call_tools once.
        """
        if self.done:
            raise RuntimeError("The session has ended; no further model requests are allowed.")
        names = TOOL_NAMES if tools is None else list(tools)
        unknown = set(names) - set(TOOL_NAMES)
        if unknown:
            raise ValueError(f"Unknown tools: {sorted(unknown)}")
        if require_tool is None:
            require_tool = bool(names)
        if require_tool and not names:
            raise ValueError("require_tool needs at least one offered tool.")
        self.flush()
        body = {"model": self.model, "input": history, "instructions": instructions, "store": False}
        if names:
            body["instructions"] += "\n" + TOOL_RULES
            # Let the model emit multiple calls. Python still executes them serially.
            body.update(tools=[tool for tool in TOOLS if tool["name"] in names],
                        tool_choice="required" if require_tool else "auto",
                        parallel_tool_calls=names != ["submit_shader"])
        body["reasoning"] = {"effort": self.effort}
        self.offered = set(names)
        self.turn += 1
        self.state["requests_attempted"] = self.turn
        save_state(self.run, self.state)
        label = f"[{self.turn:>{len(str(self.max_calls))}}/{self.max_calls}]"
        say(f"{label} waiting for model... ", end="")
        self.started = time.monotonic()
        try:
            response = api_call(body)
        except BaseException:
            say("failed")
            raise
        usage = response.get("usage") or {}
        for field in ("input_tokens", "output_tokens"):
            self.state[field] += usage.get(field, 0)
        items = response.get("output", [])
        calls = [item for item in items if item["type"] == "function_call"]
        self.event = {"turn": self.turn, "response_id": response.get("id"), "model": response.get("model"),
                      "usage": usage, "response_status": response.get("status"), "tool_calls": [],
                      "incomplete_details": response.get("incomplete_details")}
        ids = [call.get("call_id") for call in calls]
        if (response.get("status") != "completed" or (require_tool and not calls)
                or not all(ids) or len(set(ids)) != len(ids)):
            self.state["status"] = "incomplete_response"
            say("incomplete response")
            return items, None
        if not calls:
            self.event["text"] = output_text(items)
            say(f"text reply ({len(self.event['text'])} chars) | {time.monotonic() - self.started:.1f}s"
                f" | tokens {self.state['input_tokens']:,} in, {self.state['output_tokens']:,} out")
        return items, calls

    @staticmethod
    def text(items):
        return output_text(items)

    def call_tools(self, calls):
        """Execute one ordered batch. Return a matching output even for each skipped call."""
        if not calls:
            return []
        if self.event is None or self.state["status"] != "running":
            raise RuntimeError("No pending tool batch.")
        names = [call["name"] for call in calls]
        reject = None
        if len(calls) > MAX_TOOL_CALLS_PER_TURN:
            reject = f"At most {MAX_TOOL_CALLS_PER_TURN} tool calls per turn."
        elif "submit_shader" in names and len(calls) != 1:
            reject = "submit_shader must be the only call in its turn."
        elif set(names) - self.offered:
            reject = f"Tools not offered this turn: {sorted(set(names) - self.offered)}."

        outputs = []
        candidate_failed = False
        for call in calls:
            name, arguments = call["name"], call["arguments"]
            say(f"{describe_call(name, arguments)} ... ", end="")
            if reject:
                status = "rejected"
                result = [text_item(f"Tool error: Batch rejected. No calls executed. {reject}")]
            elif candidate_failed and name != "view_reference":
                status = "skipped"
                result = [text_item("Tool error: Skipped after an earlier shader operation failed.")]
            else:
                try:
                    args = json.loads(arguments)
                    self.state["tool_calls_executed"] += 1
                    result = self.bench.call(name, args)
                    status = "ok"
                except (ValueError, KeyError, TypeError) as exc:
                    status = "error"
                    result = [text_item(f"Tool error: {exc}")]
                    candidate_failed |= name != "view_reference"
            texts = [item["text"] for item in result if item["type"] == "input_text"]
            self.event["tool_calls"].append({
                "call_id": call["call_id"], "name": name, "arguments": arguments, "status": status,
                "tool_text": texts, "images_returned": sum(item["type"] == "input_image" for item in result),
            })
            outputs.append({"type": "function_call_output", "call_id": call["call_id"], "output": result})
            say(f"{describe_result(texts)} ", end="")
        say(f"| {time.monotonic() - self.started:.1f}s"
            f" | tokens {self.state['input_tokens']:,} in, {self.state['output_tokens']:,} out")
        self.flush()
        return outputs

    def flush(self):
        if self.event is not None:
            self.trace.write(json.dumps(self.event) + "\n")
            self.trace.flush()
            self.event = None


def run_agent(config, public, run):
    framework = importlib.import_module(f"frameworks.{config['framework']}")
    run.mkdir(parents=True, exist_ok=False)
    state = {**config, "max_frames_per_call": MAX_FRAMES_PER_CALL, "requests_attempted": 0, "input_tokens": 0,
             "output_tokens": 0, "status": "running"}
    save_state(run, state)
    say(f"Case {config['case']} | framework {config['framework']} | {config['model']} "
        f"({config['reasoning_effort']}) | up to {config['max_calls']} turns, "
        f"up to {MAX_TOOL_CALLS_PER_TURN} tool calls per turn")
    started = time.monotonic()
    try:
        bench = BenchTools(public, run)
        with (run / "trace.jsonl").open("x") as trace:
            session = Session(config, bench, run, state, trace)
            try:
                framework.run(session)
            finally:
                session.flush()
        if state["status"] == "running":
            if bench.submitted:
                state["status"] = "submitted"
            elif session.turn >= session.max_calls:
                state["status"] = "budget_exhausted"
            else:
                state["status"] = "stopped_without_submission"
    except KeyboardInterrupt:
        state["status"] = "interrupted"
        raise
    except Exception as exc:
        state.update(status="error", error=str(exc))
        raise
    finally:
        save_state(run, state)
        say(f"Agent finished: {state['status']} | {state['requests_attempted']} turns"
            f" | {time.monotonic() - started:.0f}s")
    return state


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG,
                        help="Run configuration (default: configs/baseline/shader_001.json).")
    args = parser.parse_args()
    try:
        config = read_config(args.config)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))
    case = PROJECT / "cases" / config["case"]
    for file in ("public/timestamps.csv", "private/evaluation.json", "private/reference.glsl"):
        if not (case / file).is_file():
            parser.error(f"Case {config['case']} is missing {file}.")

    try:  # Fail before spending any API request if the compile check cannot run.
        if shadertoy_errors("void mainImage(out vec4 c, in vec2 p) { c = vec4(1); }"):
            parser.error("The Shadertoy check rejected a trivial shader.")
    except RuntimeError as exc:
        parser.error(str(exc))

    # Resolve RAFT dependencies and weights before the first billable request.
    try:
        from raft_ofe import RaftOFE
        RaftOFE()
    except (ImportError, OSError, RuntimeError) as exc:
        parser.error(f"RAFT-OFE preflight failed: {exc}")

    key = os.environ.get("OPENAI_API_KEY") or getpass("Enter your OpenAI API key and press Enter: ")
    if not key.strip():
        parser.error("An OpenAI API key is required.")
    os.environ["OPENAI_API_KEY"] = key.strip()
    run = PROJECT / "runs" / config["case"] / datetime.now().strftime("%Y%m%d-%H%M%S-%f")
    print(f"Run results directory: {run}", flush=True)
    state = run_agent(config, case / "public", run)
    return score_run(state, case, run)


# The agent had its chance and did not submit. "error" and "interrupted" runs are not scored.
UNSUBMITTED = ("budget_exhausted", "stopped_without_submission", "incomplete_response")


def grade(case, shader, output):
    """Score a shader in a separate process. Returns the scores, or None if scoring failed."""
    local_env = {k: v for k, v in os.environ.items() if k != "OPENAI_API_KEY"}
    proc = subprocess.run([sys.executable, BENCH / "evaluate.py", case / "private", shader, output],
                          env=local_env, capture_output=True, text=True)
    if proc.returncode:
        say("Scoring failed: " + (proc.stderr.strip().splitlines() or ["unknown error"])[-1][:200])
        return None
    return json.loads((output / "scores.json").read_text())


def describe_score(score):
    return ", ".join(f"{label} {score[key]:.4f}" for key, label in METRICS.items() if key in score)


def score_run(state, case, run):
    """Only a submitted shader can receive an official endpoint error."""
    if state["status"] in UNSUBMITTED:
        rules = json.loads((case / "private" / "evaluation.json").read_text())
        state["score"] = {"mean_ssim": 0.0}
        if "after_clip_seconds" in rules.get("rgb_ssim", {}):
            state["score"]["after_clip_mean_ssim"] = 0.0
        say(f"No submission. RAFT-OFE unavailable. Score: {describe_score(state['score'])}")
        candidate = run / "candidate.glsl"
        if candidate.is_file() and candidate.read_text() != STARTER:
            say("Scoring the last draft for analysis only...")
            scores = grade(case, candidate, run / "candidate_evaluation")
            if scores:
                state["candidate_score"] = headline(scores)
                say(f"Last draft (not counted): {describe_score(state['candidate_score'])}")
        save_state(run, state)
        return 1
    if state["status"] != "submitted":
        return 1

    say("Scoring the submission...")
    evaluation = run / "evaluation"
    scores = grade(case, run / "submitted.glsl", evaluation)
    state["evaluation_status"] = "completed" if scores else "error"
    if scores:
        state["score"] = headline(scores)
    save_state(run, state)
    if not scores:
        return 1
    say(f"Score: {describe_score(state['score'])}")
    preview = evaluation / "comparison.png"
    say(f"Comparison image: {preview}")
    if sys.platform == "darwin":
        local_env = {k: v for k, v in os.environ.items() if k != "OPENAI_API_KEY"}
        subprocess.run(["open", preview], check=False, env=local_env)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
