"""Baseline: a plain tool loop. The model decides when to view, edit, render and submit."""

PROMPT = """\
Write a GLSL Shadertoy Image shader that reproduces the reference animation in both appearance and motion.

Reference: 640x360, {sampling}. {timeline}
Shader: it must compile on shadertoy.com (WebGL2, GLSL ES 3.00). Inputs are iResolution and iTime. \
No textures or external assets.
Only a shader submitted with submit_shader is scored."""


def run(session):
    prompt = PROMPT.format(sampling=session.sampling_description,
                           timeline=session.timeline_description)
    session.state["instructions"] = prompt
    history = [{"role": "user", "content": "Reconstruct the clip and submit your GLSL."}]
    while not session.done:
        items, calls = session.ask(
            history, f"{prompt}\nTurn {session.turn + 1} of {session.max_calls}.")
        if calls is None:
            break
        history.extend(items)
        history.extend(session.call_tools(calls))
