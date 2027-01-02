// The demo: guards that patrol, see the player, chase, search and go back to their rounds.
// Their behaviour is datafiles/trees/guard.xml, which Groot2 opens; the actions and conditions it names are below.
// The world is a grid of 32-pixel cells. All movement uses + - * / and sqrt only, so that every platform gets the same
// numbers: the self-test checks that with checksums.

#macro DEMO_W 40
#macro DEMO_H 21
#macro DEMO_CELL 32
#macro DEMO_TOP 48

/// Whether a switch is on: environment GMBEHAVIORTREE_<NAME>=1, the argument -name, name=1 in a browser's address, or the
/// word in an included file demo_switches.txt.
function demo_switch(name) {
    var i, t, f;
    if (os_browser == browser_not_a_browser) if (environment_get_variable("GMBEHAVIORTREE_" + string_upper(name)) != "") return true;
    for (i = 0; i <= parameter_count(); i++) {
        t = parameter_string(i);
        if (t == "-" + name || string_pos(name + "=", t) > 0) return true;
    }
    if (os_browser == browser_not_a_browser && file_exists("demo_switches.txt")) {
        f = file_text_open_read("demo_switches.txt");
        t = file_text_read_string(f);
        file_text_close(f);
        return string_pos(name, t) > 0;
    }
    return false;
}

function demo_map_rows() {
    return [
        "########################################",
        "#........#..........#.........#........#",
        "#........#..........#.........#........#",
        "#...##...#....##....#...###...#...##...#",
        "#...##.......####.........#............#",
        "#............####.........#.......##...#",
        "####.###.#..........#.....#...#........#",
        "#........#..........###.###...####.#####",
        "#........#.....#...............#.......#",
        "#..###...#####.#...............#.......#",
        "#..###.........#....######.....#...#...#",
        "#..............#....#....#.........#...#",
        "######..########....#....#.....#####...#",
        "#...................#....#.............#",
        "#...##..............##..##.......#.....#",
        "#...##.....#####.................#.....#",
        "#..........#...#.....#####.......#..####",
        "#####..#####...#.....#...#...........#.#",
        "#..............#.........#.....##......#",
        "#..............#.....#...#.....##......#",
        "########################################"
    ];
}

/// The rounds of the first seven guards, as [column, row] cells.
function demo_routes() {
    return [
        [[2, 1], [7, 1], [7, 5], [2, 5]],
        [[11, 1], [18, 1], [18, 5], [11, 8]],
        [[22, 1], [28, 2], [27, 5], [22, 5]],
        [[32, 1], [38, 1], [38, 5], [32, 5]],
        [[22, 8], [30, 8], [30, 11], [27, 13]],
        [[2, 13], [18, 13], [18, 18], [2, 18]],
        [[33, 8], [38, 8], [38, 18], [27, 18]]
    ];
}

/// Where the bot player walks, in turn.
function demo_bot_path() {
    return [[2, 19], [8, 15], [13, 11], [12, 4], [6, 2], [3, 8], [10, 13], [19, 16], [27, 15], [35, 11], [36, 3], [27, 3],
            [24, 9], [17, 9], [14, 18], [6, 18]];
}

// ---- the world ------------------------------------------------------------------------------------------------------

