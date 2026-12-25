"""Compile a shader the way shadertoy.com does: WebGL2 (GLSL ES 3.00) in headless Chrome.

The local wgpu renderer accepts some code that Shadertoy rejects, such as an int
element inside a float array constructor.
"""
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MAC_CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

HEADER = """#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;
uniform vec3 iResolution;
uniform float iTime;
uniform float iTimeDelta;
uniform float iFrameRate;
uniform int iFrame;
uniform float iChannelTime[4];
uniform vec3 iChannelResolution[4];
uniform vec4 iMouse;
uniform vec4 iDate;
uniform float iSampleRate;
uniform sampler2D iChannel0, iChannel1, iChannel2, iChannel3;
out vec4 shadertoyColor;
#line 1
"""
FOOTER = """
void main() { vec4 color = vec4(0, 0, 0, 1); mainImage(color, gl_FragCoord.xy); shadertoyColor = color; }
"""

PAGE = """<!DOCTYPE html><meta charset="utf-8"><pre id="result"></pre><script>
const fragment = %s;
const vertex = "#version 300 es\\nvoid main() { gl_Position = vec4(0, 0, 0, 1); }";
function check() {
  const gl = document.createElement("canvas").getContext("webgl2");
  if (!gl) return {unavailable: "WebGL2 is not available"};
  const program = gl.createProgram();
  for (const [type, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) return {error: gl.getShaderInfoLog(shader)};
    gl.attachShader(program, shader);
  }
  gl.linkProgram(program);
  return gl.getProgramParameter(program, gl.LINK_STATUS) ? {error: ""} : {error: gl.getProgramInfoLog(program)};
}
document.getElementById("result").textContent = JSON.stringify(check());
</script>"""


def find_chrome():
    for candidate in (os.environ.get("CHROME_PATH"), MAC_CHROME, shutil.which("google-chrome"),
                      shutil.which("chromium")):
        if candidate and Path(candidate).is_file():
            return candidate
    raise RuntimeError("Shadertoy check needs Google Chrome. Install it or set CHROME_PATH.")


def shadertoy_errors(source):
    """Return the compiler log, or "" if the shader compiles and links.

    Raises RuntimeError if the check itself cannot run.
    """
    chrome = find_chrome()
    with tempfile.TemporaryDirectory() as scratch:
        page = Path(scratch) / "check.html"
        page.write_text(PAGE % json.dumps(HEADER + source + FOOTER).replace("<", "\\u003c"), encoding="utf-8")
        flags = ["--headless=new", f"--user-data-dir={scratch}/profile", "--no-first-run",
                 "--enable-gpu", "--virtual-time-budget=5000", "--dump-dom"]
        if sys.platform == "darwin":
            flags.append("--use-angle=metal")
        env = {k: v for k, v in os.environ.items() if k != "OPENAI_API_KEY"}
        try:
            proc = subprocess.run([chrome, *flags, page.as_uri()], capture_output=True, text=True,
                                  timeout=60, env=env)
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise RuntimeError(f"Shadertoy check could not run Chrome: {type(exc).__name__}") from None
    found = re.search(r'<pre id="result">(.+?)</pre>', proc.stdout, flags=re.S)
    if not found:
        raise RuntimeError("Shadertoy check produced no result from Chrome.")
    result = json.loads(html.unescape(found[1]))
    if "unavailable" in result:
        raise RuntimeError("Shadertoy check: " + result["unavailable"])
    return result["error"].replace("\x00", "").strip()


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("shader", type=Path)
    errors = shadertoy_errors(parser.parse_args().shader.read_text())
    print(errors or "OK: compiles as a Shadertoy shader.")
    raise SystemExit(1 if errors else 0)
