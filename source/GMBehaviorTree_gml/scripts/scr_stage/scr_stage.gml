// The demo's 3D scenes: what they share. Each scene (scr_stage_dragon, scr_stage_village, scr_stage_boss, scr_stage_herd) is a
// demo_stage of its own. All shapes are made here in code; the light is in shd_bt_stage, the glow in shd_bt_post.
// x goes right, y towards the camera, z up. One unit is about the height of a person.
//
// GMBEHAVIORTREE_STAGE=dragon|village|boss|herd|museum saves a scene as pictures, 60 for each second, in the save folder
// (gmbehaviortree_show_<name>); _FROM and _LONG: seconds, _STILLS: only these seconds ("1,2.5"), _WIDE: points it is drawn with.

// what a thing is made of: the alpha of its colour
#macro MAT_PLAIN 255
#macro MAT_LIGHT 250
#macro MAT_GRASS 245
#macro MAT_STONE 240
#macro MAT_WOOD 235
#macro MAT_ROOF 230
#macro MAT_WATER 225
#macro MAT_PATH 220
#macro MAT_LAVA 215
#macro MAT_LEAF 210
#macro MAT_METAL 205

// the signs on the cards (shd_bt_card)
enum SIGN { THEN, ELSE, EYE, EAR, SLEEP, SEARCH, RUN, STRIKE, HOME, HEART, FOOD, FIRE, NIGHT, DAY, WORK, MUSIC, DROP, ALARM, BURST, TREASURE, THROW }

/// A shape made of boxes, balls and tubes
function demo_shape() constructor {
    static format = undefined;
    if (is_undefined(format)) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_colour();
        format = vertex_format_end();
    }
    b = vertex_create_buffer();
    vertex_begin(b, format);

    static dot_ = function(px, py, pz, nx, ny, nz, colour, mat) {
        vertex_position_3d(b, px, py, pz);
        vertex_normal(b, nx, ny, nz);
        vertex_colour(b, colour, mat / 255);
    };
    /// Four corners, in the order of a Z
    static flat = function(a, c, d, e, n, colour, mat = MAT_PLAIN) {
        dot_(a[0], a[1], a[2], n[0], n[1], n[2], colour, mat); dot_(c[0], c[1], c[2], n[0], n[1], n[2], colour, mat); dot_(d[0], d[1], d[2], n[0], n[1], n[2], colour, mat);
        dot_(d[0], d[1], d[2], n[0], n[1], n[2], colour, mat); dot_(c[0], c[1], c[2], n[0], n[1], n[2], colour, mat); dot_(e[0], e[1], e[2], n[0], n[1], n[2], colour, mat);
        return self;
    };
    /// A box from its middle on the floor. thin: how much smaller its top is
    static box = function(xx, yy, z0, w, d, h, colour, mat = MAT_PLAIN, thin = 0) {
        var x0 = xx - w / 2, x1 = xx + w / 2, y0 = yy - d / 2, y1 = yy + d / 2, z1 = z0 + h, t = thin * min(w, d) / 2, u0 = x0 + t, u1 = x1 - t, v0 = y0 + t, v1 = y1 - t;
        flat([u0, v0, z1], [u1, v0, z1], [u0, v1, z1], [u1, v1, z1], [0, 0, 1], colour, mat);
        flat([u0, v1, z1], [u1, v1, z1], [x0, y1, z0], [x1, y1, z0], [0, 1, 0], colour, mat);
        flat([u0, v0, z1], [u1, v0, z1], [x0, y0, z0], [x1, y0, z0], [0, -1, 0], colour, mat);
        flat([u1, v0, z1], [u1, v1, z1], [x1, y0, z0], [x1, y1, z0], [1, 0, 0], colour, mat);
        flat([u0, v0, z1], [u0, v1, z1], [x0, y0, z0], [x0, y1, z0], [-1, 0, 0], colour, mat);
        return self;
    };
    static ball = function(xx, yy, zz, rx, ry, rz, colour, mat = MAT_PLAIN, sides = 14) {
        var rows = max(4, sides div 2), i, j, k, p = [];
        for (j = 0; j <= rows; j++) for (i = 0; i <= sides; i++) {
            var a = i * 360 / sides, e = -90 + j * 180 / rows, cx = dcos(a) * dcos(e), cy = dsin(a) * dcos(e), cz = dsin(e), nx = cx / rx, ny = cy / ry, nz = cz / rz, l = sqrt(nx * nx + ny * ny + nz * nz);
            p[j * (sides + 1) + i] = [xx + cx * rx, yy + cy * ry, zz + cz * rz, nx / l, ny / l, nz / l];
        }
        for (j = 0; j < rows; j++) for (i = 0; i < sides; i++) {
            k = j * (sides + 1) + i;
            net(p[k], p[k + 1], p[k + sides + 1], p[k + sides + 2], colour, mat);
        }
        return self;
    };
    static net = function(a, c, d, e, colour, mat) {
        dot_(a[0], a[1], a[2], a[3], a[4], a[5], colour, mat); dot_(c[0], c[1], c[2], c[3], c[4], c[5], colour, mat); dot_(d[0], d[1], d[2], d[3], d[4], d[5], colour, mat);
        dot_(d[0], d[1], d[2], d[3], d[4], d[5], colour, mat); dot_(c[0], c[1], c[2], c[3], c[4], c[5], colour, mat); dot_(e[0], e[1], e[2], e[3], e[4], e[5], colour, mat);
    };
    /// From one point to another, with a radius at each end
    static tube = function(x0, y0, z0, r0, x1, y1, z1, r1, colour, mat = MAT_PLAIN, sides = 12, closed = true) {
        var dx = x1 - x0, dy = y1 - y0, dz = z1 - z0, l = max(0.0001, sqrt(dx * dx + dy * dy + dz * dz)), ux, uy, uz, vx, vy, vz, i, q = [], s = (r0 - r1) / l;
        dx /= l; dy /= l; dz /= l;
        if (abs(dz) < 0.9) { ux = -dy; uy = dx; uz = 0; } else { ux = 1; uy = 0; uz = -dx / dz; }
        l = sqrt(ux * ux + uy * uy + uz * uz);
        ux /= l; uy /= l; uz /= l;
        vx = dy * uz - dz * uy; vy = dz * ux - dx * uz; vz = dx * uy - dy * ux;
        for (i = 0; i <= sides; i++) {
            var c = dcos(i * 360 / sides), n = dsin(i * 360 / sides), ox = ux * c + vx * n, oy = uy * c + vy * n, oz = uz * c + vz * n, k = 1 / sqrt(1 + s * s);
            q[i * 2] = [x0 + ox * r0, y0 + oy * r0, z0 + oz * r0, (ox + dx * s) * k, (oy + dy * s) * k, (oz + dz * s) * k];
            q[i * 2 + 1] = [x1 + ox * r1, y1 + oy * r1, z1 + oz * r1, (ox + dx * s) * k, (oy + dy * s) * k, (oz + dz * s) * k];
        }
        for (i = 0; i < sides; i++) {
            net(q[i * 2], q[i * 2 + 2], q[i * 2 + 1], q[i * 2 + 3], colour, mat);
            if (!closed) continue;
            var a = q[i * 2 + 1], e = q[i * 2 + 3], w = q[i * 2], y_ = q[i * 2 + 2];
            dot_(x1, y1, z1, dx, dy, dz, colour, mat); dot_(a[0], a[1], a[2], dx, dy, dz, colour, mat); dot_(e[0], e[1], e[2], dx, dy, dz, colour, mat);
            dot_(x0, y0, z0, -dx, -dy, -dz, colour, mat); dot_(w[0], w[1], w[2], -dx, -dy, -dz, colour, mat); dot_(y_[0], y_[1], y_[2], -dx, -dy, -dz, colour, mat);
        }
        return self;
    };
    /// A rough stone
    static rock = function(xx, yy, zz, r, tall, colour, seed, mat = MAT_PLAIN) {
        var i, j, k, sides = 7, p = [];
        for (j = 0; j <= 4; j++) for (i = 0; i <= sides; i++) {
            var a = (i mod sides) * 360 / sides + j * 20, e = -90 + j * 45, w = 0.78 + 0.34 * frac(abs(sin((i mod sides) * 12.9 + j * 78.2 + seed * 3.7)) * 437.5);
            p[j * (sides + 1) + i] = [xx + dcos(a) * dcos(e) * r * w, yy + dsin(a) * dcos(e) * r * w, zz + dsin(e) * r * tall * (j == 4 ? 0.9 : w)];
        }
        for (j = 0; j < 4; j++) for (i = 0; i < sides; i++) {
            k = j * (sides + 1) + i;
            facet(p[k], p[k + 1], p[k + sides + 1], colour, mat);
            facet(p[k + sides + 1], p[k + 1], p[k + sides + 2], colour, mat);
        }
        return self;
    };
    static facet = function(a, c, d, colour, mat = MAT_PLAIN) {
        var ax = c[0] - a[0], ay = c[1] - a[1], az = c[2] - a[2], bx = d[0] - a[0], by = d[1] - a[1], bz = d[2] - a[2], nx = ay * bz - az * by, ny = az * bx - ax * bz, nz = ax * by - ay * bx, l = sqrt(nx * nx + ny * ny + nz * nz);
        if (l < 0.000001) return self;
        nx /= l; ny /= l; nz /= l;
        dot_(a[0], a[1], a[2], nx, ny, nz, colour, mat); dot_(c[0], c[1], c[2], nx, ny, nz, colour, mat); dot_(d[0], d[1], d[2], nx, ny, nz, colour, mat);
        return self;
    };
    static done = function() {
        vertex_end(b);
        vertex_freeze(b);
        return b;
    };
}