/// Makes the map, the player and the first guards. Everything the demo knows is in global.demo.
function demo_world(guards = 7) {
    var rows = demo_map_rows(), i, x0, yy, D;
    if (variable_global_exists("demo") && is_struct(global.demo)) {
        demo_clear_guards();
        if (is_struct(global.demo.stage)) global.demo.stage.clean();
    }
    D = {
        grid: array_create(DEMO_W * DEMO_H, 0), rects: [], fields: array_create(DEMO_W * DEMO_H, undefined), queue: array_create(DEMO_W * DEMO_H, 0),
        guards: [], player: { px: 2.5 * DEMO_CELL, py: DEMO_TOP + 19.5 * DEMO_CELL, fx: 1, fy: 0, bot_i: 0 }, rng: 12345,
        selected: 0, paused: false, step_once: false, show_tree: false, show_list: true, show_log: false, bot: false, catches: 0, shouts: 0,
        safe: 0, tick_us: 0, tick_avg: 0, ticks: 0, fake: undefined, buttons: [], info: "", visits: [0, 0, 0, 0], bot_path: demo_bot_path(),
        held_from_button: false, last_mx: -1, last_my: -1, museum: false, stage: undefined
    };
    global.demo = D;
    for (yy = 0; yy < DEMO_H; yy++) {
        x0 = -1;
        for (i = 0; i <= DEMO_W; i++) {
            var wall = (i < DEMO_W) && string_char_at(rows[yy], i + 1) == "#";
            if (i < DEMO_W) D.grid[yy * DEMO_W + i] = wall ? 1 : 0;
            if (wall && x0 < 0) x0 = i;
            if (!wall && x0 >= 0) {
                array_push(D.rects, [x0 * DEMO_CELL, DEMO_TOP + yy * DEMO_CELL, i * DEMO_CELL - 1, DEMO_TOP + (yy + 1) * DEMO_CELL - 1]);
                x0 = -1;
            }
        }
    }
    var routes = demo_routes();
    for (i = 0; i < min(guards, array_length(routes)); i++) demo_add_guard(routes[i]);
    while (array_length(D.guards) < guards) demo_add_random_guard();
    demo_buttons();
    demo_select(0);
}

/// Removes all guards.
function demo_clear_guards() {
    var gs = global.demo.guards;
    for (var i = 0; i < array_length(gs); i++) {
        behavior_tree_destroy(gs[i].bt);
        instance_destroy(gs[i]);
    }
    global.demo.guards = [];
}

/// A guard on a round of cells. Each guard is an instance; its tree runs the actions with self = the guard.
function demo_add_guard(route) {
    var D = global.demo, n = array_length(D.guards), c = route[0];
    var g = instance_create_depth(0, 0, 0, obj_guard);
    g.index = n;
    g.route = route;
    g.wpi = 1;
    g.px = (c[0] + 0.5) * DEMO_CELL;
    g.py = DEMO_TOP + (c[1] + 0.5) * DEMO_CELL;
    g.fx = 1;
    g.fy = 0;
    g.clue = { px: 0, py: 0 };
    g.spot = { px: 0, py: 0 };
    g.wp = { px: 0, py: 0 };
    g.rng = 1000 + n * 7919;
    g.seeing = false;
    g.shout_time = 0;
    g.look_left = 0;
    g.look_dir = 1;
    g.bt = behavior_tree_create("Guard", g);
    if (is_undefined(g.bt)) show_error("GMBehaviorTree demo: " + behavior_tree_last_error(), true);
    g.key_clue = behavior_tree_blackboard_key(g.bt, "clue");
    if (n == 0) {
        // the same numbers for every copy of the tree: look them up once
        D.node_chase = behavior_tree_find(g.bt, "Chase");
        D.node_search = behavior_tree_find(g.bt, "Search");
        D.node_return = behavior_tree_find(g.bt, "Return");
    }
    array_push(D.guards, g);
    return g;
}

/// A guard with a round of four floor cells picked at random.
function demo_add_random_guard() {
    var D = global.demo, route = [], c, cx, cy;
    while (array_length(route) < 4) {
        cx = 1 + demo_rand(D, DEMO_W - 2);
        cy = 1 + demo_rand(D, DEMO_H - 2);
        c = cy * DEMO_W + cx;
        if (D.grid[c] == 0) array_push(route, [cx, cy]);
    }
    return demo_add_guard(route);
}

/// A whole number from 0 to n - 1, from the generator of o (Park and Miller's: the same on every platform).
function demo_rand(o, n) {
    o.rng = (o.rng * 16807) mod 2147483647;
    return o.rng mod n;
}

/// The cell at a point, -1 outside the map.
function demo_cell(px, py) {
    var cx = floor(px / DEMO_CELL), cy = floor((py - DEMO_TOP) / DEMO_CELL);
    if (cx < 0 || cy < 0 || cx >= DEMO_W || cy >= DEMO_H) return -1;
    return cy * DEMO_W + cx;
}

