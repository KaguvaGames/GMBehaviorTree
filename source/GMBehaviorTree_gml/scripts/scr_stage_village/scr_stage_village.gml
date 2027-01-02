// A village and its day: fifteen people, each with a copy of one tree. They work, get hungry, run home from the rain, dance round the
// fire in the evening and sleep at night. A day takes 32 seconds here.

#macro VILLAGE_DAY 32

function demo_village_nodes() {
    if (behavior_tree_registered("VillageRain")) return;
    behavior_tree_register_condition("VillageRain", function(bt) { return stage.rain > 0.15; });
    behavior_tree_register_action("VillageRunHome", function(bt) {
        sign_now = SIGN.HOME;
        if (!demo_go(self, door[0], door[1], 3.2, stage.blocks, 12, 0.3)) return BT_RUNNING;
        inside = true;
        return BT_RUNNING;
    });
    behavior_tree_register_condition("VillageNight", function(bt) { return stage.hour > bed || stage.hour < wake; });
    behavior_tree_register_action("VillageGoHome", function(bt) {
        sign_now = SIGN.HOME;
        return demo_go(self, door[0], door[1], 2.1, stage.blocks, 9, 0.3) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_action("VillageSleep", function(bt) { sign_now = SIGN.SLEEP; inside = true; return BT_RUNNING; });
    behavior_tree_register_condition("VillageEvening", function(bt) { return stage.hour > stop_work; });
    behavior_tree_register_action("VillageToFire", function(bt) {
        sign_now = SIGN.FIRE;
        var f = stage.fire, d = point_distance(px, py, f[0], f[1]);
        if (d < 2.5) return BT_SUCCESS;
        demo_go(self, f[0], f[1], 2.4, stage.blocks, 10, 0.3);
        return BT_RUNNING;
    });
    behavior_tree_register_action("VillageDance", function(bt) {
        sign_now = SIGN.MUSIC;
        var f = stage.fire, a = number * 24 + stage.clock * 46, r = 1.95, tx = f[0] + dcos(a) * r, ty = f[1] + dsin(a) * r * 0.95;
        pose = 1;
        px = lerp(px, tx, 0.08);
        py = lerp(py, ty, 0.08);
        demo_face(self, f[0], f[1], 10);
        return BT_RUNNING;
    });
    behavior_tree_register_condition("VillageHungry", function(bt) { return hunger > 1; });
    behavior_tree_register_action("VillageToStall", function(bt) {
        sign_now = SIGN.FOOD;
        return demo_go(self, stage.stall[0] + (number mod 5 - 2) * 0.55, stage.stall[1] + 1.0 + (number mod 2) * 0.5, 2.0, stage.blocks, 9, 0.35) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_action("VillageEat", function(bt) {
        sign_now = SIGN.FOOD;
        pose = 3;
        demo_face(self, stage.stall[0], stage.stall[1]);
        hunger -= 1 / 100;
        return hunger > 0 ? BT_RUNNING : BT_SUCCESS;
    });
    behavior_tree_register_stateful("VillageToWork", function(bt) {
        spot = (spot + 1) mod array_length(places);
        effort = stage.between(1.6, 3.4);
        return BT_RUNNING;
    }, function(bt) {
        sign_now = SIGN.WORK;
        var p = places[spot];
        return demo_go(self, p[0], p[1], 1.9, stage.blocks, 9, 0.25) ? BT_SUCCESS : BT_RUNNING;
    });
    behavior_tree_register_action("VillageWork", function(bt) {
        sign_now = SIGN.WORK;
        var p = places[spot];
        pose = 2;
        demo_face(self, p[2], p[3]);
        effort -= 1 / 60;
        return effort > 0 ? BT_RUNNING : BT_SUCCESS;
    });
}

function demo_stage_village() : demo_stage() constructor {
    hint = "Click somebody to see their tree. The buttons below change the weather and the hour.";
    demo_village_nodes();
    behavior_tree_define("Villager", behavior_tree_reactive_fallback([
        behavior_tree_reactive_sequence([behavior_tree_leaf("VillageRain", undefined, "it rains"), behavior_tree_leaf("VillageRunHome", undefined, "runs home")], "rain"),
        behavior_tree_reactive_sequence([behavior_tree_leaf("VillageNight", undefined, "it is night"), behavior_tree_leaf("VillageGoHome", undefined, "goes home"), behavior_tree_leaf("VillageSleep", undefined, "sleeps")], "night"),
        behavior_tree_reactive_sequence([behavior_tree_leaf("VillageEvening", undefined, "the work is done"), behavior_tree_leaf("VillageToFire", undefined, "goes to the fire"), behavior_tree_leaf("VillageDance", undefined, "dances")], "evening"),
        behavior_tree_sequence([behavior_tree_leaf("VillageHungry", undefined, "is hungry"), behavior_tree_leaf("VillageToStall", undefined, "goes to the stall"), behavior_tree_leaf("VillageEat", undefined, "eats")], "food"),
        behavior_tree_sequence([behavior_tree_leaf("VillageToWork", undefined, "goes to work"), behavior_tree_leaf("VillageWork", undefined, "works")], "work")
    ], "villager"));
    hour = 7;
    rain = 0;
    rain_left = 0;
    fire = [-1.6, 2.4];
    stall = [-5.6, -0.4];
    homes = [ { hx: -8.9, hy: -4.6, fx: 0.25, fy: 0.97, roof: 0 }, { hx: -4.0, hy: -6.0, fx: 0, fy: 1, roof: 1 }, { hx: 1.2, hy: -5.6, fx: -0.1, fy: 0.99, roof: 2 }, { hx: 6.4, hy: -4.2, fx: -0.5, fy: 0.87, roof: 0 }, { hx: -10.4, hy: 2.4, fx: 1, fy: 0, roof: 1 }, { hx: 8.0, hy: 1.6, fx: -1, fy: 0, roof: 2 } ];
    var i, k, s, xx, yy, h, me = self;
    blocks = [[1.6, -0.6, 0.62], [fire[0], fire[1], 0.6], [stall[0], stall[1], 0.9], [4.2, -1.5, 0.7]];
    for (i = 0; i < 6; i++) {
        h = homes[i];
        h.people = 0;
        h.glow = 0;
        h.door = [h.hx + h.fx * 1.75, h.hy + h.fy * 1.75];
        array_push(blocks, [h.hx, h.hy, 1.35]);
    }
    s = new demo_shape();
    s.flat([-60, -60, 0], [60, -60, 0], [-60, 40, 0], [60, 40, 0], [0, 0, 1], #5fa03c, MAT_GRASS);
    for (i = 0; i < 9; i++) s.ball(-46 + i * 11.5, -34 - (i mod 3) * 5, -2, 13, 8, 6.5 + (i mod 2) * 3, merge_colour(#4f8f3a, #3f7f4a, (i mod 3) / 2), MAT_GRASS, 24);
    // the square and its paths
    var road = function(s, x0, y0, x1, y1, w, z) {
        var d = point_distance(x0, y0, x1, y1), nx = -(y1 - y0) / d * w, ny = (x1 - x0) / d * w;
        s.flat([x0 - nx, y0 - ny, z], [x1 - nx, y1 - ny, z], [x0 + nx, y0 + ny, z], [x1 + nx, y1 + ny, z], [0, 0, 1], #b9a588, MAT_PATH);
    };
    for (i = 0; i < 28; i++) { k = i * 360 / 28; xx = k + 360 / 28; s.facet([-1, 0.9, 0.02], [-1 + dcos(k) * 4.4, 0.9 + dsin(k) * 3.5, 0.02], [-1 + dcos(xx) * 4.4, 0.9 + dsin(xx) * 3.5, 0.02], #b9a588, MAT_PATH); }
    for (i = 0; i < 6; i++) road(s, homes[i].door[0], homes[i].door[1], lerp(homes[i].door[0], -1, 0.8), lerp(homes[i].door[1], 0.9, 0.8), 0.48, 0.012 + i * 0.001);
    // the well
    for (i = 0; i < 2; i++) for (k = 0; k < 10; k++) s.rock(1.6 + dcos(k * 36 + i * 18) * 0.52, -0.6 + dsin(k * 36 + i * 18) * 0.52, 0.14 + i * 0.22, 0.2, 0.8, merge_colour(#a8a49c, #8a8680, dice()), k + i * 10);
    s.ball(1.6, -0.6, 0.34, 0.42, 0.42, 0.03, #2a6a90, MAT_WATER).box(1.05, -0.6, 0, 0.1, 0.1, 1.25, #7a5232, MAT_WOOD).box(2.15, -0.6, 0, 0.1, 0.1, 1.25, #7a5232, MAT_WOOD).tube(1.05, -0.6, 1.1, 0.05, 2.15, -0.6, 1.1, 0.05, #8a6240, MAT_WOOD);
    s.flat([0.85, -0.6, 1.75], [2.35, -0.6, 1.75], [0.85, 0.05, 1.2], [2.35, 0.05, 1.2], [0, 0.65, 0.75], #b8503a, MAT_ROOF).flat([0.85, -0.6, 1.75], [2.35, -0.6, 1.75], [0.85, -1.25, 1.2], [2.35, -1.25, 1.2], [0, -0.65, 0.75], #b8503a, MAT_ROOF);
    // the stall
    s.box(stall[0], stall[1], 0, 2.4, 0.9, 0.62, #a87848, MAT_WOOD).box(stall[0] - 1.15, stall[1] - 0.4, 0, 0.09, 0.09, 1.9, #7a5232, MAT_WOOD).box(stall[0] + 1.15, stall[1] - 0.4, 0, 0.09, 0.09, 1.9, #7a5232, MAT_WOOD).box(stall[0] - 1.15, stall[1] + 0.5, 0, 0.09, 0.09, 1.6, #7a5232, MAT_WOOD).box(stall[0] + 1.15, stall[1] + 0.5, 0, 0.09, 0.09, 1.6, #7a5232, MAT_WOOD);
    for (i = 0; i < 8; i++) s.flat([stall[0] - 1.36 + i * 0.34, stall[1] - 0.55, 2.0], [stall[0] - 1.02 + i * 0.34, stall[1] - 0.55, 2.0], [stall[0] - 1.36 + i * 0.34, stall[1] + 0.75, 1.55], [stall[0] - 1.02 + i * 0.34, stall[1] + 0.75, 1.55], [0, 0.33, 0.94], i mod 2 == 0 ? #e0483c : #fff4e0, MAT_PLAIN);
    var fruit = [ #f04030, #f8a820, #70c838, #b050c0 ];
    for (i = 0; i < 44; i++) s.ball(stall[0] - 0.95 + (i mod 11) * 0.19, stall[1] - 0.2 + (i div 11) * 0.17, 0.69, 0.09, 0.09, 0.09, fruit[(i mod 11) div 3], MAT_PLAIN, 8);
    // the smith
    s.box(4.2, -1.5, 0, 0.5, 0.35, 0.42, #6a4a32, MAT_WOOD).box(4.2, -1.5, 0.42, 0.7, 0.28, 0.18, #4c5058, MAT_METAL).tube(4.5, -1.5, 0.53, 0.09, 4.8, -1.5, 0.55, 0.01, #4c5058, MAT_METAL);
    s.box(5.2, -2.3, 0, 1.0, 0.8, 0.7, #8a8680, MAT_STONE).box(5.2, -2.3, 0.7, 0.6, 0.5, 0.06, #ff7a20, MAT_LIGHT).box(5.35, -2.55, 0.7, 0.45, 0.35, 1.5, #8a8680, MAT_STONE, 0.2);
    // the field
    for (i = 0; i < 5; i++) {
        yy = 4.3 + i * 0.72;
        s.box(3.9, yy, -0.05, 5.4, 0.46, 0.16, #6a4226, MAT_PLAIN, 0.5);
        for (k = 0; k < 13; k++) { xx = 1.45 + k * 0.41; if (i mod 2 == 0) s.ball(xx, yy, 0.2, 0.15, 0.15, 0.12, #58b038, MAT_LEAF, 7).ball(xx, yy, 0.26, 0.08, 0.08, 0.07, #a8e070, MAT_LEAF, 6); else s.tube(xx, yy, 0.05, 0.02, xx + 0.02, yy, 0.55, 0.02, #c8a038, MAT_LEAF, 4).ball(xx + 0.02, yy, 0.6, 0.045, 0.045, 0.11, #f0c850, MAT_LEAF, 6); }
    }
    for (i = 0; i < 9; i++) s.box(0.9 + i * 0.75, 7.9, 0, 0.09, 0.09, 0.55, #b98a58, MAT_WOOD).box(1.27 + i * 0.75, 7.9, 0.34, 0.8, 0.04, 0.08, #c89a66, MAT_WOOD);
    // wood to cut
    s.tube(-7.9, 4.2, 0, 0.24, -7.9, 4.2, 0.36, 0.22, #a87848, MAT_WOOD);
    for (i = 0; i < 9; i++) { k = i < 4 ? 0 : (i < 7 ? 1 : 2); xx = [0, 4, 7]; s.tube(-10.1, 5.0 + (i - xx[k]) * 0.34 + k * 0.17, 0.17 + k * 0.29, 0.17, -8.9, 5.0 + (i - xx[k]) * 0.34 + k * 0.17, 0.17 + k * 0.29, 0.17, merge_colour(#9a6c42, #b88858, dice()), MAT_WOOD, 9); }
    // logs round the fire
    for (i = 0; i < 6; i++) s.tube(fire[0] + dcos(i * 60) * 0.45, fire[1] + dsin(i * 60) * 0.45, 0.06, 0.08, fire[0] + dcos(i * 60) * 0.06, fire[1] + dsin(i * 60) * 0.06, 0.5, 0.06, #5a3a24, MAT_WOOD, 8);
    for (i = 0; i < 12; i++) s.rock(fire[0] + dcos(i * 30) * 0.62, fire[1] + dsin(i * 30) * 0.62, 0.06, 0.14, 0.8, #98948c, i);
    for (i = 0; i < 330; i++) {
        xx = between(-15, 13); yy = between(-8, 10);
        if (point_distance(xx, yy * 1.2, -1, 1) < 5.2 || (xx > 0.8 && xx < 7 && yy > 3.7 && yy < 8.2)) continue;
        for (k = 0; k < 6; k++) if (k < array_length(homes) && point_distance(xx, yy, homes[k].hx, homes[k].hy) < 1.9) break;
        if (k < 6) continue;
        if (i mod 3 == 0) s.tube(xx, yy, 0, 0.012, xx, yy, 0.17, 0.012, #3c8a2c, MAT_PLAIN, 4).ball(xx, yy, 0.2, 0.06, 0.06, 0.045, i mod 2 == 0 ? #ffffff : (i mod 9 == 0 ? #ff7aa8 : #ffd83c), MAT_PLAIN, 6);
        else for (k = 0; k < 5; k++) s.tube(xx + between(-0.08, 0.08), yy + between(-0.08, 0.08), 0, 0.022, xx + between(-0.16, 0.16), yy + between(-0.12, 0.12), between(0.14, 0.27), 0.0, #66b03a, MAT_LEAF, 4, false);
    }
    land = keep(s);
    s = new demo_shape();
    var at_x = [-13, -11.8, -6.5, -1.4, 4, 10, 11.6, 11, -13.2, -12.4], at_y = [-5.5, -1.2, -8.2, -8.8, -8.2, -6.6, -1, 5.5, 5.8, 8.6];
    for (i = 0; i < 10; i++) { demo_tree_shape(self, s, at_x[i], at_y[i], between(1, 1.35), [ #4c9a34, #5aa83a, #3f8f3c ], i); array_push(blocks, [at_x[i], at_y[i], 0.4]); }
    for (i = 0; i < 12; i++) demo_tree_shape(self, s, -26 + i * 4.8, between(-17, -12.5), between(1.3, 1.9), [ #3f8a3a, #4c9a34, #37803f ], i + 20);
    woods = keep(s);

    // houses: they look along x
    var roofs = [ #c8503a, #d88a3a, #4a78a8 ], walls = [ #f4e6c8, #f0dcc0, #f6ead8 ];
    house = [];
    for (i = 0; i < 3; i++) {
        s = new demo_shape();
        s.box(0, 0, 0, 2.15, 2.75, 0.3, #98948c, MAT_STONE).box(0, 0, 0.3, 2.05, 2.65, 1.2, walls[i]);
        for (k = -1; k <= 1; k += 2) {
            s.box(1.03, k * 1.28, 0.3, 0.12, 0.14, 1.2, #6a4226, MAT_WOOD).box(-1.03, k * 1.28, 0.3, 0.12, 0.14, 1.2, #6a4226, MAT_WOOD);
            s.facet([-1.02, k * 1.32, 1.5], [1.02, k * 1.32, 1.5], [0, k * 1.32, 2.6], walls[i]);
            s.tube(-1.02, k * 1.35, 1.5, 0.05, 0, k * 1.35, 2.6, 0.05, #6a4226, MAT_WOOD, 5).tube(1.02, k * 1.35, 1.5, 0.05, 0, k * 1.35, 2.6, 0.05, #6a4226, MAT_WOOD, 5).tube(0, k * 1.35, 1.5, 0.05, 0, k * 1.35, 2.6, 0.05, #6a4226, MAT_WOOD, 5);
            s.flat([0, -1.62, 2.74], [0, 1.62, 2.74], [k * 1.36, -1.62, 1.26], [k * 1.36, 1.62, 1.26], [k * 0.74, 0, 0.67], roofs[i], MAT_ROOF).flat([0, -1.62, 2.64], [0, 1.62, 2.64], [k * 1.36, -1.62, 1.16], [k * 1.36, 1.62, 1.16], [-k * 0.74, 0, -0.67], #6a4226, MAT_WOOD);
            s.box(1.05, k * 0.72 + 0.28 * 0, 0.62, 0.06, 0.62, 0.62, #6a4226, MAT_WOOD);
        }
        s.box(1.05, 0, 1.44, 0.1, 2.7, 0.12, #6a4226, MAT_WOOD).box(1.05, 0, 0.02, 0.08, 0.62, 1.12, #7a4a2a, MAT_WOOD).ball(1.11, 0.2, 0.55, 0.035, 0.035, 0.035, #ffcf45, MAT_METAL, 6).box(1.3, 0, 0, 0.4, 0.8, 0.09, #98948c, MAT_STONE);
        s.box(-0.5, 0.75, 1.8, 0.4, 0.4, 1.25, #98948c, MAT_STONE).box(-0.5, 0.75, 3.05, 0.48, 0.48, 0.1, #7a7670, MAT_PLAIN);
        house[i] = keep(s);
    }
    panes = keep(new demo_shape().box(1.07, 0.72, 0.68, 0.07, 0.48, 0.5, #8fc4e8, MAT_METAL).box(1.07, -0.72, 0.68, 0.07, 0.48, 0.5, #8fc4e8, MAT_METAL).box(0, 1.33, 0.75, 0.5, 0.05, 0.5, #8fc4e8, MAT_METAL).box(0, -1.33, 0.75, 0.5, 0.05, 0.5, #8fc4e8, MAT_METAL));
    panes_lit = keep(new demo_shape().box(1.07, 0.72, 0.68, 0.07, 0.48, 0.5, #ffc860, MAT_LIGHT).box(1.07, -0.72, 0.68, 0.07, 0.48, 0.5, #ffc860, MAT_LIGHT).box(0, 1.33, 0.75, 0.5, 0.05, 0.5, #ffc860, MAT_LIGHT).box(0, -1.33, 0.75, 0.5, 0.05, 0.5, #ffc860, MAT_LIGHT));
    s = new demo_shape();
    for (i = -1; i <= 1; i += 2) s.tube(1.115, i * 0.72, 0.68, 0.02, 1.115, i * 0.72, 1.18, 0.02, #6a4226, MAT_WOOD, 5).tube(1.115, i * 0.72 - 0.24, 0.93, 0.02, 1.115, i * 0.72 + 0.24, 0.93, 0.02, #6a4226, MAT_WOOD, 5);
    bars = keep(s);
    // the windmill
    s = new demo_shape();
    s.tube(0, 0, 0, 1.35, 0, 0, 3.6, 0.85, #f2e8d6, MAT_PLAIN, 18).tube(0, 0, 0, 1.42, 0, 0, 0.5, 1.34, #98948c, MAT_STONE, 18).tube(0, 0, 3.6, 1.02, 0, 0, 4.7, 0.05, #a84a3a, MAT_ROOF, 18).box(0, 1.2, 0, 0.7, 0.3, 1.3, #7a4a2a, MAT_WOOD).tube(0, 0.6, 3.5, 0.1, 0, 1.3, 3.5, 0.1, #6a4226, MAT_WOOD, 8);
    mill = keep(s);
    s = new demo_shape();
    for (i = 0; i < 4; i++) {
        var c = dcos(i * 90 + 20), n = dsin(i * 90 + 20), p = function(c, n, a, b) { return [a * c - b * n, 0, a * n + b * c]; };
        s.tube(0, 0, 0, 0.06, c * 2.7, 0, n * 2.7, 0.04, #6a4226, MAT_WOOD, 6).flat(p(c, n, 0.6, 0), p(c, n, 2.6, 0), p(c, n, 0.6, 0.62), p(c, n, 2.6, 0.62), [0, 1, 0], #fff6e4, MAT_LEAF);
    }
    sails = keep(s);

    // the people
    var cloths = [ #3f7fc0, #c8503a, #e0a030, #5aa04a, #a860b0, #d8d0c0, #3a9a98 ], hairs = [ #4a2e1c, #1e1a1c, #c88a3a, #8a4a2a, #d8d4cc ], skins = [ #f2c49c, #e0a878, #a8704c, #f6d2b0 ];
    looks = [];
    for (i = 0; i < 15; i++) looks[i] = demo_person(self, cloths[(i * 3) mod 7], #4a4650, skins[i mod 4], hairs[(i * 2) mod 5], i < 5 ? 1 : (i == 5 || i == 6 ? 0 : (i mod 3 == 0 ? 4 : 0)));
    hammer = keep(new demo_shape().tube(-0.06, 0, 0, 0.025, 0.36, 0, 0, 0.025, #8a6240, MAT_WOOD, 6).box(0.36, 0, -0.1, 0.13, 0.13, 0.24, #70747c, MAT_METAL));
    hoe = keep(new demo_shape().tube(-0.2, 0, 0, 0.022, 0.72, 0, 0, 0.022, #a87848, MAT_WOOD, 6).box(0.72, 0, -0.2, 0.05, 0.18, 0.24, #8a8e96, MAT_METAL));
    bucket = keep(new demo_shape().tube(0, 0, -0.28, 0.09, 0, 0, -0.06, 0.13, #a87848, MAT_WOOD, 10).tube(0, 0, -0.1, 0.135, 0, 0, -0.07, 0.135, #70747c, MAT_METAL, 10));
    ring = keep(demo_ring_shape(0.42, #ffd060));
    var jobs = [
        { places: [[2, 4.0, 2, 5], [3.4, 5.4, 3.4, 6], [5.4, 4.0, 5.4, 5]], tool: 2 }, { places: [[4.4, 5.4, 4.4, 4], [2.6, 6.8, 2.6, 6], [6.0, 5.4, 6, 6]], tool: 2 },
        { places: [[1.2, 6.0, 2.4, 6], [3.9, 6.9, 3.9, 6], [5.6, 6.8, 5.6, 6]], tool: 2 }, { places: [[6.5, 5.0, 5, 5], [4.6, 4.0, 4.6, 5]], tool: 2 }, { places: [[3.0, 4.0, 3, 5], [1.2, 5.2, 2.4, 5.2]], tool: 2 },
        { places: [[4.2, -0.75, 4.2, -1.5]], tool: 1 }, { places: [[3.3, -1.8, 4.2, -1.5], [4.5, -2.6, 5.2, -2.3]], tool: 1 },
        { places: [[-7.1, 4.2, -7.9, 4.2], [-8.3, 5.6, -9.4, 5.6]], tool: 1 }, { places: [[-8.0, 3.3, -7.9, 4.2], [-8.3, 6.4, -9.4, 6.2]], tool: 1 },
        { places: [[1.5, 0.45, 1.6, -0.6], [0.8, -3.3, 1.1, -5]], tool: 3 }, { places: [[0.6, -0.3, 1.6, -0.6], [-4, -3.7, -4, -5]], tool: 3 }, { places: [[2.6, -0.2, 1.6, -0.6], [5.5, -2.0, 6, -4], [6.0, 1.4, 8, 1.6]], tool: 3 },
        { places: [[-4.6, -1.7, -5.6, -0.4], [-6.4, -1.7, -5.6, -0.4]], tool: 0 }, { places: [[-3.6, 0.3, -3, 2], [0, 3.9, 1, 3], [-4.5, 2.6, -3, 3], [-1.8, -1.8, -2, 0]], tool: 0 }, { places: [[-2.4, -1.4, -2, 0], [-4.7, 3.4, -3, 3], [0.6, 2.4, 2, 2]], tool: 0 }
    ];
    people = [];
    for (i = 0; i < 15; i++) {
        k = i mod 6;
        var a = demo_walker({ stage: me, number: i, door: homes[k].door, house: homes[k], inside: false, was_in: 0, pose: 0, hunger: -0.35 * (i mod 5) - 0.3, places: jobs[i].places, tool: jobs[i].tool, spot: 0, effort: 1, bed: 20.9 + (i mod 4) * 0.22, wake: 6 + (i mod 5) * 0.2, stop_work: 16.9 + (i mod 5) * 0.16, size: i > 12 ? 0.78 : 1 }, jobs[i].places[0][0], jobs[i].places[0][1], 0.24);
        a.bt = behavior_tree_create("Villager", a);
        behavior_tree_watch(a.bt);
        people[i] = a;
    }
    chosen = people[9];
    shown = new demo_tree_cards(chosen.bt, { "it rains": SIGN.DROP, "runs home": SIGN.HOME, "it is night": SIGN.NIGHT, "goes home": SIGN.HOME, "sleeps": SIGN.SLEEP, "the work is done": SIGN.FIRE, "goes to the fire": SIGN.RUN, "dances": SIGN.MUSIC,
        "is hungry": SIGN.HEART, "goes to the stall": SIGN.RUN, "eats": SIGN.FOOD, "goes to work": SIGN.RUN, "works": SIGN.WORK }, 1880, 40, 1040, 138);
    buttons = [["Rain", function() { global.demo.stage.rain_left = 6; }], ["Morning", function() { global.demo.stage.hour = 7; }], ["Evening", function() { global.demo.stage.hour = 16.5; }], ["Night", function() { global.demo.stage.hour = 20.8; }]];
    aside = 0.27;
    fov = 30;
    wide = 15;
    middle = [-1, 0, 0];
    look.soft = 3; look.blur = 0.9; look.sharp = 0.5; look.edge = 0.6;
    at = [-1.2, 0.2, 0.4];

    static pick = function(mx, my) {
        var i, p, a, best = undefined, bd = 0.0016;
        for (i = 0; i < array_length(people); i++) {
            a = people[i];
            p = seen_at(a.px, a.py, 0.5);
            if (is_undefined(p)) continue;
            var d = sqr(p[0] - mx) + sqr(p[1] - my);
            if (d < bd) { bd = d; best = a; }
        }
        if (is_undefined(best)) return;
        chosen = best;
        shown.follow(chosen.bt);
        global.demo.held_from_button = true;
    };
    static sky_ = function() {
        var L = look, day = demo_soft((hour - 5.2) / 2) * demo_soft((20.2 - hour) / 2.2), a = clamp((hour - 5.5) / 14, 0, 1) * 180, low = 1 - clamp(dsin(a) * 1.7, 0, 1), dry = 1 - rain * 0.72;
        if (day > 0.03) L.to_sun = [dcos(a) * 0.95, 0.42, 0.16 + dsin(a) * 0.85]; else L.to_sun = [-0.45, 0.35, 0.75];
        var sun = demo_mix([2.6, 2.35, 1.95], [2.9, 1.15, 0.38], low), moon = [0.16, 0.25, 0.48], k = day > 0.03 ? sqrt(day) * dry : (1 - day / 0.03) * dry;
        L.sun = day > 0.03 ? [sun[0] * k, sun[1] * k, sun[2] * k] : [moon[0] * k, moon[1] * k, moon[2] * k];
        L.sky = demo_mix([0.085, 0.12, 0.27], demo_mix([0.42, 0.52, 0.74], [0.42, 0.36, 0.52], low), day);
        L.low = demo_mix([0.03, 0.035, 0.06], [0.22, 0.20, 0.13], day);
        L.far = demo_mix([0.03, 0.05, 0.13], demo_mix([0.66, 0.82, 1.0], [1.2, 0.55, 0.30], low), day);
        if (rain > 0) { L.far = demo_mix(L.far, [0.32 * day + 0.02, 0.37 * day + 0.03, 0.44 * day + 0.06], rain); L.sky = demo_mix(L.sky, [0.34 * day + 0.06, 0.40 * day + 0.08, 0.50 * day + 0.15], rain); }
        L.clear_ = 24 - rain * 6; L.fog = 0.016 + rain * 0.02;
        L.glow = lerp(1.5, 0.45, day);
        return day;
    };
    step = function() {
        var i, a, k, h, c, day;
        hour += 24 / VILLAGE_DAY / 60;
        if (hour >= 24) hour -= 24;
        if (film && abs(hour - 9.2) < 0.006) rain_left = 4.2;
        rain_left = max(0, rain_left - 1 / 60);
        rain = clamp(rain + (rain_left > 0 ? 1 / 45 : -1 / 70), 0, 1);
        day = sky_();
        for (i = 0; i < 6; i++) homes[i].people = 0;
        for (i = 0; i < 15; i++) {
            a = people[i];
            a.pose = 0;
            a.inside = false;
            if (hour > 6 && hour < 16) a.hunger += 1 / 900;
            if (hour < 6) a.hunger = -0.35 * (i mod 5) - 0.3;
            behavior_tree_tick(a.bt, 1 / 60);
            if (a.pose > 0 || a.inside) a.pace = lerp(a.pace, 0, 0.2);
            a.was_in = clamp(a.was_in + (a.inside ? 1 / 14 : -1 / 14), 0, 1);
            if (a.was_in > 0.5) a.house.people++;
        }
        for (i = 0; i < 15; i++) for (k = i + 1; k < 15; k++) {
            a = people[i]; c = people[k];
            h = point_distance(a.px, a.py, c.px, c.py);
            if (h > 0.5 || h < 0.01 || a.was_in > 0 || c.was_in > 0) continue;
            h = (0.5 - h) * 0.1 / h;
            var dx = (c.px - a.px) * h, dy = (c.py - a.py) * h;
            a.px -= dx; a.py -= dy; c.px += dx; c.py += dy;
        }
        // the fire, the windows, the smith
        lamps = [];
        k = demo_soft((hour - 16.6) / 0.8) * (1 - demo_soft((hour - 23) / 3)) * (1 - rain);
        if (k > 0.05) {
            h = k * (1 + 0.15 * dsin(clock * 720) + 0.1 * dsin(clock * 1170));
            array_push(lamps, [fire[0], fire[1], 1.1, 9, 6.5 * h, 2.7 * h, 0.7 * h]);
            repeat (2) if (dice() < k) spark(fire[0] + between(-0.22, 0.22), fire[1] + between(-0.18, 0.18), 0.35, between(-0.2, 0.2), between(-0.1, 0.1), between(1.2, 2.2), between(0.45, 0.85), 0.36, 0.1, #ff8420, 0.42, 1 + dice(0.99));
            if (dice() < 0.25 * k) spark(fire[0], fire[1], 0.9, between(-0.5, 0.5), between(-0.4, 0.4), between(1.2, 2.6), between(1, 2.2), 0.03, 0.015, #ffb050, 1);
        }
        for (i = 0; i < 6; i++) {
            h = homes[i];
            h.glow = lerp(h.glow, (h.people > 0 && day < 0.75) || (h.people > 0 && rain > 0.3) ? 1 : 0, 0.07);
            if (h.glow > 0.05) array_push(lamps, [h.hx + h.fx * 1.9, h.hy + h.fy * 1.9, 1.0, 3.6, 3.0 * h.glow * (1 - day * 0.7), 1.7 * h.glow * (1 - day * 0.7), 0.55 * h.glow * (1 - day * 0.7)]);
            if (h.people > 0 && dice() < 0.10) puff(h.hx - h.fx * 0.5 - h.fy * 0.75, h.hy - h.fy * 0.5 + h.fx * 0.75, 3.2, between(0.05, 0.25), 0, between(0.4, 0.7), between(1.8, 2.8), 0.14, 0.55, merge_colour(#46506a, #e8e8ea, day), 0.42);
        }
        if (array_length(lamps) < 8) { h = 0.6 + 0.2 * dsin(clock * 500); array_push(lamps, [5.2, -2.0, 1.2, 2.6, 2.2 * h, 0.8 * h, 0.2 * h]); }
        // at the anvil the sparks fly
        for (i = 5; i < 7; i++) { a = people[i]; if (a.pose == 2 && frac((clock + i * 0.37) * 1.5) < 1 / 40) repeat (9) spark(4.2, -1.5, 0.64, between(-1.8, 1.8), between(-1.4, 1.8), between(0.8, 2.6), between(0.3, 0.6), 0.028, 0.012, #ffc060, 1, 0, 6); }
        if (rain > 0.05) {
            repeat (round(16 * rain)) spark(between(-15, 12), between(-9, 9), between(5, 9), -0.7, 0, -15, 0.55, 0.022, 0.022, #b8d4f0, 0.5, -1);
            repeat (round(5 * rain)) puff(between(-13, 10), between(-7, 8), 0.04, 0, 0, 0.3, 0.25, 0.03, 0.12, #d8e8f8, 0.5);
        }
        bubbles = [];
        for (i = 0; i < 15; i++) {
            a = people[i];
            k = a == chosen;
            if (a.was_in >= 1) continue;
            array_push(bubbles, [a.px, a.py, 1.32 * a.size, a.sign_now, demo_sign_colour(a.sign_now), (k ? 0.95 : 0.72) * (1 - a.was_in), 1]);
        }
        array_sort(bubbles, function(a, b) { return a[1] < b[1] ? -1 : 1; });
        eye = [at[0] - 2.5 + 4 * dsin(clock * 3), at[1] + 17.5, 12.2];
        a = chosen;
        shown.near = a.was_in > 0.5 ? point_(a.house.hx, a.house.hy, 2.6) : point_(a.px, a.py, 1.5);
    };
    things = function() {
        var one = matrix_build_identity(), i, a, h, m, t, arms;
        put(land, one);
        sway(0.02 + rain * 0.03);
        put(woods, one);
        sway(0);
        for (i = 0; i < 6; i++) {
            h = homes[i];
            m = demo_at(h.hx, h.hy, 0, h.fx, h.fy);
            put(house[h.roof], m);
            put(h.glow > 0.4 ? panes_lit : panes, m);
            put(bars, m);
        }
        put(mill, demo_at(4.2, -10.2, 0));
        put(sails, matrix_multiply([dcos(clock * 50), 0, dsin(clock * 50), 0, 0, 1, 0, 0, -dsin(clock * 50), 0, dcos(clock * 50), 0, 0, 0, 0, 1], demo_at(4.2, -8.85, 3.5)));
        for (i = 0; i < 15; i++) {
            a = people[i];
            if (a.was_in >= 1) continue;
            arms = undefined;
            t = undefined;
            var lift = 0, lean = 0;
            if (a.tool == 3 && a.sign_now == SIGN.WORK) { t = bucket; arms = [6, 14]; }
            switch (a.pose) {
                case 1: arms = [150 + 22 * dsin(clock * 420 + i * 60), 150 + 22 * dsin(clock * 420 + i * 60 + 120)]; lift = abs(dsin(clock * 300 + i * 40)) * 0.16; break;
                case 2:
                    if (a.tool == 1 || a.tool == 2) { var w = frac((clock + i * 0.37) * (a.tool == 1 ? 1.5 : 1.0)), up_ = w < 0.25 ? 30 + 0 * w : lerp(30, 150, demo_soft((w - 0.25) / 0.6)); if (w > 0.85) up_ = lerp(150, 30, (w - 0.85) / 0.15); arms = [up_ * 0.9, up_]; t = a.tool == 1 ? hammer : hoe; lean = 16 - up_ * 0.1; }
                    else if (a.tool == 3) lean = 22 + 8 * dsin(clock * 200);
                    else arms = [70 + 25 * dsin(clock * 260 + i * 70), 95 + 40 * dsin(clock * 330 + i * 50)];
                    break;
                case 3: arms = [6, 105 + 18 * dsin(clock * 500)]; break;
            }
            demo_person_draw(self, looks[i], a, arms, t, lift, lean, a.size * (1 - a.was_in * 0.9));
            if (a == chosen && !shadow_pass) put(ring, demo_at(a.px, a.py, 0.04, 1, 0, 1 + 0.06 * dsin(clock * 300)));
        }
    };
}
