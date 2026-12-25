"""Export a scored run as a synchronized reference / submission MP4, offline."""
import argparse
import hashlib
import json
import math
import os
import re
from fractions import Fraction
from pathlib import Path
from tempfile import TemporaryDirectory

import av
from PIL import Image, ImageDraw, ImageFont

from rendering import SIZE, make_snapshot
from sampling import RENDER_FPS

ROOT = Path(__file__).resolve().parents[1]
WIDTH, HEIGHT = SIZE
GAP, BAR = 8, 44
VIDEO_SIZE = (2 * WIDTH + GAP, HEIGHT + 2 * BAR)
INK, TEXT, MUTED = "#09121F", "#F0F5FF", "#B9C6D7"
MINT, GOLD = "#74DCD0", "#FFCA7C"


def font(name, size, index=0):
    try:
        return ImageFont.truetype(name, size, index=index)
    except OSError:
        return ImageFont.load_default(size=size)


def layout(state, source):
    image = Image.new("RGB", VIDEO_SIZE, INK)
    draw = ImageDraw.Draw(image)
    title = " / ".join(filter(None, (source.get("title"), source.get("author"))))
    label = f"{state['case']}   /   {state['framework']}   /   {state['model']}"
    for x, name, detail, color in [(0, "Reference", title, MINT),
                                    (WIDTH + GAP, "Submission", label, GOLD)]:
        draw.rounded_rectangle((x + 15, 13, x + 19, 30), 2, fill=color)
        draw.text((x + 29, 22), name, fill=TEXT, font=font("Helvetica.ttc", 18, 1), anchor="lm")
        face = font("Helvetica.ttc", 15)
        while detail and draw.textlength(detail, font=face) > WIDTH - 175:
            detail = detail[:-4] + "..."
        draw.text((x + WIDTH - 16, 22), detail, fill=MUTED, font=face, anchor="rm")
    return image


def encode(path, state, source, shaders, clip, frames, comment):
    left, right = (make_snapshot(shader) for shader in shaders)
    canvas = layout(state, source)
    draw = ImageDraw.Draw(canvas)
    mono = font("Menlo.ttc", 15)
    y = BAR + HEIGHT + 22
    duration = float(Fraction(str(clip["duration_seconds"])))
    initial, later = ("CYCLE 1", "REPLAY") if clip["timeline"] == "loop" else ("IN CLIP", "AFTER CLIP")
    with av.open(str(path), "w", options={"movflags": "+faststart"}) as movie:
        movie.metadata.update(title=path.stem, comment=comment)
        stream = movie.add_stream("libx264", rate=RENDER_FPS)
        stream.width, stream.height = VIDEO_SIZE
        stream.pix_fmt = "yuv420p"
        stream.options = {"crf": "16", "preset": "veryfast"}
        for i in range(frames):
            t = i / RENDER_FPS
            canvas.paste(left(t), (0, BAR))
            canvas.paste(right(t), (WIDTH + GAP, BAR))
            # Show the boundary, but never reset either shader's clock for it.
            phase = initial if t < duration else later
            color = MINT if t < duration else GOLD
            draw.rectangle((0, BAR + HEIGHT, canvas.width, canvas.height), fill=INK)
            draw.text((16, y), f"{t:06.3f} s", fill=TEXT, font=mono, anchor="lm")
            draw.text((119, y), phase, fill=color, font=mono, anchor="lm")
            x = 236 + round(855 * i / max(1, frames - 1))
            draw.line((236, y, 1091, y), fill="#35465B", width=4)
            draw.line((236, y, x, y), fill=color, width=4)
            draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=color)
            draw.text((canvas.width - 16, y), f"{t:06.3f} / {frames / RENDER_FPS:06.3f} s",
                      fill=MUTED, font=mono, anchor="rm")
            frame = av.VideoFrame.from_image(canvas)
            frame.pts = i
            movie.mux(stream.encode(frame))
        movie.mux(stream.encode())


def verify(path, comment, frames):
    with av.open(str(path)) as movie:
        stream = movie.streams.video[0]
        if movie.metadata.get("comment") != comment:
            raise ValueError(f"Video belongs to a different run or shader: {path}")
        if stream.average_rate != RENDER_FPS or stream.codec.name != "h264":
            raise ValueError(f"Unexpected frame rate or codec: {path}")
        count = 0
        for frame in movie.decode(stream):
            if (frame.width, frame.height) != VIDEO_SIZE or frame.pts * frame.time_base * RENDER_FPS != count:
                raise ValueError(f"Invalid frame {count} in {path}")
            count += 1
        if count != frames:
            raise ValueError(f"Expected {frames} frames, decoded {count}: {path}")


def export(run):
    run = run.resolve()
    state = json.loads((run / "run.json").read_text())
    if state["status"] != "submitted" or state.get("evaluation_status") != "completed":
        raise ValueError("Only submitted and scored runs have a comparison video.")
    case = state["case"]
    if run.parent.parent != ROOT / "runs" or run.parent.name != case:
        raise ValueError("Expected runs/<case>/<run ID> matching run.json.")
    fields = (state["framework"], state["model"], case)
    if not all(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", item) for item in fields):
        raise ValueError("Invalid framework, model or case for the filename.")
    directory = ROOT / "cases" / case
    clip = json.loads((directory / "public/clip.json").read_text())
    scores = json.loads((run / "evaluation/scores.json").read_text())
    if clip["timeline"] not in ("open", "loop") or any(clip[k] != scores[k] for k in ("timeline", "duration_seconds")):
        raise ValueError("Clip and scored timeline do not match.")
    if not state.get("score") or any(scores.get(k) != v for k, v in state["score"].items()):
        raise ValueError("Scores do not match run.json.")
    source = json.loads((directory / "private/evaluation.json").read_text()).get("source", {})
    shaders = [(directory / "private/reference.glsl").read_text(), (run / "submitted.glsl").read_text()]
    duration = Fraction(str(clip["duration_seconds"]))
    frames = math.ceil((duration * 2 if clip["timeline"] == "open" else duration + 2) * RENDER_FPS)
    fingerprint = hashlib.sha256("\0".join(shaders).encode()).hexdigest()
    credits = " | ".join(v for v in source.values() if isinstance(v, str))
    comment = f"{run.name} | {fingerprint} | {credits}"
    output = run.parent / ("_".join(fields) + ".mp4")
    if output.exists():
        verify(output, comment, frames)
        return output
    with TemporaryDirectory(dir=run.parent, prefix=".video-") as tmp:
        video = Path(tmp) / output.name
        encode(video, state, source, shaders, clip, frames, comment)
        verify(video, comment, frames)
        os.link(video, output)  # Publish only the complete file, without replacing another run.
    return output


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path, help="Scored runs/<case>/<timestamp> directory")
    args = parser.parse_args()
    print(export(args.run))
