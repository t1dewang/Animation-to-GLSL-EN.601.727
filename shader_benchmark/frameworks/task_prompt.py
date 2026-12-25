"""Shared reconstruction prompt used by both V3 agents."""

PROMPT = """\
Write a GLSL Shadertoy Image shader that reproduces the reference animation in both appearance and motion.

Reference: 640x360, {sampling}. {timeline}
Shader: it must compile on shadertoy.com (WebGL2, GLSL ES 3.00). Inputs are iResolution and iTime. \
No textures or external assets.
Only a shader submitted with submit_shader is scored."""
