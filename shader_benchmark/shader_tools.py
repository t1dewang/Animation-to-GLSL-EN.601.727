"""The six tools exposed to the graphics agent."""
import base64
import csv
import io
import json
import os
import subprocess
import sys
import tempfile
from fractions import Fraction
from pathlib import Path

from PIL import Image

from shadertoy_check import shadertoy_errors

STARTER = "void mainImage(out vec4 fragColor, in vec2 fragCoord) {\n    // Implement the image here.\n}\n"
MAX_FRAMES_PER_CALL = 100
FRAME_IDS = {"type": "array", "items": {"type": "integer"}}
STRING = {"type": "string"}


def spec(name, description, properties):
    return {
        "type": "function", "name": name, "description": description, "strict": True,
        "parameters": {"type": "object", "properties": properties, "required": list(properties),
                       "additionalProperties": False},
    }


TOOLS = [
    spec("view_reference", f"See 1 to {MAX_FRAMES_PER_CALL} public frames with timestamps. "
         "Choose the frames you need. Large batches increase input cost.", {"frame_ids": FRAME_IDS}),
    spec("read_shader", "Read your current candidate GLSL.", {}),
    spec("write_shader", "Replace the entire candidate GLSL with source.", {"source": STRING}),
    spec("edit_shader", "Replace exactly one matching text span.", {"old_text": STRING, "new_text": STRING}),
    spec("render_shader", f"Render 1 to {MAX_FRAMES_PER_CALL} public frame IDs. "
         "side_by_side shows reference on the left. Use focused batches to limit render time and input cost.",
         {"frame_ids": FRAME_IDS, "view": {"type": "string", "enum": ["candidate", "side_by_side"]}}),
    spec("submit_shader", "Call alone to compile and seal your current shader. Success ends the run.", {}),
]


def text_item(value):
    return {"type": "input_text", "text": value}


def image_item(image):
    buf = io.BytesIO()
    image.save(buf, format="PNG")
    data = base64.b64encode(buf.getvalue()).decode("ascii")
    return {"type": "input_image", "image_url": "data:image/png;base64," + data}


