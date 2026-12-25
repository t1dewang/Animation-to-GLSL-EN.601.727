"""Shared offscreen renderer for single-pass Shadertoy Image shaders."""
import os
from pathlib import Path

import numpy as np
from PIL import Image
from sampling import RENDER_FPS

os.environ["WGPU_FORCE_OFFSCREEN"] = "true"
from wgpu_shadertoy import Shadertoy

SIZE = (640, 360)


def make_snapshot(source, size=SIZE):
    shader = Shadertoy(source, resolution=size, shader_type="glsl", offscreen=True)

    def snapshot(seconds):
        pixels = shader.snapshot(time_float=seconds, frame=round(seconds * RENDER_FPS),
                                 time_delta=1 / RENDER_FPS, framerate=RENDER_FPS)
        return Image.fromarray(np.asarray(pixels)).convert("RGB")

    return snapshot


def iter_render(source, times, size=SIZE):
    snapshot = make_snapshot(source, size)
    for seconds in times:
        yield snapshot(float(seconds))


def render(source: str, times: list[float]) -> list[Image.Image]:
    return list(iter_render(source, times))


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument("shader", type=Path)
    parser.add_argument("directory", type=Path)
    parser.add_argument("times", nargs="+", type=float)
    args = parser.parse_args()
    try:
        images = render(args.shader.read_text(), args.times)
    except Exception as exc:
        parser.exit(1, f"{type(exc).__name__}: {exc}\n")
    for i, image in enumerate(images):
        image.save(args.directory / f"{i}.png")