// ---- where things are: x axis = where it looks ---------------------------------------------------------------------

/// At a place, looking along (fx, fy), this big
function demo_at(xx, yy, zz, fx = 1, fy = 0, size = 1, sy = undefined, sz = undefined) {
    if (is_undefined(sy)) sy = size;
    if (is_undefined(sz)) sz = size;
    return [fx * size, fy * size, 0, 0, -fy * sy, fx * sy, 0, 0, 0, 0, sz, 0, xx, yy, zz, 1];
}
/// A joint at a place: turned in its own up-and-forward plane (pitch, up is more), then sideways (yaw) and around itself (roll)
function demo_joint(xx, yy, zz, pitch, yaw = 0, roll = 0, size = 1) {
    var cp = dcos(pitch), sp = dsin(pitch), cy = dcos(yaw), sy = dsin(yaw), cr = dcos(roll), sr = dsin(roll);
    var ax = cp * cy, ay = cp * sy, az = sp, bx = -sy, by = cy, bz = 0, ux = -sp * cy, uy = -sp * sy, uz = cp;
    return [ax * size, ay * size, az * size, 0, (bx * cr + ux * sr) * size, (by * cr + uy * sr) * size, (bz * cr + uz * sr) * size, 0,
        (ux * cr - bx * sr) * size, (uy * cr - by * sr) * size, (uz * cr - bz * sr) * size, 0, xx, yy, zz, 1];
}
/// The x axis from one point to another, as long as the way
function demo_between(x0, y0, z0, x1, y1, z1, thick = 1) {
    var dx = x1 - x0, dy = y1 - y0, dz = z1 - z0, l = max(0.0001, sqrt(dx * dx + dy * dy + dz * dz)), h = max(0.0001, sqrt(dx * dx + dy * dy)), sx = -dy / h, sy = dx / h;
    var ux = -dz * dx / (l * h), uy = -dz * dy / (l * h), uz = h / l;
    return [dx, dy, dz, 0, sx * thick, sy * thick, 0, 0, ux * thick, uy * thick, uz * thick, 0, x0, y0, z0, 1];
}
function demo_mix(a, b, k) { return [lerp(a[0], b[0], k), lerp(a[1], b[1], k), lerp(a[2], b[2], k)]; }
function demo_soft(k) { k = clamp(k, 0, 1); return k * k * (3 - 2 * k); }

// ---- a scene ----------------------------------------------------------------------------------------------------------