class BenchTools:
    def __init__(self, reference, run):
        manifest = reference / "timestamps.csv"
        frames = reference / "frames"
        if any(path.is_symlink() for path in (reference.parent, reference, frames, manifest)):
            raise ValueError("Expected a case with local public frame files.")
        self.frames = {}
        with manifest.open(newline="", encoding="utf-8") as stream:
            for row in csv.DictReader(stream):
                frame_id = int(row["frame_index"])
                filename = row["filename"]
                image_path = frames / filename
                if (Path(filename).name != filename or image_path.suffix.lower() != ".png"
                        or image_path.is_symlink() or not image_path.is_file()):
                    raise ValueError(f"Invalid public image for frame {frame_id}.")
                seconds = Fraction(row["time_fraction_seconds"])
                if seconds < 0 or frame_id in self.frames:
                    raise ValueError(f"Invalid timestamp or duplicate public frame ID {frame_id}.")
                self.frames[frame_id] = (seconds, image_path)
        self.frame_count = len(self.frames)
        if not self.frames or set(self.frames) != set(range(self.frame_count)):
            raise ValueError("Public frame IDs must be contiguous and start at zero.")
        clip = reference / "clip.json"
        if clip.is_symlink() or not clip.is_file():
            raise ValueError("Expected a local clip.json.")
        description = json.loads(clip.read_text())
        self.duration = Fraction(description["duration_seconds"])
        self.timeline = description["timeline"]
        if self.timeline not in ("open", "loop"):
            raise ValueError("clip.json timeline must be 'open' or 'loop'.")
        if self.duration <= max(t for t, _ in self.frames.values()):
            raise ValueError("The clip duration must exceed the last public timestamp.")
        self.run = run
        self.candidate = run / "candidate.glsl"
        self.candidate.write_text(STARTER)
        self.submitted = False

    @property
    def sampling_description(self):
        prefix = f"{self.frame_count} public frames over a {self.duration}-second clip"
        if self.frame_count > 1:
            step = self.frames[1][0]
            if step > 0 and all(time == i * step for i, (time, _) in self.frames.items()):
                rate = (f"frame_id/{step.denominator}" if step.numerator == 1
                        else f"frame_id*({step})")
                return f"{prefix}, sampled at t={rate} seconds"
        return f"{prefix} with IDs 0..{self.frame_count - 1} and individual timestamps"

    @property
    def timeline_description(self):
        if self.timeline == "open":
            return "The animation continues after the clip, and later times are also scored."
        return (f"The animation must restart from the first frame every {self.duration} seconds. "
                "Only the first cycle is scored.")

    def snapshot(self, ids):
        with tempfile.TemporaryDirectory() as scratch:
            cmd = [sys.executable, str(Path(__file__).with_name("rendering.py")), str(self.candidate),
                   scratch, *[str(float(self.frames[i][0])) for i in ids]]
            env = {k: v for k, v in os.environ.items() if k != "OPENAI_API_KEY"}
            try:
                proc = subprocess.run(cmd, capture_output=True, text=True, timeout=45, env=env)
            except subprocess.TimeoutExpired:
                raise ValueError("Render timed out after 45 seconds.") from None
            if proc.returncode:
                message = proc.stderr.strip()
                if "Traceback (most recent call last):" in message:
                    message = message.splitlines()[-1]
                for path in (scratch, str(self.run), str(Path(__file__).resolve().parent), sys.prefix):
                    message = message.replace(path, "<local>")
                raise ValueError("Compilation/render failed:\n" + message[-2200:])
            errors = shadertoy_errors(self.candidate.read_text())
            if errors:
                raise ValueError("Shadertoy (WebGL2, GLSL ES 3.00) compilation failed:\n" + errors[:2200])
            images = []
            for j in range(len(ids)):
                with Image.open(Path(scratch) / f"{j}.png") as img:
                    images.append(img.convert("RGB"))
            return images

    def call(self, name, args):
        if self.submitted:
            raise ValueError("Candidate already submitted.")
        if name in ("view_reference", "render_shader"):
            ids = args["frame_ids"]
            if not isinstance(ids, list) or not 1 <= len(ids) <= MAX_FRAMES_PER_CALL or any(
                type(i) is not int or i not in self.frames for i in ids
            ):
                raise ValueError(f"Choose 1 to {MAX_FRAMES_PER_CALL} public frame IDs "
                                 f"from 0 through {self.frame_count - 1}.")
            view = "reference" if name == "view_reference" else args["view"]
            if name == "render_shader" and view not in ("candidate", "side_by_side"):
                raise ValueError("Unsupported render view.")
            images = self.snapshot(ids) if name == "render_shader" else []
            result = []
            for j, i in enumerate(ids):
                seconds, image_path = self.frames[i]
                if view == "candidate":
                    img = images[j]
                else:
                    with Image.open(image_path) as ref:
                        img = ref.convert("RGB")
                    if view == "side_by_side":
                        pair = Image.new("RGB", (img.width * 2, img.height))
                        pair.paste(img, (0, 0))
                        pair.paste(images[j], (img.width, 0))
                        img = pair
                result.extend([text_item(f"frame {i} | t={seconds} s | {view}"), image_item(img)])
            return result
        if name == "read_shader":
            return [text_item(self.candidate.read_text())]
        if name in ("write_shader", "edit_shader"):
            if name == "write_shader":
                source = args["source"]
            else:
                old = args["old_text"]
                source = self.candidate.read_text()
                if not old or source.count(old) != 1:
                    raise ValueError("Expected exactly one nonempty match; candidate unchanged.")
                source = source.replace(old, args["new_text"], 1)
            self.candidate.write_text(source)
            return [text_item("Candidate saved.")]
        if name == "submit_shader":
            if self.candidate.read_text() == STARTER:
                raise ValueError("The candidate is still empty.")
            self.snapshot([0])
            (self.run / "submitted.glsl").write_bytes(self.candidate.read_bytes())
            self.submitted = True
            return [text_item("Submission sealed.")]
        raise ValueError("Unknown tool: " + name)
