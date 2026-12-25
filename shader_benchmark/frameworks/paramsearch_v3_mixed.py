"""paramsearch V3 with fixed comparisons and adaptive public frames."""
from importlib import import_module

from .mixed_sampling import MixedFrames


def run(session):
    driver = import_module(".v3_driver", __package__)
    driver.drive(session, "paramsearch", sampler=MixedFrames(session.sampling_description))