function demo_stage() constructor {
    key = "";
    title = "";
    hint = "";
    clock = 0;              // seconds of the scene
    left = 0;               // real time that is not played yet
    frames = 0;
    film = false;
    eye = [0, 14, 11];
    at = [0, 0, 0];
    fov = 34;
    aside = 0;              // how far the picture moves to the left, for the tree on the right
    look = { to_sun: [0.5, 0.3, 0.8], soft: 2.5, sun: [2, 1.9, 1.7], sky: [0.35, 0.45, 0.65], low: [0.2, 0.18, 0.15], far: [0.5, 0.6, 0.7], clear_: 30, fog: 0.02, glow: 1, blur: 0.8, sharp: 0.5, edge: 0.6, flash: [1, 1, 1, 0] };
    lamps = [];             // [x, y, z, how far, red, green, blue]
    middle = [0, 0, 0];
    wide = 16;              // what the sun's shadows cover
    meshes = [];
    surfaces = array_create(6, -1);
    sparks = [];
    smoke = [];
    bubbles = [];           // [x, y, z, sign, colour, size, how visible]
    rng = 4711;
    shown = undefined;      // the tree on the right
    ends = undefined;       // the height where a thread goes from the tree to its owner
    bot = false;            // it plays by itself
    used = 0;               // how long ago somebody played
    buttons = [];
    shake = 0;
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_custom(vertex_type_float3, vertex_usage_texcoord);
    spark_format = vertex_format_end();
    spark_buffer = vertex_create_buffer();

    static keep = function(shape) {
        var b = shape.done();
        array_push(meshes, b);
        return b;
    };
    static dice = function(n = 1) {
        rng = (rng * 16807) mod 2147483647;
        return rng / 2147483647 * n;
    };
    static between = function(a, b) { return a + dice(b - a); };

    // ---- particles: [x, y, z, speed x, y, z, seconds to live, size, grows to, colour, strength, kind, falls, age]
    static spark = function(xx, yy, zz, vx, vy, vz, life, size, grow, colour, strength = 1, kind = 0, falls = 0) {
        if (array_length(sparks) > 1400) return;
        array_push(sparks, [xx, yy, zz, vx, vy, vz, life, size, grow, colour, strength, kind, falls, 0]);
    };
    static puff = function(xx, yy, zz, vx, vy, vz, life, size, grow, colour, strength = 0.5) {
        if (array_length(smoke) > 500) return;
        array_push(smoke, [xx, yy, zz, vx, vy, vz, life, size, grow, colour, strength, 1 + dice(0.99), 0, 0]);
    };
    static move_sparks = function(list, dt) {
        var i, s, n = 0;
        for (i = 0; i < array_length(list); i++) {
            s = list[i];
            s[13] += dt;
            if (s[13] >= s[6]) continue;
            s[5] -= s[12] * dt;
            s[0] += s[3] * dt; s[1] += s[4] * dt; s[2] += s[5] * dt;
            if (s[2] < 0.03 && s[12] > 0) { s[2] = 0.03; s[5] *= -0.35; s[3] *= 0.6; s[4] *= 0.6; }
            list[n] = s;
            n++;
        }
        array_resize(list, n);
    };
    static draw_sparks = function(list, fire) {
        var n = array_length(list), i, s, k, r, a, c, rx, ry, rz, ux, uy, uz, st;
        if (n == 0) return;
        vertex_begin(spark_buffer, spark_format);
        for (i = 0; i < n; i++) {
            s = list[i];
            k = s[13] / s[6];
            r = lerp(s[7], s[8], sqrt(k));
            a = s[10] * min(1, k * 8) * (1 - k);
            c = s[9];
            if (fire && s[11] >= 1) c = k < 0.3 ? merge_colour(#fff0b0, c, k / 0.3) : merge_colour(c, #a01c04, (k - 0.3) / 0.7);
            st = 0;
            if (s[11] == -1) {
                // a streak along its way
                var l = 0.05;
                rx = vx_[0] * r * 0.5; ry = vx_[1] * r * 0.5; rz = vx_[2] * r * 0.5;
                ux = s[3] * l; uy = s[4] * l; uz = s[5] * l;
            } else {
                rx = vx_[0] * r; ry = vx_[1] * r; rz = vx_[2] * r;
                ux = vy_[0] * r; uy = vy_[1] * r; uz = vy_[2] * r;
                st = s[11];
            }
            corner(s[0] - rx + ux, s[1] - ry + uy, s[2] - rz + uz, c, a, 0, 0, st); corner(s[0] + rx + ux, s[1] + ry + uy, s[2] + rz + uz, c, a, 1, 0, st); corner(s[0] - rx - ux, s[1] - ry - uy, s[2] - rz - uz, c, a, 0, 1, st);
            corner(s[0] - rx - ux, s[1] - ry - uy, s[2] - rz - uz, c, a, 0, 1, st); corner(s[0] + rx + ux, s[1] + ry + uy, s[2] + rz + uz, c, a, 1, 0, st); corner(s[0] + rx - ux, s[1] + ry - uy, s[2] + rz - uz, c, a, 1, 1, st);
        }
        vertex_end(spark_buffer);
        shader_set(shd_bt_spark);
        if (fire) gpu_set_blendmode_ext(bm_src_alpha, bm_one); else gpu_set_blendmode(bm_normal);
        vertex_submit(spark_buffer, pr_trianglelist, -1);
        shader_reset();
        gpu_set_blendmode(bm_normal);
    };
    static corner = function(xx, yy, zz, c, a, u, v, kind) {
        vertex_position_3d(spark_buffer, xx, yy, zz);
        vertex_colour(spark_buffer, c, a);
        vertex_float3(spark_buffer, u, v, kind);
    };

    // ---- drawing
    vx_ = [1, 0, 0];        // the camera's right and up
    vy_ = [0, 0, 1];
    vf_ = [0, -1, 0];
    shadow_pass = false;
    texture = -1;
    u_ = {};
    static put = function(mesh, where) {
        matrix_set(matrix_world, where);
        vertex_submit(mesh, pr_trianglelist, texture);
    };
    static tint = function(colour, k) {
        if (!shadow_pass) shader_set_uniform_f(u_.tint, sqr(colour_get_red(colour) / 255), sqr(colour_get_green(colour) / 255), sqr(colour_get_blue(colour) / 255), k);
    };
    static sway = function(k) { shader_set_uniform_f(u_.mode, shadow_pass ? 1 : 0, up, clock, k); };
    static canvas = function(i, w, h) {
        if (surface_exists(surfaces[i]) && surface_get_width(surfaces[i]) != w) surface_free(surfaces[i]);
        if (!surface_exists(surfaces[i])) surfaces[i] = surface_create(w, h);
        return surfaces[i];
    };
    up = os_type == os_windows && os_browser == browser_not_a_browser ? 1 : -1;     // Direct3D and OpenGL draw surfaces the other way round
    things = function() {};         // draws the scene, twice: for the shadows and for the picture
    over = function(k) {};          // what goes over the picture

    static camera = function(w, h) {
        var fx = at[0] - eye[0], fy = at[1] - eye[1], fz = at[2] - eye[2], l = sqrt(fx * fx + fy * fy + fz * fz), rl;
        fx /= l; fy /= l; fz /= l;
        rl = sqrt(fx * fx + fy * fy);
        vf_ = [fx, fy, fz];
        vx_ = [-fy / rl, fx / rl, 0];
        vy_ = [-fz * fx / rl, -fz * fy / rl, rl];
        wide_by_high = w / h;
    };
    wide_by_high = 16 / 9;
    /// Where a point of the scene is in the picture, 0 to 1, and how far
    static seen_at = function(xx, yy, zz) {
        var dx = xx - eye[0], dy = yy - eye[1], dz = zz - eye[2], deep = dx * vf_[0] + dy * vf_[1] + dz * vf_[2], t = dtan(fov / 2);
        if (deep < 0.5) return undefined;
        return [((dx * vx_[0] + dy * vx_[1] + dz * vx_[2]) / deep / t / wide_by_high - aside + 1) / 2, (1 - (dx * vy_[0] + dy * vy_[1] + dz * vy_[2]) / deep / t) / 2, deep];
    };
    /// The point of the floor under a point of the picture, 0 to 1
    static floor_at = function(px, py) {
        var t = dtan(fov / 2), sx = (px * 2 - 1 + aside) * t * wide_by_high, sy = (1 - py * 2) * t;
        var dx = vf_[0] + vx_[0] * sx + vy_[0] * sy, dy = vf_[1] + vx_[1] * sx + vy_[1] * sy, dz = vf_[2] + vx_[2] * sx + vy_[2] * sy;
        if (dz > -0.02) return undefined;
        return [eye[0] - dx / dz * eye[2], eye[1] - dy / dz * eye[2]];
    };
    /// The same for the next picture, when the camera has just moved
    static point_ = function(xx, yy, zz) { camera(16, 9); return seen_at(xx, yy, zz); };
    static draw = function(w, h) {
        var i, size = (film || os_type == os_windows || os_type == os_macosx || os_type == os_linux) ? 2048 : 1024, L = look, s = shd_bt_stage, l, d = L.to_sun, lx, ly;
        camera(w, h);
        l = sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2]);
        d = [d[0] / l, d[1] / l, d[2] / l];
        lx = sqrt(d[0] * d[0] + d[1] * d[1]);
        var side = lx < 0.001 ? [1, 0, 0] : [-d[1] / lx, d[0] / lx, 0], top = [d[1] * side[2] - d[2] * side[1], d[2] * side[0] - d[0] * side[2], d[0] * side[1] - d[1] * side[0]];
        u_ = { mode: shader_get_uniform(s, "u_mode"), what: shader_get_uniform(s, "u_what"), tint: shader_get_uniform(s, "u_tint") };
        var old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)], lamp = array_create(32, 0), shine = array_create(32, 0);
        for (i = 0; i < min(8, array_length(lamps)); i++) {
            l = lamps[i];
            lamp[i * 4] = l[0]; lamp[i * 4 + 1] = l[1]; lamp[i * 4 + 2] = l[2]; lamp[i * 4 + 3] = l[3];
            shine[i * 4] = l[4]; shine[i * 4 + 1] = l[5]; shine[i * 4 + 2] = l[6];
        }
        gpu_push_state();
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        gpu_set_tex_filter(false);
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        for (var pass = 0; pass < 2; pass++) {
            shadow_pass = pass == 0;
            surface_set_target(pass == 0 ? canvas(0, size, size) : canvas(1, w, h));
            if (pass == 0) draw_clear(c_white);
            else {
                draw_clear(make_colour_rgb(255 * sqrt(clamp(L.far[0] * 0.33, 0, 1)), 255 * sqrt(clamp(L.far[1] * 0.33, 0, 1)), 255 * sqrt(clamp(L.far[2] * 0.33, 0, 1))));
                var proj = matrix_build_projection_perspective_fov(up * fov, up * w / h, 0.5, 250);
                proj[8] -= aside;
                matrix_set(matrix_projection, proj);
                matrix_set(matrix_view, matrix_build_lookat(eye[0], eye[1], eye[2], at[0], at[1], at[2], 0, 0, 1));
            }
            shader_set(s);
            texture = pass == 0 ? -1 : surface_get_texture(surfaces[0]);
            shader_set_uniform_f(u_.what, pass == 0 ? 1 : 0, clock, size, 0);
            sway(0);
            shader_set_uniform_f(shader_get_uniform(s, "u_side"), side[0], side[1], side[2], 0);
            shader_set_uniform_f(shader_get_uniform(s, "u_top"), top[0], top[1], top[2], 0);
            shader_set_uniform_f(shader_get_uniform(s, "u_away"), -d[0], -d[1], -d[2], 0);
            shader_set_uniform_f(shader_get_uniform(s, "u_middle"), middle[0], middle[1], middle[2], wide);
            shader_set_uniform_f(shader_get_uniform(s, "u_eye"), eye[0], eye[1], eye[2], L.clear_);
            shader_set_uniform_f(shader_get_uniform(s, "u_dir"), d[0], d[1], d[2], L.soft * size / 2048);
            shader_set_uniform_f(shader_get_uniform(s, "u_sun"), L.sun[0], L.sun[1], L.sun[2], 0);
            shader_set_uniform_f(shader_get_uniform(s, "u_sky"), L.sky[0], L.sky[1], L.sky[2], L.fog);
            shader_set_uniform_f(shader_get_uniform(s, "u_low"), L.low[0], L.low[1], L.low[2], 0);
            shader_set_uniform_f(shader_get_uniform(s, "u_far"), L.far[0], L.far[1], L.far[2], 0);
            shader_set_uniform_f(u_.tint, 0, 0, 0, 0);
            shader_set_uniform_f_array(shader_get_uniform(s, "u_lamp"), lamp);
            shader_set_uniform_f_array(shader_get_uniform(s, "u_shine"), shine);
            things();
            shader_reset();
            if (pass == 1) {
                gpu_set_blendenable(true);
                gpu_set_zwriteenable(false);
                gpu_set_colorwriteenable(true, true, true, false);
                draw_sparks(smoke, false);
                draw_sparks(sparks, true);
                gpu_set_colorwriteenable(true, true, true, true);
            }
            matrix_set(matrix_world, matrix_build_identity());
            surface_reset_target();
        }
        gpu_set_ztestenable(false);
        gpu_set_blendenable(false);
        gpu_set_tex_filter(true);
        // the picture blurred: for the glow and for what is not sharp
        var gw = w div 4, gh = h div 4, u_step = shader_get_uniform(shd_bt_glow, "u_way");
        canvas(2, gw, gh);
        canvas(3, gw, gh);
        for (i = 0; i < 3; i++) {
            surface_set_target(surfaces[i == 1 ? 3 : 2]);
            if (i > 0) { shader_set(shd_bt_glow); shader_set_uniform_f(u_step, i == 1 ? 1.25 / gw : 0, i == 1 ? 0 : 1.25 / gh, 0); }
            draw_surface_stretched(surfaces[i == 0 ? 1 : (i == 1 ? 2 : 3)], 0, 0, gw, gh);
            if (i > 0) shader_reset();
            surface_reset_target();
        }
        surface_set_target(canvas(4, w, h));
        draw_clear(c_black);
        shader_set(shd_bt_post);
        texture_set_stage(shader_get_sampler_index(shd_bt_post, "u_soft"), surface_get_texture(surfaces[2]));
        shader_set_uniform_f(shader_get_uniform(shd_bt_post, "u_set"), L.glow, L.blur, L.sharp, L.edge);
        shader_set_uniform_f(shader_get_uniform(shd_bt_post, "u_add"), L.flash[0], L.flash[1], L.flash[2], L.flash[3]);
        draw_surface(surfaces[1], 0, 0);
        shader_reset();
        gpu_set_blendenable(true);
        gpu_set_colorwriteenable(true, true, true, false);
        over(w / 1920);
        draw_bubbles(w / 1920);
        if (is_struct(shown)) shown.draw(w / 1920, self);
        gpu_set_colorwriteenable(true, true, true, true);
        surface_reset_target();
        matrix_set(matrix_view, old[0]);
        matrix_set(matrix_projection, old[1]);
        matrix_set(matrix_world, old[2]);
        gpu_pop_state();
    };
    static draw_bubbles = function(k) {
        var i, q, p, s;
        for (i = 0; i < array_length(bubbles); i++) {
            q = bubbles[i];
            p = seen_at(q[0], q[1], q[2]);
            if (is_undefined(p) || q[6] < 0.02) continue;
            s = q[5] * 900 / p[2] * k;
            demo_card(p[0] * 1920 * k, p[1] * 1080 * k - s * 0.5, s, q[3], 0.9, q[4], q[6], clock);
        }
    };
    /// The mouse or a finger on the floor of the scene, undefined when it isn't pressed there
    static finger = function() {
        if (film || !mouse_check_button(mb_left) || mouse_y < DEMO_TOP || global.demo.held_from_button) return undefined;
        return floor_at(mouse_x / room_width, mouse_y / room_height);
    };
    static keys = function() {
        if (film) return [0, 0];
        var kx = (keyboard_check(vk_right) || keyboard_check(ord("D"))) - (keyboard_check(vk_left) || keyboard_check(ord("A"))), ky = (keyboard_check(vk_down) || keyboard_check(ord("S"))) - (keyboard_check(vk_up) || keyboard_check(ord("W")));
        return [kx, ky];
    };
    /// Where the player wants the hero to go: [x, y] a direction, undefined when nobody plays
    static wish = function(hero) {
        var k = keys(), f = finger(), d;
        if (!is_undefined(f)) k = point_distance(f[0], f[1], hero.px, hero.py) > 0.3 ? [f[0] - hero.px, f[1] - hero.py] : [0, 0];
        else if (k[0] == 0 && k[1] == 0) return undefined;
        d = sqrt(k[0] * k[0] + k[1] * k[1]);
        used = 0;
        return d < 0.01 ? [0, 0] : [k[0] / d, k[1] / d];
    };
    /// One step of 1/60 s. The scene's own part is step()
    static play = function() {
        clock += 1 / 60;
        used += 1 / 60;
        shake = max(0, shake - 1 / 60);
        step();
        move_sparks(sparks, 1 / 60);
        move_sparks(smoke, 1 / 60);
        if (is_struct(shown)) shown.step();
    };
    step = function() {};
    static clean = function() {
        var i;
        for (i = 0; i < array_length(meshes); i++) vertex_delete_buffer(meshes[i]);
        vertex_delete_buffer(spark_buffer);
        vertex_format_delete(spark_format);
        for (i = 0; i < 6; i++) if (surface_exists(surfaces[i])) surface_free(surfaces[i]);
    };
}

