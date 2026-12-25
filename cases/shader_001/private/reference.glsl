// Fuji in Jade and Gold | Shadertoy Image
// Adapted from Cyber Fuji 2020 by Jan Mróz (jaszunio15).
// https://www.shadertoy.com/view/Wt33Wf
// CC BY 3.0 | https://creativecommons.org/licenses/by/3.0/
// Changes: jade and amber palette, original cloud shapes drifting to the right.
// Inputs: iResolution and iTime. No textures.

const vec3 SKY    = vec3(  6.0,  31.0,  36.0) / 255.0;
const vec3 GOLD   = vec3(255.0, 209.0, 102.0) / 255.0;
const vec3 CORAL  = vec3(255.0, 107.0,  53.0) / 255.0;
const vec3 SNOW   = vec3(255.0, 244.0, 214.0) / 255.0;
const vec3 MINT   = vec3( 85.0, 239.0, 196.0) / 255.0;
const vec3 RIM    = vec3(255.0, 222.0, 153.0) / 255.0;

// Keep the original disk, stripe phase and halo radius.
vec3 sun(vec2 uv, float battery, vec3 sky)
{
    float r = length(uv);
    float disk = 1.0 - smoothstep(0.29, 0.30, r);
    float bloom = 1.0 - smoothstep(0.0, 0.7, r);
    float cut = 3.0 * sin((uv.y + iTime * 0.2 * (battery + 0.02)) * 100.0)
              + clamp(uv.y * 14.0 + 1.0, -6.0, 6.0);
    vec3 light = mix(CORAL, GOLD, clamp(uv.y / 0.6 + 0.5, 0.0, 1.0));
    sky += vec3(0.44, 0.155, 0.021) * bloom;
    return mix(sky, light, disk * clamp(cut, 0.0, 1.0));
}

float grid(vec2 uv, float battery)
{
    vec2 size = vec2(uv.y, uv.y * uv.y * 0.2) * 0.01;
    uv.y += iTime * 4.0 * (battery + 0.05);
    uv = abs(fract(uv) - 0.5);
    vec2 lines = 1.0 - smoothstep(vec2(0.0), size, uv);
    lines += (1.0 - smoothstep(vec2(0.0), size * 5.0, uv)) * 0.4 * battery;
    return clamp(lines.x + lines.y, 0.0, 3.0);
}

float dot2(vec2 v) { return dot(v, v); }

float sdTrapezoid(vec2 p, float r1, float r2, float he)
{
    vec2 k1 = vec2(r2, he);
    vec2 k2 = vec2(r2-r1, 2.0*he);
    p.x = abs(p.x);
    vec2 ca = vec2(p.x-min(p.x, (p.y < 0.0) ? r1 : r2), abs(p.y)-he);
    vec2 cb = p - k1 + k2 * clamp(dot(k1-p, k2)/dot2(k2), 0.0, 1.0);
    float s = (cb.x < 0.0 && ca.y < 0.0) ? -1.0 : 1.0;
    return s * sqrt(min(dot2(ca), dot2(cb)));
}

float opSmoothUnion(float d1, float d2, float k)
{
    float h = clamp(0.5 + 0.5 * (d2-d1) / k, 0.0, 1.0);
    return mix(d2, d1, h) - k * h * (1.0-h);
}

float sdLine(vec2 p, vec2 a, vec2 b)
{
    vec2 pa = p-a, ba = b-a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba*h);
}

