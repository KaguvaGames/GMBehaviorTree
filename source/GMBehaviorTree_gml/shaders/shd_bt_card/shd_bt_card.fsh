// One node of a tree as a card of glass with a sign on it
precision highp float;
varying vec2 v_at;
uniform vec4 u_card;            // which sign, how strongly it glows, seconds, how visible it is
uniform vec4 u_colour;          // w: 1 = it was ticked
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
float box(vec2 p, vec2 b) { vec2 q = abs(p) - b; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
float ring(vec2 p, float r) { return abs(length(p) - r); }
float moon(vec2 p) { return max(length(p) - 0.42, 0.36 - length(p - vec2(0.18, 0.10))); }
// the distance to a sign, thick lines. y goes up
float sign_(float k, vec2 p)
{
    float w = 0.060;
    float d = 9.0;
    if (k < 0.5) { d = min(seg(p, vec2(-0.42, 0.0), vec2(0.40, 0.0)), min(seg(p, vec2(0.40, 0.0), vec2(0.12, 0.27)), seg(p, vec2(0.40, 0.0), vec2(0.12, -0.27)))) - w; }                    // 0 one after the other
    else if (k < 1.5)                                                                                                                                                                       // 1 or else: a question mark
    {
        vec2 q = p - vec2(0.0, 0.18);
        d = (q.x > 0.0 || q.y > 0.0) ? ring(q, 0.22) : 9.0;
        d = min(d, seg(p, vec2(0.0, -0.04), vec2(0.0, -0.16)));
        d = min(d, length(p - vec2(-0.22, 0.18)));
        d = min(d, max(length(p - vec2(0.0, -0.38)) - 0.02, 0.0)) - w;
    }
    else if (k < 2.5) { vec2 q = vec2(p.x, abs(p.y)); d = min(abs(length(q - vec2(0.0, -0.34)) - 0.62), 9.0); d = max(d, -q.y * 0.0); if (abs(p.x) > 0.52) d = length(q - vec2(sign(p.x) * 0.52, 0.0)); d = min(d - w * 0.8, length(p) - 0.15); }   // 2 an eye
    else if (k < 3.5) { vec2 q = p - vec2(0.0, 0.12); d = q.y > -0.02 || q.x > 0.12 ? ring(q, 0.27) : 9.0; d = min(d, seg(p, vec2(0.25, 0.02), vec2(0.02, -0.22))); d = min(d, seg(p, vec2(0.02, -0.22), vec2(-0.06, -0.40))); d = min(d, ring(q, 0.10)); d = min(d, seg(p, vec2(-0.42, 0.30), vec2(-0.48, 0.0))) - w * 0.9; }    // 3 an ear
    else if (k < 4.5)                                                                                                                                                                       // 4 sleep: zz
    {
        vec2 q = p - vec2(-0.14, -0.14);
        d = min(seg(q, vec2(-0.20, 0.22), vec2(0.20, 0.22)), min(seg(q, vec2(0.20, 0.22), vec2(-0.20, -0.22)), seg(q, vec2(-0.20, -0.22), vec2(0.20, -0.22))));
        q = p - vec2(0.27, 0.27);
        d = min(d, min(seg(q, vec2(-0.12, 0.13), vec2(0.12, 0.13)), min(seg(q, vec2(0.12, 0.13), vec2(-0.12, -0.13)), seg(q, vec2(-0.12, -0.13), vec2(0.12, -0.13))))) - w * 0.9;
    }
    else if (k < 5.5) { d = ring(p - vec2(-0.08, 0.08), 0.27) - w; d = min(d, seg(p, vec2(0.13, -0.13), vec2(0.38, -0.38)) - w * 1.3); }                                                  // 5 search
    else if (k < 6.5)                                                                                                                                                                       // 6 run: two shoes' prints
    {
        vec2 q = p - vec2(-0.20, -0.14);
        d = min(length(q * vec2(1.35, 1.0) - vec2(0.0, 0.08)) - 0.17, length(q - vec2(0.0, -0.22)) - 0.105);
        q = p - vec2(0.20, 0.16);
        d = min(d, min(length(q * vec2(1.35, 1.0) - vec2(0.0, 0.08)) - 0.17, length(q - vec2(0.0, -0.22)) - 0.105));
    }
    else if (k < 7.5) { d = min(seg(p, vec2(0.38, 0.38), vec2(-0.16, -0.16)) - w * 1.2, seg(p, vec2(-0.34, -0.02), vec2(-0.02, -0.34)) - w); d = min(d, seg(p, vec2(-0.18, -0.18), vec2(-0.38, -0.38)) - w * 1.1); }     // 7 strike: a sword
    else if (k < 8.5) { vec2 q = vec2(abs(p.x), p.y); d = max(box(p - vec2(0.0, -0.18), vec2(0.27, 0.22)), -box(p - vec2(0.0, -0.26), vec2(0.08, 0.15))); d = min(d, seg(q, vec2(0.0, 0.38), vec2(0.42, 0.02)) - w); }      // 8 home
    else if (k < 9.5) { vec2 q = vec2(abs(p.x), p.y); d = min(length(q - vec2(0.17, 0.12)) - 0.20, 9.0); d = min(d, box(mat2(0.7071, 0.7071, -0.7071, 0.7071) * (p - vec2(0.0, -0.06)), vec2(0.225))); }                     // 9 a heart
    else if (k < 10.5) { d = length(p * vec2(0.80, 1.15)) - 0.28; d = min(d, seg(p, vec2(0.0, 0.18), vec2(0.0, 0.42)) - w * 0.8); d = min(d, length((p - vec2(0.16, 0.36)) * vec2(0.8, 1.6)) - 0.13); d = max(d, 0.0 - d * 0.0 - 9.0); }        // 10 food: a fruit
    else if (k < 11.5) { vec2 q = p - vec2(0.0, -0.10); d = max(length(q * vec2(0.85, 1.0)) - 0.27, -9.0); d = min(d, max(box(p - vec2(0.0, 0.12), vec2(0.26, 0.30)), abs(p.x) - (0.42 - p.y) * 0.55)); d = max(d, -(length(p - vec2(0.02, -0.18)) - 0.11)); }   // 11 fire
    else if (k < 12.5) { d = moon(p * mat2(0.9, -0.44, 0.44, 0.9)); }                                                                                                                         // 12 night
    else if (k < 13.5) { d = length(p) - 0.20; float a = atan(p.y, p.x); float s = 0.7854; a = mod(a + s * 0.5, s) - s * 0.5; vec2 q = length(p) * vec2(cos(a), sin(a)); d = min(d, seg(q, vec2(0.32, 0.0), vec2(0.43, 0.0)) - w * 0.8); }  // 13 day
    else if (k < 14.5) { d = box(mat2(0.8, 0.6, -0.6, 0.8) * (p - vec2(0.10, 0.18)), vec2(0.27, 0.12)); d = min(d, seg(p, vec2(0.05, 0.10), vec2(-0.32, -0.38)) - w * 1.1); }                     // 14 work: a hammer
    else if (k < 15.5) { d = min(length((p - vec2(-0.16, -0.26)) * vec2(0.8, 1.1)) - 0.13, length((p - vec2(0.26, -0.18)) * vec2(0.8, 1.1)) - 0.13); d = min(d, min(seg(p, vec2(-0.03, -0.24), vec2(-0.03, 0.30)), seg(p, vec2(0.39, -0.16), vec2(0.39, 0.38))) - w * 0.7); d = min(d, seg(p, vec2(-0.03, 0.32), vec2(0.39, 0.40)) - w * 1.4); }     // 15 music
    else if (k < 16.5) { vec2 q = p - vec2(0.0, -0.08); d = min(length(q) - 0.26, max(abs(q.x) - 0.235 * (0.46 - q.y) * 1.9, max(q.y - 0.52, -q.y))); }                                         // 16 a drop
    else if (k < 17.5) { d = box(p, vec2(0.07, 0.30)) - 0.02; d = min(d, length(p - vec2(0.0, -0.44)) - 0.085); d = max(d, 0.0 - 9.0); if (p.y > -0.33) d = max(abs(p.x) - 0.075 - 0.05 * p.y, abs(p.y - 0.08) - 0.34); }   // 17 alarm: !
    else if (k < 18.5) { float r = length(p); float a = atan(p.y, p.x); d = r - 0.30 - 0.10 * cos(a * 7.0); d = max(d, 0.0 - 9.0); d = max(d, -(r - 0.10)); }                                       // 18 a stone that flies, a burst
    else if (k < 19.5) { vec2 q = vec2(abs(p.x), p.y); d = min(box(p - vec2(0.0, -0.10), vec2(0.36, 0.20)) , max(length(p - vec2(0.0, 0.06)) - 0.36, -p.y + 0.06)); d = max(d, -(box(p - vec2(0.0, 0.06), vec2(0.40, 0.025)))); d = max(d, -(length(p - vec2(0.0, 0.02)) - 0.075)); }      // 19 treasure
    else { d = length(p - vec2(0.20, 0.14)) - 0.24; d = min(d, seg(p, vec2(-0.12, 0.12), vec2(-0.42, -0.04)) - w); d = min(d, seg(p, vec2(-0.06, -0.10), vec2(-0.36, -0.30)) - w); d = min(d, seg(p, vec2(0.12, -0.24), vec2(-0.06, -0.40)) - w); }      // 20 a stone that is thrown
    return d;
}
void main()
{
    vec2 p = (v_at * 2.0 - 1.0) * vec2(1.25, -1.25);
    float glow = u_card.y;
    float d = box(p, vec2(0.66)) - 0.20;
    float a = smoothstep(0.02, -0.02, d);
    vec3 dark = vec3(0.045, 0.055, 0.095);
    vec3 c = mix(dark, u_colour.rgb * 0.62, 0.15 + 0.85 * glow);
    c *= 1.05 + 0.35 * p.y;
    c += u_colour.rgb * glow * 0.35 * smoothstep(0.5, -0.9, length(p - vec2(0.0, 0.5)));
    float edge = smoothstep(0.055, 0.02, abs(d + 0.045));
    c = mix(c, mix(vec3(0.24, 0.28, 0.40), u_colour.rgb * 1.15 + 0.12, glow), edge);
    float s = sign_(u_card.x, p * 0.80);
    float ink = smoothstep(0.018, -0.018, s);
    c = mix(c, mix(vec3(0.42, 0.47, 0.60), vec3(1.0), glow), ink);
    float halo = exp(-max(d, 0.0) * 9.0) * glow * (1.0 - a);
    vec3 o = mix(u_colour.rgb, c, a);
    gl_FragColor = vec4(o, max(a * (0.90 + 0.08 * glow), halo * 0.55) * u_card.w);
}
