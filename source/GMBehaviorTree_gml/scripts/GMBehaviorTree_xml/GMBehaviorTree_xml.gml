// GMBehaviorTree: trees from and to the XML of BehaviorTree.CPP (format 4, and the older format 3), which Groot2 reads and writes.

/// @ignore Reads XML into elements {tag, attrs: [[name, value], ...], kids: [...], line}. Throws on broken XML.
function __behavior_tree_xml_parse(text) {
    var b, size;
    if (is_struct(text)) {
        // the bytes of a file, read straight from its buffer: no round trip through a string, which on HTML5 can
        // lose the byte after a letter outside ASCII
        b = text.bytes;
        size = text.size;
    } else {
        // the size from what was written: string_byte_length can differ from the bytes written on HTML5
        b = buffer_create(string_length(text) * 3 + 16, buffer_grow, 1);
        buffer_write(b, buffer_text, text);
        size = buffer_tell(b);
        buffer_write(b, buffer_u8, 0);
        buffer_write(b, buffer_u8, 0);
    }
    var at = 0, line = 1, stack = [], root = undefined, c, from, el, name, q, v, top, closed, err = "";
    // skip a byte order mark
    if (size >= 3 && buffer_peek(b, 0, buffer_u8) == 239 && buffer_peek(b, 1, buffer_u8) == 187 && buffer_peek(b, 2, buffer_u8) == 191) at = 3;
    var slice = function(b, a, e) {
        // letters outside ASCII are decoded here: HTML5's buffer_string reads them wrongly from some buffers
        var i, c, s = "", u = false;
        for (i = a; i < e; i++) if (buffer_peek(b, i, buffer_u8) >= 128) { u = true; break; }
        if (u) {
            i = a;
            while (i < e) {
                c = buffer_peek(b, i, buffer_u8);
                if (c < 128) i += 1;
                else if (c >= 240 && i + 3 < e) { c = ((c & 7) << 18) | ((buffer_peek(b, i + 1, buffer_u8) & 63) << 12) | ((buffer_peek(b, i + 2, buffer_u8) & 63) << 6) | (buffer_peek(b, i + 3, buffer_u8) & 63); i += 4; }
                else if (c >= 224 && i + 2 < e) { c = ((c & 15) << 12) | ((buffer_peek(b, i + 1, buffer_u8) & 63) << 6) | (buffer_peek(b, i + 2, buffer_u8) & 63); i += 3; }
                else if (c >= 192 && i + 1 < e) { c = ((c & 31) << 6) | (buffer_peek(b, i + 1, buffer_u8) & 63); i += 2; }
                else { c = 65533; i += 1; }
                s += chr(c);
            }
            return s;
        }
        var keep = buffer_peek(b, e, buffer_u8);
        buffer_poke(b, e, buffer_u8, 0);
        var s = buffer_peek(b, a, buffer_string);
        buffer_poke(b, e, buffer_u8, keep);
        return s;
    };
    var is_space = function(c) { return c == 32 || c == 9 || c == 10 || c == 13; };
    var name_end = function(c) { return c == 32 || c == 9 || c == 10 || c == 13 || c == 47 || c == 62 || c == 61 || c == 0; };
    while (at < size && err == "") {
        c = buffer_peek(b, at, buffer_u8);
        if (c != 60) {
            if (c == 10) line++;
            at++;
            continue;
        }
        // "<"
        var c1 = buffer_peek(b, at + 1, buffer_u8);
        if (c1 == 63 || c1 == 33) {
            // <? ?>, <!-- -->, <![CDATA[ ]]>, <!DOCTYPE >
            var stop = ">";
            if (c1 == 63) stop = "?>";
            else if (buffer_peek(b, at + 2, buffer_u8) == 45 && buffer_peek(b, at + 3, buffer_u8) == 45) stop = "-->";
            else if (buffer_peek(b, at + 2, buffer_u8) == 91) stop = "]]>";
            var sl = string_length(stop), found = false, l0 = line;
            at += 2;
            while (at < size) {
                c = buffer_peek(b, at, buffer_u8);
                if (c == 10) line++;
                if (c == ord(string_char_at(stop, 1)) && (sl == 1 || (buffer_peek(b, at + 1, buffer_u8) == ord(string_char_at(stop, 2)) && (sl == 2 || buffer_peek(b, at + 2, buffer_u8) == ord(string_char_at(stop, 3)))))) {
                    at += sl;
                    found = true;
                    break;
                }
                at++;
            }
            if (!found) err = "line " + string(l0) + ": '" + stop + "' missing";
            continue;
        }
        if (c1 == 47) {
            // </name>
            from = at + 2;
            at = from;
            while (!name_end(buffer_peek(b, at, buffer_u8))) at++;
            name = slice(b, from, at);
            while (is_space(buffer_peek(b, at, buffer_u8))) {
                if (buffer_peek(b, at, buffer_u8) == 10) line++;
                at++;
            }
            if (buffer_peek(b, at, buffer_u8) != 62) { err = "line " + string(line) + ": '>' missing after </" + name; break; }
            at++;
            if (array_length(stack) == 0) { err = "line " + string(line) + ": </" + name + "> without <" + name + ">"; break; }
            top = array_pop(stack);
            if (top.tag != name) { err = "line " + string(line) + ": </" + name + "> closes <" + top.tag + "> (line " + string(top.line) + ")"; break; }
            continue;
        }
        // <name attr="value" ...> or />
        from = at + 1;
        at = from;
        while (!name_end(buffer_peek(b, at, buffer_u8))) at++;
        if (at == from) { err = "line " + string(line) + ": a '<' without a name"; break; }
        el = { tag: slice(b, from, at), attrs: [], kids: [], line: line };
        closed = false;
        while (err == "") {
            c = buffer_peek(b, at, buffer_u8);
            if (is_space(c)) {
                if (c == 10) line++;
                at++;
                continue;
            }
            if (c == 0) { err = "line " + string(el.line) + ": <" + el.tag + " is not closed"; break; }
            if (c == 62) { at++; break; }
            if (c == 47) {
                if (buffer_peek(b, at + 1, buffer_u8) != 62) { err = "line " + string(line) + ": '/' without '>' in <" + el.tag; break; }
                at += 2;
                closed = true;
                break;
            }
            from = at;
            while (!name_end(buffer_peek(b, at, buffer_u8))) at++;
            if (at == from) { err = "line " + string(line) + ": strange character in <" + el.tag; break; }
            name = slice(b, from, at);
            while (is_space(buffer_peek(b, at, buffer_u8))) {
                if (buffer_peek(b, at, buffer_u8) == 10) line++;
                at++;
            }
            if (buffer_peek(b, at, buffer_u8) != 61) { err = "line " + string(line) + ": '=' missing after " + name + " in <" + el.tag; break; }
            at++;
            while (is_space(buffer_peek(b, at, buffer_u8))) {
                if (buffer_peek(b, at, buffer_u8) == 10) line++;
                at++;
            }
            q = buffer_peek(b, at, buffer_u8);
            if (q != 34 && q != 39) { err = "line " + string(line) + ": the value of " + name + " needs quotes"; break; }
            at++;
            from = at;
            while (at < size && buffer_peek(b, at, buffer_u8) != q) {
                if (buffer_peek(b, at, buffer_u8) == 10) line++;
                at++;
            }
            if (at >= size) { err = "line " + string(line) + ": the value of " + name + " is not closed"; break; }
            v = slice(b, from, at);
            at++;
            if (string_pos("&", v) > 0) v = __behavior_tree_xml_decode(v);
            for (var k = 0; k < array_length(el.attrs); k++) if (el.attrs[k][0] == name) err = "line " + string(line) + ": " + name + " twice in <" + el.tag;
            array_push(el.attrs, [name, v]);
        }
        if (err != "") break;
        if (array_length(stack) > 0) array_push(stack[array_length(stack) - 1].kids, el);
        else if (is_undefined(root)) root = el;
        else { err = "line " + string(el.line) + ": a second top element <" + el.tag + ">"; break; }
        if (!closed) array_push(stack, el);
        if (array_length(stack) > 500) { err = "line " + string(line) + ": more than 500 levels"; break; }
    }
    buffer_delete(b);
    if (err == "" && array_length(stack) > 0) err = "<" + stack[array_length(stack) - 1].tag + "> (line " + string(stack[array_length(stack) - 1].line) + ") is never closed";
    if (err == "" && is_undefined(root)) err = "no XML element in the text";
    if (err != "") __behavior_tree_fail("XML: " + err);
    return root;
}

