// A giant of stone against three heroes. Its tree picks between smashing the ground, throwing a rock, a rain of stones when it is
// hurt, walking to the heroes, and falling apart when it has had enough.

function demo_giant_nodes() {
    if (behavior_tree_registered("GiantBroken")) return;
    behavior_tree_register_condition("GiantBroken", function(bt) { return life <= 0; });
    behavior_tree_register_stateful("GiantFall", function(bt) { act = 4; t = 0; return BT_RUNNING; }, function(bt) {
        t += 1 / 60;
        if (t < 4.6) return BT_RUNNING;
        life = 32;
        raged = 0;
        return BT_SUCCESS;
    });
    behavior_tree_register_condition("GiantAngry", function(bt) { return (life < 22 && raged == 0) || (life < 9 && raged == 1); });
    behavior_tree_register_stateful("GiantRain", function(bt) { act = 3; t = 0; return BT_RUNNING; }, function(bt) {
        t += 1 / 60;
        if (t > 0.7 && t < 2.9 && frac(t * 6) < 6 / 60) stage.stone_rain();
        if (t < 3.3) return BT_RUNNING;
        raged++;
        return BT_SUCCESS;
    });
    behavior_tree_register_condition("GiantNear", function(bt) {
        var h = stage.closest(self);
        return act == 1 || (stage.clock > tired && point_distance(px, py, h.px, h.py) < 3.5);
    });
    behavior_tree_register_stateful("GiantSmash", function(bt) { act = 1; t = 0; return BT_RUNNING; }, function(bt) {
        var h = stage.closest(self), was = t;
        t += 1 / 60;
        if (t < 0.55) demo_face(self, h.px, h.py, 2.5);
        if (was < 0.75 && t >= 0.75) stage.smash();
        if (t < 1.35) return BT_RUNNING;
        act = 0;
        tired = stage.clock + 1.1;
        return BT_SUCCESS;
    }, function(bt) { if (act == 1) act = 0; });
    behavior_tree_register_condition("GiantFar", function(bt) {
        var h = stage.target();
        return act == 2 || (stage.clock > rested && point_distance(px, py, h.px, h.py) > 4.5);
    });
    behavior_tree_register_stateful("GiantThrow", function(bt) { act = 2; t = 0; aim = stage.target(); return BT_RUNNING; }, function(bt) {
        var was = t;
        t += 1 / 60;
        demo_face(self, aim.px, aim.py, 3);
        if (was < 0.95 && t >= 0.95) stage.throw_rock();
        if (t < 1.4) return BT_RUNNING;
        act = 0;
        rested = stage.clock + 2.6;
        return BT_SUCCESS;
    }, function(bt) { if (act == 2) act = 0; });
    behavior_tree_register_action("GiantWalk", function(bt) {
        var h = stage.closest(self);
        act = 0;
        demo_go(self, h.px, h.py, 1.5, [], 2.5, 1.5);
        return BT_RUNNING;
    });
}

