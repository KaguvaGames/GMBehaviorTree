// The demo as a museum at night: the same map, thief, guards and trees as the flat view, drawn in 3D and lit by the guards' torches.
// It only looks at the demo and changes nothing in it, so the self-test's checksums hold for both views. The torches' light and shadows
// are made in shd_bt_museum.
// GMBEHAVIORTREE_SHOW=1 saves it as pictures, 30 for each second, in the folder "show" of the save folder ("quick": only a few).

#macro MUSEUM_MAP 4

function demo_museum() constructor {
    show = os_browser == browser_not_a_browser ? environment_get_variable("GMBEHAVIORTREE_SHOW") : "";
    film = show != "";
    frames = 0;
    length = 16;
    time = 0;
    surfaces = array_create(4, -1);    // picture, two for the glow, how far the walls are
    eye = [20, 30, 22];
    at = [20, 11, 0];
    near = film ? 0 : 0.8;             // 0: the whole museum, 1: close to the thief
    gems = [];
    catches = 0;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_colour();
    format = vertex_format_end();

    static corner = function(b, p, n, colour, solid_part = 1) {
        vertex_position_3d(b, p[0], p[1], p[2]);
        vertex_normal(b, n[0], n[1], n[2]);
        vertex_colour(b, colour, solid_part);
    };
    static face = function(b, p0, p1, p2, p3, n, colour = c_white) {
        corner(b, p0, n, colour); corner(b, p1, n, colour); corner(b, p2, n, colour);
        corner(b, p2, n, colour); corner(b, p1, n, colour); corner(b, p3, n, colour);
    };
    /// A turned shape: rings is a list of [radius, height, colour, light of its own]
    static turned = function(b, ox, oy, rings, sides = 14) {
        for (var i = 0; i < array_length(rings) - 1; i++) {
            var r0 = rings[i], r1 = rings[i + 1], dr = r0[0] - r1[0], dz = r1[1] - r0[1], len = max(0.0001, sqrt(dr * dr + dz * dz));
            for (var k = 0; k < sides; k++) {
                var a0 = k * 360 / sides, a1 = (k + 1) * 360 / sides, q = [];
                for (var j = 0; j < 4; j++) {
                    var a = (j & 1) ? a1 : a0, r = (j > 1) ? r1 : r0;
                    q[j] = [[ox + dcos(a) * r[0], oy + dsin(a) * r[0], r[1]], [dcos(a) * dz / len, dsin(a) * dz / len, dr / len]];
                }
                var c = r0[2], s = 1 - r0[3];
                corner(b, q[0][0], q[0][1], c, s); corner(b, q[1][0], q[1][1], c, s); corner(b, q[2][0], q[2][1], c, s);
                corner(b, q[2][0], q[2][1], c, s); corner(b, q[1][0], q[1][1], c, s); corner(b, q[3][0], q[3][1], c, s);
            }
        }
    };
    static ready = function(build) {
        var b = vertex_create_buffer();
        vertex_begin(b, format);
        build(b);
        vertex_end(b);
        vertex_freeze(b);
        return b;
    };

    building = ready(function(b) {
        var grid = global.demo.grid, h = 1.4, i, j;
        face(b, [0, 0, 0], [DEMO_W, 0, 0], [0, DEMO_H, 0], [DEMO_W, DEMO_H, 0], [0, 0, 1]);
        for (j = 0; j < DEMO_H; j++) for (i = 0; i < DEMO_W; i++) {
            if (grid[j * DEMO_W + i] == 0) continue;
            face(b, [i, j, h], [i + 1, j, h], [i, j + 1, h], [i + 1, j + 1, h], [0, 0, 1]);
            if (j == DEMO_H - 1 || grid[(j + 1) * DEMO_W + i] == 0) face(b, [i, j + 1, h], [i + 1, j + 1, h], [i, j + 1, 0], [i + 1, j + 1, 0], [0, 1, 0]);
            if (j > 0 && grid[(j - 1) * DEMO_W + i] == 0) face(b, [i, j, h], [i + 1, j, h], [i, j, 0], [i + 1, j, 0], [0, -1, 0]);
            if (i == DEMO_W - 1 || grid[j * DEMO_W + i + 1] == 0) face(b, [i + 1, j, h], [i + 1, j + 1, h], [i + 1, j, 0], [i + 1, j + 1, 0], [1, 0, 0]);
            if (i > 0 && grid[j * DEMO_W + i - 1] == 0) face(b, [i, j, h], [i, j + 1, h], [i, j, 0], [i, j + 1, 0], [-1, 0, 0]);
        }
    });
    guard = ready(function(b) {
        var suit = #26345c, skin = #d8a07c, cap = #18203c;
        turned(b, 0, 0, [[0.17, 0.0, #14141c, 0], [0.19, 0.30, suit, 0], [0.25, 0.62, suit, 0], [0.20, 0.76, suit, 0], [0.07, 0.80, skin, 0], [0.14, 0.86, skin, 0], [0.155, 0.95, skin, 0], [0.15, 1.02, cap, 0], [0.21, 1.03, cap, 0], [0.20, 1.10, cap, 0], [0.0, 1.13, cap, 0]]);
        turned(b, 0.27, 0.12, [[0.05, 0.58, #101010, 0], [0.05, 0.70, #ffffff, 1], [0.0, 0.71, #ffffff, 1]], 8);
        turned(b, 0.0, -0.24, [[0.07, 0.34, suit, 0], [0.08, 0.66, suit, 0], [0.0, 0.72, suit, 0]], 8);
        turned(b, 0.14, 0.18, [[0.07, 0.50, suit, 0], [0.08, 0.66, suit, 0], [0.0, 0.72, suit, 0]], 8);
    });
    thief = ready(function(b) {
        var suit = #1c1c26;
        turned(b, 0, 0, [[0.15, 0.0, suit, 0], [0.17, 0.28, suit, 0], [0.21, 0.52, #3cffa0, 0.85], [0.21, 0.57, suit, 0], [0.16, 0.68, suit, 0], [0.13, 0.74, suit, 0], [0.15, 0.80, #3cffa0, 0.85], [0.155, 0.86, suit, 0], [0.12, 0.96, suit, 0], [0.0, 1.0, suit, 0]]);
        turned(b, -0.22, 0.05, [[0.03, 0.25, #7a6242, 0], [0.16, 0.32, #7a6242, 0], [0.17, 0.48, #7a6242, 0], [0.05, 0.60, #7a6242, 0], [0.08, 0.64, #7a6242, 0], [0.0, 0.64, #7a6242, 0]], 10);
    });
    gem = ready(function(b) {
        turned(b, 0, 0, [[0.0, 0.52, #10b890, 0.7], [0.17, 0.70, #30e8c0, 0.6], [0.10, 0.80, #a0fff0, 0.6], [0.0, 0.80, #a0fff0, 0.6]], 6);
    });
    stand = ready(function(b) {
        turned(b, 0, 0, [[0.24, 0.0, #b8b2a4, 0], [0.24, 0.06, #b8b2a4, 0], [0.15, 0.10, #b8b2a4, 0], [0.13, 0.36, #b8b2a4, 0], [0.21, 0.40, #b8b2a4, 0], [0.21, 0.45, #b8b2a4, 0], [0.0, 0.45, #b8b2a4, 0]], 12);
    });
    air = ready(function(b) { face(b, [-7, -7, 0], [7, -7, 0], [-7, 7, 0], [7, 7, 0], [0, 0, 1]); });

    // how far the nearest wall is, four points for each cell
    var mw = DEMO_W * MUSEUM_MAP, mh = DEMO_H * MUSEUM_MAP, grid = global.demo.grid;
    map = buffer_create(mw * mh * 4, buffer_fixed, 1);
    for (var yy = 0; yy < mh; yy++) for (var xx = 0; xx < mw; xx++) {
        var px = (xx + 0.5) / MUSEUM_MAP, py = (yy + 0.5) / MUSEUM_MAP, cx = floor(px), cy = floor(py), best = 4, dx, dy;
        if (grid[cy * DEMO_W + cx] == 1) best = 0;
        else for (var j = max(0, cy - 2); j <= min(DEMO_H - 1, cy + 2); j++) for (var i = max(0, cx - 2); i <= min(DEMO_W - 1, cx + 2); i++) {
            if (grid[j * DEMO_W + i] == 0) continue;
            dx = max(i - px, px - i - 1, 0);
            dy = max(j - py, py - j - 1, 0);
            best = min(best, dx * dx + dy * dy);
        }
        buffer_poke(map, (yy * mw + xx) * 4, buffer_u32, 0xff000000 | (round(min(2, sqrt(best)) * 127.5) * 0x010101));
    }

    static fill_gems = function() {
        var path = global.demo.bot_path;
        gems = [];
        for (var i = 0; i < array_length(path); i++) array_push(gems, { gx: path[i][0] + 0.5, gy: path[i][1] + 0.5, taken: 0 });
        catches = global.demo.catches;
    };
    fill_gems();

    /// Where on the floor a point of the window is, in the demo's own pixels
    static floor_at = function(mx, my) {
        var fx = at[0] - eye[0], fy = at[1] - eye[1], fz = at[2] - eye[2], len = sqrt(fx * fx + fy * fy + fz * fz), t = dtan(22), sx = (mx / room_width * 2 - 1) * t * room_width / room_height, sy = (1 - my / room_height * 2) * t;
        fx /= len; fy /= len; fz /= len;
        // it always looks north and down: right is +x, up is (0, fz, -fy)
        var dx = fx + sx, dy = fy + sy * fz, dz = fz - sy * fy;
        if (dz > -0.01) return [-1000, -1000];
        var k = -eye[2] / dz;
        return [(eye[0] + dx * k) * DEMO_CELL, DEMO_TOP + (eye[1] + dy * k) * DEMO_CELL];
    };
    static canvas = function(i, w, h) {
        if (surface_exists(surfaces[i]) && surface_get_width(surfaces[i]) != w) surface_free(surfaces[i]);
        if (surface_exists(surfaces[i])) return false;
        surfaces[i] = surface_create(w, h);
        return true;
    };
    static mood_light = function(g) {
        switch (demo_mood(g)) {
            case 1: return [1.0, 0.20, 0.14];
            case 2: return [1.0, 0.55, 0.12];
        }
        return [1.0, 0.86, 0.62];
    };
    static draw = function() {
        var D = global.demo, p = D.player, n = array_length(D.guards), i, g, w = film ? 1920 : room_width, h = film ? 1080 : room_height, c;
        if (film) time = frames / 60; else time += min(delta_time / 1000000, 0.1);
        var tx = p.px / DEMO_CELL, ty = (p.py - DEMO_TOP) / DEMO_CELL;
        // the camera
        if (film) near = time < 6 ? clamp((time - 1.2) / 2.3, 0, 1) : clamp((12.4 - time) / 2, 0, 1);
        var k = near * near * (3 - 2 * near), want = [lerp(20, clamp(tx, 7, 33), k), lerp(10.6, clamp(ty, 4, 17.5), k)], pull = (frames == 0 || (film && near < 1)) ? 1 : 0.05;
        if (film && near < 1 && near > 0 && frames > 0) pull = 0.15;
        at[0] = lerp(at[0], want[0], pull);
        at[1] = lerp(at[1], want[1], pull);
        eye = [at[0], at[1] + lerp(11, 6.6, k), lerp(24.5, 10.5, k)];
        // gems: the thief takes them, and puts them back when caught
        if (D.catches != catches) fill_gems();
        var shine = [];
        for (i = 0; i < array_length(gems); i++) {
            g = gems[i];
            if (g.taken == 0 && point_distance(g.gx, g.gy, tx, ty) < 0.6) g.taken = 0.02;
            else if (g.taken > 0) g.taken = min(1, g.taken + 0.04);
            if (g.taken < 1) array_push(shine, [point_distance(g.gx, g.gy, at[0], at[1]), g]);
        }
        array_sort(shine, function(a, b) { return sign(a[0] - b[0]); });
        var gem_u = array_create(16, 0), torch = array_create(32, 0), way = array_create(32, 0), colour = array_create(24, 0), order = [];
        for (i = 0; i < min(3, array_length(shine)); i++) {
            g = shine[i][1];
            gem_u[i * 4] = g.gx; gem_u[i * 4 + 1] = g.gy; gem_u[i * 4 + 2] = 0.65; gem_u[i * 4 + 3] = 1 - g.taken;
        }
        // the thief has a light of their own, so that you find them in the dark
        gem_u[12] = tx; gem_u[13] = ty + 0.2; gem_u[14] = 0.5; gem_u[15] = 0.9;
        for (i = 0; i < n; i++) {
            g = D.guards[i];
            array_push(order, [point_distance(g.px / DEMO_CELL, (g.py - DEMO_TOP) / DEMO_CELL, at[0], at[1]), g]);
        }
        array_sort(order, function(a, b) { return sign(a[0] - b[0]); });
        for (i = 0; i < min(8, n); i++) {
            g = order[i][1];
            c = mood_light(g);
            torch[i * 4] = g.px / DEMO_CELL + g.fx * 0.1; torch[i * 4 + 1] = (g.py - DEMO_TOP) / DEMO_CELL + g.fy * 0.1; torch[i * 4 + 2] = 0.8;
            torch[i * 4 + 3] = n > 20 ? 0.75 : 1.35;
            way[i * 4] = g.fx; way[i * 4 + 1] = g.fy;
            colour[i * 3] = c[0]; colour[i * 3 + 1] = c[1]; colour[i * 3 + 2] = c[2];
        }
        var mw = DEMO_W * MUSEUM_MAP;
        if (canvas(3, mw, DEMO_H * MUSEUM_MAP)) buffer_set_surface(map, surfaces[3], 0);
        var walls = surface_get_texture(surfaces[3]);
        canvas(0, w, h);
        var old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
        // Direct3D and OpenGL draw surfaces the other way round
        var up = os_type == os_windows && os_browser == browser_not_a_browser ? 1 : -1;
        gpu_push_state();
        gpu_set_cullmode(cull_noculling);
        gpu_set_tex_filter(true);
        gpu_set_blendenable(false);
        surface_set_target(surfaces[0]);
        draw_clear(#05060c);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * 44, up * w / h, 0.5, 200));
        matrix_set(matrix_view, matrix_build_lookat(eye[0], eye[1], eye[2], at[0], at[1], at[2], 0, 0, 1));
        matrix_set(matrix_world, matrix_build_identity());
        shader_set(shd_bt_museum);
        var u_kind = shader_get_uniform(shd_bt_museum, "u_kind"), u_tint = shader_get_uniform(shd_bt_museum, "u_tint"), u_torch = shader_get_uniform(shd_bt_museum, "u_torch"), u_way = shader_get_uniform(shd_bt_museum, "u_way");
        shader_set_uniform_f(shader_get_uniform(shd_bt_museum, "u_eye"), eye[0], eye[1], eye[2]);
        shader_set_uniform_f_array(u_torch, torch);
        shader_set_uniform_f_array(u_way, way);
        shader_set_uniform_f_array(shader_get_uniform(shd_bt_museum, "u_colour"), colour);
        shader_set_uniform_f_array(shader_get_uniform(shd_bt_museum, "u_gem"), gem_u);
        shader_set_uniform_f(u_tint, 1, 1, 1);
        shader_set_uniform_f(u_kind, 0, time, 0, 0);
        vertex_submit(building, pr_trianglelist, walls);
        shader_set_uniform_f(u_kind, 1, time, 0, 0);
        for (i = 0; i < array_length(gems); i++) {
            g = gems[i];
            matrix_set(matrix_world, matrix_build(g.gx, g.gy, 0, 0, 0, 0, 1, 1, 1));
            vertex_submit(stand, pr_trianglelist, walls);
            if (g.taken >= 1) continue;
            matrix_set(matrix_world, matrix_build(g.gx, g.gy, g.taken * 0.8 + dsin(time * 120 + i * 50) * 0.04, 0, 0, time * 70 + i * 40, 1 - g.taken, 1 - g.taken, 1));
            vertex_submit(gem, pr_trianglelist, walls);
        }
        if (D.safe == 0 || (D.safe div 6) mod 2 == 0) {
            matrix_set(matrix_world, turn(tx, ty, abs(dsin(D.ticks * 14)) * 0.05, p.fx, p.fy));
            vertex_submit(thief, pr_trianglelist, walls);
        }
        for (i = 0; i < n; i++) {
            g = D.guards[i];
            matrix_set(matrix_world, turn(g.px / DEMO_CELL, (g.py - DEMO_TOP) / DEMO_CELL, abs(dsin(D.ticks * (demo_mood(g) == 1 ? 14 : 8) + i * 40)) * 0.04, g.fx, g.fy));
            vertex_submit(guard, pr_trianglelist, walls);
        }
        // the beams in the air
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext(bm_one, bm_one);
        gpu_set_zwriteenable(false);
        shader_set_uniform_f(u_kind, 2, time, 0, 0);
        for (i = 0; i < n; i++) {
            g = order[n - 1 - i][1];
            c = mood_light(g);
            torch[0] = g.px / DEMO_CELL + g.fx * 0.27; torch[1] = (g.py - DEMO_TOP) / DEMO_CELL + g.fy * 0.27;
            way[0] = g.fx; way[1] = g.fy;
            shader_set_uniform_f_array(u_torch, torch);
            shader_set_uniform_f_array(u_way, way);
            k = n > 20 ? 0.6 : 1;
            shader_set_uniform_f(u_tint, c[0] * k, c[1] * k, c[2] * k);
            matrix_set(matrix_world, matrix_build(torch[0], torch[1], 0.55, 0, 0, 0, 1, 1, 1));
            vertex_submit(air, pr_trianglelist, walls);
        }
        shader_reset();
        gpu_set_ztestenable(false);
        matrix_set(matrix_world, matrix_build_identity());
        surface_reset_target();
        // the glow
        var gw = w div 4, gh = h div 4, u_step = shader_get_uniform(shd_bt_glow, "u_way");
        canvas(1, gw, gh);
        canvas(2, gw, gh);
        gpu_set_blendenable(false);
        for (i = 0; i < 3; i++) {
            surface_set_target(surfaces[i == 1 ? 2 : 1]);
            if (i > 0) { shader_set(shd_bt_glow); shader_set_uniform_f(u_step, i == 1 ? 1.3 / gw : 0, i == 1 ? 0 : 1.3 / gh, i == 1 ? 0.45 : 0); }
            draw_surface_stretched(surfaces[i == 0 ? 0 : (i == 1 ? 1 : 2)], 0, 0, gw, gh);
            if (i > 0) shader_reset();
            surface_reset_target();
        }
        surface_set_target(surfaces[0]);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_inv_src_color, bm_zero, bm_one);
        draw_surface_stretched(surfaces[1], 0, 0, w, h);
        gpu_set_blendmode(bm_normal);
        if (film) {
            // the writing: in the film it belongs to the picture
            matrix_set(matrix_world, matrix_build(0, 0, 0, 0, 0, 0, w / room_width, h / room_height, 1));
            words();
            matrix_set(matrix_world, matrix_build_identity());
        }
        surface_reset_target();
        matrix_set(matrix_view, old[0]);
        matrix_set(matrix_projection, old[1]);
        matrix_set(matrix_world, old[2]);
        gpu_set_blendenable(false);
        draw_surface_stretched(surfaces[0], 0, 0, room_width, room_height);
        gpu_pop_state();
        if (!film) words();
        frames++;
        if (!film) return;
        if (frames mod (show == "quick" ? 60 : 2) == 1) surface_save(surfaces[0], "show/" + string_replace_all(string_format(frames div 2, 4, 0), " ", "0") + ".png");
        if (frames == 700) repeat (50) demo_add_random_guard();
        if (frames >= length * 60) game_end();
    };
    static turn = function(xx, yy, zz, fx, fy) { return [fx, fy, 0, 0, -fy, fx, 0, 0, 0, 0, 1, 0, xx, yy, zz, 1]; };
    /// Where a point of the museum is in the window
    static seen_at = function(xx, yy, zz) {
        var fx = at[0] - eye[0], fy = at[1] - eye[1], fz = at[2] - eye[2], len = sqrt(fx * fx + fy * fy + fz * fz), t = dtan(22), dx = xx - eye[0], dy = yy - eye[1], dz = zz - eye[2];
        fy /= len; fz /= len;
        var deep = dy * fy + dz * fz;
        if (deep < 0.5) return undefined;
        return [(dx / deep / t * room_height / room_width + 1) / 2 * room_width, (1 - (dy * fz - dz * fy) / deep / t) / 2 * room_height];
    };
    /// What each guard near the camera does now, by its tree
    static words = function() {
        static mood_colour = [ #a8c8f0, #ff6a5a, #ffb648, #c8a0ff ];
        var D = global.demo, n = array_length(D.guards), i, g, q, name, half;
        draw_set_font(-1);
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        for (i = 0; i < n; i++) {
            g = D.guards[i];
            if (n > 20 && i != D.selected) continue;
            q = seen_at(g.px / DEMO_CELL, (g.py - DEMO_TOP) / DEMO_CELL, 1.25);
            if (is_undefined(q) || q[1] < DEMO_TOP + 20) continue;
            name = behavior_tree_current_name(g.bt);
            half = string_width(name) / 2 + 6;
            draw_set_alpha(0.6);
            draw_set_colour(c_black);
            draw_roundrect_ext(q[0] - half, q[1] - 20, q[0] + half, q[1] + 1, 6, 6, false);
            draw_set_alpha(1);
            draw_set_colour(mood_colour[demo_mood(g)]);
            draw_text(q[0], q[1], name);
            if (g.shout_time > 0) draw_text_transformed(q[0], q[1] - 18, "!", 2.4, 2.4, 0);
            if (i == D.selected) draw_triangle(q[0] - 6, q[1] + 4, q[0] + 6, q[1] + 4, q[0], q[1] + 11, false);
        }
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        if (!film) return;
        // the tree of the guard that is nearest to the thief
        var best = -1, bd = 1000000, p = D.player;
        for (i = 0; i < n; i++) {
            g = D.guards[i];
            q = point_distance(g.px, g.py, p.px, p.py) - (demo_mood(g) == 1 ? 200 : 0) - (i == D.selected ? 90 : 0);
            if (q < bd) { bd = q; best = i; }
        }
        if (best != D.selected) demo_select(best);
        g = D.guards[D.selected];
        if (frames < 150) return;
        var lx = room_width - 316, tall = behavior_tree_node_count(g.bt) * 18 + 32;
        draw_set_alpha(0.72);
        draw_set_colour(#0c0f18);
        draw_rectangle(lx, 20, room_width - 20, 20 + tall, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_text(lx + 10, 27, "Guard " + string(D.selected + 1) + ": its tree, now");
        behavior_tree_draw_list(g.bt, lx + 10, 48, 18);
        name = string(n) + " guards, each with its own copy of one tree";
        draw_set_alpha(0.6);
        draw_set_colour(c_black);
        draw_roundrect_ext(20, room_height - 48, 36 + string_width(name), room_height - 20, 8, 8, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_text(28, room_height - 43, name);
    };
    static clean = function() {
        var parts = [building, guard, thief, gem, stand, air], i;
        for (i = 0; i < array_length(parts); i++) vertex_delete_buffer(parts[i]);
        vertex_format_delete(format);
        buffer_delete(map);
        for (i = 0; i < 4; i++) if (surface_exists(surfaces[i])) surface_free(surfaces[i]);
    };
}