// ---- walking ----------------------------------------------------------------------------------------------------------

/// Somebody who walks: px, py where, fx, fy where it looks, pace how fast it goes now
function demo_walker(o, xx, yy, size = 0.3) {
    o.px = xx; o.py = yy; o.fx = 1; o.fy = 0; o.pace = 0; o.stride = 0; o.girth = size; o.sign_now = 0;
    return o;
}
/// One step towards a place around the blocks [x, y, radius]. turn: degrees a step. True when it is there
function demo_go(o, tx, ty, speed, blocks, turn = 8, near = 0.25) {
    var dx = tx - o.px, dy = ty - o.py, d = sqrt(dx * dx + dy * dy), i, b, a;
    if (d < near) { o.pace = lerp(o.pace, 0, 0.2); return true; }
    dx /= d; dy /= d;
    for (i = 0; i < array_length(blocks); i++) {
        // something in the way: go round it on the nearer side
        b = blocks[i];
        var ox = b[0] - o.px, oy = b[1] - o.py, r = b[2] + o.girth, along = ox * dx + oy * dy, off = ox * -dy + oy * dx;
        if (along < 0 || along > min(d, r + 1.6) || abs(off) > r) continue;
        if (point_distance(b[0], b[1], tx, ty) < r) continue;
        var s = off > 0 ? -1 : 1, k = 1.1 * (1 - abs(off) / r) + 0.35;
        dx += -dy * s * k; dy += dx * s * k;
        d = max(0.001, sqrt(dx * dx + dy * dy));
        dx /= d; dy /= d;
    }
    a = angle_difference(point_direction(0, 0, dx, dy), point_direction(0, 0, o.fx, o.fy));
    demo_turn(o, clamp(a, -turn, turn));
    o.pace = lerp(o.pace, speed * clamp(1.15 - abs(a) / 100, 0.1, 1), 0.15);
    demo_push(o, o.fx * o.pace / 60, o.fy * o.pace / 60, blocks);
    return false;
}
function demo_turn(o, degrees_) {
    var a = point_direction(0, 0, o.fx, o.fy) + degrees_;
    o.fx = dcos(a);
    o.fy = -dsin(a);
}
function demo_face(o, tx, ty, turn = 6) {
    var a = angle_difference(point_direction(o.px, o.py, tx, ty), point_direction(0, 0, o.fx, o.fy));
    demo_turn(o, clamp(a, -turn, turn));
    return abs(a) < turn + 2;
}
/// Moves it, and out of the blocks
function demo_push(o, dx, dy, blocks) {
    var i, b, d, r;
    o.px += dx;
    o.py += dy;
    o.stride += sqrt(dx * dx + dy * dy);
    for (i = 0; i < array_length(blocks); i++) {
        b = blocks[i];
        r = b[2] + o.girth;
        if (abs(b[0] - o.px) >= r || abs(b[1] - o.py) >= r) continue;
        d = point_distance(b[0], b[1], o.px, o.py);
        if (d >= r || d < 0.001) continue;
        o.px = b[0] + (o.px - b[0]) / d * r;
        o.py = b[1] + (o.py - b[1]) / d * r;
    }
}
/// Whether no block is between two points
function demo_free(x0, y0, x1, y1, blocks) {
    var dx = x1 - x0, dy = y1 - y0, l = max(0.0001, dx * dx + dy * dy), i, b, k;
    for (i = 0; i < array_length(blocks); i++) {
        b = blocks[i];
        k = clamp(((b[0] - x0) * dx + (b[1] - y0) * dy) / l, 0, 1);
        if (point_distance(b[0], b[1], x0 + dx * k, y0 + dy * k) < b[2] * 0.85) return false;
    }
    return true;
}

