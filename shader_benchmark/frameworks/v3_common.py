"""Public frame selection, side-by-side images and edit auditing for V3."""
import base64
import hashlib
import io
import re

from PIL import Image


def panels(result, args):
    """Read only the pairs returned from this specific side-by-side call."""
    if args.get("view") != "side_by_side":
        return {}
    images = [item for item in result["output"] if item["type"] == "input_image"]
    if not images or len(images) != len(args["frame_ids"]):
        return {}
    pairs = {}
    for k, item in zip(args["frame_ids"], images, strict=True):
        encoded = item["image_url"].split(",", 1)[1]
        with Image.open(io.BytesIO(base64.b64decode(encoded))) as im:
            if im.size != (1280, 360):
                raise ValueError("Unexpected public comparison dimensions")
            pairs[k] = (im.crop((0, 0, 640, 360)).convert("RGB"),
                        im.crop((640, 0, 1280, 360)).convert("RGB"))
    return pairs


def code_hash(src):
    return hashlib.sha256(src.encode()).hexdigest()[:16]


def numeric_only(before, after):
    """Conservative audit of literal edits, never modify the requested patch."""
    literal = re.compile(r"(?<![\w.])(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?[fuFU]?")
    def shape(src):
        src = re.sub(r"//[^\n]*|/\*.*?\*/", "", src, flags=re.S)
        return re.sub(r"\s+", "", literal.sub("#", src)), literal.findall(src)
    old, a = shape(before)
    new, b = shape(after)
    return old == new and a != b


def arrange(description):
    n = int(re.search(r"(\d+) public frames", description).group(1))
    broad = sorted(set(round(x * (n - 1)) for x in (0, .19, .36, .57, .76, 1)))
    probes = sorted(set(j for x in (.13, .46, .83)
                        for j in (int(x * (n - 1)), min(int(x * (n - 1)) + 1, n - 1))))
    return broad, probes