function demo_stage_boss() : demo_stage() constructor {
    hint = "You are the knight: arrow keys, W A S D or hold the mouse. The sword strikes by itself when you are near. Get out from under the fists.";
    demo_giant_nodes();
    behavior_tree_define("Giant", behavior_tree_reactive_fallback([
        behavior_tree_sequence([behavior_tree_leaf("GiantBroken", undefined, "had enough"), behavior_tree_leaf("GiantFall", undefined, "falls apart")], "end"),
        behavior_tree_sequence([behavior_tree_leaf("GiantAngry", undefined, "is hurt"), behavior_tree_leaf("GiantRain", undefined, "rain of stones")], "anger"),
        behavior_tree_sequence([behavior_tree_leaf("GiantNear", undefined, "a hero is near"), behavior_tree_leaf("GiantSmash", undefined, "smashes")], "near"),
        behavior_tree_sequence([behavior_tree_leaf("GiantFar", undefined, "a hero is far"), behavior_tree_leaf("GiantThrow", undefined, "throws a rock")], "far"),
        behavior_tree_leaf("GiantWalk", undefined, "walks to them")
    ], "giant"));
    var i, k, s, a, xx, yy, me = self;
    // the arena: a disc of stones over the fire
    s = new demo_shape();
    s.flat([-45, -40, -2.6], [45, -40, -2.6], [-45, 25, -2.6], [45, 25, -2.6], [0, 0, 1], #ff7020, MAT_LAVA);
    s.tube(0, 0, -5, 8.6, 0, 0, -0.06, 9.3, #57505c, MAT_STONE, 40);
    for (i = 0; i < 48; i++) { a = i * 7.5; k = a + 7.5; s.facet([0, 0, 0], [dcos(a) * 9.1, dsin(a) * 9.1, 0], [dcos(k) * 9.1, dsin(k) * 9.1, 0], #6c6c80, MAT_PATH); }
    for (i = 0; i < 40; i++) s.rock(dcos(i * 9) * 9.15, dsin(i * 9) * 9.15, 0.05, between(0.3, 0.6), 0.75, merge_colour(#7c7484, #5c5664, dice()), i);
    for (i = 0; i < 26; i++) { a = dice(360); k = between(11, 26); s.rock(dcos(a) * k, dsin(a) * k - 3, -2.7, between(0.7, 2.4), 0.6, #40363e, i); }
    for (i = 0; i < 17; i++) { a = 185 + i * 10.5; k = 24 + (i mod 3) * 4; s.rock(dcos(a) * k, dsin(a) * k, -2, between(4, 6.5), between(1.4, 2.6), merge_colour(#4c3c46, #382c38, dice()), i + 7); }
    // broken pillars with fire bowls
    posts = [];
    for (i = 0; i < 6; i++) {
        a = 20 + i * 64;
        xx = dcos(a) * 8.0; yy = dsin(a) * 8.0;
        if (yy > 3) continue;
        s.box(xx, yy, 0, 1.2, 1.2, 0.3, #a29aa8, MAT_PLAIN, 0.1);
        for (k = 0; k < 4; k++) s.tube(xx, yy, 0.3 + k * 0.6, 0.44, xx, yy, 0.86 + k * 0.6, 0.42, merge_colour(#a29aa8, #7e7686, dice()), MAT_PLAIN, 10);
        s.tube(xx, yy, 2.7, 0.3, xx, yy, 3.0, 0.62, #34303a, MAT_METAL, 12);
        array_push(posts, [xx, yy]);
    }
    arena = keep(s);
    // the giant's pieces
    var grey = #8c8a98, dark = #5e5c6a, hot = #ff8a28;
    s = new demo_shape();
    s.rock(0, 0, 0.35, 0.95, 0.85, grey, 3).rock(0.05, 0.55, 0.62, 0.62, 0.8, grey, 5).rock(0.05, -0.55, 0.62, 0.62, 0.8, grey, 8).rock(-0.3, 0, 0.75, 0.7, 0.7, dark, 9).rock(0, 0, -0.45, 0.62, 0.7, dark, 12);
    for (i = 0; i < 9; i++) s.ball(-0.35 + between(-0.4, 0.3), between(-0.7, 0.7), 1.12 + between(-0.12, 0.05), 0.22, 0.22, 0.10, #5f8a3a, MAT_LEAF, 7);
    chest = keep(s);
    heart = keep(new demo_shape().rock(0.72, 0, 0.28, 0.36, 1.1, hot, 2, MAT_LIGHT).tube(0.5, 0.3, 0.6, 0.05, 0.62, 0.75, 0.2, 0.03, hot, MAT_LIGHT, 5).tube(0.5, -0.3, 0.6, 0.05, 0.62, -0.75, 0.2, 0.03, hot, MAT_LIGHT, 5).tube(0.55, 0.1, -0.1, 0.05, 0.5, 0.3, -0.6, 0.03, hot, MAT_LIGHT, 5));
    head = keep(new demo_shape().rock(0, 0, 0.22, 0.46, 0.9, grey, 21).rock(0.14, 0, 0.0, 0.38, 0.55, dark, 22).box(0.12, 0, 0.34, 0.62, 0.72, 0.16, dark, MAT_PLAIN, 0.2));
    eyes = keep(new demo_shape().ball(0.40, 0.17, 0.25, 0.08, 0.09, 0.055, #ffd040, MAT_LIGHT, 8).ball(0.40, -0.17, 0.25, 0.08, 0.09, 0.055, #ffd040, MAT_LIGHT, 8));
    upper = keep(new demo_shape().rock(0.5, 0, 0, 0.36, 0.95, grey, 31).rock(0.2, 0, 0, 0.34, 0.9, dark, 32).rock(0.8, 0, 0, 0.32, 0.9, dark, 33));
    fist = keep(new demo_shape().rock(0, 0, 0, 0.62, 0.92, grey, 41).rock(0.28, 0.26, 0.1, 0.28, 0.9, dark, 42).rock(0.3, -0.26, 0.1, 0.28, 0.9, dark, 43).rock(0.36, 0, 0.1, 0.3, 0.9, dark, 44));
    foot = keep(new demo_shape().rock(0, 0, 0.75, 0.42, 1.2, dark, 51).rock(0.12, 0, 0.25, 0.52, 0.65, grey, 52));
    boulder = keep(new demo_shape().rock(0, 0, 0, 0.6, 0.95, #77707e, 61));
    pebble = keep(new demo_shape().rock(0, 0, 0, 0.5, 1, #8c8a98, 71));
    glow_stone = keep(new demo_shape().rock(0, 0, 0, 0.5, 1.1, #ff7a20, 81, MAT_LIGHT).rock(0, 0, 0.02, 0.53, 1, #5a4038, 84));
    mark = keep(demo_ring_shape(1, #ff4a28));
    // the heroes
    knight = demo_person(self, #3a6ac8, #4a4e5c, #f2c49c, #b8c0cc, 3);
    archer = demo_person(self, #3f9a4a, #5a4632, #e0a878, #4a2e1c, 2);
    wizard = demo_person(self, #7a48c0, #4a3a6a, #f6d2b0, #e8e8ec, 5);
    sword = keep(new demo_shape().tube(-0.1, 0, 0, 0.03, 0.06, 0, 0, 0.03, #6a4226, MAT_WOOD, 6).box(0.08, 0, -0.14, 0.05, 0.06, 0.28, #ffcf45, MAT_METAL).tube(0.1, 0, 0, 0.055, 0.78, 0, 0, 0.012, #dfe8f4, MAT_METAL, 4));
    s = new demo_shape();
    for (i = 0; i < 8; i++) s.tube(0.28 - abs(i - 4) * abs(i - 4) * 0.018, 0, -0.44 + i * 0.11, 0.022, 0.28 - abs(i - 3) * abs(i - 3) * 0.018, 0, -0.33 + i * 0.11, 0.022, #8a5a30, MAT_WOOD, 5);
    bow = keep(s);
    staff = keep(new demo_shape().tube(-0.55, 0, 0, 0.028, 0.5, 0, 0, 0.028, #7a5232, MAT_WOOD, 6).ball(0.6, 0, 0, 0.11, 0.11, 0.11, #70d8ff, MAT_LIGHT, 10));
    shield = keep(new demo_shape().tube(0.0, 0, 0, 0.26, 0.05, 0, 0, 0.24, #3a6ac8, MAT_PLAIN, 14).tube(0.04, 0, 0, 0.09, 0.09, 0, 0, 0.05, #ffcf45, MAT_METAL, 10));
    arrow = keep(new demo_shape().tube(-0.3, 0, 0, 0.018, 0.3, 0, 0, 0.018, #e8d8b0, MAT_PLAIN, 5).tube(0.28, 0, 0, 0.05, 0.42, 0, 0, 0.0, #dfe8f4, MAT_METAL, 5));
    bolt = keep(new demo_shape().ball(0, 0, 0, 0.14, 0.11, 0.11, #80e0ff, MAT_LIGHT, 8));

    giant = demo_walker({ stage: me, life: 32, act: 0, t: 0, raged: 0, rested: 1.5, tired: 0, aim: undefined, hit: 0, red: 0 }, 2.4, -1.4, 1.1);
    giant.fx = -0.9; giant.fy = 0.43;
    heroes = [demo_walker({ kind: 0, who: knight, down: 0, wait: 0, swing: 0, side: 1 }, -2.4, 1.8, 0.25), demo_walker({ kind: 1, who: archer, down: 0, wait: 0.6, swing: 0, side: 1 }, -6.0, -1.6, 0.25), demo_walker({ kind: 2, who: wizard, down: 0, wait: 1.1, swing: 0, side: -1 }, -4.6, 4.6, 0.25)];
    shots = [];         // arrows and bolts: [x, y, z, speed x, y, z, kind]
    rocks = [];         // in the air: { px, py, pz, vx, vy, vz, size, mesh, mark }
    rubble = [];        // small stones on the ground: [x, y, z, vx, vy, vz, size, seconds left, turn]
    rings = [];         // waves of a smash: [x, y, seconds]
    hands = [[0, 0, 1], [0, 0, 1]];
    bt = behavior_tree_create("Giant", giant);
    behavior_tree_watch(bt);
    shown = new demo_tree_cards(bt, { "had enough": SIGN.HEART, "falls apart": SIGN.SLEEP, "is hurt": SIGN.ALARM, "rain of stones": SIGN.BURST, "a hero is near": SIGN.EYE, "smashes": SIGN.STRIKE, "a hero is far": SIGN.SEARCH, "throws a rock": SIGN.THROW, "walks to them": SIGN.RUN }, 1850, 60, 1020, 165);
    aside = 0.26;
    fov = 29;
    at = [0, 0, 1];
    eye = [-2, 16, 9];
    wide = 12;
    look.to_sun = [-0.55, 0.35, 0.55]; look.sun = [1.9, 1.05, 0.72]; look.sky = [0.26, 0.20, 0.36]; look.low = [0.42, 0.14, 0.05]; look.far = [0.30, 0.10, 0.12];
    look.clear_ = 20; look.fog = 0.022; look.glow = 1.0; look.blur = 0.8; look.sharp = 0.5; look.edge = 0.8; look.soft = 3.5;

    static closest = function(o) {
        var i, best = heroes[0], bd = 99, d;
        for (i = 0; i < 3; i++) { d = point_distance(o.px, o.py, heroes[i].px, heroes[i].py) + (heroes[i].down > 0 ? 4 : 0); if (d < bd) { bd = d; best = heroes[i]; } }
        return best;
    };
    /// The hero that is farthest away: the one for a rock
    static target = function() {
        var i, best = heroes[1], bd = 0, d;
        for (i = 0; i < 3; i++) { d = point_distance(giant.px, giant.py, heroes[i].px, heroes[i].py); if (d > bd) { bd = d; best = heroes[i]; } }
        return best;
    };
    static crumbs = function(xx, yy, zz, n, strong, size) {
        repeat (n) if (array_length(rubble) < 130) array_push(rubble, [xx + between(-0.3, 0.3), yy + between(-0.3, 0.3), zz, between(-1, 1) * strong, between(-1, 1) * strong, between(0.6, 1.5) * strong, between(0.4, 1) * size, between(1.5, 3), dice(360)]);
    };
    static knock = function(xx, yy, r) {
        for (var i = 0; i < 3; i++) {
            var h = heroes[i], d = point_distance(xx, yy, h.px, h.py);
            if (d > r || h.down > 0) continue;
            h.down = 1.3;
            d = max(0.1, d);
            h.vx = (h.px - xx) / d * 4.5;
            h.vy = (h.py - yy) / d * 4.5;
        }
    };
    static smash = function() {
        var xx = giant.px + giant.fx * 2.0, yy = giant.py + giant.fy * 2.0;
        array_push(rings, [xx, yy, 0]);
        shake = 0.45;
        crumbs(xx, yy, 0.2, 26, 3.4, 0.30);
        repeat (26) { var a = dice(360), v = between(2, 4.5); puff(xx + dcos(a) * 0.5, yy + dsin(a) * 0.5, 0.2, dcos(a) * v, dsin(a) * v, between(0.2, 0.9), between(0.7, 1.4), 0.3, 1.0, #75625e, 0.5); }
        repeat (30) spark(xx, yy, 0.2, between(-4, 4), between(-4, 4), between(1, 6), between(0.4, 1), 0.05, 0.02, #ff9a40, 1, 0, 9);
        knock(xx, yy, 1.9);
        look.flash[3] = 0.03;
    };
    static throw_rock = function() {
        var h = hands[1], a = giant.aim, t = 0.95;
        array_push(rocks, { px: h[0], py: h[1], pz: h[2] + 0.5, vx: (a.px - h[0]) / t, vy: (a.py - h[1]) / t, vz: (0.3 - h[2] - 0.5) / t + 9 * t / 2, size: 0.95, mesh: boulder, tx: a.px, ty: a.py, spin: dice(360), hot: false });
    };
    static stone_rain = function() {
        var h = heroes[irandom_(3)], xx = clamp(h.px + between(-3.2, 3.2), -7.5, 7.5), yy = clamp(h.py + between(-3, 3), -6.5, 6.5), t = 1.15;
        array_push(rocks, { px: xx + 3, py: yy - 4, pz: 12, vx: -3 / t, vy: 4 / t, vz: -12 / t + 9 * t / 2, size: between(0.8, 1.25), mesh: glow_stone, tx: xx, ty: yy, spin: dice(360), hot: true });
    };
    static irandom_ = function(n) { return min(n - 1, floor(dice(n))); };
    static hurt = function(n, xx, yy, zz) {
        var g = giant;
        if (g.act == 4) return;
        g.life = max(0, g.life - n);
        g.hit = 1;
        repeat (10) spark(xx, yy, zz, between(-3, 3), between(-3, 3), between(-1, 3.5), between(0.25, 0.6), 0.05, 0.02, #ffd080, 1, 0, 6);
        crumbs(xx, yy, zz, 3, 1.8, 0.16);
    };
    static hero_step = function(h) {
        var g = giant, d = point_distance(h.px, h.py, g.px, g.py), nx = (h.px - g.px) / max(0.1, d), ny = (h.py - g.py) / max(0.1, d), w = undefined, i, q, risk = undefined, k;
        h.swing = max(0, h.swing - 1 / 22);
        if (h.down > 0) {
            h.down -= 1 / 60;
            h.px += h.vx / 60; h.py += h.vy / 60; h.vx *= 0.94; h.vy *= 0.94;
            h.pace = 0;
        } else {
            h.wait -= 1 / 60;
            // the heroes stay on this side of it, where one sees them
            k = point_direction(g.px, g.py, h.px, h.py);
            if (k < 90 || k > 335) h.side = h.kind == 0 ? 1 : -1;
            else if (k < 205) h.side = h.kind == 0 ? -1 : 1;
            // a stone on its way down here?
            for (i = 0; i < array_length(rocks); i++) { q = rocks[i]; if (point_distance(q.tx, q.ty, h.px, h.py) < 1.9) risk = q; }
            if (h.kind == 0) w = wish(h);
            if (!is_undefined(w)) {
                h.pace = lerp(h.pace, (w[0] == 0 && w[1] == 0) ? 0 : 3.6, 0.2);
                if (w[0] != 0 || w[1] != 0) { h.fx = w[0]; h.fy = w[1]; }
                demo_push(h, w[0] * h.pace / 60, w[1] * h.pace / 60, []);
            } else if (h.kind == 0 && !film && used < 4) h.pace = lerp(h.pace, 0, 0.2);
            else if (!is_undefined(risk)) {
                k = max(0.1, point_distance(risk.tx, risk.ty, h.px, h.py));
                demo_go(h, h.px + (h.px - risk.tx) / k * 2 - ny, h.py + (h.py - risk.ty) / k * 2 + nx, 3.8, [], 20, 0.1);
            } else if (h.kind == 0) {
                // in, strike, and out when the fists go up
                if (g.act == 1 && g.t < 0.8) demo_go(h, h.px + nx * 2 - ny * h.side * 2.4, h.py + ny * 2 + nx * h.side * 2.4, 4.3, [], 24, 0.1);
                else if (d > 2.0) demo_go(h, g.px, g.py, 3.6, [], 14, 1.9);
                else { h.pace = lerp(h.pace, 0, 0.2); demo_face(h, g.px, g.py, 12); }
            } else {
                // round it, at a distance
                k = h.kind == 1 ? 5.6 : 5.0;
                var a = point_direction(g.px, g.py, h.px, h.py) + h.side * 16, tx = g.px + dcos(a) * k, ty = g.py - dsin(a) * k;
                if (point_distance(tx, ty, 0, 0) > 7.2) { tx = clamp(tx, -5.5, 5.5); ty = clamp(ty, -5, 5); }
                if (h.wait > 0.55) demo_go(h, tx, ty, 2.0, [], 9, 0.3); else { h.pace = lerp(h.pace, 0, 0.2); demo_face(h, g.px, g.py, 10); }
            }
            if (h.kind == 0 && d < 2.5 && h.wait <= 0 && g.act != 4) { h.swing = 1; h.wait = 0.62; demo_face(h, g.px, g.py, 60); hurt(1, h.px - nx * 0.8, h.py - ny * 0.8, 0.9); }
            if (h.kind > 0 && h.wait <= 0 && g.act != 4) {
                h.swing = 1;
                h.wait = h.kind == 1 ? 1.15 : 1.5;
                k = h.kind == 1 ? 11 : 8;
                array_push(shots, [h.px + h.fx * 0.4, h.py + h.fy * 0.4, 0.8, -nx * k, -ny * k, (1.7 - 0.8) / max(0.3, (d - 0.8) / k), h.kind]);
            }
        }
        k = point_distance(h.px, h.py, 0, 0);
        if (k > 8.2) { h.px *= 8.2 / k; h.py *= 8.2 / k; }
        d = point_distance(h.px, h.py, g.px, g.py);
        if (d < 1.35 && d > 0.01) { h.px = g.px + (h.px - g.px) / d * 1.35; h.py = g.py + (h.py - g.py) / d * 1.35; }
    };
    step = function() {
        var g = giant, i, q, n, k, c;
        look.flash[3] *= 0.86;
        behavior_tree_tick(bt, 1 / 60);
        if (g.act != 0) g.pace = lerp(g.pace, 0, 0.15);
        k = point_distance(g.px, g.py, 0, 0);
        if (k > 5.2) { g.px *= 5.2 / k; g.py *= 5.2 / k; }
        g.hit = max(0, g.hit - 1 / 10);
        g.red = lerp(g.red, g.act == 3 ? 1 : (g.act == 4 ? 0 : 0.35 + 0.5 * (1 - g.life / 32)), 0.06);
        if (g.pace > 0.5 && floor(g.stride / 1.1) != floor((g.stride - g.pace / 60) / 1.1)) { shake = max(shake, 0.10); repeat (5) puff(g.px + between(-0.5, 0.5), g.py + between(-0.5, 0.5), 0.1, between(-1, 1), between(-1, 1), 0.3, 0.8, 0.15, 0.5, #75625e, 0.4); }
        if (g.act == 4 && g.t > 0.3 && g.t < 0.34) { shake = 0.5; crumbs(g.px, g.py, 1.4, 40, 2.8, 0.34); repeat (22) puff(g.px + between(-1, 1), g.py + between(-1, 1), between(0.2, 2), between(-1.5, 1.5), between(-1.5, 1.5), 0.5, 1.6, 0.4, 1.3, #75686a, 0.5); }
        for (i = 0; i < 3; i++) hero_step(heroes[i]);
        // arrows and bolts
        n = 0;
        for (i = 0; i < array_length(shots); i++) {
            q = shots[i];
            q[0] += q[3] / 60; q[1] += q[4] / 60; q[2] += q[5] / 60;
            if (q[6] == 2) spark(q[0], q[1], q[2], between(-0.3, 0.3), between(-0.3, 0.3), between(-0.2, 0.3), 0.4, 0.13, 0.03, #40b8ff, 0.6);
            if (point_distance(q[0], q[1], g.px, g.py) < 0.8) { hurt(q[6] == 2 ? 2 : 1, q[0], q[1], q[2]); if (q[6] == 2) repeat (14) spark(q[0], q[1], q[2], between(-2.5, 2.5), between(-2.5, 2.5), between(-1, 3), 0.5, 0.12, 0.03, #50c8ff, 0.8); continue; }
            if (abs(q[0]) > 14 || abs(q[1]) > 14) continue;
            shots[n] = q; n++;
        }
        array_resize(shots, n);
        // stones in the air
        n = 0;
        for (i = 0; i < array_length(rocks); i++) {
            q = rocks[i];
            q.vz -= 9 / 60;
            q.px += q.vx / 60; q.py += q.vy / 60; q.pz += q.vz / 60;
            q.spin += 5;
            if (q.hot) repeat (2) spark(q.px + between(-0.2, 0.2), q.py + between(-0.2, 0.2), q.pz, between(-0.3, 0.3), between(-0.3, 0.3), 0.4, between(0.3, 0.6), 0.42, 0.1, #ff7a20, 0.4, 1 + dice(0.99));
            if (q.pz > 0.3 * q.size) { rocks[n] = q; n++; continue; }
            shake = max(shake, 0.28);
            crumbs(q.px, q.py, 0.3, 12, 2.8, 0.26);
            repeat (12) { var a = dice(360), v = between(1, 3); puff(q.px, q.py, 0.2, dcos(a) * v, dsin(a) * v, between(0.3, 1), between(0.6, 1.2), 0.2, 0.8, #75625e, 0.5); }
            repeat (q.hot ? 26 : 8) spark(q.px, q.py, 0.2, between(-3.5, 3.5), between(-3.5, 3.5), between(1, 5), between(0.4, 0.9), 0.06, 0.02, #ff9a40, 1, 0, 9);
            if (q.hot) repeat (8) spark(q.px, q.py, 0.3, between(-1, 1), between(-1, 1), between(0.5, 2.5), between(0.3, 0.6), 0.5, 1.0, #ff7a20, 0.4, 1 + dice(0.99));
            knock(q.px, q.py, 1.15);
        }
        array_resize(rocks, n);
        n = 0;
        for (i = 0; i < array_length(rubble); i++) {
            q = rubble[i];
            q[7] -= 1 / 60;
            if (q[7] <= 0) continue;
            q[5] -= 10 / 60;
            q[0] += q[3] / 60; q[1] += q[4] / 60; q[2] += q[5] / 60;
            if (q[2] < q[6] * 0.4) { q[2] = q[6] * 0.4; if (q[5] < -1) q[5] *= -0.35; else q[5] = 0; q[3] *= 0.7; q[4] *= 0.7; } else q[8] += 7;
            rubble[n] = q; n++;
        }
        array_resize(rubble, n);
        n = 0;
        for (i = 0; i < array_length(rings); i++) { q = rings[i]; q[2] += 1 / 60; if (q[2] < 0.7) { rings[n] = q; n++; } }
        array_resize(rings, n);
        // lights
        lamps = [];
        for (i = 0; i < array_length(posts); i++) {
            c = posts[i];
            k = 1 + 0.15 * dsin(clock * 700 + i * 90) + 0.1 * dsin(clock * 1130 + i * 50);
            if (i < 4) array_push(lamps, [c[0] * 0.95, c[1] * 0.95, 3.4, 6, 3.0 * k, 1.2 * k, 0.3 * k]);
            if (round(clock * 60) mod 2 == i mod 2) spark(c[0] + between(-0.22, 0.22), c[1] + between(-0.15, 0.15), 3.05, between(-0.1, 0.1), 0, between(1, 2), between(0.4, 0.7), 0.36, 0.1, #ff8420, 0.42, 1 + dice(0.99));
        }
        k = g.red * (1 + 0.12 * dsin(clock * 500)) + g.hit * 0.8;
        array_push(lamps, [g.px + g.fx * 1.1, g.py + g.fy * 1.1, 2.0, 4.8, 4.2 * k, 1.5 * k, 0.35 * k]);
        k = 0; c = undefined;
        for (i = 0; i < array_length(rocks); i++) if (rocks[i].hot) c = rocks[i];
        if (!is_undefined(c)) array_push(lamps, [c.px, c.py, max(0.8, c.pz), 7, 5, 1.9, 0.4]);
        array_push(lamps, [heroes[2].px, heroes[2].py, 1.3, 2.6, 0.5, 1.3, 2.0]);
        if (dice() < 0.6) spark(between(-16, 16), between(-14, 9), -2.2, between(-0.4, 0.4), 0, between(0.9, 2.2), between(2, 4), 0.035, 0.015, #ff8a30, 1);
        // the camera
        k = clock < 0.05 ? 1 : 0.03;
        at[0] = lerp(at[0], g.px * 0.5 + (heroes[0].px + heroes[1].px + heroes[2].px) / 6, k); at[1] = lerp(at[1], g.py * 0.5 + (heroes[0].py + heroes[1].py + heroes[2].py) / 6 - 0.3, k);
        k = shake * 0.28;
        eye = [at[0] - 3 + 5 * dsin(clock * 9) + between(-k, k), at[1] + 13.6, 8.4 + between(-k, k)];
        shown.near = point_(g.px, g.py, 3.3);
        pose_();
    };
    static pose_ = function() {
        // the arms: where the fists are, in front, to the side, up
        var g = giant, L = [0.75, -1.15, 0.85], R = [0.75, 1.15, 0.85], k, s = dsin(g.stride * 160) * 0.45 * clamp(g.pace, 0, 1), sx, sy;
        L[0] += s; R[0] -= s;
        L[2] += 0.05 * dsin(clock * 120); R[2] += 0.05 * dsin(clock * 120);
        bow_ = 0;
        if (g.act == 1) {
            k = g.t < 0.55 ? demo_soft(g.t / 0.55) : (g.t < 0.75 ? 1 - demo_soft((g.t - 0.55) / 0.2) * 2 : lerp(-1, 0, demo_soft((g.t - 0.95) / 0.4)));
            if (k >= 0) { L = demo_mix(L, [-0.15, -0.55, 3.9], k); R = demo_mix(R, [-0.15, 0.55, 3.9], k); bow_ = -12 * k; }
            else { L = demo_mix(L, [1.95, -0.45, 0.35], -k); R = demo_mix(R, [1.95, 0.45, 0.35], -k); bow_ = 26 * -k; }
            if (g.t > 0.55 && g.t < 0.75) { k = demo_soft((g.t - 0.55) / 0.2); L = [lerp(-0.15, 1.95, k), -0.5, lerp(3.9, 0.35, k * k)]; R = [L[0], 0.5, L[2]]; bow_ = lerp(-12, 26, k); }
        } else if (g.act == 2) {
            k = g.t < 0.75 ? demo_soft(g.t / 0.6) : lerp(1, -0.6, demo_soft((g.t - 0.75) / 0.25));
            if (g.t > 1.05) k = lerp(-0.6, 0, demo_soft((g.t - 1.05) / 0.35));
            if (k >= 0) { R = demo_mix(R, [-0.9, 1.1, 3.5], k); L = demo_mix(L, [1.4, -0.8, 2.0], k); bow_ = -10 * k; } else { R = demo_mix(R, [1.9, 0.5, 1.6], -k / 0.6); bow_ = 20 * -k; }
        } else if (g.act == 3) {
            k = demo_soft(g.t / 0.4) * (1 - demo_soft((g.t - 2.9) / 0.4));
            L = demo_mix(L, [0.2, -1.9, 3.2 + 0.15 * dsin(clock * 900)], k); R = demo_mix(R, [0.2, 1.9, 3.2 + 0.15 * dsin(clock * 800)], k); bow_ = -16 * k;
        } else if (g.act == 4) {
            k = demo_soft(g.t / 0.5) * (1 - demo_soft((g.t - 3.7) / 0.9));
            L = demo_mix(L, [1.1, -1.5, 0.35], k); R = demo_mix(R, [1.1, 1.5, 0.35], k); bow_ = 42 * k;
        }
        drop_ = g.act == 4 ? demo_soft(g.t / 0.4) * (1 - demo_soft((g.t - 3.7) / 0.9)) * 0.95 : abs(dsin(g.stride * 160)) * -0.08;
        for (k = 0; k < 2; k++) { s = k == 0 ? L : R; sx = g.px + g.fx * s[0] - g.fy * s[1]; sy = g.py + g.fy * s[0] + g.fx * s[1]; hands[k] = [sx, sy, s[2]]; }
    };
    bow_ = 0;
    drop_ = 0;
    things = function() {
        var one = matrix_build_identity(), g = giant, i, q, m, c, k, h, s, e;
        put(arena, one);
        // the giant
        s = dsin(g.stride * 160) * 0.35 * clamp(g.pace, 0, 1);
        m = demo_at(g.px, g.py, 0, g.fx, g.fy);
        put(foot, matrix_multiply(demo_at(s, -0.5, max(0, s) * 0.5 - drop_ * 0.5), m));
        put(foot, matrix_multiply(demo_at(-s, 0.5, max(0, -s) * 0.5 - drop_ * 0.5), m));
        c = matrix_multiply(demo_joint(0, 0, 1.75 - drop_, -bow_), m);
        tint(#ffffff, g.hit * 0.22);
        put(chest, c);
        put(head, matrix_multiply(demo_joint(0.32, 0, 1.02, g.act == 3 ? 14 : bow_ * 0.4), c));
        for (i = 0; i < 2; i++) {
            k = i == 0 ? -1 : 1;
            q = matrix_transform_vertex(c, 0.05, k * 0.95, 0.62);
            h = hands[i];
            // the elbow bends outwards
            e = [(q[0] + h[0]) / 2 - g.fy * k * 0.42, (q[1] + h[1]) / 2 + g.fx * k * 0.42, (q[2] + h[2]) / 2 + 0.12];
            put(upper, demo_between(q[0], q[1], q[2], e[0], e[1], e[2], 1.1));
            put(upper, demo_between(e[0], e[1], e[2], h[0], h[1], h[2], 1.05));
            put(fist, demo_at(h[0], h[1], h[2], g.fx, g.fy));
        }
        tint(c_white, 0);
        tint(#301008, clamp(0.75 - g.red, 0, 0.9));
        put(heart, c);
        tint(#301008, g.act == 4 ? 0.9 : 0);
        put(eyes, matrix_multiply(demo_joint(0.32, 0, 1.02, g.act == 3 ? 14 : bow_ * 0.4), c));
        tint(c_white, 0);
        if (g.act == 2 && g.t > 0.25 && g.t < 0.95) { h = hands[1]; put(boulder, demo_at(h[0], h[1], h[2] + 0.75, g.fx, g.fy, 0.95 * demo_soft((g.t - 0.25) / 0.25))); }
        for (i = 0; i < array_length(rocks); i++) {
            q = rocks[i];
            put(q.mesh, demo_joint(q.px, q.py, q.pz, q.spin, q.spin * 0.7, q.spin * 0.4, q.size));
            if (!shadow_pass) put(mark, demo_at(q.tx, q.ty, 0.04, 1, 0, 0.5 + 0.5 * clamp(1 - q.pz / 9, 0, 1)));
        }
        for (i = 0; i < array_length(rubble); i++) { q = rubble[i]; put(pebble, demo_joint(q[0], q[1], q[2], q[8], q[8] * 1.3, 0, q[6] * min(1, q[7] * 3))); }
        if (!shadow_pass) for (i = 0; i < array_length(rings); i++) { q = rings[i]; k = q[2] / 0.7; put(mark, demo_at(q[0], q[1], 0.06 + 0.02 * i, 1, 0, 0.6 + 3.4 * sqrt(k))); }
        for (i = 0; i < array_length(shots); i++) { q = shots[i]; k = sqrt(q[3] * q[3] + q[4] * q[4]); put(q[6] == 2 ? bolt : arrow, demo_joint(q[0], q[1], q[2], darctan(q[5] / k), darctan2(q[4], q[3]))); }
        // the heroes
        for (i = 0; i < 3; i++) {
            h = heroes[i];
            if (h.down > 0) {
                // on the ground
                var o = { px: 0, py: 0, fx: 1, fy: 0, pace: 0, stride: 0 };
                k = demo_soft(min((1.3 - h.down) * 5, h.down * 3));
                demo_person_draw_at(self, h.who, matrix_multiply(demo_joint(0, 0, 0.14 * k, 84 * k), demo_at(h.px, h.py, 0, h.fx, h.fy)));
                continue;
            }
            k = h.swing;
            if (h.kind == 0) demo_person_draw(self, h.who, h, [70, k > 0 ? lerp(10, 165, k) : 50], sword, 0, 6 + k * 14);
            else if (h.kind == 1) demo_person_draw(self, h.who, h, [70 - k * 30, 92], bow, 0, 0);
            else demo_person_draw(self, h.who, h, [20, 62 + 55 * k], staff, 0, k * 10);
            if (h.kind == 0) put(shield, demo_at(h.px + h.fx * 0.28 + h.fy * 0.2, h.py + h.fy * 0.28 - h.fx * 0.2, 0.6, h.fx, h.fy));
        }
    };
}
/// Somebody who lies on the ground or flies through the air
function demo_person_draw_at(stage, who, m) {
    stage.put(who.leg, matrix_multiply(demo_joint(0, -0.085, 0.37, 12), m));
    stage.put(who.leg, matrix_multiply(demo_joint(0, 0.085, 0.37, -14), m));
    stage.put(who.body, m);
    stage.put(who.head, matrix_multiply(demo_joint(0.01, 0, 0.72, 0), m));
    stage.put(who.arm, matrix_multiply(demo_joint(0, -0.175, 0.68, 120, 0, 30), m));
    stage.put(who.arm, matrix_multiply(demo_joint(0, 0.175, 0.68, 100, 0, -30), m));
}
