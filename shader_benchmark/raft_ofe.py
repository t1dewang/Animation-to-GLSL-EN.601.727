"""Full-frame optical flow endpoint error for co-timed, aligned RGB animations."""
import numpy as np
import torch
from torchvision.models.optical_flow import Raft_Large_Weights, raft_large

WEIGHTS = Raft_Large_Weights.C_T_SKHT_V2
UPDATES = 12


def endpoint_error(reference, candidate):
    """Mean Euclidean distance in pixels, including low-motion and static pixels."""
    if reference.shape != candidate.shape or reference.ndim != 3 or reference.shape[0] != 2:
        raise ValueError("Expected two matching optical flow fields of shape (2, height, width).")
    dx, dy = np.subtract(candidate, reference, dtype=np.float64)
    value = float(np.hypot(dx, dy).mean())
    if not np.isfinite(value):
        raise ValueError("Non-finite optical flow endpoint error.")
    return value


class RaftOFE:
    def __init__(self):
        self.device = "cuda" if torch.cuda.is_available() else (
            "mps" if torch.backends.mps.is_available() else "cpu")
        self.model = raft_large(weights=WEIGHTS, progress=False).eval().to(self.device)
        self.transform = WEIGHTS.transforms()

    @torch.inference_mode()
    def __call__(self, reference, candidate, t, later):
        # Estimate both flows independently, together in one batch. Keep native pixel units.
        def batch(time):
            rgb = np.stack([np.asarray(reference[time]), np.asarray(candidate[time])])
            return torch.from_numpy(rgb).permute(0, 3, 1, 2)

        first, second = self.transform(batch(t), batch(later))
        flows = self.model(first.to(self.device), second.to(self.device), num_flow_updates=UPDATES)
        ref, gen = flows[-1].cpu().numpy()
        return endpoint_error(ref, gen)
