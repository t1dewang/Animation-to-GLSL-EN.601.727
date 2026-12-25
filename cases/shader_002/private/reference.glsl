// Neon Canyon | Shadertoy Image shader
// Inputs: iResolution, iTime. Coordinates are measured in screen heights.
const float TAU = 6.28318530718;
const vec3 ICE = vec3(0.16, 0.91, 1.0);
const vec3 ROSE = vec3(1.0, 0.15, 0.62);
const vec3 GOLD = vec3(1.0, 0.57, 0.20);

float fill(float d) {
    float aa = 0.75 / iResolution.y;
    return 1.0 - smoothstep(-aa, aa, d);
}

float tri(float x) { return 1.0 - abs(2.0 * fract(x) - 1.0); }

// Integer arithmetic keeps the same star map on different renderers.
float starNoise(ivec2 id, int seed) {
    int n = 89*id.x + 257*id.y + 37*id.x*id.y + 7919*seed;
    n = (n ^ (n >> 6)) & 8191;
    return float((n*(n*13 + 109)) & 8191) / 8192.0;
}

vec3 sky(vec2 p) {
    float h = max(p.y, 0.0);
    vec3 c = mix(vec3(0.33, 0.09, 0.43), vec3(0.017, 0.027, 0.124), smoothstep(0.01, 0.53, h));
    c += vec3(0.71, 0.21, 0.19) * exp(-6.5*h - 2.3*p.x*p.x);
    c += vec3(0.64, 0.56, 0.24) * exp(-15.0*h - 5.0*abs(p.x));

    vec2 cell = p * 23.0;
    ivec2 id = ivec2(floor(cell));
    float k = starNoise(id, 2);
    vec2 pos = 0.22 + 0.56 * vec2(starNoise(id, 3), starNoise(id, 5));
    vec2 q = abs(fract(cell) - pos) / 23.0;
    float star = fill(length(q) - mix(0.0002, 0.0028, k*k*k));
    star += step(0.956, k) * exp(-110.0*max(q.x, q.y) - 990.0*min(q.x, q.y));
    return c + vec3(0.76, 0.87, 1.0) * star * k * smoothstep(0.10, 0.32, h);
}

// The far half of the ring and its orbiting light pass behind the planet.
vec3 planet(vec3 c, vec2 p, float t) {
    vec2 q = (p - vec2(0.018, 0.326)) / 0.158;
    q = mat2(0.958, -0.287, 0.287, 0.958) * q;
    float r = length(q);
    c += vec3(0.55, 0.14, 0.08) * exp(-2.3 * abs(r-1.0));

    float a = TAU * t / 7.0 + 0.34;
    vec2 orbit = vec2(1.90, 0.48);
    vec2 light = orbit * vec2(cos(a), sin(a));
    float d = length(q / orbit) - 1.0;
    float ring = fill((abs(d)-0.040) * 0.087) + 0.60*fill((abs(d+0.115)-0.012)*0.087);
    vec3 band = vec3(1.0, 0.73, 0.43)*ring + GOLD*0.38*exp(-12.0*abs(d));
    float m = length(q-light);
    vec3 lamp = vec3(1.0, 1.0, 0.94)*fill(0.158*(m-0.082)) + GOLD*1.8*exp(-9.0*m);
    lamp += vec3(0.88, 0.66, 0.18)*exp(-10.0*m - 80.0*abs(q.x-light.x));
    float front = step(q.y, 0.0);
    float nearSide = step(light.y, 0.0);
    c += band*(1.0-front) + lamp*(1.0-nearSide);

    // Approximate the visible hemisphere to curve the bands of gas.
    float z = sqrt(max(0.0, 1.0-dot(q, q)));
    float lat = q.y + 0.17*z;
    float swirls = 0.035*sin(18.0*lat) + 0.017*sin(43.0*lat+1.0);
    float sun = clamp(0.43 + 0.52*q.y - 0.28*q.x + 0.16*z + swirls, 0.0, 1.0);
    vec3 body = mix(vec3(0.48, 0.040, 0.26), vec3(1.0, 0.28, 0.15), smoothstep(0.0, 0.60, sun));
    body = mix(body, vec3(1.0, 0.91, 0.48), smoothstep(0.52, 1.0, sun));
    body += GOLD*0.62*exp(-24.0*abs(r-1.0));
    body *= 1.0 - 0.36*exp(-18.0*abs(d+0.20))*front;
    c = mix(c, body, fill((r-1.0)*0.158));
    return c + band*front + lamp*nearSide;
}