/// @ignore &lt; &gt; &amp; &quot; &apos; &#65; &#x41;
function __behavior_tree_xml_decode(s) {
    var out = "", p, e, ent, code;
    while (true) {
        p = string_pos("&", s);
        if (p == 0) break;
        out += string_copy(s, 1, p - 1);
        s = string_delete(s, 1, p - 1);
        e = string_pos(";", s);
        if (e == 0) break;
        ent = string_copy(s, 2, e - 2);
        s = string_delete(s, 1, e);
        switch (ent) {
            case "lt": out += "<"; break;
            case "gt": out += ">"; break;
            case "amp": out += "&"; break;
            case "quot": out += "\""; break;
            case "apos": out += "'"; break;
            default:
                code = -1;
                if (string_char_at(ent, 1) == "#") {
                    if (string_char_at(ent, 2) == "x" || string_char_at(ent, 2) == "X") {
                        code = 0;
                        for (var i = 3; i <= string_length(ent); i++) {
                            var h = string_pos(string_lower(string_char_at(ent, i)), "0123456789abcdef");
                            if (h == 0) { code = -1; break; }
                            code = code * 16 + h - 1;
                        }
                    } else if (string_length(ent) > 1 && string_digits(string_delete(ent, 1, 1)) == string_delete(ent, 1, 1)) code = real(string_delete(ent, 1, 1));
                }
                out += (code > 0 && code < 1114112) ? chr(code) : "&" + ent + ";";
        }
    }
    return out + s;
}

