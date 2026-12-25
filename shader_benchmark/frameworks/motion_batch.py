"""Motion on the 100-frame / three-tool upstream protocol."""
from ._motion_batch import run_motion


def run(session):
    run_motion(session, hybrid=False)