// A periodic bank of wisps. Each layer drifts at its own signed speed.
float mist(vec2 p, float t, float speed) {
    float x = p.x - speed*t;
    float wave = sin(8.0*x + 0.65*t) + 0.54*sin(17.0*x - 0.4*t);
    float y = p.y + 0.006*wave;
    float w = 0.007 + 0.005*sin(x*12.0) + 0.005*cos(x*21.0);
    float bank = smoothstep(-0.006, 0.007, w-abs(y));
    bank += 0.65*smoothstep(0.0, 0.009, 0.010-abs(y+0.022));
    return bank * smoothstep(-0.73, 0.75, cos(8.3*x)+0.23*sin(15.0*x));
}

float peak(float x, float center, float height, float slope) {
    return height - slope * abs(x-center);
}

float ridge(float x) {
    float left = max(peak(x, -0.68, 0.426, 1.06), peak(x, -0.51, 0.292, 1.24));
    float right = max(peak(x, 0.74, 0.367, 0.85), peak(x, 0.48, 0.222, 1.40));
    float low = max(peak(x, -0.31, 0.135, 0.77), peak(x, 0.27, 0.085, 0.53));
    float edge = max(max(left, right), low);
    edge = max(0.044*abs(x), edge);
    return edge + smoothstep(0.06, 0.48, abs(x)) * (0.033*tri(12.0*x)+0.016*tri(29.0*x+0.2));
}

vec3 canyon(vec3 c, vec2 p, float t) {
    float x = p.x, y = p.y;
    float farH = 0.019 + abs(x)*0.41 + 0.064*tri(6.0*x+0.2) + 0.022*tri(x*17.0);
    vec3 farCol = mix(vec3(0.92, 0.34, 0.37), vec3(0.11, 0.10, 0.36), smoothstep(0.0, 0.35, y));
    c = mix(c, farCol, fill(y-farH));
    float midH = 0.40*abs(x)+0.050*tri(7.0*x) + 0.016*tri(19.0*x-0.3);
    c = mix(c, mix(vec3(0.43, 0.17, 0.42), vec3(0.03, 0.14, 0.33), smoothstep(0.0, 0.24, y)), fill(y-midH));
    c += vec3(0.53, 0.34, 0.30)*mist(p-vec2(0.0, 0.148), t, -0.055);

    // Sample the ridge twice to separate lit and shadowed faces.
    float h = ridge(x), depth = h-y;
    float facet = ridge(x + sign(x)*0.40*depth) - h;
    float shade = smoothstep(-0.004, 0.012, facet);
    vec3 rock = vec3(0.026, 0.052, 0.17) + vec3(0.018, 0.18, 0.26)*shade;
    rock += vec3(0.02, 0.29, 0.39)*exp(-14.0*abs(depth));
    rock *= 0.44 + 0.56*smoothstep(0.0, 0.27, y);
    rock += vec3(0.03, 0.018, 0.095)*exp(-18.0*y);
    c = mix(c, rock, fill(-depth));

    float pulse = pow(0.5 + 0.5*sin(x*12.0 - 1.8*t), 3.0);
    vec3 rim = mix(vec3(0.045, 0.26, 0.56), 1.4*ICE, pulse);
    c += rim * (fill(abs(depth)-0.0018) + 0.72*exp(-60.0*abs(depth)));

    float haze = mist(p-vec2(0.19, 0.073), t, 0.086);
    c += mix(vec3(0.50, 0.18, 0.34), ICE*0.34, smoothstep(0.12, 0.44, abs(x)))*haze;
    return c;
}