function demo_wall(px, py) {
    var c = demo_cell(px, py);
    return c < 0 || global.demo.grid[c] == 1;
}

/// Steps from every cell to cell gc, -1 for walls. Made once for each goal cell and kept.
function demo_field(gc) {
    static dx = [0, 1, 0, -1, 1, 1, -1, -1];
    static dy = [-1, 0, 1, 0, -1, 1, 1, -1];
    var D = global.demo, f = D.fields[gc];
    if (!is_undefined(f)) return f;
    var grid = D.grid, q = D.queue, head = 0, tail = 0, c, cx, cy, k, nx, ny, n;
    f = array_create(DEMO_W * DEMO_H, -1);
    f[gc] = 0;
    q[tail] = gc;
    tail++;
    while (head < tail) {
        c = q[head];
        head++;
        cx = c mod DEMO_W;
        cy = c div DEMO_W;
        for (k = 0; k < 8; k++) {
            nx = cx + dx[k];
            ny = cy + dy[k];
            n = ny * DEMO_W + nx;
            if (grid[n] == 1 || f[n] >= 0) continue;
            if (k >= 4 && (grid[cy * DEMO_W + nx] == 1 || grid[ny * DEMO_W + cx] == 1)) continue;
            f[n] = f[c] + 1;
            q[tail] = n;
            tail++;
        }
    }
    D.fields[gc] = f;
    return f;
}

/// Keeps 1/64 of a pixel, rounding the same way everywhere.
function demo_q(v) {
    return floor(v * 64 + 0.5) / 64;
}

/// Moves o (px, py, fx, fy) one step along the shortest way to (tx, ty). 1: there, 0: on the way, -1: can't get there.
function demo_walk(o, tx, ty, speed) {
    static dx = [0, 1, 0, -1, 1, 1, -1, -1];
    static dy = [-1, 0, 1, 0, -1, 1, 1, -1];
    var D = global.demo, grid = D.grid, gc = demo_cell(tx, ty), mc = demo_cell(o.px, o.py), ax = tx, ay = ty;
    if (gc < 0 || grid[gc] == 1 || mc < 0) return -1;
    if (mc != gc) {
        var f = demo_field(gc), best = mc, bd = f[mc], cx = mc mod DEMO_W, cy = mc div DEMO_W, k, nx, ny, n;
        if (bd < 0) return -1;
        for (k = 0; k < 8; k++) {
            nx = cx + dx[k];
            ny = cy + dy[k];
            n = ny * DEMO_W + nx;
            if (grid[n] == 1) continue;
            if (k >= 4 && (grid[cy * DEMO_W + nx] == 1 || grid[ny * DEMO_W + cx] == 1)) continue;
            if (f[n] >= 0 && f[n] < bd) {
                bd = f[n];
                best = n;
            }
        }
        ax = (best mod DEMO_W) * DEMO_CELL + DEMO_CELL / 2;
        ay = DEMO_TOP + (best div DEMO_W) * DEMO_CELL + DEMO_CELL / 2;
    }
    var ddx = ax - o.px, ddy = ay - o.py, d = sqrt(ddx * ddx + ddy * ddy);
    if (d > 0.001) {
        o.fx = ddx / d;
        o.fy = ddy / d;
    }
    if (d <= speed) {
        o.px = ax;
        o.py = ay;
        return (ax == tx && ay == ty) ? 1 : 0;
    }
    o.px = demo_q(o.px + ddx / d * speed);
    o.py = demo_q(o.py + ddy / d * speed);
    return 0;
}

/// Whether nothing solid lies between two points.
function demo_clear(x1, y1, x2, y2) {
    var grid = global.demo.grid, dx = x2 - x1, dy = y2 - y1, n = ceil(sqrt(dx * dx + dy * dy) / 8), k, c;
    for (k = 1; k < n; k++) {
        c = demo_cell(x1 + dx * k / n, y1 + dy * k / n);
        if (c < 0 || grid[c] == 1) return false;
    }
    return true;
}