float sdBox(vec2 p, vec2 b)
{
    vec2 d = abs(p) - b;
    return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// Cyber Fuji's two horizontal bands joined by a narrow bridge.
float sdCloud(vec2 p, vec2 a1, vec2 b1, vec2 a2, vec2 b2, float w)
{
    vec2 inset = vec2(w * 1.5, 0.0);
    vec2 left = max(a1 + inset, a2 + inset);
    vec2 right = min(b1 - inset, b2 - inset);
    vec2 center = (left + right) * 0.5;
    float halfHeight = abs(a2.y - a1.y) * 0.5;
    float bridge = sdBox(p - center, vec2(0.04, halfHeight)) + w;
    float lower = opSmoothUnion(sdLine(p, a1, b1), bridge, 0.05);
    float upper = opSmoothUnion(sdLine(p, a2, b2), bridge, 0.05);
    return min(lower, upper) - w;
}

vec3 clouds(vec3 col, vec2 uv)
{
    // The negative time offset moves both silhouettes right at 0.1 units/s.
    vec2 p = vec2(mod(uv.x - iTime * 0.1, 4.0) - 2.0, uv.y);
    float t = iTime * 0.5;
    float y = -0.5;
    float first = sdCloud(p,
        vec2(0.1 + sin(t + 140.5) * 0.1, y),
        vec2(1.05 + cos(t * 0.9 - 36.56) * 0.1, y),
        vec2(0.2 + cos(t * 0.867 + 387.165) * 0.1, y + 0.25),
        vec2(0.5 + cos(t * 0.9675 - 15.162) * 0.09, y + 0.25), 0.075);
    y = -0.6;
    float second = sdCloud(p,
        vec2(-0.9 + cos(t * 1.02 + 541.75) * 0.1, y),
        vec2(-0.5 + sin(t * 0.9 - 316.56) * 0.1, y),
        vec2(-1.5 + cos(t * 0.867 + 37.165) * 0.1, y + 0.25),
        vec2(-0.6 + sin(t * 0.9675 + 665.162) * 0.09, y + 0.25), 0.075);
    float d = min(first, second);
    float aa = 1.1 / iResolution.y;
    vec3 ink = mix(vec3(0.052, 0.193, 0.209), vec3(0.20, 0.36, 0.36),
                   smoothstep(-0.61, -0.27, uv.y));
    col = mix(col, ink, 1.0 - smoothstep(-aa, aa, d));
    float outline = 1.0 - smoothstep(0.005-aa, 0.005+aa, abs(d));
    col += 0.13 * GOLD * exp(-49.0 * abs(d));
    return mix(col, RIM, outline);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord)
{
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;
    float battery = 1.0;
    float fog = 1.0 - smoothstep(-0.02, 0.1, abs(uv.y + 0.2));
    vec3 col;
    if (uv.y < -0.2)
    {
        uv.y = 3.0 / (abs(uv.y + 0.2) + 0.05);
        uv.x *= uv.y;
        col = mix(vec3(0.008, 0.065, 0.085), MINT, grid(uv, battery) / 1.4);
    }
    else
    {
        float elevation = uv.y;
        uv.y -= battery * 1.1 - 0.51;
        float horizon = 1.0 - clamp(uv.y * 3.5 + 3.0, 0.0, 1.0);
        col = mix(SKY, vec3(0.09, 0.70, 0.54), horizon);
        col = sun(uv + vec2(0.75, 0.2), battery, col);

        // Preserve Fuji's silhouette and the left-moving snow line.
        float fuji = sdTrapezoid(uv + vec2(-0.75, 0.5),
                                1.75 + pow(uv.y * uv.y, 2.1), 0.2, 0.5);
        float wave = uv.y + sin(uv.x * 20.0 + iTime * 2.0) * 0.05 + 0.2;
        vec3 rock = mix(vec3(0.005, 0.092, 0.122), vec3(0.015, 0.71, 0.48),
                        smoothstep(-0.13, 0.42, elevation));
        vec3 mountain = mix(rock, SNOW, smoothstep(0.0, 0.01, wave));
        col = mix(col, mountain, step(fuji, 0.0));
        col = mix(col, SNOW, 1.0 - smoothstep(0.0, 0.01, abs(fuji)));
        col = clouds(col, uv);
    }
    col += SNOW * fog * fog * fog;
    fragColor = vec4(col, 1.0);
}
