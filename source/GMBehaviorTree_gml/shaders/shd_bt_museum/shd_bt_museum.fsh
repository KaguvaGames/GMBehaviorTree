// A museum at night, lit by the torches of its guards. One unit is one cell of the map. gm_BaseTexture holds how far the
// nearest wall is, so a torch's shadow is a short walk from the lit point to the torch
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
uniform vec4 u_kind;        // 0 building, 1 figures, 2 the air in a torch's beam; time; the beam's torch
uniform vec3 u_eye;
uniform vec4 u_torch[8];    // place, how bright
uniform vec4 u_way[8];      // direction; the beam's own colour is in u_colour
uniform vec3 u_colour[8];
uniform vec4 u_gem[4];      // the nearest gems: place, how bright
uniform vec3 u_tint;
float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float room(vec2 p) { return texture2D(gm_BaseTexture, p / vec2(40.0, 21.0)).r * 2.0; }
float reach(vec2 from, vec2 to)
{
    vec2 d = to - from;
    float far = length(d), t = 0.06, light = 1.0;
    d /= max(far, 0.001);
    for (int i = 0; i < 18; i++)
    {
        if (t >= far) break;
        float h = room(from + d * t);
        light = min(light, 9.0 * (h - 0.02) / t);
        if (light < 0.01) return 0.0;
        t += max(h, 0.06);
    }
    return clamp(light, 0.0, 1.0);
}
float cone(vec2 to, vec2 way) { return smoothstep(0.60, 0.80, dot(to, way)); }
void main()
{
    vec3 p = v_world, n = normalize(v_normal), to = normalize(u_eye - p), c = vec3(0.0), base = v_colour.rgb;
    if (u_kind.x > 1.5)
    {
        vec2 d = p.xy - u_torch[0].xy;
        float far = length(d);
        float beam = cone(d / max(far, 0.01), u_way[0].xy) * smoothstep(6.9, 1.5, far) * reach(p.xy, u_torch[0].xy);
        beam *= 0.7 + 0.6 * noise(p.xy * 1.3 + vec2(u_kind.y * 0.25, -u_kind.y * 0.17)) + 0.9 * exp(-far * 2.2);
        gl_FragColor = vec4(u_tint * beam * 0.17, 1.0);
        return;
    }
    float gloss = 0.15, shine = 24.0, open = 1.0;
    if (u_kind.x < 0.5)
    {
        if (n.z > 0.5 && p.z < 0.1)
        {
            // marble, in squares
            vec2 id = floor(p.xy);
            float vein = noise(p.xy * 2.3 + noise(p.xy * 5.0) * 2.0);
            base = mix(vec3(0.44, 0.42, 0.39), vec3(0.17, 0.18, 0.21), mod(id.x + id.y, 2.0)) * (0.75 + 0.5 * smoothstep(0.3, 0.7, vein));
            vec2 edge = abs(fract(p.xy) - 0.5);
            base *= 1.0 - 0.5 * smoothstep(0.475, 0.495, max(edge.x, edge.y));
            gloss = 0.9; shine = 50.0;
            open = 0.35 + 0.65 * smoothstep(0.0, 0.55, room(p.xy));
            // the moon comes in through the roof
            vec2 m = fract(p.xy / vec2(10.0, 7.0) + vec2(0.12, 0.3)) * vec2(10.0, 7.0) - vec2(3.0, 2.0);
            m.x += m.y * 0.35;
            float moon = step(0.0, m.x) * step(m.x, 2.6) * step(0.0, m.y) * step(m.y, 2.6) * step(0.07, fract(m.x / 1.3)) * step(0.07, fract(m.y / 1.3));
            c += base * vec3(0.16, 0.26, 0.50) * moon;
        }
        else if (n.z > 0.5)
        {
            base = vec3(0.055, 0.060, 0.085);
            c += vec3(0.020, 0.024, 0.044);
            gloss = 0.0;
        }
        else
        {
            float along = abs(n.x) > 0.5 ? p.y : p.x;
            base = vec3(0.30, 0.13, 0.13) * (0.85 + 0.3 * noise(vec2(along, p.z) * 6.0));
            base = mix(base, vec3(0.42, 0.33, 0.20), step(p.z, 0.16) + step(1.22, p.z));
            // pictures in golden frames
            vec2 q = vec2(fract(along / 2.0) * 2.0 - 1.0, p.z - 0.70);
            float id = hash(vec2(floor(along / 2.0), floor(abs(n.x) > 0.5 ? p.x : p.y))), wide = 0.45 + 0.3 * fract(id * 7.0);
            if (abs(q.x) < wide && abs(q.y) < 0.36)
            {
                if (abs(q.x) > wide - 0.07 || abs(q.y) > 0.29) { base = vec3(0.75, 0.52, 0.18); gloss = 0.8; }
                else
                {
                    float a = noise(q * (2.0 + 5.0 * fract(id * 13.0)) + id * 40.0);
                    vec3 one = 0.5 + 0.45 * cos(6.283 * (vec3(0.0, 0.33, 0.6) + id)), two = 0.5 + 0.45 * cos(6.283 * (vec3(0.1, 0.4, 0.7) + id * 5.3));
                    base = mix(one, two, smoothstep(0.35, 0.65, a + q.y * 0.5));
                }
            }
        }
    }
    c += base * vec3(0.17, 0.22, 0.40) * open * (0.7 + 0.3 * n.z);
    if (u_kind.x > 0.5) c += (base + 0.03) * vec3(0.55, 0.65, 0.95) * (0.35 + 1.4 * pow(1.0 - max(dot(n, to), 0.0), 2.0));
    vec2 from = p.xy + n.xy * 0.09;
    for (int i = 0; i < 8; i++)
    {
        if (u_torch[i].w < 0.01) continue;
        vec3 l = u_torch[i].xyz - p;
        float far = length(l.xy), d2 = dot(l, l);
        if (far > 7.4) continue;
        float s = cone(-l.xy / max(far, 0.01), u_way[i].xy) * smoothstep(7.2, 4.5, far) * u_torch[i].w;
        s += 0.10 * exp(-far * 1.6);
        if (s < 0.002) continue;
        s *= reach(from, u_torch[i].xy) / (0.6 + d2 * 0.12);
        l /= sqrt(d2);
        c += u_colour[i] * s * (base * (0.35 + 1.1 * max(dot(n, l), 0.0)) * 1.5 + pow(max(dot(n, normalize(l + to)), 0.0), shine) * gloss * 0.5);
    }
    for (int i = 0; i < 4; i++)
    {
        vec3 l = u_gem[i].xyz - p;
        c += (base + 0.05) * vec3(0.25, 0.95, 0.75) * u_gem[i].w * exp(-dot(l, l) * 1.2) * 0.65;
    }
    c += v_colour.rgb * (1.0 - v_colour.a) * 1.6 * u_tint;
    gl_FragColor = vec4(c, 1.0);
}