/// @ignore The value of an attribute, or def.
function __behavior_tree_xml_attr(el, name, def = undefined) {
    for (var i = 0; i < array_length(el.attrs); i++) if (el.attrs[i][0] == name) return el.attrs[i][1];
    return def;
}

/// @ignore An element of a BehaviorTree as a node description.
function __behavior_tree_xml_node(el, format, tree_id) {
    static generic = ["Action", "Condition", "Control", "Decorator"];
    static scripts = ["_skipIf", "_successIf", "_failureIf", "_while", "_onSuccess", "_onFailure", "_onHalted", "_post"];
    var tag = el.tag, type = tag, i, n, v, d, where = "line " + string(el.line) + " (tree '" + tree_id + "'): ";
    if (array_contains(generic, tag)) {
        type = __behavior_tree_xml_attr(el, "ID");
        if (is_undefined(type) || type == "") __behavior_tree_fail(where + "<" + tag + "> without an ID");
    }
    var sub = (tag == "SubTree" || tag == "SubTreePlus");
    d = { type: sub ? "SubTree" : type, name: __behavior_tree_xml_attr(el, "name"), ports: [], kids: [], subtree: sub ? __behavior_tree_xml_attr(el, "ID", "") : "", line: el.line };
    if (sub && d.subtree == "") __behavior_tree_fail(where + "<" + tag + "> without an ID");
    for (i = 0; i < array_length(el.attrs); i++) {
        n = el.attrs[i][0];
        v = el.attrs[i][1];
        if (n == "name" || (n == "ID" && (sub || array_contains(generic, tag)))) continue;
        if (sub && (n == "__shared_blackboard" || n == "__autoremap")) {
            if (v == "true") array_push(d.ports, ["_autoremap", "true"]);
            continue;
        }
        if (array_contains(scripts, n)) __behavior_tree_fail(where + n + " needs BehaviorTree.CPP's scripting language, which GMBehaviorTree doesn't have: use a condition node");
        if (string_char_at(n, 1) == "_" && n != "_autoremap") continue;  // things editors keep for themselves
        // format 3: a SubTree maps its entries by name, without braces
        if (format == 3 && tag == "SubTree" && is_undefined(__behavior_tree_ref(v))) v = "{" + v + "}";
        array_push(d.ports, [n, v]);
    }
    for (i = 0; i < array_length(el.kids); i++) array_push(d.kids, __behavior_tree_xml_node(el.kids[i], format, tree_id));
    return d;
}