/// Whether guard g sees the point: in front of it (a cone of about 100 degrees), near enough, nothing in between. Very
/// close, it notices without looking.
function demo_sees(g, px, py) {
    var dx = px - g.px, dy = py - g.py, d2 = dx * dx + dy * dy;
    if (d2 > 220 * 220) return false;
    if (d2 > 30 * 30) {
        if ((dx * g.fx + dy * g.fy) / sqrt(d2) < 0.64) return false;
    }
    return demo_clear(g.px, g.py, px, py);
}

// ---- what the tree can do --------------------------------------------------------------------------------------------

/// The actions and conditions that guard.xml names. Each runs with self = the guard whose tree ticks.
function demo_register_nodes() {
    behavior_tree_register_condition("SeePlayer", function(bt) {
        var p = global.demo.player;
        seeing = global.demo.safe == 0 && demo_sees(self, p.px, p.py);
        if (!seeing) return false;
        clue.px = p.px;
        clue.py = p.py;
        behavior_tree_output(bt, "seen", clue);
        return true;
    }, ["out:seen"]);

    behavior_tree_register_condition("IsSet", function(bt) {
        return !is_undefined(behavior_tree_input(bt, "value"));
    }, ["value"]);

    behavior_tree_register_condition("IsTrue", function(bt) {
        return behavior_tree_input(bt, "value", false) == true;
    }, ["value"]);

    behavior_tree_register_action("Shout", function(bt) {
        // guards nearby that don't see the player themselves go and search where this one saw it
        var c = behavior_tree_input(bt, "clue"), r = behavior_tree_input(bt, "radius", 260), gs = global.demo.guards, i, g, dx, dy;
        if (is_undefined(c)) return BT_FAILURE;
        for (i = 0; i < array_length(gs); i++) {
            g = gs[i];
            if (g.index == index || g.seeing) continue;
            dx = g.px - px;
            dy = g.py - py;
            if (dx * dx + dy * dy > r * r) continue;
            g.clue.px = c.px;
            g.clue.py = c.py;
            behavior_tree_blackboard_set(g.bt, g.key_clue, g.clue);
        }
        shout_time = 45;
        global.demo.shouts++;
        return BT_SUCCESS;
    }, undefined, ["clue", "radius=260"]);

    var move = function(bt) {
        var goal = behavior_tree_input(bt, "goal");
        if (is_undefined(goal)) return BT_FAILURE;
        var r = demo_walk(self, goal.px, goal.py, behavior_tree_input(bt, "speed", 1));
        if (r > 0) return BT_SUCCESS;
        return (r == 0) ? BT_RUNNING : BT_FAILURE;
    };
    behavior_tree_register_stateful("MoveTo", move, move, undefined, ["goal", "speed=1"]);

    behavior_tree_register_action("PickSpot", function(bt) {
        var a = behavior_tree_input(bt, "around"), r = behavior_tree_input(bt, "cells", 4), grid = global.demo.grid, tries, cx, cy, c, ac, f;
        if (is_undefined(a)) return BT_FAILURE;
        ac = demo_cell(a.px, a.py);
        if (ac < 0 || grid[ac] == 1) return BT_FAILURE;
        f = demo_field(ac);
        for (tries = 0; tries < 30; tries++) {
            cx = (ac mod DEMO_W) + demo_rand(self, r * 2 + 1) - r;
            cy = (ac div DEMO_W) + demo_rand(self, r * 2 + 1) - r;
            if (cx < 1 || cy < 1 || cx >= DEMO_W - 1 || cy >= DEMO_H - 1) continue;
            c = cy * DEMO_W + cx;
            if (grid[c] == 1 || f[c] < 0 || f[c] > r + 2) continue;
            spot.px = (cx + 0.5) * DEMO_CELL;
            spot.py = DEMO_TOP + (cy + 0.5) * DEMO_CELL;
            behavior_tree_output(bt, "spot", spot);
            return BT_SUCCESS;
        }
        return BT_FAILURE;
    }, undefined, ["around", "cells=4", "out:spot"]);

    behavior_tree_register_stateful("LookAround", function(bt) {
        look_left = ceil(behavior_tree_input(bt, "msec", 800) * 0.06);
        look_dir = (demo_rand(self, 2) == 0) ? 1 : -1;
        return BT_RUNNING;
    }, function(bt) {
        // turn 3 degrees a step (cos and sin written out: no trigonometry, the same numbers everywhere)
        var c = 0.9986295347545738, s = 0.052335956242943835 * look_dir, nx = fx * c - fy * s, ny = fx * s + fy * c, d = sqrt(nx * nx + ny * ny);
        fx = nx / d;
        fy = ny / d;
        look_left--;
        return (look_left <= 0) ? BT_SUCCESS : BT_RUNNING;
    }, undefined, ["msec=800"]);

    behavior_tree_register_action("Forget", function(bt) {
        behavior_tree_output(bt, "entry", undefined);
        return BT_SUCCESS;
    }, undefined, ["inout:entry"]);

    behavior_tree_register_action("GetWaypoint", function(bt) {
        var c = route[wpi];
        wp.px = (c[0] + 0.5) * DEMO_CELL;
        wp.py = DEMO_TOP + (c[1] + 0.5) * DEMO_CELL;
        behavior_tree_output(bt, "waypoint", wp);
        return BT_SUCCESS;
    }, undefined, ["out:waypoint"]);

    behavior_tree_register_action("NextWaypoint", function(bt) {
        wpi = (wpi + 1) mod array_length(route);
        return BT_SUCCESS;
    });
}