// Project a road point to lateral position x and distance z on the ground.
vec3 road(vec2 p, float t) {
    float depth = max(-p.y, 0.001);
    float x = abs(p.x) / depth;
    // Travel in road markings, with a five-second speed cycle.
    float travel = 2.4*t + 0.55*sin(TAU*t/5.0);
    float z = 0.73/depth + travel;
    float dash = abs(fract(z)-0.5);
    float blur = min(0.24, 0.54/(iResolution.y*depth*depth));
    float mark = 1.0 - smoothstep(0.19-blur, 0.19+blur, dash);
    float fade = smoothstep(0.035, 0.115, depth);
    float shoulder = (x-1.48)*depth;
    vec3 c = vec3(0.027, 0.016, 0.112) + vec3(0.13, 0.025, 0.19)*exp(-6.0*depth);
    c += vec3(0.41, 0.12, 0.12)*exp(-4.0*abs(p.x)-9.0*depth);
    c += vec3(0.08, 0.035, 0.17)*exp(-3.0*x*x);

    // Light ripples on the salt flats beside the causeway.
    float ripple = 0.5 + 0.5*cos(9.0*z + 1.4*sin(26.0*p.x));
    float reflection = exp(-9.5*depth);
    vec3 water = vec3(0.020, 0.022, 0.10) + vec3(0.03, 0.09, 0.18)*reflection;
    water += vec3(0.01, 0.23, 0.29)*reflection*(0.26+0.74*ripple*fade)*tri(x*depth*3.0);
    water += vec3(0.51, 0.10, 0.24)*exp(-6.0*abs(p.x));
    water += vec3(0.017, 0.13, 0.23)*(0.4 + 0.6*tri(p.x*3.0))*exp(-85.0*depth);
    c = mix(c, water, fill(1.68*depth-abs(p.x)));

    // Edge lights, dashed centre line and short transverse markers.
    c += ROSE*(0.47*exp(-21.0*abs(shoulder)) + fill(abs(shoulder)-0.017*depth));
    c += ICE*(0.39*exp(-90.0*abs(shoulder-0.20*depth)) + fill(abs(shoulder-0.20*depth)-0.010*depth));
    c += ROSE * fill((abs(x-1.58)-0.064)*depth) * mark * fade;
    c += vec3(0.68, 0.34, 1.0) * fill((abs(x-0.78)-0.006)*depth) * 0.78;
    c += vec3(1.0, 0.69, 0.64) * mark * fade * (fill((x-0.025)*depth) + 0.55*exp(-72.0*abs(p.x)));
    float bar = abs(fract(z-0.18*x)-0.5);
    c += ICE*fade*(1.0-smoothstep(0.028-blur, 0.028+blur, bar))*fill((abs(x-1.23)-0.16)*depth);

    // One pair of beacons every two road markings. Fade the distant pair in.
    for (int i=9; i>=0; --i) {
        float row = float(i)+1.0-fract(travel*0.5);
        float v = 0.365/max(0.35, row);
        float strength = 1.0 - smoothstep(6.0, 9.0, row);
        vec2 q = vec2(abs(p.x)-1.93*v, p.y+v);
        vec2 d = abs(q - vec2(0.0, 0.175*v))-v*vec2(0.031, 0.175);
        float post = fill(max(d.x, d.y));
        vec3 paint = mix(vec3(0.04, 0.015, 0.14), ICE, fill(0.135*v-q.y));
        float pool = exp(-length(q*vec2(6.0, 36.0)/v));
        c += ICE*strength*(0.42*pool + 0.24*exp(-22.0*abs(q.x)/v - 4.0*abs(q.y)/v));
        c = mix(c, paint, post*strength);
        c += ICE*strength*0.7*exp(-20.0*length(q/v - vec2(0.0, 0.24)));
    }
    return c;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 p = (fragCoord - 0.5*iResolution.xy) / iResolution.y;
    p.y += 0.105;
    float t = iTime;
    vec3 col;
    if (p.y < 0.0) {
        col = road(p, t);
    } else {
        col = sky(p);
        col = planet(col, p, t);
        col = canyon(col, p, t);
    }

    // Warm light at the vanishing point.
    col += vec3(0.90, 0.26, 0.24)*exp(-36.0*abs(p.y) - 5.0*abs(p.x));
    col += vec3(0.90, 0.63, 0.26)*exp(-9.0*length(p*vec2(1.0, 2.6)));
    fragColor = vec4(col, 1.0);
}