/// @ignore Reads a text file from the game's files or its save area. undefined when it can't.
function __behavior_tree_read_file(file) {
    if (os_browser != browser_not_a_browser) {
        // HTML5's buffer_load gives each letter of the file as one byte (é becomes 233, the byte order mark is gone):
        // its text functions keep the letters
        var f = file_text_open_read(file), t = "";
        if (f < 0) return undefined;
        while (!file_text_eof(f)) {
            t += file_text_read_string(f);
            file_text_readln(f);
            t += "\n";
        }
        file_text_close(f);
        return t;
    }
    var b = buffer_load(file);
    if (b < 0) return undefined;
    var size = buffer_get_size(b), z = buffer_create(size + 2, buffer_fixed, 1);
    if (size > 0) buffer_copy(b, 0, size, z, 0);
    buffer_poke(z, size, buffer_u8, 0);
    buffer_poke(z, size + 1, buffer_u8, 0);
    buffer_delete(b);
    // __behavior_tree_xml_parse reads it and deletes the buffer
    return { bytes: z, size: size };
}

/// @ignore Reads one document into trees and models, following <include>.
function __behavior_tree_xml_collect(text, base, into, level) {
    if (level > 20) __behavior_tree_fail("XML: more than 20 levels of <include>");
    var root = __behavior_tree_xml_parse(text), i, j, k, el, tid, f, t, m, p, specs, format;
    if (root.tag != "root") __behavior_tree_fail("XML: the top element is <" + root.tag + ">, not <root>");
    f = __behavior_tree_xml_attr(root, "BTCPP_format", "4");
    format = (f == "3") ? 3 : 4;
    if (f != "3" && f != "4") __behavior_tree_fail("XML: BTCPP_format " + f + " (GMBehaviorTree reads 3 and 4)");
    if (level == 0 || into.main == "") {
        m = __behavior_tree_xml_attr(root, "main_tree_to_execute", "");
        if (m != "" && into.main == "") into.main = m;
    }
    for (i = 0; i < array_length(root.kids); i++) {
        el = root.kids[i];
        switch (el.tag) {
            case "include":
                p = __behavior_tree_xml_attr(el, "path", "");
                if (p == "") __behavior_tree_fail("XML line " + string(el.line) + ": <include> without a path");
                if (__behavior_tree_xml_attr(el, "ros_pkg", "") != "") __behavior_tree_fail("XML line " + string(el.line) + ": <include ros_pkg> is for ROS");
                t = __behavior_tree_read_file(base + p);
                if (is_undefined(t)) __behavior_tree_fail("XML line " + string(el.line) + ": can't read the included file " + base + p);
                __behavior_tree_xml_collect(t, filename_path(base + p), into, level + 1);
                break;
            case "BehaviorTree":
                tid = __behavior_tree_xml_attr(el, "ID", "");
                if (tid == "") {
                    // format 3 allowed one tree without a name
                    tid = "MainTree";
                }
                if (array_length(el.kids) != 1) __behavior_tree_fail("XML line " + string(el.line) + ": <BehaviorTree ID=\"" + tid + "\"> must hold exactly one node, holds " + string(array_length(el.kids)));
                for (k = 0; k < array_length(into.ids); k++) if (into.ids[k] == tid) __behavior_tree_fail("XML line " + string(el.line) + ": two trees named '" + tid + "'");
                array_push(into.ids, tid);
                array_push(into.roots, __behavior_tree_xml_node(el.kids[0], format, tid));
                break;
            case "TreeNodesModel":
                for (j = 0; j < array_length(el.kids); j++) {
                    m = el.kids[j];
                    tid = __behavior_tree_xml_attr(m, "ID", "");
                    if (tid == "") continue;
                    specs = [];
                    for (k = 0; k < array_length(m.kids); k++) {
                        p = m.kids[k];
                        var dir = (p.tag == "output_port") ? "output" : ((p.tag == "inout_port") ? "inout" : "input");
                        var nm = __behavior_tree_xml_attr(p, "name", "");
                        if (nm != "") array_push(specs, { dir: dir, name: nm, def: __behavior_tree_xml_attr(p, "default") });
                    }
                    array_push(into.models, [tid, specs, m.tag]);
                }
                break;
            default:
                // comments in Groot2's files are elements of their own in some versions; anything else is ignored too
                break;
        }
    }
}

// ---- reading XML -------------------------------------------------------------------------------------------------------