/// Registers the nodes and loads the guards' tree.
function demo_load_trees() {
    demo_register_nodes();
    var ids = behavior_tree_load_file("trees/guard.xml");
    if (is_undefined(ids)) show_error("GMBehaviorTree demo: " + behavior_tree_last_error(), true);
    if (!behavior_tree_check("Guard")) show_error("GMBehaviorTree demo: " + behavior_tree_last_error(), true);
}

// ---- playing ---------------------------------------------------------------------------------------------------------

function demo_begin(shots) {
    demo_load_trees();
    demo_world(7);
    global.demo.shots = shots;
    global.demo.museum = !shots;
    if (demo_film_init()) return;       // films one of the scenes (scr_stage)
    if (os_browser == browser_not_a_browser && environment_get_variable("GMBEHAVIORTREE_SHOW") != "") {
        // the film: the thief walks by themselves
        global.demo.bot = true;
        repeat (60) demo_step();
    }
    if (shots) {
        global.demo.bot = true;
        global.demo.shot_at = 0;
    }
}

/// The buttons along the top: [label, action, is it on?]
function demo_buttons() {
    var D = global.demo, list = [
        ["Museum", function() { global.demo.museum = !global.demo.museum; }, function() { return global.demo.museum; }],
        ["Tree view", function() { global.demo.show_tree = !global.demo.show_tree; }, function() { return global.demo.show_tree; }],
        ["List", function() { global.demo.show_list = !global.demo.show_list; }, function() { return global.demo.show_list; }],
        ["Log", function() { global.demo.show_log = !global.demo.show_log; }, function() { return global.demo.show_log; }],
        ["Pause", function() { global.demo.paused = !global.demo.paused; }, function() { return global.demo.paused; }],
        ["Step", function() { global.demo.paused = true; global.demo.step_once = true; }, undefined],
        ["Next guard", function() { demo_select((global.demo.selected + 1) mod array_length(global.demo.guards)); }, undefined],
        ["+50 guards", function() { repeat (50) demo_add_random_guard(); }, undefined],
        ["Bot player", function() { global.demo.bot = !global.demo.bot; }, function() { return global.demo.bot; }],
        ["More scenes", function() { demo_stage_open("dragon"); }, undefined],
        ["Reset", function() { var b = global.demo.bot, m = global.demo.museum; demo_world(7); global.demo.bot = b; global.demo.museum = m; }, undefined]
    ], i, xx = 8, w;
    D.buttons = [];
    draw_set_font(-1);
    for (i = 0; i < array_length(list); i++) {
        w = max(96, string_width(list[i][0]) + 24);
        array_push(D.buttons, { label: list[i][0], act: list[i][1], on: list[i][2], bx: xx, by: 8, bw: w, bh: 32 });
        xx += w + 6;
    }
}