// ---- people -----------------------------------------------------------------------------------------------------------

/// The parts of a person. kind: 0 bare head, 1 straw hat, 2 hood, 3 helmet, 4 scarf, 5 a wizard's hat
function demo_person(stage, cloth, legs, skin, hair, kind = 0) {
    var t = new demo_shape(), h = new demo_shape(), i;
    t.tube(0, 0, 0.34, 0.20, 0, 0, 0.70, 0.13, cloth).ball(0, 0, 0.70, 0.135, 0.15, 0.08, cloth).ball(0, 0, 0.36, 0.20, 0.20, 0.07, cloth).tube(0, 0, 0.44, 0.196, 0, 0, 0.49, 0.19, merge_colour(cloth, c_black, 0.5));
    h.ball(0, 0, 0.17, 0.17, 0.165, 0.175, skin);
    for (i = -1; i <= 1; i += 2) h.ball(0.15, i * 0.065, 0.19, 0.024, 0.024, 0.036, #18141c, MAT_METAL, 8);
    h.ball(0.172, 0, 0.145, 0.025, 0.025, 0.022, merge_colour(skin, #c04030, 0.25), MAT_PLAIN, 8);
    if (kind == 0 || kind == 1 || kind == 4) h.ball(-0.025, 0, 0.215, 0.175, 0.18, 0.165, hair);
    if (kind == 1) h.tube(0, 0, 0.27, 0.34, 0, 0, 0.30, 0.31, #d8b25a).tube(0, 0, 0.30, 0.17, 0, 0, 0.42, 0.13, #e2bf6a);
    if (kind == 2) h.ball(-0.035, 0, 0.19, 0.20, 0.205, 0.215, cloth).tube(-0.10, 0, 0.30, 0.13, -0.28, 0, 0.27, 0.01, cloth);
    if (kind == 3) h.ball(-0.01, 0, 0.20, 0.195, 0.195, 0.19, hair, MAT_METAL).tube(-0.16, 0, 0.36, 0.05, 0.02, 0, 0.46, 0.03, #d83a30).tube(-0.02, 0, 0.44, 0.05, -0.28, 0, 0.36, 0.02, #d83a30);
    if (kind == 4) h.ball(-0.04, 0, 0.22, 0.19, 0.195, 0.18, cloth);
    if (kind == 5) h.tube(0, 0, 0.25, 0.33, 0, 0, 0.28, 0.30, cloth).tube(0, 0, 0.28, 0.19, -0.03, 0, 0.55, 0.09, cloth).tube(-0.03, 0, 0.55, 0.09, -0.16, 0, 0.72, 0.01, cloth);
    return { body: stage.keep(t), head: stage.keep(h),
        leg: stage.keep(new demo_shape().tube(0, 0, 0, 0.075, 0, 0, -0.30, 0.06, legs, MAT_PLAIN, 8).ball(0.03, 0, -0.32, 0.11, 0.07, 0.055, #2a1c16, MAT_PLAIN, 8)),
        arm: stage.keep(new demo_shape().tube(0, 0, 0, 0.06, 0, 0, -0.25, 0.05, cloth, MAT_PLAIN, 8).ball(0, 0, 0, 0.065, 0.065, 0.065, cloth, MAT_PLAIN, 8).ball(0, 0, -0.29, 0.055, 0.055, 0.055, skin, MAT_PLAIN, 8)) };
}
/// Draws one. arms: undefined, or how far the left and the right arm are lifted (0 down, 90 forward, 180 up). tool: a shape in the right hand
function demo_person_draw(stage, who, o, arms = undefined, tool = undefined, lift = 0, lean = 0, size = 1) {
    var w = clamp(o.pace / 1.6, 0, 1), s = dsin(o.stride * 260) * 42 * w, m = demo_at(o.px, o.py, abs(dcos(o.stride * 260)) * 0.05 * w * size + lift, o.fx, o.fy, size), t;
    var hip = matrix_multiply(demo_joint(0, 0, 0.36, 90 * 0 - lean - w * 6), m);
    stage.put(who.leg, matrix_multiply(demo_joint(0, -0.085, 0.37, s), m));
    stage.put(who.leg, matrix_multiply(demo_joint(0, 0.085, 0.37, -s), m));
    stage.put(who.body, matrix_multiply(demo_joint(0, 0, -0.36, 0), hip));
    stage.put(who.head, matrix_multiply(demo_joint(0.01, 0, 0.36, lean * 0.6), hip));
    if (is_undefined(arms)) arms = [-s * 0.8 + 6, s * 0.8 + 6];
    stage.put(who.arm, matrix_multiply(demo_joint(0, -0.175, 0.32, arms[0], 0, 10), hip));
    t = matrix_multiply(demo_joint(0, 0.175, 0.32, arms[1], 0, -10), hip);
    stage.put(who.arm, t);
    if (!is_undefined(tool)) stage.put(tool, matrix_multiply(demo_joint(0, 0, -0.29, 0), t));
}

// ---- the tree, as cards ---------------------------------------------------------------------------------------------

function demo_card(xx, yy, size, sign_, glow, colour, alpha, time) {
    static u_card = shader_get_uniform(shd_bt_card, "u_card");
    static u_colour = shader_get_uniform(shd_bt_card, "u_colour");
    var s = size * 0.625;
    shader_set(shd_bt_card);
    shader_set_uniform_f(u_card, sign_, glow, time, alpha);
    shader_set_uniform_f(u_colour, colour_get_red(colour) / 255, colour_get_green(colour) / 255, colour_get_blue(colour) / 255, 1);
    draw_primitive_begin_texture(pr_trianglestrip, -1);
    draw_vertex_texture(xx - s, yy - s, 0, 0);
    draw_vertex_texture(xx + s, yy - s, 1, 0);
    draw_vertex_texture(xx - s, yy + s, 0, 1);
    draw_vertex_texture(xx + s, yy + s, 1, 1);
    draw_primitive_end();
    shader_reset();
}
/// A tree as cards that light up while it thinks: green for success, gold for running, red for failure. Nothing here decides
/// anything: it reads the tree with behavior_tree_node_status and behavior_tree_node_ticked.
/// signs: a struct, the name of a node -> its sign. Sequences show an arrow, fallbacks a question mark.
function demo_tree_cards(bt, signs, right = 1850, top = 70, bottom = 1010, column = 150) constructor {
    tree = bt;
    sign_of = signs;
    flash = [];
    nodes = [];
    clock = 0;
    near = undefined;           // where a thread goes: a point of the picture, 0 to 1
    size = 84;
    static lay = function(right, top, bottom, column) {
        var n = behavior_tree_node_count(tree), i, j, leaves = 0, kids, deepest = 0;
        nodes = [];
        for (i = 0; i < n; i++) {
            kids = behavior_tree_node_children(tree, i);
            var name = behavior_tree_node_name(tree, i), type = behavior_tree_node_type(tree, i);
            nodes[i] = { kids: kids, sign: variable_struct_exists(sign_of, name) ? sign_of[$ name] : (string_pos("Fallback", type) > 0 ? SIGN.ELSE : SIGN.THEN), cx: 0, cy: 0, glow: 0, colour: #ffb23c, leaf: array_length(kids) == 0, name: name, hit: 0, lv: behavior_tree_node_level(tree, i) };
            deepest = max(deepest, nodes[i].lv);
            if (array_length(kids) == 0) leaves++;
        }
        var row = (bottom - top) / leaves, k = 0;
        size = min(86, row * 0.86);
        for (i = 0; i < n; i++) if (nodes[i].leaf) { nodes[i].cy = top + (k + 0.5) * row; k++; }
        for (i = n - 1; i >= 0; i--) {
            nodes[i].cx = right - (deepest - nodes[i].lv) * column - size / 2;
            if (nodes[i].leaf) continue;
            kids = nodes[i].kids;
            nodes[i].cy = (nodes[kids[0]].cy + nodes[kids[array_length(kids) - 1]].cy) / 2;
        }
        left_edge = nodes[0].cx - size;
    };
    lay(right, top, bottom, column);
    /// Another tree of the same shape (somebody else was picked)
    static follow = function(bt) { tree = bt; };
    static step = function() {
        var i, q, want, c, st;
        clock += 1 / 60;
        for (i = 0; i < array_length(nodes); i++) {
            q = nodes[i];
            st = behavior_tree_node_status(tree, i);
            want = 0;
            c = q.colour;
            if (behavior_tree_node_ticked(tree, i)) {
                if (st == BT_RUNNING) { want = 1; c = #ffae2e; }
                else if (st == BT_SUCCESS) { want = 0.85; c = #3fdc7a; }
                else if (st == BT_FAILURE) { want = 0.34; c = #ff4438; }
            }
            if (c != q.colour && want > 0.5) q.hit = 1;
            q.hit = max(0, q.hit - 1 / 18);
            q.colour = want > 0 ? merge_colour(q.colour, c, 0.35) : q.colour;
            q.glow = lerp(q.glow, want, want > q.glow ? 0.3 : 0.10);
        }
    };
    static draw = function(k, stage) {
        var i, j, q, p, g, s;
        // a darker side, so that the cards read well
        draw_primitive_begin(pr_trianglestrip);
        var x0 = (left_edge - 220) * k, x1 = (left_edge + 120) * k, x2 = 1920 * k, h = 1080 * k;
        draw_vertex_colour(x0, 0, #05070f, 0); draw_vertex_colour(x0, h, #05070f, 0);
        draw_vertex_colour(x1, 0, #05070f, 0.62); draw_vertex_colour(x1, h, #05070f, 0.62);
        draw_vertex_colour(x2, 0, #05070f, 0.74); draw_vertex_colour(x2, h, #05070f, 0.74);
        draw_primitive_end();
        // from its root to its owner
        if (!is_undefined(near)) curve(nodes[0].cx * k - size * 0.4 * k, nodes[0].cy * k, near[0] * 1920 * k, near[1] * 1080 * k, 3 * k, #ffd27a, 0.75, 1, k, true);
        for (i = 0; i < array_length(nodes); i++) {
            q = nodes[i];
            for (j = 0; j < array_length(q.kids); j++) {
                p = nodes[q.kids[j]];
                curve(q.cx * k + size * 0.42 * k, q.cy * k, p.cx * k - size * 0.42 * k, p.cy * k, lerp(3, 7, p.glow) * k, merge_colour(#5a6686, p.colour, min(1, p.glow * 1.3)), lerp(0.55, 1, p.glow), p.glow, k, false);
            }
        }
        for (i = 0; i < array_length(nodes); i++) {
            q = nodes[i];
            g = q.glow;
            s = size * (1 + 0.16 * q.hit + (g > 0.9 ? 0.025 * dsin(clock * 300) : 0));
            demo_card(q.cx * k, q.cy * k, s * k, q.sign, g, q.colour, 1, clock);
        }
    };
    static curve = function(x0, y0, x1, y1, w, colour, alpha, glow, k, dots) {
        var n = 18, i, t, px = x0, py = y0, qx, qy, m = (x0 + x1) / 2;
        for (var pass = glow > 0.4 ? 0 : 1; pass < 2; pass++) {
            px = x0; py = y0;
            draw_set_alpha(pass == 0 ? alpha * 0.22 : alpha);
            draw_set_colour(colour);
            for (i = 1; i <= n; i++) {
                t = i / n;
                qx = lerp(lerp(lerp(x0, m, t), m, t), lerp(m, lerp(m, x1, t), t), t);
                qy = lerp(y0, y1, t * t * (3 - 2 * t));
                draw_line_width(px, py, qx, qy, pass == 0 ? w * 3.2 : w);
                px = qx; py = qy;
            }
        }
        if (glow > 0.6 || dots) for (i = 0; i < 3; i++) {
            // the thought that runs along it
            t = frac(clock * 1.5 + i / 3);
            qx = lerp(lerp(lerp(x0, m, t), m, t), lerp(m, lerp(m, x1, t), t), t);
            qy = lerp(y0, y1, t * t * (3 - 2 * t));
            draw_set_alpha(1);
            draw_set_colour(c_white);
            draw_circle(qx, qy, 4.5 * k, false);
        }
        draw_set_alpha(1);
        draw_set_colour(c_white);
    };
    /// The names, for the demo
    /// The names of what it does now, and of the card under the mouse
    static words = function(k) {
        var i, q, xx, yy, w, over = node_at(mouse_x / k, mouse_y / k);
        draw_set_halign(fa_right);
        draw_set_valign(fa_middle);
        for (i = 0; i < array_length(nodes); i++) if (nodes[i].leaf && (i == over || behavior_tree_node_status(tree, i) == BT_RUNNING)) {
            q = nodes[i];
            xx = (q.cx - size * 0.62) * k;
            yy = (q.cy + size * 0.48) * k;
            w = string_width(q.name);
            draw_set_colour(#10141e);
            draw_set_alpha(0.8);
            draw_roundrect_ext(xx - w - 8, yy - 11, xx + 6, yy + 11, 8, 8, false);
            draw_set_colour(i == over ? #ffffff : #ffd878);
            draw_set_alpha(1);
            draw_text(xx, yy, q.name);
        }
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    };
    static node_at = function(mx, my) {
        for (var i = 0; i < array_length(nodes); i++) if (point_distance(mx, my, nodes[i].cx, nodes[i].cy) < size * 0.55) return i;
        return -1;
    };
}

// ---- the pages --------------------------------------------------------------------------------------------------------

function demo_stage_list() {
    return [
        { key: "dragon", title: "The dragon's gold", make: function() { return new demo_stage_dragon(); } },
        { key: "village", title: "A village and its day", make: function() { return new demo_stage_village(); } },
        { key: "boss", title: "The giant of stone", make: function() { return new demo_stage_boss(); } },
        { key: "herd", title: "Two hundred sheep", make: function() { return new demo_stage_herd(); } }
    ];
}
/// Opens a scene by its key, or "" to go back to the museum
function demo_stage_open(key, film = false) {
    var D = global.demo, list = demo_stage_list(), i;
    if (is_struct(D[$ "stage"])) D.stage.clean();
    D.stage = undefined;
    for (i = 0; i < array_length(list); i++) if (list[i].key == key) {
        D.stage = list[i].make();
        D.stage.key = key;
        D.stage.title = list[i].title;
        D.stage.film = film;
        D.stage.bot = film;
    }
    D.held_from_button = true;
}
/// The scenes' buttons: the pages and the scene's own. True when a scene is open
function demo_stage_step() {
    var D = global.demo, S = D.stage, b = demo_stage_buttons(), i, n;
    if (S.film) return;
    if (!is_undefined(D.fake) || mouse_check_button_pressed(mb_left)) {
        var mx = is_undefined(D.fake) ? mouse_x : D.fake[0], my = is_undefined(D.fake) ? mouse_y : D.fake[1];
        D.fake = undefined;
        D.held_from_button = false;
        for (i = 0; i < array_length(b); i++) if (mx >= b[i].bx && my >= b[i].by && mx < b[i].bx + b[i].bw && my < b[i].by + b[i].bh) {
            D.held_from_button = true;
            b[i].act();
            return;
        }
        if (is_struct(S.shown)) {
            i = S.shown.node_at(mx * 1920 / room_width, my * 1080 / room_height);
            if (i >= 0) { D.held_from_button = true; S.pick_card(i); return; }
        }
        S.pick(mx / room_width, my / room_height);
    }
    if (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace)) { demo_stage_open(""); return; }
    S.left = min(S.left + delta_time / 1000000, 4 / 60);
    for (n = 0; S.left >= 1 / 60 - 0.0005 && n < 4; n++) { S.left -= 1 / 60; S.play(); }
}
function demo_stage_buttons() {
    var D = global.demo, S = D.stage, list = demo_stage_list(), out = [], xx = 8, i, w;
    draw_set_font(-1);
    var add = [["Back to menu", function() { demo_stage_open(""); }, false]];
    for (i = 0; i < array_length(list); i++) array_push(add, [list[i].title, method({ key: list[i].key }, function() { demo_stage_open(key); }), S.key == list[i].key]);
    for (i = 0; i < array_length(add); i++) {
        w = max(96, string_width(add[i][0]) + 24);
        array_push(out, { label: add[i][0], act: add[i][1], lit: add[i][2], bx: xx, by: 8, bw: w, bh: 34 });
        xx += w + 6;
    }
    xx = 8;
    for (i = 0; i < array_length(S.buttons); i++) {
        w = max(96, string_width(S.buttons[i][0]) + 24);
        array_push(out, { label: S.buttons[i][0], act: S.buttons[i][1], lit: false, bx: xx, by: room_height - 46, bw: w, bh: 36 });
        xx += w + 6;
    }
    return out;
}
function demo_stage_press(label) {
    var b = demo_stage_buttons(), i;
    for (i = 0; i < array_length(b); i++) if (b[i].label == label) {
        global.demo.fake = [b[i].bx + b[i].bw / 2, b[i].by + b[i].bh / 2];
        demo_stage_step();
        return true;
    }
    return false;
}
function demo_stage_draw() {
    var D = global.demo, S = D.stage, i, b, q;
    if (S.film) { demo_film_frame(); return; }
    var big = os_type == os_windows || os_type == os_macosx || os_type == os_linux ? 1.5 : 1;
    S.draw(room_width * big, room_height * big);
    gpu_set_blendenable(false);
    draw_surface_stretched(S.surfaces[4], 0, 0, room_width, room_height);
    gpu_set_blendenable(true);
    draw_set_font(-1);
    if (is_struct(S.shown)) S.shown.words(room_width / 1920);
    b = demo_stage_buttons();
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (i = 0; i < array_length(b); i++) {
        q = b[i];
        draw_set_alpha(0.85);
        draw_set_colour(q.lit ? #4f7ec9 : #2c3444);
        draw_roundrect_ext(q.bx, q.by, q.bx + q.bw, q.by + q.bh, 10, 10, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_text(q.bx + q.bw / 2, q.by + q.bh / 2, q.label);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(0.8);
    draw_text_ext(12, 50, S.hint, 20, room_width * 0.62);
    draw_set_alpha(1);
}

// ---- films ------------------------------------------------------------------------------------------------------------

function demo_film_init() {
    global.demo_film = undefined;
    if (os_browser != browser_not_a_browser) return false;
    var get = function(name, usual) { var v = environment_get_variable("GMBEHAVIORTREE_" + name); return v == "" ? usual : v; }, what = get("STAGE", ""), F;
    if (what == "") return false;
    F = { what: what, from: real(get("FROM", "0")), long: real(get("LONG", "10")), wide: real(get("WIDE", "2880")), stills: get("STILLS", "") == "" ? [] : string_split(get("STILLS", ""), ","), folder: "gmbehaviortree_show_" + what, n: 0, t: 0, small: -1, now: "" };
    if (directory_exists(F.folder)) directory_destroy(F.folder);
    directory_create(F.folder);
    global.demo_film = F;
    show_debug_message("GMBEHAVIORTREE film " + string(F));
    demo_stage_open(what, true);
    return true;
}
function demo_film_wants() {
    var F = global.demo_film, i;
    if (array_length(F.stills) == 0) return F.t >= F.from - 0.001;
    for (i = 0; i < array_length(F.stills); i++) if (abs(F.t - real(F.stills[i])) < 1 / 120) return true;
    return false;
}
function demo_film_save(surface) {
    var F = global.demo_film;
    if (!surface_exists(F.small)) F.small = surface_create(1920, 1080);
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_tex_filter(true);
    surface_set_target(F.small);
    draw_surface_stretched(surface, 0, 0, 1920, 1080);
    surface_reset_target();
    surface_save(F.small, F.folder + "/" + string_replace_all(string_format(F.n, 5, 0), " ", "0") + ".png");
    draw_surface_stretched(F.small, 0, 0, room_width, room_height);
    gpu_pop_state();
    F.n++;
}
/// Several steps a frame until the next picture that is wanted
function demo_film_frame() {
    var F = global.demo_film, S = global.demo.stage, n;
    for (n = 0; n < 120; n++) {
        var ready = demo_film_wants();
        if (ready) { S.draw(F.wide, F.wide * 9 / 16); demo_film_save(S.surfaces[4]); }
        S.play();
        F.t += 1 / 60;
        var now = is_struct(S.shown) ? behavior_tree_current_name(S.shown.tree) : "";
        if (now != F.now) { F.now = now; show_debug_message("GMBEHAVIORTREE film " + string_format(F.t, 1, 2) + " " + now); }
        if (F.t >= F.from + F.long - 0.001) { show_debug_message("GMBEHAVIORTREE film " + string(F.n) + " pictures"); game_end(); return; }
        if (ready) return;
    }
}