/// @func behavior_tree_load_xml(text, [folder])
/// @desc Adds the trees of a BehaviorTree.CPP XML document (as Groot2 saves it) to the library, replacing trees of the same
/// names, and reads the port defaults of its TreeNodesModel. folder is where <include path="..."> files are looked for.
/// Returns the names of the trees, or undefined when the text can't be used (then nothing was added; behavior_tree_last_error
/// says why). Trees are checked when they are first created, when every action they use must be registered.
/// @returns {Array<String>}
function behavior_tree_load_xml(text, folder = "") {
    var lib = __behavior_tree_lib(), into = { ids: [], roots: [], models: [], main: "" }, i;
    try {
        __behavior_tree_xml_collect(text, folder, into, 0);
        if (array_length(into.ids) == 0) __behavior_tree_fail("XML: no <BehaviorTree> in it");
        if (into.main != "" && !array_contains(into.ids, into.main) && !behavior_tree_exists(into.main)) __behavior_tree_fail("XML: main_tree_to_execute is '" + into.main + "', but there is no such tree");
    } catch (e) {
        __behavior_tree_caught(e);
        return undefined;
    }
    for (i = 0; i < array_length(into.models); i++) lib.models[$ "_" + into.models[i][0]] = into.models[i][1];
    for (i = 0; i < array_length(into.ids); i++) behavior_tree_define(into.ids[i], into.roots[i]);
    lib.main = (into.main != "") ? into.main : (array_length(into.ids) == 1 ? into.ids[0] : lib.main);
    lib.error = "";
    return into.ids;
}

/// @func behavior_tree_load_file(file)
/// @desc behavior_tree_load_xml for a file: an included file of the game or one in its save area. Included files are looked
/// for next to it.
/// @returns {Array<String>}
function behavior_tree_load_file(file) {
    var t = __behavior_tree_read_file(file);
    if (is_undefined(t)) {
        __behavior_tree_lib().error = "can't read " + string(file);
        return undefined;
    }
    return behavior_tree_load_xml(t, filename_path(file));
}

/// @func behavior_tree_check(tree_id)
/// @desc Builds a tree without making a copy, to find mistakes early: true when it's fine, else false and
/// behavior_tree_last_error says what is wrong (an unknown action, a wrong number of children...).
/// @returns {Bool}
function behavior_tree_check(tree_id) {
    try {
        __behavior_tree_compiled(tree_id);
    } catch (e) {
        __behavior_tree_caught(e);
        return false;
    }
    return true;
}

// ---- writing XML ------------------------------------------------------------------------------------------------------

/// @ignore Text for an attribute.
function __behavior_tree_xml_escape(s) {
    s = string_replace_all(s, "&", "&amp;");
    s = string_replace_all(s, "<", "&lt;");
    s = string_replace_all(s, ">", "&gt;");
    s = string_replace_all(s, "\"", "&quot;");
    s = string_replace_all(s, "\n", "&#10;");
    return s;
}

/// @ignore A value as it is written in a file: numbers without lost digits.
function __behavior_tree_value_text(v) {
    if (is_string(v)) return v;
    if (is_bool(v)) return v ? "true" : "false";
    if (is_numeric(v)) {
        if (v == floor(v) && abs(v) < 1000000000000000) return string_format(v, 0, 0);
        var s = string_format(v, 0, 6);
        while (string_char_at(s, string_length(s)) == "0") s = string_delete(s, string_length(s), 1);
        if (string_char_at(s, string_length(s)) == ".") s = string_delete(s, string_length(s), 1);
        return s;
    }
    if (is_undefined(v)) return "";
    return string(v);
}

/// @ignore One node and its children as XML.
function __behavior_tree_xml_write_node(d, indent, used) {
    var pad = string_repeat("  ", indent), out = pad + "<" + d.type, i, n;
    if (d.type == "SubTree") out += " ID=\"" + __behavior_tree_xml_escape(d.subtree) + "\"";
    if (is_string(d.name) && d.name != "") out += " name=\"" + __behavior_tree_xml_escape(d.name) + "\"";
    for (i = 0; i < array_length(d.ports); i++) out += " " + d.ports[i][0] + "=\"" + __behavior_tree_xml_escape(__behavior_tree_value_text(d.ports[i][1])) + "\"";
    if (d.type != "SubTree" && !variable_struct_exists(__behavior_tree_builtins(), "_" + d.type)) {
        var u = used[$ "_" + d.type];
        if (is_undefined(u)) {
            u = [];
            used[$ "_" + d.type] = u;
            array_push(used.order, d.type);
        }
        for (i = 0; i < array_length(d.ports); i++) if (!array_contains(u, d.ports[i][0])) array_push(u, d.ports[i][0]);
    }
    n = array_length(d.kids);
    if (n == 0) return out + "/>\n";
    out += ">\n";
    for (i = 0; i < n; i++) out += __behavior_tree_xml_write_node(d.kids[i], indent + 1, used);
    return out + pad + "</" + d.type + ">\n";
}