/// Which button is at a point, -1 if none.
function demo_button_at(px, py) {
    var bs = global.demo.buttons, i, b;
    for (i = 0; i < array_length(bs); i++) {
        b = bs[i];
        if (px >= b.bx && py >= b.by && px < b.bx + b.bw && py < b.by + b.bh) return i;
    }
    return -1;
}

/// Presses a button by its label, through the same way a click goes: what the self-test does.
function demo_press(label) {
    var bs = global.demo.buttons, i;
    for (i = 0; i < array_length(bs); i++) if (bs[i].label == label) {
        global.demo.fake = [bs[i].bx + bs[i].bw / 2, bs[i].by + bs[i].bh / 2];
        demo_step();
        return true;
    }
    return false;
}

/// Makes guard number i the one whose tree is shown, and logs its changes.
function demo_select(i) {
    var D = global.demo, gs = D.guards;
    if (D.selected < array_length(gs)) behavior_tree_log_enable(gs[D.selected].bt, 0);
    D.selected = clamp(i, 0, array_length(gs) - 1);
    behavior_tree_log_enable(gs[D.selected].bt, 400);
}

/// One step of the demo: input, the player, every guard's tree, catching.
function demo_step() {
    if (is_struct(global.demo.stage)) { demo_stage_step(); return; }
    var D = global.demo, p = D.player, mx, my, pressed, held, b, i, g;
    // pointer: the self-test's pretend click, or the mouse / a finger
    if (!is_undefined(D.fake)) {
        mx = D.fake[0];
        my = D.fake[1];
        pressed = true;
        held = false;
        D.fake = undefined;
    } else {
        mx = mouse_x;
        my = mouse_y;
        pressed = mouse_check_button_pressed(mb_left);
        held = mouse_check_button(mb_left);
        if (D.museum && my >= DEMO_TOP && variable_global_exists("museum_view")) {
            // the point of the floor under the mouse
            var spot = global.museum_view.floor_at(mx, my);
            mx = spot[0];
            my = max(DEMO_TOP, spot[1]);
        }
    }
    if (pressed) {
        b = demo_button_at(mx, my);
        D.held_from_button = (b >= 0);
        if (b >= 0) D.buttons[b].act();
        else if (my >= DEMO_TOP) {
            // a guard near the click becomes the one shown
            var best = -1, bd = 28 * 28, dx, dy;
            for (i = 0; i < array_length(D.guards); i++) {
                g = D.guards[i];
                dx = g.px - mx;
                dy = g.py - my;
                if (dx * dx + dy * dy < bd) { bd = dx * dx + dy * dy; best = i; }
            }
            if (best >= 0) {
                demo_select(best);
                D.held_from_button = true;
            }
        }
    }
    if (!held) D.held_from_button = false;
    // keys
    if (keyboard_check_pressed(ord("T"))) D.show_tree = !D.show_tree;
    if (keyboard_check_pressed(ord("L"))) D.show_list = !D.show_list;
    if (keyboard_check_pressed(ord("G"))) D.show_log = !D.show_log;
    if (keyboard_check_pressed(ord("P")) || keyboard_check_pressed(vk_space)) D.paused = !D.paused;
    if (keyboard_check_pressed(ord("N"))) { D.paused = true; D.step_once = true; }
    if (keyboard_check_pressed(vk_tab)) demo_select((D.selected + 1) mod array_length(D.guards));
    if (keyboard_check_pressed(ord("B"))) D.bot = !D.bot;
    if (D.paused && !D.step_once) return;
    D.step_once = false;
    // the player
    if (D.bot) {
        var c = D.bot_path[p.bot_i];
        if (demo_walk(p, (c[0] + 0.5) * DEMO_CELL, DEMO_TOP + (c[1] + 0.5) * DEMO_CELL, 2) != 0) p.bot_i = (p.bot_i + 1) mod array_length(D.bot_path);
    } else {
        var kx = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A")));
        var ky = (keyboard_check(vk_down) || keyboard_check(ord("S"))) - (keyboard_check(vk_up) || keyboard_check(ord("W")));
        if (held && !D.held_from_button && my >= DEMO_TOP) {
            // walk towards the finger or the mouse
            kx = mx - p.px;
            ky = my - p.py;
            if (kx * kx + ky * ky < 9) {
                kx = 0;
                ky = 0;
            }
        }
        var d = sqrt(kx * kx + ky * ky);
        if (d > 0) {
            demo_slide(p, kx / d * 2, ky / d * 2);
            p.fx = kx / d;
            p.fy = ky / d;
        }
    }
    // the guards think
    var t0 = get_timer(), n = array_length(D.guards);
    for (i = 0; i < n; i++) behavior_tree_tick(D.guards[i].bt, 1 / 60);
    D.tick_us = (get_timer() - t0) / max(1, n);
    D.tick_avg = D.tick_avg * 0.95 + D.tick_us * 0.05;
    D.ticks++;
    // what they are doing, and catching
    for (i = 0; i < n; i++) {
        g = D.guards[i];
        if (g.shout_time > 0) g.shout_time--;
        D.visits[demo_mood(g)]++;
        var ddx = g.px - p.px, ddy = g.py - p.py;
        if (D.safe == 0 && ddx * ddx + ddy * ddy < 14 * 14) {
            // caught: back to the start, and for two seconds nobody sees the player
            D.catches++;
            D.safe = 120;
            p.px = 2.5 * DEMO_CELL;
            p.py = DEMO_TOP + 19.5 * DEMO_CELL;
            p.bot_i = 0;
        }
    }
    if (D.safe > 0) D.safe--;
}

