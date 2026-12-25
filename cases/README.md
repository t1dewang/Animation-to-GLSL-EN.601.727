# Reference animations

[Project overview](../README.md) · [Results by case](../reports/README.md) · [Evaluation code](../shader_benchmark/evaluate.py)

Each case has a public clip sampled at 12 fps and a private reference program. Only the public PNGs, timestamps and clip metadata are available to the agent. The evaluator reads the reference code separately. The two directories share a case ID.

| ID | Animation | Type | Timeline | Duration | Frames |
|---|---|---|---|---:|---:|
| 001 | [Fuji in Jade and Gold](shader_001/) | I · 2D continuous | open | 12 s | [144](shader_001/public/frames/) |
| 002 | [Neon Canyon](shader_002/) | I · 2D continuous | open | 12 s | [144](shader_002/public/frames/) |
| 003 | [Raymarching - Primitives](shader_003/) | II · 3D continuous | open | 12 s | [144](shader_003/public/frames/) |
| 004 | [Cuarzo](shader_004/) | II · 3D continuous | open | 12 s | [144](shader_004/public/frames/) |
| 005 | [Mario World 1-1](shader_005/) | III · 2D scripted | loop | 21 s | [252](shader_005/public/frames/) |
| 006 | [Schottky Waltz](shader_006/) | III · 2D scripted | loop | 20 s | [240](shader_006/public/frames/) |
| 007 | [Tiny Xmas](shader_007/) | IV · 3D scripted | loop | 21 s | [252](shader_007/public/frames/) |
| 008 | [ED-209](shader_008/) | IV · 3D scripted | loop | 37 s | [444](shader_008/public/frames/) |

The continuous scenes test motion such as drifting layers, camera orbits and changes of scale. The scripted scenes test the order and timing of actions, including cuts and transitions. Only the four open clips have after-clip tests.

## Source credits

The original authors and licenses below cover the reference works. Each case also records its source in `private/evaluation.json`.

1. **Fuji in Jade and Gold.** Adapted from [Cyber Fuji 2020](https://www.shadertoy.com/view/Wt33Wf) by Jan Mróz (jaszunio15), [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). We used OpenAI Codex to change the palette to jade and warm gold and move the clouds to the right while preserving their contours and deformation.
2. **Neon Canyon.** Created for this project with OpenAI Codex. A point of light orbits a planet above a road with variable speed. Ridge lights travel across the canyon and two mist layers drift in opposite directions.
3. **[Raymarching - Primitives](https://www.shadertoy.com/view/Xds3zN).** Original shader by Inigo Quilez (iq), [MIT](shader_003/private/LICENSE.txt). A camera orbits 22 stationary shapes on a checkerboard. For a standalone WebGL2 check of this reference, prepend `#define HW_PERFORMANCE 0` to a temporary copy so the antialiasing path matches the local renderer. The benchmark uses the original file.
4. **[Cuarzo](https://www.shadertoy.com/view/NfsBRN).** Original shader by fpiaggio, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The camera orbits and approaches a spreading cluster of rotating, floating crystals.
5. **[Mario World 1-1](https://www.shadertoy.com/view/XtlSD7).** Based on the Image pass by knarkowicz, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). We used OpenAI Codex to remove CRT effects and scale the scene by 1.6× for Version C. The clip loops after the landing following the stomp.
6. **[Schottky Waltz](https://www.shadertoy.com/view/XslyzH).** Full original loop by soma_arc, [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/). Four circles expand in sequence. The fractal rotates, deforms and magnifies before contracting again.
7. **[Tiny Xmas](https://www.shadertoy.com/view/7cjczd).** Based on the work of Espeset, [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). We used OpenAI Codex to replace the moon texture with procedural noise, adapt the code for the local renderer and loop the first gathering and dispersal of the lights.
8. **[ED-209](https://www.shadertoy.com/view/wsGczG).** Based on the work of dean_the_coder, [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/). We used OpenAI Codex to loop the first four shots, ending after the fourth fade. The sequence covers the doors opening and the robot rising, walking and folding back down.
