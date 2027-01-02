// Two hundred sheep, each with a tree of its own, and a wolf. One card of the tree can be changed while the game runs: with "charges"
// instead of "runs away" the same flock chases the wolf.

function demo_sheep_nodes() {
    if (behavior_tree_registered("SheepWolf")) return;
    behavior_tree_register_condition("SheepWolf", function(bt) {
        // it forgets slowly
        fear = max(0, fear - 1 / 60);
        var w = stage.wolf;
        if (point_distance(px, py, w.px, w.py) < (stage.brave ? 9 : 3.1) + bold) fear = stage.brave ? 2.5 : 0.9;
        return fear > 0;
    });
    behavior_tree_register_action("SheepFlee", function(bt) {
        var w = stage.wolf, d = max(0.1, point_distance(px, py, w.px, w.py)), tx = px + (px - w.px) / d * 3, ty = py + (py - w.py) / d * 3;
        // not into the fence: along it
        if (abs(tx) > 12) ty += (py > w.py ? 2.5 : -2.5);
        if (ty < -5.5 || ty > 6.5) tx += (px > w.px ? 2.5 : -2.5);
        demo_go(self, clamp(tx, -13, 13), clamp(ty, -6.5, 7.5), 3.6 + bold, stage.blocks, 14, 0.05);
        sign_now = SIGN.RUN;
        return BT_RUNNING;
    });
    behavior_tree_register_action("SheepCharge", function(bt) {
        demo_go(self, stage.wolf.px, stage.wolf.py, 3.3 + bold, stage.blocks, 12, 0.9);
        sign_now = SIGN.STRIKE;
        return BT_RUNNING;
    });
    behavior_tree_register_condition("SheepThirsty", function(bt) { return thirst > 1; });
    behavior_tree_register_action("SheepToPond", function(bt) {
        sign_now = SIGN.DROP;
        var p = stage.pond, a = point_direction(p[0], p[1], px, py);
        return demo_go(self, p[0] + dcos(a) * (p[2] + 0.45), p[1] - dsin(a) * (p[2] * 0.72 + 0.45), 1.3, stage.trees, 8, 0.35) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_action("SheepDrink", function(bt) {
        sign_now = SIGN.DROP;
        nose = 1;
        demo_face(self, stage.pond[0], stage.pond[1]);
        thirst -= 1 / 120;
        if (thirst > 0) return BT_RUNNING;
        return BT_SUCCESS;
    });
    behavior_tree_register_condition("SheepTired", function(bt) { return tired > 1; });
    behavior_tree_register_action("SheepNap", function(bt) {
        sign_now = SIGN.SLEEP;
        nap = 1;
        tired -= 1 / 300;
        return tired > 0 ? BT_RUNNING : BT_SUCCESS;
    });
    behavior_tree_register_stateful("SheepToGrass", function(bt) {
        gx = clamp(px + stage.between(-2.4, 2.4), -12, 12);
        gy = clamp(py + stage.between(-1.8, 1.8), -5.5, 6.5);
        graze = stage.between(1.5, 4.5);
        return BT_RUNNING;
    }, function(bt) {
        sign_now = SIGN.FOOD;
        graze -= 1 / 60;
        return (demo_go(self, gx, gy, 0.8, stage.blocks, 5, 0.2) || graze < -3) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_action("SheepGraze", function(bt) {
        sign_now = SIGN.FOOD;
        nose = 1;
        graze -= 1 / 60;
        return graze > 0 ? BT_RUNNING : BT_SUCCESS;
    });
}
function demo_sheep_tree(brave) {
    behavior_tree_define("Sheep", behavior_tree_reactive_fallback([
        behavior_tree_reactive_sequence([
            behavior_tree_leaf("SheepWolf", undefined, "the wolf is near"),
            brave ? behavior_tree_leaf("SheepCharge", undefined, "charges") : behavior_tree_leaf("SheepFlee", undefined, "runs away")
        ], "danger"),
        behavior_tree_sequence([
            behavior_tree_leaf("SheepThirsty", undefined, "is thirsty"),
            behavior_tree_leaf("SheepToPond", undefined, "goes to the pond"),
            behavior_tree_leaf("SheepDrink", undefined, "drinks")
        ], "thirst"),
        behavior_tree_sequence([
            behavior_tree_leaf("SheepTired", undefined, "is tired"),
            behavior_tree_leaf("SheepNap", undefined, "naps")
        ], "rest"),
        behavior_tree_sequence([
            behavior_tree_leaf("SheepToGrass", undefined, "looks for grass"),
            behavior_tree_leaf("SheepGraze", undefined, "eats")
        ], "eat")
    ], "sheep"));
}

function demo_stage_herd() : demo_stage() constructor {
    hint = "You are the wolf: arrow keys, W A S D or hold the mouse. Click the card with the running feet: every sheep gets the changed tree at once. Click a sheep to see its tree.";
    demo_sheep_nodes();
    brave = false;
    demo_sheep_tree(false);
    var i, k, s, x0, y0, r, me = self;
    pond = [-7.2, -2.0, 2.5];
    trees = [[-11.5, 4.8, 0.45], [9.5, -4.2, 0.45], [12, 2.5, 0.45], [-3.4, -5.6, 0.45], [-13.2, -4.6, 0.4]];
    blocks = [[pond[0], pond[1], 2.0], [pond[0] - 1.2, pond[1], 1.6], [pond[0] + 1.2, pond[1], 1.6]];
    for (i = 0; i < array_length(trees); i++) array_push(blocks, trees[i]);
    s = new demo_shape();
    s.flat([-60, -50, 0], [60, -50, 0], [-60, 30, 0], [60, 30, 0], [0, 0, 1], #62a63a, MAT_GRASS);
    for (i = 0; i < 9; i++) s.ball(-44 + i * 11, -30 - (i mod 3) * 5, -2, 12, 7, 6.5 + (i mod 2) * 2.5, merge_colour(#5c9a3a, #4a8a4a, (i mod 3) / 2), MAT_GRASS, 24);
    // the pond
    s.ball(pond[0], pond[1], -0.06, pond[2] + 0.35, pond[2] * 0.72 + 0.35, 0.10, #c8b27a, MAT_PLAIN, 32);
    s.ball(pond[0], pond[1], -0.02, pond[2], pond[2] * 0.72, 0.08, #2a8fc0, MAT_WATER, 32);
    for (i = 0; i < 26; i++) { k = i * 360 / 26 + dice(8); s.rock(pond[0] + dcos(k) * (pond[2] + 0.2), pond[1] + dsin(k) * (pond[2] * 0.72 + 0.2), 0.03, between(0.10, 0.26), 0.7, #a8a49c, i); }
    // a fence round it
    for (i = -14; i <= 14; i += 1.4) { y0 = -7.3; s.box(i, y0, 0, 0.13, 0.13, 0.75, #b98a58, MAT_WOOD).box(i + 0.7, y0, 0.28, 1.45, 0.05, 0.1, #c89a66, MAT_WOOD).box(i + 0.7, y0, 0.55, 1.45, 0.05, 0.1, #c89a66, MAT_WOOD); }
    for (i = -7.3; i <= 8; i += 1.4) for (k = -1; k <= 1; k += 2) { x0 = k * 14.1; s.box(x0, i, 0, 0.13, 0.13, 0.75, #b98a58, MAT_WOOD).box(x0, i + 0.7, 0.28, 0.05, 1.45, 0.1, #c89a66, MAT_WOOD).box(x0, i + 0.7, 0.55, 0.05, 1.45, 0.1, #c89a66, MAT_WOOD); }
    // a hut and hay
    s.box(6.2, -9.6, 0, 3.4, 2.4, 1.7, #e6d3ac, MAT_PLAIN).box(6.2, -8.38, 0, 0.7, 0.1, 1.1, #6a4226, MAT_WOOD);
    s.flat([4.2, -9.6, 3.1], [8.2, -9.6, 3.1], [4.2, -8.0, 1.55], [8.2, -8.0, 1.55], [0, 0.7, 0.7], #c8553a, MAT_ROOF).flat([4.2, -9.6, 3.1], [8.2, -9.6, 3.1], [4.2, -11.2, 1.55], [8.2, -11.2, 1.55], [0, -0.7, 0.7], #c8553a, MAT_ROOF);
    s.facet([4.5, -8.4, 1.7], [4.5, -10.8, 1.7], [4.5, -9.6, 2.95], #e6d3ac).facet([7.9, -8.4, 1.7], [7.9, -10.8, 1.7], [7.9, -9.6, 2.95], #e6d3ac);
    for (i = 0; i < 3; i++) s.tube(1.2 + i * 1.3, -9.2, 0.55, 0.55, 1.2 + i * 1.3, -10.4, 0.55, 0.55, #e2bc55, MAT_WOOD, 16);
    for (i = 0; i < 260; i++) {
        x0 = between(-13.5, 13.5); y0 = between(-7, 10);
        if (point_distance(x0, y0, pond[0], pond[1]) < 3.2) continue;
        if (i mod 3 == 0) s.tube(x0, y0, 0, 0.012, x0, y0, 0.16, 0.012, #3c8a2c, MAT_PLAIN, 4).ball(x0, y0, 0.19, 0.055, 0.055, 0.04, i mod 2 == 0 ? #ffffff : (i mod 9 == 0 ? #ff7aa8 : #ffd83c), MAT_PLAIN, 6);
        else for (k = 0; k < 5; k++) s.tube(x0 + between(-0.08, 0.08), y0 + between(-0.08, 0.08), 0, 0.022, x0 + between(-0.16, 0.16), y0 + between(-0.12, 0.12), between(0.16, 0.3), 0.0, #6cb83e, MAT_LEAF, 4, false);
    }
    land = keep(s);
    s = new demo_shape();
    for (i = 0; i < array_length(trees); i++) demo_tree_shape(self, s, trees[i][0], trees[i][1], between(1, 1.3), [ #4c9a34, #5aa83a, #3f8f3c ], i);
    for (i = 0; i < 12; i++) demo_tree_shape(self, s, -26 + i * 4.8, between(-15, -11.5), between(1.2, 1.8), [ #3f8a3a, #4c9a34, #37803f ], i + 9);
    woods = keep(s);

    // a sheep and the wolf
    s = new demo_shape();
    var wool = #f4efe4;
    s.ball(0, 0, 0.42, 0.33, 0.25, 0.23, wool, MAT_LEAF, 10);
    for (i = 0; i < 9; i++) { k = i * 137.5; r = i / 9; s.ball(dcos(k) * 0.24, dsin(k) * 0.16, 0.42 + between(-0.06, 0.16), between(0.11, 0.15), between(0.11, 0.14), between(0.11, 0.14), merge_colour(wool, #e2d8c8, dice()), MAT_LEAF, 8); }
    s.ball(-0.33, 0, 0.45, 0.07, 0.06, 0.06, wool, MAT_LEAF, 8);
    fleece = keep(s);
    hooves = keep(new demo_shape().tube(0.17, 0.11, 0.3, 0.04, 0.17, 0.11, 0, 0.035, #2c2628, MAT_PLAIN, 6).tube(-0.17, 0.11, 0.3, 0.04, -0.17, 0.11, 0, 0.035, #2c2628, MAT_PLAIN, 6).tube(0.17, -0.11, 0.3, 0.04, 0.17, -0.11, 0, 0.035, #2c2628, MAT_PLAIN, 6).tube(-0.17, -0.11, 0.3, 0.04, -0.17, -0.11, 0, 0.035, #2c2628, MAT_PLAIN, 6));
    var face_ = #332c30;
    sheep_head = keep(new demo_shape().ball(0.09, 0, 0, 0.15, 0.095, 0.10, face_, MAT_PLAIN, 10).ball(-0.01, 0, 0.09, 0.11, 0.11, 0.08, wool, MAT_LEAF, 8).ball(0.0, 0.14, 0.02, 0.04, 0.09, 0.03, face_, MAT_PLAIN, 6).ball(0.0, -0.14, 0.02, 0.04, 0.09, 0.03, face_, MAT_PLAIN, 6)
        .ball(0.13, 0.075, 0.04, 0.035, 0.03, 0.04, #ffffff, MAT_PLAIN, 6).ball(0.13, -0.075, 0.04, 0.035, 0.03, 0.04, #ffffff, MAT_PLAIN, 6).ball(0.155, 0.085, 0.045, 0.018, 0.016, 0.022, #101014, MAT_PLAIN, 6).ball(0.155, -0.085, 0.045, 0.018, 0.016, 0.022, #101014, MAT_PLAIN, 6));
    var fur = #5c6274, light = #aeb2be;
    s = new demo_shape();
    s.ball(0.05, 0, 0.66, 0.56, 0.24, 0.24, fur, MAT_PLAIN, 14).ball(0.38, 0, 0.72, 0.27, 0.25, 0.27, fur, MAT_PLAIN, 12).ball(0.42, 0, 0.64, 0.22, 0.2, 0.2, light, MAT_PLAIN, 12).ball(0.08, 0, 0.58, 0.42, 0.18, 0.18, light, MAT_PLAIN, 12);
    wolf_body = keep(s);
    s = new demo_shape();
    s.ball(0, 0, 0, 0.21, 0.19, 0.18, fur, MAT_PLAIN, 12).tube(0.1, 0, -0.03, 0.12, 0.42, 0, -0.07, 0.065, light).ball(0.43, 0, -0.05, 0.05, 0.05, 0.045, #18161c, MAT_METAL, 8);
    for (i = -1; i <= 1; i += 2) s.tube(-0.05, i * 0.11, 0.1, 0.075, -0.1, i * 0.15, 0.36, 0.0, fur, MAT_PLAIN, 6).ball(0.15, i * 0.1, 0.07, 0.04, 0.03, 0.035, #ffd23a, MAT_LIGHT, 8).tube(0.3, i * 0.06, -0.12, 0.02, 0.3, i * 0.06, -0.2, 0.0, c_white, MAT_PLAIN, 5);
    wolf_head = keep(s);
    wolf_leg = keep(new demo_shape().tube(0, 0, 0, 0.09, 0.02, 0, -0.5, 0.05, fur, MAT_PLAIN, 8).ball(0.05, 0, -0.52, 0.09, 0.06, 0.05, light, MAT_PLAIN, 8));
    wolf_tail = keep(new demo_shape().ball(-0.3, 0, 0, 0.32, 0.1, 0.1, fur, MAT_PLAIN, 10).ball(-0.56, 0, 0, 0.11, 0.07, 0.07, light, MAT_PLAIN, 8));
    ring = keep(demo_ring_shape(0.52, #ffd060));

    wolf = demo_walker({ rest: 0, leg: 0 }, 9, 5.5, 0.4);
    wolf.fx = -1;
    flock = [];
    for (i = 0; i < 200; i++) {
        var a = demo_walker({ stage: me, number: i, fear: 0, bold: between(-0.35, 0.5), thirst: between(-3, 1.2), tired: between(-2, 1.25), nose: 0, nap: 0, graze: 0, gx: 0, gy: 0, low: 0, down: 0, size: between(0.85, 1.12), swap: -1, pop: 0 }, 0, 0, 0.2);
        repeat (20) { a.px = between(-5, 9) ; a.py = between(-4, 6); if (point_distance(a.px, a.py, pond[0], pond[1]) > 3.4) break; }
        demo_turn(a, dice(360));
        a.bt = behavior_tree_create("Sheep", a);
        behavior_tree_watch(a.bt);
        flock[i] = a;
    }
    chosen = flock[0];
    shown = new demo_tree_cards(chosen.bt, { "the wolf is near": SIGN.ALARM, "runs away": SIGN.RUN, "charges": SIGN.STRIKE, "is thirsty": SIGN.DROP, "goes to the pond": SIGN.RUN, "drinks": SIGN.DROP, "is tired": SIGN.NIGHT, "naps": SIGN.SLEEP,
        "looks for grass": SIGN.SEARCH, "eats": SIGN.FOOD }, 1870, 60, 1020, 150);
    buttons = [["Change the tree", function() { global.demo.stage.change(); }]];
    aside = 0.26;
    fov = 30;
    look.to_sun = [-0.6, 0.35, 0.62]; look.sun = [2.5, 2.1, 1.5]; look.sky = [0.42, 0.52, 0.72]; look.low = [0.22, 0.24, 0.12]; look.far = [0.72, 0.84, 1.0];
    look.clear_ = 26; look.fog = 0.014; look.glow = 0.5; look.blur = 0.9; look.sharp = 0.52; look.edge = 0.5; look.soft = 3;
    wide = 16;
    at = [0, 0.3, 0.3];
    eye = [0, 20, 13];

    /// Gives every sheep the other tree while it runs: defines it again, makes new copies with what the old ones remembered
    static change = function() {
        var i, a;
        brave = !brave;
        demo_sheep_tree(brave);
        for (i = 0; i < array_length(flock); i++) { a = flock[i]; a.swap = point_distance(a.px, a.py, chosen.px, chosen.py) * 0.07; }
    };
    static swap_one = function(a) {
        var fresh = behavior_tree_create("Sheep", a);
        behavior_tree_watch(fresh);
        behavior_tree_blackboard_copy(a.bt, fresh);
        behavior_tree_destroy(a.bt);
        a.bt = fresh;
        a.pop = 1;
        a.fear = 0;
        repeat (3) spark(a.px, a.py, 0.6, between(-0.6, 0.6), between(-0.6, 0.6), between(0.5, 1.4), 0.5, 0.06, 0.02, brave ? #ff9030 : #60d0ff, 1);
        if (a != chosen) return;
        shown.follow(fresh);
        for (var i = 0; i < array_length(shown.nodes); i++) {
            var q = shown.nodes[i], name = behavior_tree_node_name(fresh, i);
            if (q.name != name) { q.name = name; q.hit = 2.2; }
            if (variable_struct_exists(shown.sign_of, name)) q.sign = shown.sign_of[$ name];
        }
    };
    static pick_card = function(i) { if (i == 3) change(); };
    static pick = function(mx, my) {
        var i, p, a, best = undefined, bd = 0.0009;
        for (i = 0; i < array_length(flock); i++) {
            a = flock[i];
            p = seen_at(a.px, a.py, 0.4);
            if (is_undefined(p)) continue;
            var d = sqr(p[0] - mx) + sqr(p[1] - my);
            if (d < bd) { bd = d; best = a; }
        }
        if (is_undefined(best)) return;
        chosen = best;
        shown.follow(chosen.bt);
        global.demo.held_from_button = true;
    };
    // where the wolf of the film runs
    way = [[5, 3.5, 4.2], [-1.5, 1.2, 4.4], [-3.2, -3.4, 4.2], [3.0, -4.2, 4.2], [7, 0.6, 4.2], [1.5, 3.0, 4.3], [-3.5, 4.2, 4.0], [-9, 5.2, 4.0], [-6.5, 2.4, 3.4], [-2, 0.5, 4.2], [5, -1.5, 4.2], [9, 3.5, 4.2]];
    step = function() {
        var w = wolf, i, j, a, k, c, n = array_length(flock), d;
        // the wolf
        k = wish(w);
        if (!is_undefined(k)) {
            w.pace = lerp(w.pace, (k[0] == 0 && k[1] == 0) ? 0 : 4.3, 0.15);
            if (k[0] != 0 || k[1] != 0) { w.fx = k[0]; w.fy = k[1]; }
            demo_push(w, k[0] * w.pace / 60, k[1] * w.pace / 60, blocks);
        } else if (film || used > 5) {
            // away from sheep that attack
            var cx = 0, cy = 0, m = 0;
            if (brave) for (i = 0; i < n; i++) { a = flock[i]; d = point_distance(a.px, a.py, w.px, w.py); if (a.fear > 0 && d < 3.6) { cx += (w.px - a.px) / d; cy += (w.py - a.py) / d; m++; } }
            if (m > 2) {
                d = max(0.01, sqrt(cx * cx + cy * cy));
                cx = w.px + cx / d * 3 - w.px * 0.12 - w.py * 0.16; cy = w.py + cy / d * 3 - w.py * 0.2 + w.px * 0.12;
                demo_go(w, clamp(cx, -12.5, 12.5), clamp(cy, -6, 7.5), 4.6, blocks, 9, 0.1);
            } else if (brave && !film && m == 0) w.pace = lerp(w.pace, 0, 0.1);
            else { c = way[w.leg]; if (demo_go(w, c[0], c[1], c[2], blocks, 6, 0.6)) w.leg = (w.leg + 1) mod array_length(way); }
        } else w.pace = lerp(w.pace, 0, 0.1);
        w.px = clamp(w.px, -13.4, 13.4); w.py = clamp(w.py, -6.7, 8);
        if (w.pace > 2 && dice() < 0.3) puff(w.px - w.fx * 0.4, w.py - w.fy * 0.4, 0.08, between(-0.3, 0.3), between(-0.3, 0.3), 0.3, 0.7, 0.08, 0.3, #b8a67a, 0.3);
        if (film && clock >= 15 && clock < 15 + 1 / 60) change();
        // every sheep thinks
        for (i = 0; i < n; i++) {
            a = flock[i];
            if (a.swap >= 0) { a.swap -= 1 / 60; if (a.swap < 0) swap_one(a); }
            a.nose = 0;
            a.nap = 0;
            a.thirst += 1 / 1500;
            a.tired += 1 / 1900;
            k = a.fear;
            behavior_tree_tick(a.bt, 1 / 60);
            if (k <= 0 && a.fear > 0 && a.pop <= 0) a.pop = 1;
            if (a.nose > 0 || a.nap > 0) a.pace = lerp(a.pace, 0, 0.2);
            a.low = lerp(a.low, a.nose, 0.12);
            a.down = lerp(a.down, a.nap, 0.08);
            a.pop = max(0, a.pop - 1 / 40);
        }
        // and they don't stand in each other
        var cells = array_create(480, undefined), q;
        for (i = 0; i < n; i++) {
            a = flock[i];
            a.px = clamp(a.px, -13.5, 13.5); a.py = clamp(a.py, -6.8, 8.6);
            k = clamp(floor(a.px + 15), 0, 29) + clamp(floor(a.py + 7), 0, 15) * 30;
            if (is_undefined(cells[k])) cells[k] = [a]; else array_push(cells[k], a);
        }
        for (i = 0; i < n; i++) {
            a = flock[i];
            k = clamp(floor(a.px + 15), 0, 29); j = clamp(floor(a.py + 7), 0, 15);
            for (var yy = max(0, j - 1); yy <= min(15, j + 1); yy++) for (var xx = max(0, k - 1); xx <= min(29, k + 1); xx++) {
                q = cells[yy * 30 + xx];
                if (is_undefined(q)) continue;
                for (var h = 0; h < array_length(q); h++) {
                    c = q[h];
                    if (c.number <= a.number) continue;
                    var dx = c.px - a.px, dy = c.py - a.py;
                    d = dx * dx + dy * dy;
                    if (d > 0.36 || d < 0.00001) continue;
                    d = sqrt(d);
                    var s_ = (0.6 - d) * 0.16 / d;
                    a.px -= dx * s_; a.py -= dy * s_; c.px += dx * s_; c.py += dy * s_;
                }
            }
            d = point_distance(a.px, a.py, w.px, w.py);
            if (d < 0.75 && d > 0.01) { a.px += (a.px - w.px) / d * 0.05; a.py += (a.py - w.py) / d * 0.05; if (brave) { w.px -= (a.px - w.px) / d * 0.03; w.py -= (a.py - w.py) / d * 0.03; } }
        }
        bubbles = [];
        for (i = 0; i < n; i++) {
            a = flock[i];
            d = a == chosen;
            array_push(bubbles, [a.px, a.py, 0.86 * a.size + 0.3 * a.pop * (1 - a.pop) * 4 - a.down * 0.15, a.sign_now, demo_sign_colour(a.sign_now), (d ? 0.75 : 0.5) * (1 + 0.5 * a.pop), 1]);
        }
        array_sort(bubbles, function(a, b) { return a[1] < b[1] ? -1 : 1; });
        var tx = clamp(lerp(w.px, chosen.px, 0.3), -5, 5), ty = clamp(lerp(w.py, chosen.py, 0.3), -2, 3);
        k = clock < 0.05 ? 1 : 0.02;
        at[0] = lerp(at[0], tx, k); at[1] = lerp(at[1], ty, k);
        eye = [at[0] + 3.5 * dsin(clock * 7), at[1] + 16.5, 11.5];
        middle = [at[0] * 0.5, at[1] - 1, 0];
        shown.near = point_(chosen.px, chosen.py, 0.9);
    };
    things = function() {
        var one = matrix_build_identity(), i, a, h, m, w = wolf, s;
        put(land, one);
        sway(0.018);
        put(woods, one);
        sway(0);
        for (i = 0; i < array_length(flock); i++) {
            a = flock[i];
            s = clamp(a.pace / 3, 0, 1);
            h = abs(dsin(a.stride * 250 + a.number * 50)) * 0.24 * s + a.pop * (1 - a.pop) * 1.2 - a.down * 0.2 * a.size;
            m = matrix_multiply(demo_joint(0, 0, 0, dcos(a.stride * 250 + a.number * 50) * 14 * s), demo_at(a.px, a.py, h, a.fx, a.fy, a.size));
            put(fleece, m);
            put(sheep_head, matrix_multiply(demo_joint(lerp(0.34, 0.40, a.low), 0, lerp(0.58, 0.20, a.low) + dsin(clock * 400 + i * 70) * 0.02 * a.low - a.down * 0.06, lerp(-8, -48, a.low) - a.down * 20), m));
            if (a.down < 0.6) put(hooves, m);
            if (a == chosen && !shadow_pass) put(ring, demo_at(a.px, a.py, 0.03, 1, 0, 1 + 0.06 * dsin(clock * 300)));
        }
        s = clamp(w.pace / 4, 0, 1);
        h = dsin(w.stride * 200) * 0.07 * s;
        m = matrix_multiply(demo_joint(0, 0, 0, dcos(w.stride * 200) * 9 * s), demo_at(w.px, w.py, h, w.fx, w.fy, 1.25));
        put(wolf_body, m);
        put(wolf_head, matrix_multiply(demo_joint(0.66, 0, 0.92, -4), m));
        put(wolf_tail, matrix_multiply(demo_joint(-0.48, 0, 0.72, brave ? 38 : -12 + dsin(clock * 300) * 8, dsin(clock * 420) * 14), m));
        for (i = 0; i < 4; i++) put(wolf_leg, matrix_multiply(demo_joint(i < 2 ? 0.36 : -0.36, i mod 2 == 0 ? 0.13 : -0.13, 0.56, dsin(w.stride * 200 + (i < 2 ? 0 : 150) + (i mod 2) * 40) * 46 * s), m));
    };
}
/// A leafy tree
function demo_tree_shape(stage, s, xx, yy, size, greens, seed) {
    var i, a, r, z;
    s.tube(xx, yy, 0, 0.2 * size, xx + 0.05, yy, 1.5 * size, 0.11 * size, #7a5232, MAT_WOOD, 9);
    for (i = 0; i < 3; i++) s.tube(xx, yy, 0.9 * size, 0.07 * size, xx + dcos(i * 120 + seed * 40) * 0.6 * size, yy + dsin(i * 120 + seed * 40) * 0.6 * size, 1.6 * size, 0.04 * size, #7a5232, MAT_WOOD, 6);
    for (i = 0; i < 13; i++) {
        a = i * 137.5 + seed * 31;
        z = i / 12;
        r = (0.85 - z * 0.62) * size;
        s.ball(xx + dcos(a) * r, yy + dsin(a) * r, (1.55 + z * 1.15) * size, stage.between(0.42, 0.6) * size, stage.between(0.42, 0.6) * size, stage.between(0.36, 0.5) * size, greens[i mod 3], MAT_LEAF, 10);
    }
}
/// A flat ring of light on the ground
function demo_ring_shape(r, colour) {
    var s = new demo_shape(), i, a, b, q = r * 0.86;
    for (i = 0; i < 32; i++) { a = i * 11.25; b = a + 11.25; s.flat([dcos(a) * r, dsin(a) * r, 0], [dcos(b) * r, dsin(b) * r, 0], [dcos(a) * q, dsin(a) * q, 0], [dcos(b) * q, dsin(b) * q, 0], [0, 0, 1], colour, MAT_LIGHT); }
    return s;
}
function demo_sign_colour(sign_) {
    static list = undefined;
    if (is_undefined(list)) {
        list = array_create(20, #ffae2e);
        list[SIGN.RUN] = #ff5a3c; list[SIGN.STRIKE] = #ff3c3c; list[SIGN.ALARM] = #ff3c3c; list[SIGN.DROP] = #3aa8ff; list[SIGN.SLEEP] = #7a6cf0; list[SIGN.NIGHT] = #7a6cf0; list[SIGN.FOOD] = #58c83c; list[SIGN.HOME] = #c080ff;
        list[SIGN.WORK] = #e89a30; list[SIGN.MUSIC] = #ff6ab0; list[SIGN.FIRE] = #ff7a20; list[SIGN.SEARCH] = #ffc23c; list[SIGN.HEART] = #ff5a80; list[SIGN.EYE] = #ffc23c;
    }
    return list[sign_];
}
