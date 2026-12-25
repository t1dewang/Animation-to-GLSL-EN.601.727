"""Exact timestamps shared by the case exporter and the private scorer."""
from fractions import Fraction
from math import ceil
from pathlib import Path

DEFAULT_CONFIG = Path(__file__).resolve().parent / "configs/baseline/shader_001.json"
RENDER_FPS = 60
PUBLIC_STEP = Fraction(1, 12)


def default_duration(settings):
    if not isinstance(settings, dict):
        raise ValueError("Expected a JSON configuration object.")
    value = settings.get("default_duration_seconds")
    if type(value) not in (int, float) or not 0 < value < float("inf"):
        raise ValueError("default_duration_seconds must be a positive finite number in the JSON config.")
    return Fraction(str(value))


def public_times(duration: Fraction) -> list[Fraction]:
    if duration <= 0:
        raise ValueError("Clip duration must be positive.")
    return [i * PUBLIC_STEP for i in range(ceil(duration / PUBLIC_STEP))]


def midpoints(duration: Fraction) -> list[Fraction]:
    return [duration * Fraction(2 * i + 1, 10) for i in range(5)]


def hidden_times(duration: Fraction) -> list[Fraction]:
    """Five in-clip scoring times; any that falls on a public frame moves 1/60 s later."""
    public = set(public_times(duration))
    return [t + Fraction(1, RENDER_FPS) if t in public else t for t in midpoints(duration)]


def after_clip_times(duration: Fraction) -> list[Fraction]:
    """Scoring times in the following clip length, for animations that keep going."""
    return [duration + t for t in hidden_times(duration)]