/// Moves the player, sliding along walls.
function demo_slide(p, dx, dy) {
    var r = 9;
    if (!demo_wall(p.px + dx + sign(dx) * r, p.py - r) && !demo_wall(p.px + dx + sign(dx) * r, p.py + r)) p.px = demo_q(p.px + dx);
    if (!demo_wall(p.px - r, p.py + dy + sign(dy) * r) && !demo_wall(p.px + r, p.py + dy + sign(dy) * r)) p.py = demo_q(p.py + dy);
}

/// 0 patrol, 1 chase, 2 search, 3 going back to the round.
function demo_mood(g) {
    var D = global.demo, st = g.bt.status;
    if (st[D.node_chase] == BT_RUNNING || st[D.node_chase] == BT_SUCCESS) return 1;
    if (st[D.node_search] == BT_RUNNING) return 2;
    if (st[D.node_return] == BT_RUNNING) return 3;
    return 0;
}

// ---- drawing --------------------------------------------------------------------------------------------------------

function demo_draw() {
    static mood_colour = [ #4a90d9, #e04848, #f0a030, #a070e0 ];
    var D = global.demo, i, r, g, p = D.player, n = array_length(D.guards);
    if (is_struct(D.stage)) { demo_stage_draw(); return; }
    if (D.museum) {
        if (!variable_global_exists("museum_view")) global.museum_view = new demo_museum();
        global.museum_view.draw();
        if (global.museum_view.film) return;
        demo_draw_panels();
        return;
    }
    draw_set_font(-1);
    draw_clear(#2b3038);
    draw_set_colour(#3b414c);
    draw_rectangle(0, DEMO_TOP, room_width, room_height, false);
    draw_set_colour(#151820);
    for (i = 0; i < array_length(D.rects); i++) {
        r = D.rects[i];
        draw_rectangle(r[0], r[1], r[2], r[3], false);
    }
    // what the guards see
    var c = 0.6427876, s = 0.7660444;  // cos and sin of 50 degrees
    draw_set_alpha(n > 60 ? 0.06 : 0.13);
    for (i = 0; i < n; i++) {
        g = D.guards[i];
        draw_set_colour(g.seeing ? c_red : c_yellow);
        draw_triangle(g.px, g.py, g.px + (g.fx * c - g.fy * s) * 220, g.py + (g.fx * s + g.fy * c) * 220,
            g.px + (g.fx * c + g.fy * s) * 220, g.py + (-g.fx * s + g.fy * c) * 220, false);
    }
    draw_set_alpha(1);
    for (i = 0; i < n; i++) {
        g = D.guards[i];
        draw_set_colour(mood_colour[demo_mood(g)]);
        draw_circle(g.px, g.py, 9, false);
        draw_set_colour(c_white);
        draw_line_width(g.px, g.py, g.px + g.fx * 13, g.py + g.fy * 13, 2);
        if (g.shout_time > 0) {
            draw_set_halign(fa_center);
            draw_text(g.px, g.py - 30, "!");
            draw_set_halign(fa_left);
        }
    }
    // the player
    draw_set_colour((D.safe > 0 && (D.safe div 6) mod 2 == 0) ? c_white : #50d070);
    draw_circle(p.px, p.py, 9, false);
    // the guard whose tree is shown
    if (D.selected < n) {
        g = D.guards[D.selected];
        draw_set_colour(c_white);
        draw_circle(g.px, g.py, 14, true);
        draw_set_halign(fa_center);
        var cur = behavior_tree_current_name(g.bt);
        draw_text(g.px, g.py - 26 - (g.shout_time > 0 ? 14 : 0), cur);
        draw_set_halign(fa_left);
    }
    demo_draw_panels();
}

/// The tree, the log, the buttons and the numbers: the same in both views
function demo_draw_panels() {
    var D = global.demo, n = array_length(D.guards), i;
    draw_set_font(-1);
    if (D.selected < n) {
        var bt = D.guards[D.selected].bt;
        if (D.show_tree) {
            draw_set_alpha(0.88);
            draw_set_colour(#181b22);
            draw_rectangle(0, DEMO_TOP, room_width, room_height, false);
            draw_set_alpha(1);
            behavior_tree_draw_fit(bt, 12, DEMO_TOP + 16, room_width - 24, room_height - DEMO_TOP - 60);
        } else if (D.show_list) {
            var h = behavior_tree_node_count(bt) * 18 + 32, lx = room_width - 360;
            draw_set_alpha(0.85);
            draw_set_colour(#181b22);
            draw_rectangle(lx, DEMO_TOP + 8, room_width - 8, DEMO_TOP + 8 + h, false);
            draw_set_alpha(1);
            draw_set_colour(c_white);
            draw_text(lx + 10, DEMO_TOP + 14, "Guard " + string(D.selected + 1) + " - tree '" + behavior_tree_name(bt) + "'");
            behavior_tree_draw_list(bt, lx + 10, DEMO_TOP + 34, 18);
        }
        if (D.show_log) {
            var lines = 14, lh = string_height("Mg") + 2;
            draw_set_alpha(0.85);
            draw_set_colour(#181b22);
            draw_rectangle(8, room_height - 40 - lines * lh - 16, 470, room_height - 40, false);
            draw_set_alpha(1);
            behavior_tree_draw_log(bt, 16, room_height - 40 - lines * lh - 8, lines);
        }
    }
    // the bar at the top
    for (i = 0; i < array_length(D.buttons); i++) {
        var b = D.buttons[i], on = !is_undefined(b.on) && b.on();
        draw_set_colour(on ? #4f7ec9 : #474e5c);
        draw_roundrect_ext(b.bx, b.by, b.bx + b.bw, b.by + b.bh, 8, 8, false);
        draw_set_colour(c_white);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text(b.bx + b.bw / 2, b.by + b.bh / 2, b.label);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    // what is going on
    var info = string(n) + " guards   " + string_format(D.tick_avg, 1, 1) + " us a tree   " + string(fps) + " fps   caught " + string(D.catches)
        + (D.paused ? "   PAUSED" : "");
    draw_set_alpha(0.7);
    draw_set_colour(#181b22);
    draw_rectangle(8, room_height - 30, 16 + string_width(info), room_height - 8, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_text(12, room_height - 28, info);
}
