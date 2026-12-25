# Animation-to-GLSL

Tao Wang, Runyu Wan and Zhufeng Zhao · Johns Hopkins University · EN.601.727 Machine Programming

[Final paper](paper/Animation-to-GLSL.pdf) · [Results by case](reports/README.md) · [Reference shaders and credits](cases/README.md) · [Run configurations](shader_benchmark/configs/)

Can a vision-language model reconstruct an animation from timestamped images? Starting with an empty Shadertoy `mainImage`, the agent inspects public frames, writes a GLSL shader and tests its edits. We evaluate the submitted program at unseen times.

## Results

Each method links to its implementation. The [case index](reports/README.md) links to the GLSL files, comparisons, videos and measurements behind Table 2.

| Method | In-clip SSIM ↑ | In-clip OFE (px) ↓ | After-clip SSIM ↑ | After-clip OFE (px) ↓ | Tokens ↓ |
|---|---:|---:|---:|---:|---:|
| [Baseline](shader_benchmark/frameworks/baseline.py) | **0.6132** | 0.9722 | **0.5537** | 0.8580 | 4.00M |
| [Modular Reconstruction](shader_benchmark/frameworks/modular_reconstruction.py) | 0.5810 | 1.0479 | 0.5264 | 1.0964 | 1.21M |
| [Motion](shader_benchmark/frameworks/motion_batch.py) | 0.5530 | 1.5250 | 0.4917 | 0.7853 | 2.91M |
| [Baseline + Motion](shader_benchmark/frameworks/baseline_motion_batch.py) | 0.5306 | 1.2061 | 0.5318 | 0.8196 | 3.06M |
| [RefineMap](shader_benchmark/frameworks/refinemap_v3_mixed.py) | 0.6022 | **0.9549** | 0.5473 | 0.8186 | 0.97M |
| [ParamSearch](shader_benchmark/frameworks/paramsearch_v3_mixed.py) | 0.5776 | 1.5183 | 0.5232 | **0.7785** | **0.81M** |

Cases 1–4 include a second evaluation after the clip ends. Cases 5–8 cover one loop. Baseline + Motion timed out on Case 8, so its in-clip SSIM includes a zero and its OFE averages seven submissions.

## Verify or run

Recompute Table 2 from the saved frame scores and token counts with Python 3.11 or later. This also checks the shader hashes and requires no API key or GPU.

```sh
python3 shader_benchmark/summarize.py --reports
```

For offline tests, install the dependencies in a virtual environment.

```sh
python3.11 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m unittest discover -s shader_benchmark
```

A new run makes billable model requests. It requires `OPENAI_API_KEY`, Chrome, a compatible wgpu device and RAFT-Large weights, which Torchvision can download on first use. The [runner](shader_benchmark/run_agent.py) saves new runs under `runs/`. For example, to run Motion on Neon Canyon, use the following command.

```sh
.venv/bin/python shader_benchmark/run_agent.py --config shader_benchmark/configs/motion/shader_002.json
```