/// @ignore <TreeNodesModel> for the node types in used (all registered ones when used.order is everything).
function __behavior_tree_xml_model(used) {
    var lib = __behavior_tree_lib(), out = "  <TreeNodesModel>\n", i, j, type, leaf, specs, tag, seen, names;
    for (i = 0; i < array_length(used.order); i++) {
        type = used.order[i];
        leaf = lib.leaves[$ "_" + type];
        tag = (!is_undefined(leaf) && leaf.kind == __BT_K_CONDITION) ? "Condition" : "Action";
        specs = [];
        if (!is_undefined(leaf)) specs = leaf.ports;
        else if (!is_undefined(lib.models[$ "_" + type])) specs = lib.models[$ "_" + type];
        seen = [];
        out += "    <" + tag + " ID=\"" + __behavior_tree_xml_escape(type) + "\">\n";
        for (j = 0; j < array_length(specs); j++) {
            array_push(seen, specs[j].name);
            out += "      <" + specs[j].dir + "_port name=\"" + __behavior_tree_xml_escape(specs[j].name) + "\""
                + (is_undefined(specs[j].def) ? "" : " default=\"" + __behavior_tree_xml_escape(__behavior_tree_value_text(specs[j].def)) + "\"") + "/>\n";
        }
        names = used[$ "_" + type];
        if (!is_undefined(names)) for (j = 0; j < array_length(names); j++) if (!array_contains(seen, names[j])) out += "      <input_port name=\"" + __behavior_tree_xml_escape(names[j]) + "\"/>\n";
        out += "    </" + tag + ">\n";
    }
    return out + "  </TreeNodesModel>\n";
}

/// @func behavior_tree_to_xml([tree_ids], [main])
/// @desc Writes trees of the library (all when tree_ids is undefined) as a BehaviorTree.CPP format 4 document, with a
/// TreeNodesModel of the actions and conditions they use, so that Groot2 can open it: build a tree in GML, then draw it on.
/// @returns {String}
function behavior_tree_to_xml(tree_ids = undefined, main = undefined) {
    var lib = __behavior_tree_lib(), ids = is_undefined(tree_ids) ? lib.order : (is_array(tree_ids) ? tree_ids : [tree_ids]), i, d;
    if (is_undefined(main)) main = array_contains(ids, lib.main) ? lib.main : (array_length(ids) > 0 ? ids[0] : "");
    var used = { order: [] };
    var out = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<root BTCPP_format=\"4\" main_tree_to_execute=\"" + __behavior_tree_xml_escape(main) + "\">\n";
    for (i = 0; i < array_length(ids); i++) {
        d = lib.defs[$ "_" + ids[i]];
        if (is_undefined(d)) continue;
        out += "  <BehaviorTree ID=\"" + __behavior_tree_xml_escape(ids[i]) + "\">\n" + __behavior_tree_xml_write_node(d, 2, used) + "  </BehaviorTree>\n";
    }
    out += "\n" + __behavior_tree_xml_model(used);
    return out + "</root>\n";
}

/// @func behavior_tree_nodes_xml()
/// @desc A TreeNodesModel of every registered action and condition with its ports: save it and import it in Groot2 as the
/// palette of your game's nodes.
/// @returns {String}
function behavior_tree_nodes_xml() {
    var lib = __behavior_tree_lib(), names = variable_struct_get_names(lib.leaves), used = { order: [] }, i;
    for (i = 0; i < array_length(names); i++) array_push(used.order, lib.leaves[$ names[i]].type_name);
    array_sort(used.order, true);
    return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<root BTCPP_format=\"4\">\n" + __behavior_tree_xml_model(used) + "</root>\n";
}
