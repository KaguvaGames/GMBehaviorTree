// A dragon sleeps on its gold. A thief comes. The dragon hears, looks, hunts, breathes fire, loses the thief, searches, gives up and
// goes back to sleep: all of it decided by the tree on the right.

function demo_dragon_nodes() {
    if (behavior_tree_registered("DragonSees")) return;
    behavior_tree_register_condition("DragonSees", function(bt) { return stage.sees(); });
    behavior_tree_register_condition("DragonNear", function(bt) { return point_distance(px, py, stage.thief.px, stage.thief.py) < 6.8 && (stage.clock > rested || breath > 0); });
    behavior_tree_register_stateful("DragonFire", function(bt) { breath = 0; return BT_RUNNING; }, function(bt) {
        breath += 1 / 60;
        demo_face(self, stage.thief.px, stage.thief.py, 0.75);
        pace = lerp(pace, 0, 0.1);
        fire = breath > 0.25 && breath < 1.35;
        if (breath <= 1.6) return BT_RUNNING;
        breath = 0;
        rested = stage.clock + 1.5;
        return BT_SUCCESS;
    }, function(bt) { fire = false; breath = 0; });
    behavior_tree_register_action("DragonRun", function(bt) {
        demo_go(self, stage.thief.px, stage.thief.py, 3.1, stage.blocks, 3.5, 3.6);
        return BT_RUNNING;
    });
    behavior_tree_register_condition("DragonHeard", function(bt) { return !is_undefined(behavior_tree_blackboard_get(bt, "clue")); });
    behavior_tree_register_action("DragonGoLook", function(bt) {
        var c = behavior_tree_blackboard_get(bt, "clue");
        if (wake < 0.9) return BT_RUNNING;
        return demo_go(self, c[0], c[1], 2.3, stage.blocks, 3, 3.4) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_stateful("DragonSearch", function(bt) { looking = 0; return BT_RUNNING; }, function(bt) {
        looking += 1 / 60;
        gaze = dsin(looking * 110) * 70;
        pace = lerp(pace, 0, 0.1);
        if (looking < 4) return BT_RUNNING;
        behavior_tree_blackboard_unset(bt, "clue");
        return BT_SUCCESS;
    });
    behavior_tree_register_condition("DragonAway", function(bt) { return point_distance(px, py, home[0], home[1]) > 0.4; });
    behavior_tree_register_action("DragonHome", function(bt) { return demo_go(self, home[0], home[1], 2.2, stage.blocks, 3, 0.35) ? BT_SUCCESS : BT_RUNNING; });
    behavior_tree_register_action("DragonSleep", function(bt) { asleep = true; pace = 0; demo_face(self, px - 5, py + 1.2, 1.1); return BT_RUNNING; });
}

function demo_stage_dragon() : demo_stage() constructor {
    hint = "You are the thief: arrow keys, W A S D or hold the mouse. Walk softly near the gold (hold Shift), hide behind the pillars.";
    demo_dragon_nodes();
    behavior_tree_define("Dragon", behavior_tree_reactive_fallback([
        behavior_tree_reactive_sequence([
            behavior_tree_leaf("DragonSees", undefined, "sees the thief"),
            behavior_tree_reactive_fallback([
                behavior_tree_sequence([behavior_tree_leaf("DragonNear", undefined, "is near"), behavior_tree_leaf("DragonFire", undefined, "breathes fire")], "burn"),
                behavior_tree_leaf("DragonRun", undefined, "runs after it")
            ], "attack")
        ], "hunt"),
        behavior_tree_sequence([
            behavior_tree_leaf("DragonHeard", undefined, "heard something"),
            behavior_tree_leaf("DragonGoLook", undefined, "goes to look"),
            behavior_tree_leaf("DragonSearch", undefined, "searches")
        ], "search"),
        behavior_tree_sequence([
            behavior_tree_leaf("DragonAway", undefined, "away from its gold"),
            behavior_tree_leaf("DragonHome", undefined, "walks home")
        ], "home"),
        behavior_tree_leaf("DragonSleep", undefined, "sleeps")
    ], "dragon"));

    // ---- the hall
    pillars = [[-6.2, -3.4], [-1.2, -4.6], [6.6, -4.2], [-8.2, 3.6], [1.4, 5.6], [7.6, 4.4]];
    blocks = [];
    var i, k, s = new demo_shape(), g = new demo_shape(), c, xx, yy;
    s.flat([-15, -7, 0], [15, -7, 0], [-15, 10, 0], [15, 10, 0], [0, 0, 1], #6b6a80, MAT_PATH);
    s.box(0, -7.8, 0, 30, 1.6, 7, #5c5a70, MAT_STONE).box(-14.2, 1, 0, 1.6, 20, 7, #5c5a70, MAT_STONE).box(14.2, 1, 0, 1.6, 20, 7, #5c5a70, MAT_STONE);
    for (i = -2; i <= 2; i++) {
        // niches with arches
        s.box(i * 5.2, -6.95, 0, 2.6, 0.3, 3.4, #24222e).tube(i * 5.2, -7.05, 3.4, 1.3, i * 5.2, -6.8, 3.4, 1.3, #24222e, MAT_PLAIN, 24);
        s.box(i * 5.2 - 1.55, -6.8, 0, 0.5, 0.6, 3.5, #83809a, MAT_STONE).box(i * 5.2 + 1.55, -6.8, 0, 0.5, 0.6, 3.5, #83809a, MAT_STONE);
        for (k = 0; k < 9; k++) s.rock(i * 5.2 + dcos(k * 22.5) * 1.55, -6.75, 3.45 + dsin(k * 22.5) * 1.55, 0.33, 0.9, #83809a, i * 9 + k);
    }
    for (i = 0; i < array_length(pillars); i++) {
        c = pillars[i];
        var stumps = [6, 6, 6, 1.1, 0.5, 1.5], tall = stumps[i];
        array_push(blocks, [c[0], c[1], 0.95]);
        s.box(c[0], c[1], 0, 2.1, 2.1, 0.35, #8a87a2, MAT_PLAIN, 0.12);
        for (k = 0; k < tall / 0.62; k++) s.tube(c[0], c[1], 0.35 + k * 0.62, 0.78, c[0], c[1], 0.35 + k * 0.62 + 0.57, 0.76, merge_colour(#a5a2ba, #7d7a92, dice()), MAT_PLAIN, 12).tube(c[0], c[1], 0.3 + k * 0.62, 0.70, c[0], c[1], 1 + k * 0.62, 0.70, #55536a, MAT_PLAIN, 10);
        if (c[1] > 0) for (k = 0; k < 7; k++) s.rock(c[0] + between(-1.7, 1.7), c[1] + between(0.9, 1.5), 0.12, between(0.14, 0.34), 0.8, #8a87a2, i * 7 + k);
    }
    for (k = 0; k < 90; k++) s.rock(between(-13, 13), between(-6.3, 9), 0.02, between(0.05, 0.16), 0.6, #77758c, k);
    hall = keep(s);
    // the gold
    home = [2.6, 0.2];
    g.ball(2.6, 0.2, -0.35, 3.1, 2.3, 0.95, #b8801c, MAT_METAL, 30);
    for (i = 0; i < 620; i++) {
        var a = dice(360), r = sqrt(dice()) * (i < 430 ? 1 : 1.38);
        xx = 2.6 + dcos(a) * r * 3.1;
        yy = 0.2 + dsin(a) * r * 2.3;
        var h = max(0, -0.35 + 0.95 * sqrt(max(0, 1 - r * r))) + 0.02, nx = between(-0.7, 0.7), ny = between(-0.7, 0.7), sz = 0.13;
        g.tube(xx, yy, h, sz, xx + nx * 0.045, yy + ny * 0.045, h + 0.045, sz, merge_colour(#ffd24a, #e0961c, dice()), MAT_METAL, 9);
    }
    var stones = [ #ff3050, #30b0ff, #40ff90, #d060ff ], cup_x = [-0.3, 0.8, 4.6, 5.9, 3.4], cup_y = [0.9, 2.3, 2.1, -0.5, 2.6];
    for (i = 0; i < 16; i++) { var a = dice(360), r = 0.45 + dice(0.65); g.rock(2.6 + dcos(a) * r * 3.1, 0.2 + dsin(a) * r * 2.3, max(0.05, -0.3 + 0.95 * sqrt(max(0, 1 - r * r))) + 0.06, 0.13, 1.1, stones[i mod 4], i, MAT_LIGHT); }
    // a chest and cups
    g.box(5.5, 1.5, 0, 1.1, 0.75, 0.55, #7a4522, MAT_WOOD).box(5.5, 1.15, 0.5, 1.1, 0.2, 0.75, #7a4522, MAT_WOOD).box(5.5, 1.5, 0.5, 0.95, 0.6, 0.12, #ffcf45, MAT_METAL).box(5.5, 1.9, 0.18, 0.2, 0.06, 0.24, #ffcf45, MAT_METAL);
    for (i = 0; i < 5; i++) { xx = cup_x[i]; yy = cup_y[i]; g.tube(xx, yy, 0, 0.13, xx, yy, 0.05, 0.1, #ffcf45, MAT_METAL).tube(xx, yy, 0.05, 0.035, xx, yy, 0.2, 0.035, #ffcf45, MAT_METAL).tube(xx, yy, 0.2, 0.06, xx, yy, 0.42, 0.15, #ffcf45, MAT_METAL); }
    gold = keep(g);
    torches = [[-7.8, -6.35], [-2.6, -6.35], [2.6, -6.35], [7.8, -6.35]];
    s = new demo_shape();
    for (i = 0; i < 4; i++) { c = torches[i]; s.tube(c[0], c[1] - 0.1, 2.5, 0.06, c[0], c[1] + 0.12, 3.05, 0.09, #4a3222, MAT_WOOD).tube(c[0], c[1] + 0.08, 2.95, 0.16, c[0], c[1] + 0.14, 3.12, 0.2, #2c2a30, MAT_METAL); }
    sticks = keep(s);

    // ---- the dragon: along x, its parts
    var red = #c03028, dark = #7c1a20, belly = #f0c070, horn = #f5ead0;
    s = new demo_shape();
    s.ball(0, 0, 0, 1.55, 0.92, 0.86, red, MAT_PLAIN, 22).ball(0.15, 0, -0.16, 1.38, 0.78, 0.76, belly, MAT_PLAIN, 20).ball(0.95, 0, 0.14, 0.8, 0.72, 0.7, red, MAT_PLAIN, 18).ball(-0.9, 0, 0.0, 0.85, 0.8, 0.72, red, MAT_PLAIN, 18);
    for (i = 0; i < 8; i++) s.tube(1.2 - i * 0.34, 0, 0.66 - abs(i - 3.5) * 0.045, 0.16, 1.02 - i * 0.34, 0, 1.18 - abs(i - 3.5) * 0.05, 0.0, horn, MAT_PLAIN, 6);
    body = keep(s);
    link = keep(new demo_shape().ball(0, 0, 0, 1, 1, 1, red, MAT_PLAIN, 14).ball(0.05, 0, -0.16, 0.95, 0.88, 0.92, belly, MAT_PLAIN, 12).tube(-0.1, 0, 0.8, 0.22, -0.45, 0, 1.6, 0.0, horn, MAT_PLAIN, 6));
    s = new demo_shape();
    s.ball(0, 0, 0, 0.46, 0.40, 0.34, red, MAT_PLAIN, 16).ball(0.46, 0, -0.03, 0.46, 0.27, 0.19, red, MAT_PLAIN, 16).ball(0.80, 0.12, 0.10, 0.09, 0.08, 0.08, dark, MAT_PLAIN, 10).ball(0.80, -0.12, 0.10, 0.09, 0.08, 0.08, dark, MAT_PLAIN, 10);
    for (i = -1; i <= 1; i += 2) {
        s.tube(-0.18, i * 0.2, 0.22, 0.11, -0.55, i * 0.34, 0.52, 0.07, horn).tube(-0.55, i * 0.34, 0.52, 0.07, -1.0, i * 0.36, 0.60, 0.0, horn);
        s.ball(0.18, i * 0.24, 0.24, 0.19, 0.12, 0.09, red, MAT_PLAIN, 12);
        s.flat([-0.15, i * 0.34, 0.1], [-0.62, i * 0.68, 0.24], [-0.2, i * 0.34, -0.16], [-0.56, i * 0.62, -0.18], [0, -i, 0], dark);
        for (k = 0; k < 4; k++) s.tube(0.42 + k * 0.13, i * (0.2 - k * 0.02), -0.12, 0.04, 0.42 + k * 0.13, i * (0.2 - k * 0.02), -0.27, 0.0, c_white, MAT_PLAIN, 5);
    }
    skull = keep(s);
    jaw = keep(new demo_shape().ball(0.36, 0, 0, 0.46, 0.24, 0.10, dark, MAT_PLAIN, 14).ball(0.34, 0, 0.05, 0.38, 0.17, 0.07, #ff8068, MAT_PLAIN, 12));
    eyes = keep(new demo_shape().ball(0.25, 0.27, 0.15, 0.10, 0.07, 0.085, #ffd838, MAT_LIGHT, 10).ball(0.25, -0.27, 0.15, 0.10, 0.07, 0.085, #ffd838, MAT_LIGHT, 10).ball(0.30, 0.325, 0.15, 0.03, 0.02, 0.07, #100808, MAT_PLAIN, 8).ball(0.30, -0.325, 0.15, 0.03, 0.02, 0.07, #100808, MAT_PLAIN, 8));
    lids = keep(new demo_shape().ball(0.24, 0.265, 0.15, 0.115, 0.085, 0.10, dark, MAT_PLAIN, 10).ball(0.24, -0.265, 0.15, 0.115, 0.085, 0.10, dark, MAT_PLAIN, 10));
    thigh = keep(new demo_shape().ball(0, 0, -0.08, 0.42, 0.27, 0.46, red, MAT_PLAIN, 12).tube(-0.06, 0, -0.35, 0.18, 0.06, 0, -0.78, 0.13, red).ball(0.16, 0, -0.84, 0.28, 0.20, 0.11, dark, MAT_PLAIN, 10).tube(0.35, 0.12, -0.84, 0.05, 0.52, 0.14, -0.9, 0.0, horn, MAT_PLAIN, 5).tube(0.36, 0, -0.84, 0.05, 0.55, 0, -0.9, 0.0, horn, MAT_PLAIN, 5).tube(0.35, -0.12, -0.84, 0.05, 0.52, -0.14, -0.9, 0.0, horn, MAT_PLAIN, 5));
    s = new demo_shape();
    var tips = [[0.75, 2.5, 0.5], [-0.25, 2.85, 0.1], [-1.15, 2.3, -0.1], [-1.55, 1.2, -0.1], [-1.35, 0.1, 0]], el = [0.45, 1.0, 0.75];
    s.tube(0, 0, 0, 0.13, el[0], el[1], el[2], 0.09, red);
    for (i = 0; i < 4; i++) {
        s.tube(el[0], el[1], el[2], 0.08, tips[i][0], tips[i][1], tips[i][2], 0.02, red, MAT_PLAIN, 7);
        // the skin between two fingers, cut in like a bat's
        var q = tips[i], r_ = tips[i + 1], m = [(q[0] + r_[0]) / 2 * 0.86 + el[0] * 0.14, (q[1] + r_[1]) / 2 * 0.86 + el[1] * 0.14, (q[2] + r_[2]) / 2 * 0.86 + el[2] * 0.14 - 0.06];
        s.facet(el, q, m, #f08038, MAT_LEAF);
        s.facet(el, m, r_, #e86a30, MAT_LEAF);
    }
    s.facet([0, 0, 0], el, tips[4], #e86a30, MAT_LEAF);
    wing = keep(s);
    who = demo_person(self, #2f9e6a, #2a3350, #f2c49c, #5a3420, 2);
    sack = keep(new demo_shape().ball(-0.24, 0, 0.12, 0.17, 0.19, 0.2, #b98a50).tube(-0.24, 0, 0.28, 0.05, -0.24, 0, 0.38, 0.1, #b98a50).ball(-0.24, 0, 0.36, 0.06, 0.06, 0.04, #ffd24a, MAT_LIGHT, 8));

    thief = demo_walker({}, -5.2, 5.2, 0.28);
    thief.loot = false;
    thief.leg = 0;
    thief.wait = 0;
    thief.hurt = 0;
    var me = self, place = home;
    beast = demo_walker({ stage: me, home: place, wake: 0, gaze: 0, head_yaw: 0, fire: false, breath: 0, rested: 0, looking: 0, asleep: true, jaw: 0, flap: 0, clue: undefined }, home[0], home[1], 1.0);
    beast.fx = -0.96; beast.fy = 0.28;
    tail = [];
    for (i = 0; i < 12; i++) tail[i] = [home[0] + 1.4 + i * 0.3, home[1] - i * 0.05, 0.8 - i * 0.05];
    mouth = [0, 0, 1];
    muzzle = [-1, 0, 0];
    bt = behavior_tree_create("Dragon", beast);
    behavior_tree_watch(bt);
    shown = new demo_tree_cards(bt, { "sees the thief": SIGN.EYE, "is near": SIGN.ALARM, "breathes fire": SIGN.FIRE, "runs after it": SIGN.RUN, "heard something": SIGN.EAR, "goes to look": SIGN.RUN, "searches": SIGN.SEARCH,
        "away from its gold": SIGN.TREASURE, "walks home": SIGN.HOME, "sleeps": SIGN.SLEEP }, 1880, 50, 1030, 130);
    aside = 0.30;
    fov = 33;
    at = [0.5, 0, 0.9];
    eye = [-2, 14.5, 10.5];
    middle = [0, 1, 0];
    wide = 14;
    look.to_sun = [-0.55, 0.42, 0.8]; look.sun = [0.52, 0.70, 1.15]; look.sky = [0.12, 0.14, 0.25]; look.low = [0.085, 0.06, 0.08]; look.far = [0.015, 0.016, 0.04];
    look.clear_ = 17; look.fog = 0.05; look.glow = 1.5; look.blur = 0.7; look.edge = 0.9; look.soft = 5;

    static sees = function() {
        var b = beast, t = thief, dx = t.px - b.px, dy = t.py - b.py, d = sqrt(dx * dx + dy * dy);
        if (b.wake < 0.75 || t.hurt > 0 || d > 11) return false;
        if (d > 1.5 && abs(angle_difference(point_direction(0, 0, dx, dy), point_direction(0, 0, b.fx, b.fy) - b.head_yaw)) > 58) return false;
        if (!demo_free(b.px, b.py, t.px, t.py, blocks)) return false;
        behavior_tree_blackboard_set(bt, "clue", [t.px, t.py]);
        return true;
    };
    static noise = function(xx, yy, far) {
        if (point_distance(xx, yy, beast.px, beast.py) < far) behavior_tree_blackboard_set(bt, "clue", [xx, yy]);
    };
    // what the thief of the film does: [x, y, speed, seconds to wait there]
    way = [[-2.6, 3.0, 1.5, 0], [0.0, 1.4, 1.2, 0.2], [-3.4, 3.2, 4.8, 0], [-6.2, 1.0, 4.4, 0], [-10.8, 0.4, 4.4, 0], [-11.0, 4.0, 4.4, 0], [-9.4, 5.2, 3.0, 0]];

    step = function() {
        var t = thief, b = beast, w = undefined, i, c, k;
        // the thief
        if (t.hurt > 0) {
            t.hurt -= 1 / 60;
            if (t.hurt <= 0) { t.px = -8.5; t.py = 6; t.leg = 0; t.loot = false; }
        } else {
            w = wish(t);
            if (!is_undefined(w)) {
                k = keyboard_check(vk_shift) ? 1.2 : 3.6;
                t.pace = lerp(t.pace, (w[0] == 0 && w[1] == 0) ? 0 : k, 0.2);
                if (w[0] != 0 || w[1] != 0) { t.fx = w[0]; t.fy = w[1]; }
                demo_push(t, w[0] * t.pace / 60, w[1] * t.pace / 60, blocks);
            } else if (film || used > 6) {
                if (t.loot && t.leg < 2 && b.wake > 0.06) { t.leg = 2; t.wait = 0; }
                c = way[t.leg];
                if (t.leg == array_length(way) - 1 && t.loot) {
                    // behind the pillar, always on the other side of it
                    k = max(0.1, point_distance(b.px, b.py, pillars[3][0], pillars[3][1]));
                    c = [pillars[3][0] + (pillars[3][0] - b.px) / k * 1.5, pillars[3][1] + (pillars[3][1] - b.py) / k * 1.6, 2.1, 0];
                }
                if (t.wait > 0) { t.wait -= 1 / 60; t.pace = lerp(t.pace, 0, 0.2); }
                else if (demo_go(t, c[0], c[1], c[2], blocks, 12, 0.2)) { t.wait = c[3] + 0.01; t.leg = min(t.leg + 1, array_length(way) - 1); }
                if (!film && t.leg == array_length(way) - 1 && b.asleep) { t.leg = 0; t.loot = false; }
            } else t.pace = lerp(t.pace, 0, 0.2);
            t.px = clamp(t.px, -12.5, 12.5);
            t.py = clamp(t.py, -6.2, 8);
            // nobody walks through a dragon
            if (b.wake > 0.6) for (i = -1; i <= 2; i++) {
                c = [b.px + b.fx * i * 1.1, b.py + b.fy * i * 1.1];
                k = point_distance(c[0], c[1], t.px, t.py);
                if (k < 1.35 && k > 0.01) { t.px = c[0] + (t.px - c[0]) / k * 1.35; t.py = c[1] + (t.py - c[1]) / k * 1.35; }
            }
            // the coins ring
            k = sqrt(sqr((t.px - home[0]) / 3.5) + sqr((t.py - home[1]) / 2.7));
            if (k < 1 && t.pace > 0.3) {
                if (!t.loot) { t.loot = true; repeat (16) spark(t.px, t.py, 0.4, between(-1.6, 1.6), between(-1.6, 1.6), between(1, 3), between(0.5, 1), 0.05, 0.03, #ffd860, 1, 0, 7); }
                noise(t.px, t.py, 7);
                if (dice() < 0.2) spark(t.px, t.py, 0.15, between(-1, 1), between(-1, 1), between(1, 2), 0.5, 0.05, 0.03, #ffd860, 1, 0, 7);
            }
            if (t.pace > 2.6) noise(t.px, t.py, 4.5);
        }
        // the dragon thinks
        b.asleep = false;
        b.fire = false;
        b.gaze = 0;
        behavior_tree_tick(bt, 1 / 60);
        // and its body follows
        b.wake = clamp(b.wake + (b.asleep ? -1 / 110 : 1 / 62), 0, 1);
        if (behavior_tree_node_status(bt, 1) == BT_RUNNING) b.gaze = clamp(angle_difference(point_direction(0, 0, b.fx, b.fy), point_direction(b.px, b.py, t.px, t.py)), -70, 70);
        b.head_yaw = lerp(b.head_yaw, b.gaze, 0.09);
        b.jaw = lerp(b.jaw, b.fire ? 1 : (b.breath > 0 && behavior_tree_node_status(bt, 1) == BT_RUNNING ? 0.25 : 0), 0.2);
        b.flap = lerp(b.flap, clamp(b.pace / 3, 0, 1), 0.06);
        body_();
        if (b.fire) burn();
        look.flash[3] = 0;
        // lights and flames
        lamps = [];
        for (i = 0; i < 4; i++) {
            c = torches[i];
            k = 1 + 0.16 * dsin(clock * 700 + i * 90) + 0.10 * dsin(clock * 1130 + i * 50);
            array_push(lamps, [c[0], c[1] + 0.5, 3.5, 8.5, 2.9 * k, 1.25 * k, 0.36 * k]);
            if (frames_() mod 2 == i mod 2) spark(c[0] + between(-0.05, 0.05), c[1] + 0.12, 3.15, between(-0.12, 0.12), 0, between(0.8, 1.5), between(0.35, 0.7), 0.22, 0.07, #ff8a20, 0.75, 1 + dice(0.99));
            if (dice() < 0.03) spark(c[0], c[1] + 0.15, 3.3, between(-0.3, 0.3), between(0, 0.4), between(0.8, 1.6), between(1, 2), 0.022, 0.012, #ffa040, 1);
        }
        array_push(lamps, [home[0], home[1] + 0.6, 1.2, 5.5, 0.85, 0.55, 0.14]);
        array_push(lamps, [t.px, t.py + 0.3, 1.3, 3.2, 0.55, 0.75, 0.62]);
        k = b.jaw > 0.5 ? 1 + 0.2 * dsin(clock * 1500) : 0;
        array_push(lamps, [mouth[0] + muzzle[0] * 1.8, mouth[1] + muzzle[1] * 1.8, 1.3, 10, 9 * k, 3.4 * k, 0.7 * k]);
        if (b.asleep && b.wake < 0.3 && dice() < 0.03) puff(mouth[0], mouth[1], mouth[2] + 0.1, between(-0.1, 0.1), 0.1, 0.35, 1.8, 0.07, 0.34, #aab0c8, 0.28);
        // the camera
        away_ = lerp(away_, b.asleep && t.loot ? 0 : 0.42, 0.02);
        var mx = lerp(b.px, t.px, away_), my = lerp(b.py, t.py, away_), dd = clamp(point_distance(b.px, b.py, t.px, t.py), 3, 10), pull = clock < 0.05 ? 1 : 0.025;
        at[0] = lerp(at[0], mx, pull); at[1] = lerp(at[1], my - 0.2, pull);
        k = lerp(0.78, 1.0, (dd - 3) / 7);
        zoom = lerp(zoom, k, pull);
        eye = [at[0] - 2.2 + clock * 0.05 + (shake > 0 ? between(-0.05, 0.05) : 0), at[1] + 13.5 * zoom, at[2] + 8.6 * zoom + (shake > 0 ? between(-0.05, 0.05) : 0)];
        middle = [at[0], at[1], 0];
        shown.near = point_(b.px - b.fx * 0.4, b.py - b.fy * 0.4, high + 1.0);
    };
    zoom = 0.9;
    away_ = 0.42;
    static frames_ = function() { return round(clock * 60); };
    static burn = function() {
        var i, k, d, t = thief, a;
        repeat (9) {
            a = dice();
            d = between(6, 8.5);
            spark(mouth[0] + muzzle[0] * a * 0.15, mouth[1] + muzzle[1] * a * 0.15, mouth[2], muzzle[0] * d + between(-0.8, 0.8), muzzle[1] * d + between(-0.8, 0.8), muzzle[2] * d + between(-0.3, 0.8), between(0.5, 0.95), 0.13, between(0.6, 1.05), #ff7a18, 0.17, 1 + dice(0.99), -1.5);
        }
        repeat (2) spark(mouth[0], mouth[1], mouth[2], muzzle[0] * 7 + between(-2, 2), muzzle[1] * 7 + between(-2, 2), between(-1, 2.5), between(0.6, 1.4), 0.03, 0.015, #ffb050, 1, 0, 3);
        if (dice() < 0.5) puff(mouth[0] + muzzle[0] * 4, mouth[1] + muzzle[1] * 4, 1.6, muzzle[0] * 1.5, muzzle[1] * 1.5, 0.9, 1.5, 0.4, 1.3, #2c2628, 0.35);
        // it stops at the pillars
        for (i = 0; i < array_length(sparks); i++) {
            k = sparks[i];
            if (k[11] < 1 || k[2] > 3.05 && k[1] < -6) continue;
            for (var j = 0; j < array_length(blocks); j++) {
                var q = blocks[j];
                if (abs(q[0] - k[0]) < q[2] && abs(q[1] - k[1]) < q[2] && point_distance(q[0], q[1], k[0], k[1]) < q[2]) {
                    d = max(0.01, point_distance(q[0], q[1], k[0], k[1]));
                    var nx = (k[0] - q[0]) / d, ny = (k[1] - q[1]) / d, v = k[3] * nx + k[4] * ny;
                    if (v < 0) { k[3] -= nx * v * 1.15; k[4] -= ny * v * 1.15; k[5] += 0.8; }
                    k[0] = q[0] + nx * q[2]; k[1] = q[1] + ny * q[2];
                }
            }
        }
        shake = 0.05;
        d = point_distance(t.px, t.py, mouth[0], mouth[1]);
        if (t.hurt <= 0 && d < 2.6 && abs(angle_difference(point_direction(mouth[0], mouth[1], t.px, t.py), point_direction(0, 0, muzzle[0], muzzle[1]))) < 7 && demo_free(mouth[0], mouth[1], t.px, t.py, blocks) && beast.breath > 0.5) {
            t.hurt = 1.5;
            repeat (12) puff(t.px, t.py, 0.5, between(-1, 1), between(-1, 1), between(0.5, 1.5), 1.2, 0.2, 0.7, #404048, 0.6);
        }
    };
    /// Where its neck, head and tail are
    neck = [];
    static body_ = function() {
        var b = beast, i, n = 9, w = demo_soft(b.wake), a = point_direction(0, 0, b.fx, b.fy), lift = lerp(0.62, 1.12, w) + abs(dsin(b.stride * 110)) * 0.07 * b.flap + (1 - w) * 0.03 * dsin(clock * 90), x0 = b.px + b.fx * 1.3, y0 = b.py + b.fy * 1.3, z0 = lift + 0.32, yaw, pitch;
        high = lift;
        neck = [];
        for (i = 0; i < n; i++) {
            var k = i / (n - 1);
            yaw = a - lerp(-155 * k, b.head_yaw * k, w);
            pitch = lerp(lerp(8, -14, k), lerp(74, -12, k * k * (3 - 2 * k)) - b.jaw * 12 * k + dsin(clock * 130 + i * 20) * 3, w);
            neck[i] = [x0, y0, z0, yaw, pitch];
            x0 += dcos(yaw) * dcos(pitch) * 0.27;
            y0 -= dsin(yaw) * dcos(pitch) * 0.27;
            z0 = max(z0 + dsin(pitch) * 0.27, 0.36);
        }
        yaw = a - lerp(-165, b.head_yaw * 1.05, w);
        pitch = lerp(-4, -14 + b.jaw * 6, w);
        skull_ = [x0, y0, z0, yaw, pitch];
        muzzle = [dcos(yaw) * dcos(pitch - 8), -dsin(yaw) * dcos(pitch - 8), dsin(pitch - 8)];
        mouth = [x0 + muzzle[0] * 0.9, y0 + muzzle[1] * 0.9, z0 + muzzle[2] * 0.9 - 0.02];
        // the tail is pulled along
        var tx = b.px - b.fx * 1.35, ty = b.py - b.fy * 1.35, tz = lift - 0.05, l;
        for (i = 0; i < 12; i++) {
            var q = tail[i], s = dsin(clock * 160 - i * 32) * 0.012 * (0.4 + w), d;
            l = lerp(0.36, 0.17, i / 11);
            q[0] += -b.fy * s * i * 0.5; q[1] += b.fx * s * i * 0.5;
            if (w < 0.6) { var c = a + 180 + 14 * i * (0.6 - w) / 0.6; q[0] = lerp(q[0], tx + dcos(c) * l, 0.05); q[1] = lerp(q[1], ty - dsin(c) * l, 0.05); }
            q[2] = lerp(q[2], max(0.16, lift * 0.75 - i * 0.14 + w * 0.10 * max(0, i - 7)), 0.1);
            d = max(0.001, sqrt(sqr(q[0] - tx) + sqr(q[1] - ty) + sqr(q[2] - tz)));
            q[0] = tx + (q[0] - tx) / d * l; q[1] = ty + (q[1] - ty) / d * l; q[2] = tz + (q[2] - tz) / d * l;
            tx = q[0]; ty = q[1]; tz = q[2];
        }
    };
    high = 1;
    skull_ = [0, 0, 1, 0, 0];
    body_();
    things = function() {
        var b = beast, t = thief, i, m, q, k, w = demo_soft(b.wake), one = matrix_build_identity(), p;
        put(hall, one);
        put(gold, one);
        put(sticks, one);
        // the dragon
        var hot = b.jaw * 0.25;
        m = demo_at(b.px, b.py, high, b.fx, b.fy);
        put(body, m);
        for (i = 0; i < 4; i++) {
            k = (i == 0 || i == 3) ? 1 : -1;
            p = dsin(b.stride * 110 + (k > 0 ? 0 : 180)) * 30 * b.flap;
            put(thigh, matrix_multiply(demo_joint(i < 2 ? 0.85 : -0.85, (i mod 2 == 0 ? -1 : 1) * 0.72, lerp(0.15, -0.16, w), lerp(i < 2 ? 75 : 60, p, w), 0, 0), m));
        }
        for (i = -1; i <= 1; i += 2) {
            p = lerp(lerp(-14, 18, w), 30 + 34 * dsin(clock * 560), b.flap * 0.9);
            q = demo_joint(0.45, 0, 0.58, lerp(-4, 8, w), 0, p, lerp(0.72, 1, max(b.flap, b.jaw, w * 0.55)));
            q[13] = 0.42;
            if (i < 0) q = matrix_multiply(q, demo_scale_y(-1));
            put(wing, matrix_multiply(q, m));
        }
        for (i = 0; i < array_length(neck); i++) {
            q = neck[i];
            k = lerp(0.52, 0.27, i / 8);
            put(link, demo_joint(q[0], q[1], q[2], q[4], -q[3], 0, k));
        }
        for (i = 0; i < 12; i++) {
            q = tail[i];
            p = i == 0 ? [b.px - b.fx * 1.35, b.py - b.fy * 1.35, high] : tail[i - 1];
            k = lerp(0.56, 0.09, power(i / 11, 0.8));
            put(link, demo_joint(q[0], q[1], q[2], point_direction(0, 0, point_distance(q[0], q[1], p[0], p[1]), q[2] - p[2]), -point_direction(q[0], q[1], p[0], p[1]), 0, k));
        }
        q = skull_;
        m = demo_joint(q[0], q[1], q[2], q[4], -q[3], 0, 1.05);
        put(skull, m);
        put(jaw, matrix_multiply(demo_joint(0.1, 0, -0.17, -6 - b.jaw * 30), m));
        put(eyes, m);
        if (b.wake < 0.35) put(lids, m);
        // the thief
        if (t.hurt > 0) return;
        demo_person_draw(self, who, t, t.pace > 0.3 && t.pace < 1.8 ? [55, 55] : undefined, undefined, 0, t.pace < 1.8 ? 12 : 8);
        if (t.loot) put(sack, demo_at(t.px, t.py, 0.35, t.fx, t.fy));
    };
}
function demo_scale_y(k) { return [1, 0, 0, 0, 0, k, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]; }
