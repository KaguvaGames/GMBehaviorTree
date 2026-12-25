// GMBehaviorTree: a debug view that draws a live tree with the status of each node, and its log.

/// @ignore Colours and sizes of the debug view.
function __behavior_tree_look() {
    static look = {
        colours: [ #d9534f, #4cae4c, #f0ad4e, #5a6270, #6f5a99 ],  // FAILURE, SUCCESS, RUNNING, IDLE, SKIPPED
        text: c_white, dim_text: #b8bec8, line: #8a93a3, back: #20242c, faded: 0.4, gap: 10, pad: 6
    };
    return look;
}

// ---- the debug view ----------------------------------------------------------------------------------------------------

/// @func behavior_tree_draw_colour(status, colour)
/// @desc Changes the colour the debug view uses for a status (BT_RUNNING, ...).
function behavior_tree_draw_colour(status, colour) {
    __behavior_tree_look().colours[status] = colour;
}

/// @ignore The places of the boxes of a tree drawn from the top down, for the font now set. Made once per tree and font.
function __behavior_tree_layout(c) {
    var f = draw_get_font(), L = c.layout;
    if (!is_undefined(L) && L.font == f) return L;
    var look = __behavior_tree_look(), n = c.n, i, lh = string_height("Mg");
    L = { font: f, w: array_create(n, 0), h: array_create(n, 0), sw: array_create(n, 0), nx: array_create(n, 0), ny: array_create(n, 0), two: array_create(n, false),
          lh: lh, row: lh * 2 + look.pad * 2 + look.gap * 2.5, tw: 0, th: 0 };
    var deepest = 0;
    for (i = 0; i < n; i++) {
        L.two[i] = (c.label[i] != c.type_name[i]);
        L.w[i] = max(string_width(c.label[i]), L.two[i] ? string_width(c.type_name[i]) * 0.8 : 0) + look.pad * 2;
        L.h[i] = (L.two[i] ? lh * 1.8 : lh) + look.pad * 2;
        deepest = max(deepest, c.level[i]);
    }
    __behavior_tree_layout_width(c, L, 0);
    __behavior_tree_layout_place(c, L, 0, 0);
    L.tw = L.sw[0];
    L.th = deepest * L.row + lh * 1.8 + look.pad * 2;
    c.layout = L;
    return L;
}

/// @ignore Width of a node with everything below it.
function __behavior_tree_layout_width(c, L, i) {
    var ch = c.kids[i], sum = 0, k;
    for (k = 0; k < array_length(ch); k++) sum += __behavior_tree_layout_width(c, L, ch[k]) + (k > 0 ? __behavior_tree_look().gap : 0);
    L.sw[i] = max(L.w[i], sum);
    return L.sw[i];
}

/// @ignore Places a node and its children, left being the left edge of its part.
function __behavior_tree_layout_place(c, L, i, left) {
    var ch = c.kids[i], span = 0, k, gap = __behavior_tree_look().gap;
    L.nx[i] = left + L.sw[i] / 2;
    L.ny[i] = c.level[i] * L.row;
    for (k = 0; k < array_length(ch); k++) span += L.sw[ch[k]] + (k > 0 ? gap : 0);
    var at = left + (L.sw[i] - span) / 2;
    for (k = 0; k < array_length(ch); k++) {
        __behavior_tree_layout_place(c, L, ch[k], at);
        at += L.sw[ch[k]] + gap;
    }
}

/// @func behavior_tree_draw_size(tree)
/// @desc The size of behavior_tree_draw at scale 1 with the font now set: [width, height].
/// @returns {Array<Real>}
function behavior_tree_draw_size(tree) {
    var L = __behavior_tree_layout(tree.c);
    return [L.tw, L.th];
}

/// @func behavior_tree_draw(tree, left, top, [scale])
/// @desc Draws the tree from the top down: a box for each node in the colour of its status. Nodes that weren't ticked in the
/// last tick are drawn faded, with the status they had when they last ran. Uses the font that is set.
function behavior_tree_draw(tree, left, top, scale = 1) {
    tree.watch = true;
    var c = tree.c, L = __behavior_tree_layout(c), look = __behavior_tree_look(), n = c.n, i, p, bx, by, w, h, a, col;
    var old_c = draw_get_colour(), old_a = draw_get_alpha(), old_h = draw_get_halign(), old_v = draw_get_valign();
    // the lines first
    draw_set_colour(look.line);
    for (i = 1; i < n; i++) {
        p = c.up[i];
        draw_set_alpha((tree.seen[i] == tree.ticks) ? 1 : look.faded);
        draw_line_width(left + L.nx[p] * scale, top + (L.ny[p] + L.h[p]) * scale, left + L.nx[i] * scale, top + L.ny[i] * scale, max(1, scale * 1.5));
    }
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    for (i = 0; i < n; i++) {
        w = L.w[i] * scale;
        h = L.h[i] * scale;
        bx = left + L.nx[i] * scale - w / 2;
        by = top + L.ny[i] * scale;
        a = (tree.seen[i] == tree.ticks) ? 1 : look.faded;
        col = look.colours[tree.status[i]];
        draw_set_alpha(a);
        draw_set_colour(col);
        draw_roundrect_ext(bx, by, bx + w, by + h, 6 * scale, 6 * scale, false);
        draw_set_colour(merge_colour(col, c_black, 0.45));
        draw_roundrect_ext(bx, by, bx + w, by + h, 6 * scale, 6 * scale, true);
        draw_set_colour(look.text);
        draw_text_transformed(bx + w / 2, by + look.pad * scale, c.label[i], scale, scale, 0);
        if (L.two[i]) {
            draw_set_colour(look.dim_text);
            draw_text_transformed(bx + w / 2, by + (look.pad + L.lh) * scale, c.type_name[i], scale * 0.8, scale * 0.8, 0);
        }
    }
    draw_set_colour(old_c);
    draw_set_alpha(old_a);
    draw_set_halign(old_h);
    draw_set_valign(old_v);
}

/// @func behavior_tree_draw_fit(tree, left, top, width, height)
/// @desc behavior_tree_draw, made smaller (never bigger) to fit the area, centred across it. Returns the scale used.
/// @returns {Real}
function behavior_tree_draw_fit(tree, left, top, width, height) {
    var L = __behavior_tree_layout(tree.c), s = min(1, width / max(1, L.tw), height / max(1, L.th));
    behavior_tree_draw(tree, left + (width - L.tw * s) / 2, top, s);
    return s;
}

/// @func behavior_tree_draw_list(tree, left, top, [row_height], [max_rows])
/// @desc Draws the tree as an indented list, one node a row, with the colour of its status: narrow, good beside the game.
/// Returns the height drawn.
/// @returns {Real}
function behavior_tree_draw_list(tree, left, top, row_height = undefined, max_rows = 1000000) {
    tree.watch = true;
    var c = tree.c, look = __behavior_tree_look(), n = min(c.n, max_rows), i, yy, a, lh = string_height("Mg"), ind, w;
    if (is_undefined(row_height)) row_height = lh + 4;
    var old_c = draw_get_colour(), old_a = draw_get_alpha(), old_h = draw_get_halign(), old_v = draw_get_valign();
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    for (i = 0; i < n; i++) {
        yy = top + i * row_height + row_height / 2;
        ind = left + c.level[i] * 14;
        a = (tree.seen[i] == tree.ticks) ? 1 : look.faded;
        draw_set_alpha(a);
        draw_set_colour(look.colours[tree.status[i]]);
        draw_rectangle(ind, yy - row_height * 0.32, ind + row_height * 0.64, yy + row_height * 0.32, false);
        draw_set_colour(look.text);
        draw_text(ind + row_height * 0.64 + 6, yy, c.label[i]);
        if (c.label[i] != c.type_name[i]) {
            w = string_width(c.label[i]);
            draw_set_colour(look.dim_text);
            draw_text_transformed(ind + row_height * 0.64 + 12 + w, yy, c.type_name[i], 0.8, 0.8, 0);
        }
    }
    draw_set_colour(old_c);
    draw_set_alpha(old_a);
    draw_set_halign(old_h);
    draw_set_valign(old_v);
    return n * row_height;
}

/// @func behavior_tree_draw_log(tree, left, top, [lines])
/// @desc Draws the last changes of the log (see behavior_tree_log_enable), newest at the bottom, each in the colour of its new status.
/// Returns the height drawn.
/// @returns {Real}
function behavior_tree_draw_log(tree, left, top, lines = 10) {
    var look = __behavior_tree_look(), n = tree.log_count, k, h, i, lh = string_height("Mg") + 2, row = 0;
    var old_c = draw_get_colour(), old_h = draw_get_halign(), old_v = draw_get_valign();
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    for (k = max(0, n - lines); k < n; k++) {
        h = (tree.log_head - n + k + tree.log_cap) mod tree.log_cap;
        i = tree.log_node[h];
        draw_set_colour(look.colours[tree.log_to[h]]);
        draw_text(left, top + row * lh, string_format(tree.log_time[h] / 1000000, 1, 2) + "s  " + tree.c.label[i] + "  "
            + behavior_tree_status_name(tree.log_from[h]) + " > " + behavior_tree_status_name(tree.log_to[h]));
        row++;
    }
    draw_set_colour(old_c);
    draw_set_halign(old_h);
    draw_set_valign(old_v);
    return row * lh;
}
