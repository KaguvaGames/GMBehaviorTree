// GMBehaviorTree: behaviour trees for game AI, in GML, for every platform.
// Free, also in games you sell: "Uses GMBehaviorTree by Kaguva Games". See LICENSE.
//
// A tree is first described (in GML with behavior_tree_define, or from the XML that Groot2 writes with behavior_tree_load_xml),
// then made into one runnable copy per agent with behavior_tree_create, and ticked by the game with behavior_tree_tick.
// The description of each tree is turned once into flat arrays that all its copies share; a copy only holds the state of its
// nodes and its blackboard, so a tick makes no new arrays, structs or strings.

#macro BEHAVIOR_TREE_VERSION "1.0.0"

// Statuses. FAILURE and SUCCESS are 0 and 1, so a condition or action may simply return true or false.
#macro BT_FAILURE 0
#macro BT_SUCCESS 1
#macro BT_RUNNING 2
#macro BT_IDLE 3
#macro BT_SKIPPED 4

// Kinds of nodes (internal). Leaves first: everything up to __BT_K_CONDITION calls your GML.
#macro __BT_K_ACTION 1
#macro __BT_K_STATEFUL 2
#macro __BT_K_CONDITION 3
#macro __BT_K_SEQ 10
#macro __BT_K_SEQ_MEM 11
#macro __BT_K_RSEQ 12
#macro __BT_K_FB 13
#macro __BT_K_FB_MEM 14
#macro __BT_K_RFB 15
#macro __BT_K_PAR 16
#macro __BT_K_PAR_ALL 17
#macro __BT_K_ITE 18
#macro __BT_K_WDE 19
#macro __BT_K_INV 30
#macro __BT_K_FS 31
#macro __BT_K_FF 32
#macro __BT_K_REP 33
#macro __BT_K_RETRY 34
#macro __BT_K_KRUF 35
#macro __BT_K_TIMEOUT 36
#macro __BT_K_DELAY 37
#macro __BT_K_COOL 38
#macro __BT_K_ONCE 39
#macro __BT_K_SUB 40
#macro __BT_K_AS 50
#macro __BT_K_AF 51
#macro __BT_K_SLEEP 52
#macro __BT_K_SETBB 53

// ---- the library of trees and node types --------------------------------------------------------------------------

/// @ignore Everything that was defined and registered. Names are stored with "_" in front: some names (id, x, layer...)
/// can't be struct keys in browsers.
function __behavior_tree_lib() {
    static lib = { defs: {}, order: [], compiled: {}, leaves: {}, models: {}, error: "", main: "" };
    return lib;
}

/// @ignore The built-in node types: kind, fewest and most children, and the names of their settings.
function __behavior_tree_builtins() {
    static t = undefined;
    if (!is_undefined(t)) return t;
    t = {};
    var add = function(tab, names, kind, lo, hi, p1, d1, p2, d2) {
        for (var i = 0; i < array_length(names); i++) tab[$ "_" + names[i]] = { kind: kind, lo: lo, hi: hi, p1: p1, d1: d1, p2: p2, d2: d2, std: names[0] };
    };
    add(t, ["Sequence"], __BT_K_SEQ, 1, 1000000, "", 0, "", 0);
    add(t, ["SequenceWithMemory", "SequenceStar"], __BT_K_SEQ_MEM, 1, 1000000, "", 0, "", 0);
    add(t, ["ReactiveSequence"], __BT_K_RSEQ, 1, 1000000, "", 0, "", 0);
    add(t, ["Fallback", "Selector"], __BT_K_FB, 1, 1000000, "", 0, "", 0);
    add(t, ["FallbackWithMemory"], __BT_K_FB_MEM, 1, 1000000, "", 0, "", 0);
    add(t, ["ReactiveFallback"], __BT_K_RFB, 1, 1000000, "", 0, "", 0);
    add(t, ["Parallel"], __BT_K_PAR, 1, 1000000, "success_count", -1, "failure_count", 1);
    add(t, ["ParallelAll"], __BT_K_PAR_ALL, 1, 1000000, "max_failures", 1, "", 0);
    add(t, ["IfThenElse"], __BT_K_ITE, 2, 3, "", 0, "", 0);
    add(t, ["WhileDoElse"], __BT_K_WDE, 2, 3, "", 0, "", 0);
    add(t, ["Inverter"], __BT_K_INV, 1, 1, "", 0, "", 0);
    add(t, ["ForceSuccess"], __BT_K_FS, 1, 1, "", 0, "", 0);
    add(t, ["ForceFailure"], __BT_K_FF, 1, 1, "", 0, "", 0);
    add(t, ["Repeat"], __BT_K_REP, 1, 1, "num_cycles", 1, "", 0);
    add(t, ["RetryUntilSuccessful", "RetryUntilSuccesful", "Retry"], __BT_K_RETRY, 1, 1, "num_attempts", 1, "", 0);
    add(t, ["KeepRunningUntilFailure"], __BT_K_KRUF, 1, 1, "", 0, "", 0);
    add(t, ["Timeout"], __BT_K_TIMEOUT, 1, 1, "msec", 1000, "", 0);
    add(t, ["Delay"], __BT_K_DELAY, 1, 1, "delay_msec", 1000, "", 0);
    add(t, ["Cooldown"], __BT_K_COOL, 1, 1, "msec", 1000, "", 0);
    add(t, ["RunOnce"], __BT_K_ONCE, 1, 1, "then_skip", true, "", 0);
    add(t, ["AlwaysSuccess"], __BT_K_AS, 0, 0, "", 0, "", 0);
    add(t, ["AlwaysFailure"], __BT_K_AF, 0, 0, "", 0, "", 0);
    add(t, ["Sleep"], __BT_K_SLEEP, 0, 0, "msec", 1000, "", 0);
    add(t, ["SetBlackboard"], __BT_K_SETBB, 0, 0, "value", "", "output_key", "");
    return t;
}

/// @ignore Stops loading or building with a message for behavior_tree_last_error.
function __behavior_tree_fail(msg) {
    throw { behavior_tree: true, message: msg };
}

/// @ignore Turns a caught exception into the text of behavior_tree_last_error; rethrows other errors.
function __behavior_tree_caught(e) {
    var lib = __behavior_tree_lib();
    if (is_struct(e) && variable_struct_exists(e, "behavior_tree")) lib.error = e.message;
    else if (is_struct(e) && variable_struct_exists(e, "message")) lib.error = string(e.message);
    else lib.error = string(e);
    return lib.error;
}

/// @func behavior_tree_last_error()
/// @desc What went wrong in the last call that returned undefined or false: loading, building or creating a tree.
/// @returns {String}
function behavior_tree_last_error() {
    return __behavior_tree_lib().error;
}

/// @func behavior_tree_status_name(status)
/// @desc "SUCCESS", "FAILURE", "RUNNING", "IDLE" or "SKIPPED".
/// @returns {String}
function behavior_tree_status_name(status) {
    static names = ["FAILURE", "SUCCESS", "RUNNING", "IDLE", "SKIPPED"];
    if (!is_numeric(status) || status < 0 || status > 4) return "?";
    return names[status];
}

// ---- your actions and conditions ------------------------------------------------------------------------------------

/// @ignore Reads a list of ports, such as ["target", "out:path", "in:speed=3"], into structs {dir, name, def}.
function __behavior_tree_port_specs(ports) {
    var out = [], i, s, p, dir, def;
    if (is_undefined(ports)) return out;
    if (!is_array(ports)) ports = [ports];
    for (i = 0; i < array_length(ports); i++) {
        s = string(ports[i]);
        dir = "input";
        p = string_pos(":", s);
        if (p > 0) {
            switch (string_lower(string_copy(s, 1, p - 1))) {
                case "out": case "output": dir = "output"; break;
                case "inout": dir = "inout"; break;
            }
            s = string_delete(s, 1, p);
        }
        def = undefined;
        p = string_pos("=", s);
        if (p > 0) {
            def = string_delete(s, 1, p);
            s = string_copy(s, 1, p - 1);
        }
        array_push(out, { dir: dir, name: s, def: def });
    }
    return out;
}

/// @ignore Adds a leaf type.
function __behavior_tree_register(name, kind, fa, fb, fc, ports) {
    var lib = __behavior_tree_lib();
    if (!is_string(name) || name == "") show_error("GMBehaviorTree: a node type needs a name", true);
    if (variable_struct_exists(__behavior_tree_builtins(), "_" + name) || name == "SubTree") show_error("GMBehaviorTree: '" + name + "' is a built-in node type", true);
    lib.leaves[$ "_" + name] = { kind: kind, fa: fa, fb: fb, fc: fc, ports: __behavior_tree_port_specs(ports), type_name: name };
    lib.compiled = {};  // trees built from now on use the new function
}

/// @func behavior_tree_register_action(name, on_tick, [on_halted], [ports])
/// @desc Makes an action that trees can use by name. on_tick(tree) returns BT_SUCCESS, BT_FAILURE or BT_RUNNING (true and false
/// work too) and is called on every tick while the action runs. on_halted(tree) is called when the action was running and the
/// tree stops it. ports lists its ports for Groot2, such as ["target", "out:path", "in:speed=3"] (a default after "=").
/// When the tree has an owner, the functions run with self = the owner.
function behavior_tree_register_action(name, on_tick, on_halted = undefined, ports = undefined) {
    __behavior_tree_register(name, __BT_K_ACTION, on_tick, undefined, on_halted, ports);
}

/// @func behavior_tree_register_stateful(name, on_start, on_running, [on_halted], [ports])
/// @desc An action that takes time, as in BehaviorTree.CPP: on_start(tree) is called on its first tick, on_running(tree) on the
/// ticks after it while it returns BT_RUNNING, on_halted(tree) when the tree stops it while it runs.
function behavior_tree_register_stateful(name, on_start, on_running, on_halted = undefined, ports = undefined) {
    __behavior_tree_register(name, __BT_K_STATEFUL, on_start, on_running, on_halted, ports);
}

/// @func behavior_tree_register_condition(name, check, [ports])
/// @desc A condition: check(tree) returns true or false (or BT_SUCCESS / BT_FAILURE). Conditions should not take time.
function behavior_tree_register_condition(name, check, ports = undefined) {
    __behavior_tree_register(name, __BT_K_CONDITION, check, undefined, undefined, ports);
}

/// @func behavior_tree_registered(name)
/// @desc Whether a node type of this name exists: built in, or one of your actions and conditions.
/// @returns {Bool}
function behavior_tree_registered(name) {
    return variable_struct_exists(__behavior_tree_builtins(), "_" + name) || variable_struct_exists(__behavior_tree_lib().leaves, "_" + name) || name == "SubTree";
}

// ---- describing trees in GML ---------------------------------------------------------------------------------------

/// @ignore Ports given as a struct {goal: "{target}"} or as pairs [["goal", "{target}"]], as pairs.
function __behavior_tree_pairs(ports) {
    var out = [], i, names;
    if (is_undefined(ports)) return out;
    if (is_struct(ports)) {
        names = variable_struct_get_names(ports);
        array_sort(names, true);
        for (i = 0; i < array_length(names); i++) array_push(out, [names[i], variable_struct_get(ports, names[i])]);
        return out;
    }
    for (i = 0; i < array_length(ports); i++) array_push(out, [ports[i][0], ports[i][1]]);
    return out;
}

/// @func behavior_tree_node(type, [ports], [children], [name])
/// @desc Describes a node of any type, built in or registered: behavior_tree_node("Repeat", {num_cycles: 3}, child).
/// ports is a struct or an array of [name, value] pairs; a value "{key}" is the blackboard entry key. children is one node
/// or an array of them. Use the result in other nodes and in behavior_tree_define.
/// @returns {Struct}
function behavior_tree_node(type, ports = undefined, children = undefined, name = undefined) {
    var kids = [];
    if (is_struct(children)) kids = [children];
    else if (is_array(children)) kids = children;
    return { type: type, name: name, ports: __behavior_tree_pairs(ports), kids: kids, subtree: "" };
}

/// @func behavior_tree_sequence(children, [name])
/// @desc Ticks its children in order while they succeed. Fails at the first child that fails; next time it starts again from the first.
function behavior_tree_sequence(children, name = undefined) { return behavior_tree_node("Sequence", undefined, children, name); }

/// @func behavior_tree_sequence_with_memory(children, [name])
/// @desc A sequence that, after a failure, goes on from the child that failed instead of from the first.
function behavior_tree_sequence_with_memory(children, name = undefined) { return behavior_tree_node("SequenceWithMemory", undefined, children, name); }

/// @func behavior_tree_reactive_sequence(children, [name])
/// @desc A sequence that checks its children again from the first on every tick, and stops a running child when an earlier one fails.
function behavior_tree_reactive_sequence(children, name = undefined) { return behavior_tree_node("ReactiveSequence", undefined, children, name); }

/// @func behavior_tree_fallback(children, [name])
/// @desc Also called a selector: tries its children in order until one succeeds. Fails when all fail.
function behavior_tree_fallback(children, name = undefined) { return behavior_tree_node("Fallback", undefined, children, name); }

/// @func behavior_tree_fallback_with_memory(children, [name])
/// @desc A fallback that, after a success, goes on from the child that succeeded next time.
function behavior_tree_fallback_with_memory(children, name = undefined) { return behavior_tree_node("FallbackWithMemory", undefined, children, name); }

/// @func behavior_tree_reactive_fallback(children, [name])
/// @desc A fallback that tries its children again from the first on every tick, and stops a running child when an earlier one succeeds.
function behavior_tree_reactive_fallback(children, name = undefined) { return behavior_tree_node("ReactiveFallback", undefined, children, name); }

/// @func behavior_tree_parallel(children, [success_count], [failure_count], [name])
/// @desc Ticks all children on every tick. Succeeds when success_count of them succeeded, fails when failure_count failed.
/// A negative count counts from the number of children: -1 means all of them. Defaults: -1 and 1.
function behavior_tree_parallel(children, success_count = -1, failure_count = 1, name = undefined) {
    return behavior_tree_node("Parallel", [["success_count", success_count], ["failure_count", failure_count]], children, name);
}

/// @func behavior_tree_parallel_all(children, [max_failures], [name])
/// @desc Ticks all children until every one has finished, then fails if max_failures or more failed (-1: all), else succeeds.
function behavior_tree_parallel_all(children, max_failures = 1, name = undefined) {
    return behavior_tree_node("ParallelAll", [["max_failures", max_failures]], children, name);
}

/// @func behavior_tree_if_then_else(condition, then_node, [else_node], [name])
/// @desc Ticks condition once, then then_node if it succeeded or else_node if it failed (fails without one).
function behavior_tree_if_then_else(condition, then_node, else_node = undefined, name = undefined) {
    return behavior_tree_node("IfThenElse", undefined, is_undefined(else_node) ? [condition, then_node] : [condition, then_node, else_node], name);
}

/// @func behavior_tree_while_do_else(condition, do_node, [else_node], [name])
/// @desc Checks condition on every tick: while it succeeds do_node runs, else else_node; the other one is stopped.
function behavior_tree_while_do_else(condition, do_node, else_node = undefined, name = undefined) {
    return behavior_tree_node("WhileDoElse", undefined, is_undefined(else_node) ? [condition, do_node] : [condition, do_node, else_node], name);
}

/// @func behavior_tree_inverter(child, [name])
/// @desc Success becomes failure and failure success.
function behavior_tree_inverter(child, name = undefined) { return behavior_tree_node("Inverter", undefined, child, name); }

/// @func behavior_tree_force_success(child, [name])
/// @desc Succeeds when the child finished, whatever it said.
function behavior_tree_force_success(child, name = undefined) { return behavior_tree_node("ForceSuccess", undefined, child, name); }

/// @func behavior_tree_force_failure(child, [name])
/// @desc Fails when the child finished, whatever it said.
function behavior_tree_force_failure(child, name = undefined) { return behavior_tree_node("ForceFailure", undefined, child, name); }

/// @func behavior_tree_repeat(num_cycles, child, [name])
/// @desc Runs the child num_cycles times while it succeeds (-1: for ever, one run each tick). Fails when the child fails.
function behavior_tree_repeat(num_cycles, child, name = undefined) { return behavior_tree_node("Repeat", [["num_cycles", num_cycles]], child, name); }

/// @func behavior_tree_retry(num_attempts, child, [name])
/// @desc Runs the child again when it fails, up to num_attempts times (-1: for ever, one try each tick).
function behavior_tree_retry(num_attempts, child, name = undefined) { return behavior_tree_node("RetryUntilSuccessful", [["num_attempts", num_attempts]], child, name); }

/// @func behavior_tree_keep_running_until_failure(child, [name])
/// @desc Says RUNNING while the child succeeds, and fails when it fails.
function behavior_tree_keep_running_until_failure(child, name = undefined) { return behavior_tree_node("KeepRunningUntilFailure", undefined, child, name); }

/// @func behavior_tree_timeout(msec, child, [name])
/// @desc Stops the child and fails when it is still running after msec milliseconds of tree time.
function behavior_tree_timeout(msec, child, name = undefined) { return behavior_tree_node("Timeout", [["msec", msec]], child, name); }

/// @func behavior_tree_delay(msec, child, [name])
/// @desc Waits msec milliseconds (saying RUNNING), then runs the child.
function behavior_tree_delay(msec, child, name = undefined) { return behavior_tree_node("Delay", [["delay_msec", msec]], child, name); }

/// @func behavior_tree_cooldown(msec, child, [name])
/// @desc After the child finished, fails at once for msec milliseconds without ticking it.
function behavior_tree_cooldown(msec, child, name = undefined) { return behavior_tree_node("Cooldown", [["msec", msec]], child, name); }

/// @func behavior_tree_run_once(child, [then_skip], [name])
/// @desc Runs the child until it finishes once. After that it says SKIPPED (then_skip true, the default) or what the child said.
function behavior_tree_run_once(child, then_skip = true, name = undefined) { return behavior_tree_node("RunOnce", [["then_skip", then_skip]], child, name); }

/// @func behavior_tree_always_success([name])
function behavior_tree_always_success(name = undefined) { return behavior_tree_node("AlwaysSuccess", undefined, undefined, name); }

/// @func behavior_tree_always_failure([name])
function behavior_tree_always_failure(name = undefined) { return behavior_tree_node("AlwaysFailure", undefined, undefined, name); }

/// @func behavior_tree_sleep(msec, [name])
/// @desc Says RUNNING for msec milliseconds of tree time, then succeeds.
function behavior_tree_sleep(msec, name = undefined) { return behavior_tree_node("Sleep", [["msec", msec]], undefined, name); }

/// @func behavior_tree_set_blackboard(key, value, [name])
/// @desc Writes value (or "{other}", the value of another entry) into the blackboard entry key, and succeeds.
function behavior_tree_set_blackboard(key, value, name = undefined) { return behavior_tree_node("SetBlackboard", [["output_key", key], ["value", value]], undefined, name); }

/// @func behavior_tree_leaf(type, [ports], [name])
/// @desc One of your actions or conditions, by the name it was registered with: behavior_tree_leaf("MoveTo", {goal: "{target}"}).
function behavior_tree_leaf(type, ports = undefined, name = undefined) { return behavior_tree_node(type, ports, undefined, name); }

/// @func behavior_tree_subtree(tree_id, [remap], [autoremap], [name])
/// @desc Another tree inside this one, with a blackboard of its own. remap connects its entries to this tree's:
/// {goal: "{target}"} makes its entry goal this tree's target; a value without braces is a fixed value. With autoremap,
/// all its other entries are shared with this tree by name.
function behavior_tree_subtree(tree_id, remap = undefined, autoremap = false, name = undefined) {
    var d = behavior_tree_node("SubTree", remap, undefined, name);
    d.subtree = tree_id;
    if (autoremap) array_push(d.ports, ["_autoremap", true]);
    return d;
}

/// @func behavior_tree_define(tree_id, root)
/// @desc Adds a tree described with the functions above to the library, under a name. A tree of the same name is replaced.
/// @returns {String} the name
function behavior_tree_define(tree_id, root) {
    var lib = __behavior_tree_lib();
    if (!is_string(tree_id) || tree_id == "") show_error("GMBehaviorTree: a tree needs a name", true);
    if (!is_struct(root)) show_error("GMBehaviorTree: the root of '" + tree_id + "' is not a node", true);
    if (!variable_struct_exists(lib.defs, "_" + tree_id)) array_push(lib.order, tree_id);
    lib.defs[$ "_" + tree_id] = root;
    if (lib.main == "") lib.main = tree_id;
    lib.compiled = {};
    return tree_id;
}

/// @func behavior_tree_exists(tree_id)
/// @returns {Bool}
function behavior_tree_exists(tree_id) {
    return variable_struct_exists(__behavior_tree_lib().defs, "_" + tree_id);
}

/// @func behavior_tree_names()
/// @desc The names of all trees in the library, in the order they were added.
/// @returns {Array<String>}
function behavior_tree_names() {
    var l = __behavior_tree_lib().order, out = [], i;
    for (i = 0; i < array_length(l); i++) array_push(out, l[i]);
    return out;
}

/// @func behavior_tree_main()
/// @desc The tree to start with: main_tree_to_execute of the last XML loaded, otherwise the first tree defined.
/// @returns {String}
function behavior_tree_main() {
    return __behavior_tree_lib().main;
}

/// @func behavior_tree_description(tree_id)
/// @desc The description of a tree, as behavior_tree_node makes them: for tools of your own. undefined when there is none.
function behavior_tree_description(tree_id) {
    return __behavior_tree_lib().defs[$ "_" + tree_id];
}

/// @func behavior_tree_forget(tree_id)
/// @desc Removes a tree from the library. Copies made from it keep working.
function behavior_tree_forget(tree_id) {
    var lib = __behavior_tree_lib(), i = array_get_index(lib.order, tree_id);
    if (i < 0) return;
    array_delete(lib.order, i, 1);
    variable_struct_remove(lib.defs, "_" + tree_id);
    if (lib.main == tree_id) lib.main = array_length(lib.order) > 0 ? lib.order[0] : "";
    lib.compiled = {};
}

/// @func behavior_tree_forget_all()
/// @desc Empties the library of trees and of the port lists read from TreeNodesModel. Registered actions stay.
function behavior_tree_forget_all() {
    var lib = __behavior_tree_lib();
    lib.defs = {};
    lib.order = [];
    lib.models = {};
    lib.compiled = {};
    lib.main = "";
}

// ---- building: a description into flat arrays ---------------------------------------------------------------------

/// @ignore A literal value from a file: numbers and true/false become numbers and booleans, the rest stays text.
function __behavior_tree_literal(v) {
    if (!is_string(v)) return v;
    if (v == "true") return true;
    if (v == "false") return false;
    var n = string_length(v), i = 1, c, digits = 0, ok = n > 0;
    if (ok && (string_char_at(v, 1) == "-" || string_char_at(v, 1) == "+")) i = 2;
    while (ok && i <= n) {
        c = ord(string_char_at(v, i));
        if (c >= 48 && c <= 57) digits++;
        else if (c == 46) { }
        else if ((c == 101 || c == 69) && digits > 0 && i < n) {
            i++;
            c = string_char_at(v, i);
            if (c == "-" || c == "+") i++;
            if (i > n) ok = false;
            while (ok && i <= n) {
                if (ord(string_char_at(v, i)) < 48 || ord(string_char_at(v, i)) > 57) ok = false;
                i++;
            }
            break;
        } else ok = false;
        i++;
    }
    if (!ok || digits == 0 || string_count(".", v) > 1) return v;
    return real(v);
}

/// @ignore The blackboard slot of key in a scope; made when it doesn't exist and make is true (else -1).
function __behavior_tree_slot(c, scope, key, make = true) {
    var sc = c.scopes[scope], k = "_" + key, sl = sc.names[$ k];
    if (!is_undefined(sl)) return sl;
    if (sc.auto && sc.up >= 0) {
        sl = __behavior_tree_slot(c, sc.up, key, make);
        if (sl >= 0) sc.names[$ k] = sl;
        return sl;
    }
    if (!make) return -1;
    sl = c.slots;
    c.slots++;
    c.slot_names[sl] = sc.prefix + key;
    c.slot_init[sl] = undefined;
    c.slot_scope[sl] = scope;
    sc.names[$ k] = sl;
    return sl;
}

/// @ignore Whether v is "{key}". Returns the key, or undefined.
function __behavior_tree_ref(v) {
    if (!is_string(v)) return undefined;
    var n = string_length(v);
    if (n < 2 || string_char_at(v, 1) != "{" || string_char_at(v, n) != "}") return undefined;
    return string_copy(v, 2, n - 2);
}

/// @ignore A port's value in a scope: [slot or -1, literal].
function __behavior_tree_port(c, scope, pname, v) {
    var key = __behavior_tree_ref(v);
    if (is_undefined(key)) return [-1, __behavior_tree_literal(v)];
    if (key == "=") key = pname;
    if (key == "") __behavior_tree_fail("port '" + pname + "' has an empty blackboard key {}");
    if (string_char_at(key, 1) == "@") return [__behavior_tree_slot(c, 0, string_delete(key, 1, 1)), undefined];
    return [__behavior_tree_slot(c, scope, key), undefined];
}

/// @ignore The value of a pair list by name, or def.
function __behavior_tree_pair(pairs, name, def) {
    for (var i = 0; i < array_length(pairs); i++) if (pairs[i][0] == name) return pairs[i][1];
    return def;
}

/// @ignore Builds the arrays of a tree, once; all copies of it share them.
function __behavior_tree_compiled(tree_id) {
    var lib = __behavior_tree_lib(), c = lib.compiled[$ "_" + tree_id];
    if (!is_undefined(c)) return c;
    var root = lib.defs[$ "_" + tree_id];
    if (is_undefined(root)) __behavior_tree_fail("there is no tree named '" + string(tree_id) + "'");
    c = { tree_id: tree_id, n: 0, kind: [], kids: [], up: [], level: [], type_name: [], label: [], p1: [], p1s: [], p2: [], p2s: [],
          pn: [], ps: [], pv: [], pr: [], fa: [], fb: [], fc: [], scope: [], scopes: [], slots: 0, slot_names: [], slot_init: [], slot_scope: [], leaves: [],
          layout: undefined };
    array_push(c.scopes, { names: {}, up: -1, auto: false, prefix: "" });
    __behavior_tree_emit(c, root, 0, -1, 0, [tree_id]);
    lib.compiled[$ "_" + tree_id] = c;
    return c;
}

/// @ignore Adds one node and, below it, its children. Returns its index.
function __behavior_tree_emit(c, d, scope, parent, level, stack) {
    var lib = __behavior_tree_lib(), i = c.n, type, info, leaf, j, pr, kids = [], v, pp, nm, specs, sid, s2, ps, pv, pn, praw;
    if (!is_struct(d) || !variable_struct_exists(d, "type")) __behavior_tree_fail("a node of '" + c.tree_id + "' is not a node description");
    if (level > 400) __behavior_tree_fail("tree '" + c.tree_id + "' is more than 400 levels deep");
    c.n++;
    type = d.type;
    nm = d.name;
    c.kind[i] = 0;
    c.kids[i] = kids;
    c.up[i] = parent;
    c.level[i] = level;
    c.type_name[i] = type;
    c.label[i] = (is_string(nm) && nm != "") ? nm : (type == "SubTree" ? d.subtree : type);
    c.p1[i] = 0;
    c.p1s[i] = -1;
    c.p2[i] = 0;
    c.p2s[i] = -1;
    c.pn[i] = [];
    c.ps[i] = [];
    c.pv[i] = [];
    c.pr[i] = [];
    c.fa[i] = undefined;
    c.fb[i] = undefined;
    c.fc[i] = undefined;
    c.scope[i] = scope;
    var where = "node " + string(c.label[i]) + " (" + string(type) + ") in tree '" + c.tree_id + "'";
    if (type == "SubTree") {
        sid = d.subtree;
        if (!is_string(sid) || sid == "") __behavior_tree_fail(where + ": SubTree without an ID");
        if (!variable_struct_exists(lib.defs, "_" + sid)) __behavior_tree_fail(where + ": there is no tree named '" + sid + "'");
        if (array_contains(stack, sid)) __behavior_tree_fail(where + ": tree '" + sid + "' contains itself");
        if (array_length(d.kids) > 0) __behavior_tree_fail(where + ": a SubTree has no children");
        c.kind[i] = __BT_K_SUB;
        s2 = { names: {}, up: scope, auto: false, prefix: c.scopes[scope].prefix + sid + "/" };
        v = __behavior_tree_pair(d.ports, "_autoremap", false);
        s2.auto = (v == true || v == "true" || v == "1" || v == 1);
        array_push(c.scopes, s2);
        var si = array_length(c.scopes) - 1;
        for (j = 0; j < array_length(d.ports); j++) {
            pn = d.ports[j][0];
            v = d.ports[j][1];
            if (pn == "_autoremap") continue;
            pp = __behavior_tree_port(c, scope, pn, v);
            if (pp[0] >= 0) s2.names[$ "_" + pn] = pp[0];
            else {
                var sl = c.slots;
                c.slots++;
                c.slot_names[sl] = s2.prefix + pn;
                c.slot_init[sl] = pp[1];
                c.slot_scope[sl] = si;
                s2.names[$ "_" + pn] = sl;
            }
            array_push(c.pn[i], pn);
            array_push(c.ps[i], -1);
            array_push(c.pv[i], v);
            array_push(c.pr[i], v);
        }
        var st = [];
        array_copy(st, 0, stack, 0, array_length(stack));
        array_push(st, sid);
        array_push(kids, __behavior_tree_emit(c, lib.defs[$ "_" + sid], si, i, level + 1, st));
        return i;
    }
    info = __behavior_tree_builtins()[$ "_" + type];
    if (!is_undefined(info)) {
        c.kind[i] = info.kind;
        c.type_name[i] = info.std;
        if (!(is_string(nm) && nm != "")) c.label[i] = info.std;
        if (array_length(d.kids) < info.lo || array_length(d.kids) > info.hi) {
            var want = (info.lo == info.hi) ? string(info.lo) : ((info.hi > 1000) ? "at least " + string(info.lo) : string(info.lo) + " to " + string(info.hi));
            __behavior_tree_fail(where + ": needs " + want + ((info.hi == 1 || (info.hi > 1000 && info.lo == 1)) ? " child" : " children") + ", has " + string(array_length(d.kids)));
        }
        if (info.p1 != "") {
            v = __behavior_tree_pair(d.ports, info.p1, undefined);
            if (is_undefined(v) && info.p1 == "success_count") v = __behavior_tree_pair(d.ports, "success_threshold", undefined);
            if (is_undefined(v)) v = info.d1;
            pp = __behavior_tree_port(c, scope, info.p1, v);
            c.p1s[i] = pp[0];
            c.p1[i] = pp[1];
            if (pp[0] < 0 && info.kind != __BT_K_SETBB && !is_numeric(pp[1])) __behavior_tree_fail(where + ": " + info.p1 + " must be a number, not '" + string(v) + "'");
        }
        if (info.p2 != "") {
            v = __behavior_tree_pair(d.ports, info.p2, undefined);
            if (is_undefined(v) && info.p2 == "failure_count") v = __behavior_tree_pair(d.ports, "failure_threshold", undefined);
            if (is_undefined(v)) v = info.d2;
            if (info.kind == __BT_K_SETBB) {
                // output_key names an entry, with or without braces
                if (!is_string(v) || v == "") __behavior_tree_fail(where + ": SetBlackboard needs output_key");
                if (is_undefined(__behavior_tree_ref(v))) v = "{" + v + "}";
            }
            pp = __behavior_tree_port(c, scope, info.p2, v);
            c.p2s[i] = pp[0];
            c.p2[i] = pp[1];
            if (pp[0] < 0 && !is_numeric(pp[1])) __behavior_tree_fail(where + ": " + info.p2 + " must be a number, not '" + string(v) + "'");
        }
        for (j = 0; j < array_length(d.kids); j++) array_push(kids, __behavior_tree_emit(c, d.kids[j], scope, i, level + 1, stack));
        return i;
    }
    leaf = lib.leaves[$ "_" + type];
    if (is_undefined(leaf)) __behavior_tree_fail(where + ": no node type '" + string(type) + "' (register it with behavior_tree_register_action, _stateful or _condition)");
    if (array_length(d.kids) > 0) __behavior_tree_fail(where + ": an action or condition has no children");
    c.kind[i] = leaf.kind;
    c.fa[i] = leaf.fa;
    c.fb[i] = leaf.fb;
    c.fc[i] = leaf.fc;
    array_push(c.leaves, i);
    // the ports given, then the defaults of the ports declared when registering and in TreeNodesModel
    pr = [];
    for (j = 0; j < array_length(d.ports); j++) array_push(pr, d.ports[j]);
    specs = [leaf.ports, lib.models[$ "_" + type]];
    for (var q = 0; q < 2; q++) {
        if (is_undefined(specs[q])) continue;
        for (j = 0; j < array_length(specs[q]); j++) {
            var sp = specs[q][j];
            if (is_undefined(sp.def) || !is_undefined(__behavior_tree_pair(pr, sp.name, undefined))) continue;
            array_push(pr, [sp.name, sp.def]);
        }
    }
    for (j = 0; j < array_length(pr); j++) {
        pn = pr[j][0];
        praw = pr[j][1];
        pp = __behavior_tree_port(c, scope, pn, praw);
        array_push(c.pn[i], pn);
        array_push(c.ps[i], pp[0]);
        array_push(c.pv[i], pp[1]);
        array_push(c.pr[i], praw);
    }
    return i;
}

// ---- copies of trees, one for each agent ---------------------------------------------------------------------------

/// @func behavior_tree_create(tree_id, [owner])
/// @desc Makes a runnable copy of a tree from the library, with its own blackboard. With an owner (an instance or a struct),
/// every action and condition of the copy runs with self = owner. Returns undefined when the tree can't be built:
/// behavior_tree_last_error says why.
/// @returns {Struct}
function behavior_tree_create(tree_id, owner = undefined) {
    var c, t, n, i, k;
    try {
        c = __behavior_tree_compiled(tree_id);
    } catch (e) {
        __behavior_tree_caught(e);
        return undefined;
    }
    n = c.n;
    t = { c: c, tree_id: tree_id, owner: owner, n: n, status: array_create(n, BT_IDLE), a: array_create(n, 0), b: array_create(n, -1),
          d: array_create(n, 0), done: array_create(n, false), seen: array_create(n, -1), bb: array_create(c.slots, undefined),
          fa: c.fa, fb: c.fb, fc: c.fc, node: 0, ticks: 0, time: 0, logging: false, watch: false, on_change: undefined,
          log_cap: 0, log_head: 0, log_count: 0, log_node: [], log_from: [], log_to: [], log_tick: [], log_time: [], bad: 0 };
    for (i = 0; i < c.slots; i++) t.bb[i] = c.slot_init[i];
    if (!is_undefined(owner)) {
        // the functions bound to the owner, once: a tick calls them without making anything
        t.fa = array_create(n, undefined);
        t.fb = array_create(n, undefined);
        t.fc = array_create(n, undefined);
        for (k = 0; k < array_length(c.leaves); k++) {
            i = c.leaves[k];
            if (!is_undefined(c.fa[i])) t.fa[i] = method(owner, c.fa[i]);
            if (!is_undefined(c.fb[i])) t.fb[i] = method(owner, c.fb[i]);
            if (!is_undefined(c.fc[i])) t.fc[i] = method(owner, c.fc[i]);
        }
    }
    return t;
}

/// @func behavior_tree_tick(tree, [seconds])
/// @desc Ticks the tree once and returns the status of its root. seconds is the time since the last tick, for Timeout, Delay,
/// Cooldown and Sleep (default: one step at the game's speed). Tick it at the rate your game wants: every step, every few
/// steps, or several times in one step.
/// @returns {Real}
function behavior_tree_tick(tree, seconds = undefined) {
    if (is_undefined(seconds)) seconds = 1 / game_get_speed(gamespeed_fps);
    tree.time += round(seconds * 1000000);
    tree.ticks++;
    return __behavior_tree_exec(tree, tree.c, 0);
}

/// @ignore A value that a function of yours returned, as a status.
function __behavior_tree_status_of(t, i, s) {
    if (is_bool(s) || is_numeric(s)) {
        s = real(s);
        if (s == BT_SUCCESS || s == BT_FAILURE || s == BT_RUNNING || s == BT_SKIPPED) return s;
    }
    t.bad++;
    var lib = __behavior_tree_lib();
    lib.error = "node " + t.c.label[i] + " (" + t.c.type_name[i] + ") returned " + string(s) + ", not a status: counted as FAILURE";
    if (t.bad <= 3) show_debug_message("GMBehaviorTree: " + lib.error);
    return BT_FAILURE;
}

/// @ignore A setting of a node (num_cycles, msec, ...): its fixed value or the blackboard entry it names.
function __behavior_tree_param(t, c, i, second) {
    var sl = second ? c.p2s[i] : c.p1s[i];
    if (sl < 0) return second ? c.p2[i] : c.p1[i];
    var v = (sl < array_length(t.bb)) ? t.bb[sl] : undefined;
    if (is_string(v)) v = __behavior_tree_literal(v);
    if (!is_numeric(v)) return second ? c.p2[i] : 0;
    return v;
}

/// @ignore Ticks node i and returns its status. The heart of it: no arrays, structs or strings are made here, and the most
/// common nodes come first (a switch in GML tries its cases one after the other).
function __behavior_tree_exec(t, c, i) {
    var st = t.status, old = st[i], k = c.kind[i], s = BT_FAILURE, ch, n, j, r, x1, x2, x3, ta;
    if (k <= __BT_K_CONDITION) {
        // your action or condition
        t.node = i;
        if (k == __BT_K_STATEFUL && old == BT_RUNNING) s = t.fb[i](t);
        else s = t.fa[i](t);
        if (!is_real(s)) s = __behavior_tree_status_of(t, i, s);
    } else if (k < __BT_K_INV) {
        ch = c.kids[i];
        n = array_length(ch);
        switch (k) {
            case __BT_K_RSEQ:
            case __BT_K_RFB:
                x1 = (k == __BT_K_RSEQ) ? BT_FAILURE : BT_SUCCESS;  // the status that ends it early
                x2 = 0;
                s = (x1 == BT_FAILURE) ? BT_SUCCESS : BT_FAILURE;
                for (j = 0; j < n; j++) {
                    r = __behavior_tree_exec(t, c, ch[j]);
                    if (r == BT_RUNNING || r == x1) { s = r; break; }
                    if (r == BT_SKIPPED) x2++;
                }
                // a child further on may still run from an earlier tick
                for (j = j + 1; j < n; j++) if (st[ch[j]] == BT_RUNNING) __behavior_tree_halt(t, c, ch[j]);
                if (x2 >= n && s != BT_RUNNING && s != x1) s = BT_SKIPPED;
                break;
            case __BT_K_SEQ:
            case __BT_K_SEQ_MEM:
            case __BT_K_FB:
            case __BT_K_FB_MEM:
                ta = t.a;
                j = ta[i];
                x1 = (k == __BT_K_SEQ || k == __BT_K_SEQ_MEM) ? BT_FAILURE : BT_SUCCESS;  // the status that ends it early
                if (old != BT_RUNNING) {
                    if (k == __BT_K_SEQ || k == __BT_K_FB) j = 0;
                    t.d[i] = 0;
                }
                s = (x1 == BT_FAILURE) ? BT_SUCCESS : BT_FAILURE;
                while (j < n) {
                    r = __behavior_tree_exec(t, c, ch[j]);
                    if (r == BT_RUNNING || r == x1) { s = r; break; }
                    if (r == BT_SKIPPED) t.d[i]++;
                    j++;
                }
                if (s == BT_RUNNING) ta[i] = j;
                else if (s == x1) ta[i] = (k == __BT_K_SEQ_MEM || k == __BT_K_FB_MEM) ? j : 0;
                else {
                    ta[i] = 0;
                    if (t.d[i] >= n) s = BT_SKIPPED;
                }
                break;
            case __BT_K_PAR:
            case __BT_K_PAR_ALL:
                ta = t.a;
                if (old != BT_RUNNING) {
                    ta[i] = 0;   // successes
                    t.b[i] = 0;  // failures
                    t.d[i] = 0;  // skipped
                    for (j = 0; j < n; j++) t.done[ch[j]] = false;
                }
                x1 = (c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false);
                if (x1 < 0) x1 = max(n + x1 + 1, 0);
                if (k == __BT_K_PAR) {
                    x2 = (c.p2s[i] < 0) ? c.p2[i] : __behavior_tree_param(t, c, i, true);
                    if (x2 < 0) x2 = max(n + x2 + 1, 0);
                } else {
                    x2 = x1;  // max_failures
                    x1 = -1;
                }
                s = BT_RUNNING;
                for (j = 0; j < n; j++) {
                    x3 = ch[j];
                    if (t.done[x3]) continue;
                    r = __behavior_tree_exec(t, c, x3);
                    if (r == BT_RUNNING) continue;
                    t.done[x3] = true;
                    if (r == BT_SUCCESS) ta[i]++;
                    else if (r == BT_FAILURE) t.b[i]++;
                    else t.d[i]++;
                    if (x1 >= 0) {
                        if (ta[i] >= x1) { s = BT_SUCCESS; break; }
                        if (t.b[i] >= x2 || n - t.d[i] - t.b[i] < x1) { s = BT_FAILURE; break; }
                    }
                }
                if (s == BT_RUNNING && ta[i] + t.b[i] + t.d[i] >= n) {
                    if (t.d[i] >= n) s = BT_SKIPPED;
                    else if (x1 >= 0) s = (ta[i] >= x1) ? BT_SUCCESS : BT_FAILURE;
                    else s = (t.b[i] >= x2 && x2 > 0) ? BT_FAILURE : BT_SUCCESS;
                }
                if (s != BT_RUNNING) for (j = 0; j < n; j++) if (st[ch[j]] == BT_RUNNING) __behavior_tree_halt(t, c, ch[j]);
                break;
            case __BT_K_ITE:
                ta = t.a;
                if (old != BT_RUNNING) ta[i] = 0;
                s = -1;
                if (ta[i] == 0) {
                    r = __behavior_tree_exec(t, c, ch[0]);
                    if (r == BT_SUCCESS) ta[i] = 1;
                    else if (r == BT_FAILURE) {
                        if (n == 3) ta[i] = 2;
                        else s = BT_FAILURE;
                    } else s = r;
                }
                if (s == -1) {
                    s = __behavior_tree_exec(t, c, ch[ta[i]]);
                    if (s != BT_RUNNING) ta[i] = 0;
                }
                break;
            case __BT_K_WDE:
                r = __behavior_tree_exec(t, c, ch[0]);
                if (r == BT_SUCCESS) {
                    if (n == 3 && st[ch[2]] == BT_RUNNING) __behavior_tree_halt(t, c, ch[2]);
                    s = __behavior_tree_exec(t, c, ch[1]);
                } else if (r == BT_FAILURE) {
                    if (st[ch[1]] == BT_RUNNING) __behavior_tree_halt(t, c, ch[1]);
                    s = (n == 3) ? __behavior_tree_exec(t, c, ch[2]) : BT_FAILURE;
                } else s = r;
                break;
        }
    } else {
        // decorators and built-in leaves
        switch (k) {
            case __BT_K_SUB:
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                break;
            case __BT_K_FS:
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                if (s == BT_FAILURE) s = BT_SUCCESS;
                break;
            case __BT_K_FF:
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                if (s == BT_SUCCESS) s = BT_FAILURE;
                break;
            case __BT_K_INV:
                r = __behavior_tree_exec(t, c, c.kids[i][0]);
                s = (r == BT_SUCCESS) ? BT_FAILURE : ((r == BT_FAILURE) ? BT_SUCCESS : r);
                break;
            case __BT_K_COOL:
                if (old != BT_RUNNING && t.time < t.b[i]) break;  // still cooling down: FAILURE
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                if (s == BT_SUCCESS || s == BT_FAILURE) t.b[i] = t.time + round(((c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false)) * 1000);
                break;
            case __BT_K_TIMEOUT:
                if (old != BT_RUNNING) t.b[i] = t.time + round(((c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false)) * 1000);
                else if (t.time >= t.b[i]) {
                    __behavior_tree_halt(t, c, c.kids[i][0]);
                    break;  // FAILURE
                }
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                break;
            case __BT_K_SLEEP:
                if (old != BT_RUNNING) t.b[i] = t.time + round(((c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false)) * 1000);
                s = (t.time >= t.b[i]) ? BT_SUCCESS : BT_RUNNING;
                break;
            case __BT_K_REP:
            case __BT_K_RETRY:
                ta = t.a;
                if (old != BT_RUNNING) ta[i] = 0;
                x1 = (c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false);
                x2 = (k == __BT_K_REP) ? BT_SUCCESS : BT_FAILURE;  // the status that goes round again
                if (x1 == 0) { s = x2; break; }
                x3 = c.kids[i][0];
                while (true) {
                    r = __behavior_tree_exec(t, c, x3);
                    if (r != x2) { s = r; break; }
                    ta[i]++;
                    if (x1 < 0) { s = BT_RUNNING; break; }  // for ever: one run each tick
                    if (ta[i] >= x1) { s = r; break; }
                }
                break;
            case __BT_K_KRUF:
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                if (s == BT_SUCCESS) s = BT_RUNNING;
                break;
            case __BT_K_DELAY:
                ta = t.a;
                if (old != BT_RUNNING) {
                    t.b[i] = t.time + round(((c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false)) * 1000);
                    ta[i] = 0;
                }
                s = BT_RUNNING;
                if (ta[i] == 0 && t.time >= t.b[i]) ta[i] = 1;
                if (ta[i] == 1) s = __behavior_tree_exec(t, c, c.kids[i][0]);
                break;
            case __BT_K_ONCE:
                if (t.a[i] == 1) {
                    s = ((c.p1s[i] < 0) ? c.p1[i] : __behavior_tree_param(t, c, i, false)) ? BT_SKIPPED : t.b[i];
                    break;
                }
                s = __behavior_tree_exec(t, c, c.kids[i][0]);
                if (s == BT_SUCCESS || s == BT_FAILURE) {
                    t.a[i] = 1;
                    t.b[i] = s;
                }
                break;
            case __BT_K_AS:
                s = BT_SUCCESS;
                break;
            case __BT_K_AF:
                break;
            case __BT_K_SETBB:
                x1 = c.p1s[i];
                t.bb[c.p2s[i]] = (x1 < 0) ? c.p1[i] : ((x1 < array_length(t.bb)) ? t.bb[x1] : undefined);
                s = BT_SUCCESS;
                break;
        }
    }
    if (s != old) {
        if (t.logging) __behavior_tree_note(t, i, old, s);
        st[i] = s;
    }
    if (t.watch) t.seen[i] = t.ticks;
    return s;
}

/// @ignore Stops node i if it is running, and everything running below it.
function __behavior_tree_halt(t, c, i) {
    var st = t.status;
    if (st[i] != BT_RUNNING) return;
    var k = c.kind[i];
    if (k <= __BT_K_CONDITION) {
        if (!is_undefined(t.fc[i])) {
            t.node = i;
            t.fc[i](t);
        }
    } else {
        var ch = c.kids[i], n = array_length(ch);
        for (var j = 0; j < n; j++) if (st[ch[j]] == BT_RUNNING) __behavior_tree_halt(t, c, ch[j]);
        if (k == __BT_K_SEQ_MEM || k == __BT_K_FB_MEM) t.a[i] = 0;
    }
    if (t.logging) __behavior_tree_note(t, i, BT_RUNNING, BT_IDLE);
    st[i] = BT_IDLE;
}

/// @func behavior_tree_halt(tree)
/// @desc Stops everything that runs in the tree (actions get their on_halted). The next tick starts afresh.
function behavior_tree_halt(tree) {
    __behavior_tree_halt(tree, tree.c, 0);
}

/// @func behavior_tree_reset(tree, [clear_blackboard])
/// @desc Halts the tree and forgets the memory of its nodes: RunOnce runs again, Cooldowns are over, SequenceWithMemory starts
/// from the first child. The blackboard keeps its values unless clear_blackboard is true (then it gets its first values back).
function behavior_tree_reset(tree, clear_blackboard = false) {
    var c = tree.c, n = tree.n, i;
    __behavior_tree_halt(tree, c, 0);
    for (i = 0; i < n; i++) {
        tree.status[i] = BT_IDLE;
        tree.a[i] = 0;
        tree.b[i] = -1;
        tree.d[i] = 0;
        tree.done[i] = false;
        tree.seen[i] = -1;
    }
    if (clear_blackboard) {
        tree.bb = array_create(c.slots, undefined);
        for (i = 0; i < c.slots; i++) tree.bb[i] = c.slot_init[i];
    }
}

/// @func behavior_tree_destroy(tree)
/// @desc Halts the tree so that running actions can clean up. The copy may be dropped afterwards; nothing else needs freeing.
function behavior_tree_destroy(tree) {
    if (is_struct(tree)) __behavior_tree_halt(tree, tree.c, 0);
}

/// @func behavior_tree_status(tree)
/// @desc The status of the root after the last tick (BT_IDLE before the first).
function behavior_tree_status(tree) {
    return tree.status[0];
}

/// @func behavior_tree_owner(tree)
/// @desc The owner given to behavior_tree_create.
function behavior_tree_owner(tree) {
    return tree.owner;
}

/// @func behavior_tree_time(tree)
/// @desc The tree's own clock, in seconds: the sum of the seconds of all its ticks.
function behavior_tree_time(tree) {
    return tree.time / 1000000;
}

/// @func behavior_tree_ticks(tree)
/// @desc How many times the tree was ticked.
function behavior_tree_ticks(tree) {
    return tree.ticks;
}

/// @func behavior_tree_name(tree)
/// @desc The name of the tree the copy was made from.
function behavior_tree_name(tree) {
    return tree.tree_id;
}

// ---- ports and the blackboard ---------------------------------------------------------------------------------------

/// @func behavior_tree_input(tree, port, [default])
/// @desc In an action or condition: the value of one of its ports. A port "{key}" gives the blackboard entry key, others the
/// value written in the tree (numbers and true/false as such). default when the port or the entry has no value.
function behavior_tree_input(tree, port, def = undefined) {
    var i = tree.node, c = tree.c, names = c.pn[i], n = array_length(names), j, sl, v;
    for (j = 0; j < n; j++) {
        if (names[j] != port) continue;
        sl = c.ps[i][j];
        if (sl < 0) v = c.pv[i][j];
        else if (sl < array_length(tree.bb)) v = tree.bb[sl];
        else v = undefined;
        return is_undefined(v) ? def : v;
    }
    return def;
}

/// @func behavior_tree_input_text(tree, port, [default])
/// @desc Like behavior_tree_input, but a value written in the tree comes as the text that was written ("007" stays "007").
function behavior_tree_input_text(tree, port, def = undefined) {
    var i = tree.node, c = tree.c, names = c.pn[i], n = array_length(names), j;
    for (j = 0; j < n; j++) {
        if (names[j] != port) continue;
        if (c.ps[i][j] < 0) return is_undefined(c.pr[i][j]) ? def : string(c.pr[i][j]);
        return behavior_tree_input(tree, port, def);
    }
    return def;
}

/// @func behavior_tree_output(tree, port, value)
/// @desc In an action or condition: writes value through one of its ports into the blackboard. A port the node wasn't given
/// writes to the entry of the same name. Returns false when the port holds a fixed value instead of "{key}".
/// @returns {Bool}
function behavior_tree_output(tree, port, value) {
    var i = tree.node, c = tree.c, names = c.pn[i], n = array_length(names), j, sl;
    for (j = 0; j < n; j++) {
        if (names[j] != port) continue;
        sl = c.ps[i][j];
        if (sl < 0) return false;
        tree.bb[sl] = value;
        return true;
    }
    sl = __behavior_tree_slot(c, c.scope[i], port);
    tree.bb[sl] = value;
    return true;
}

/// @func behavior_tree_has_port(tree, port)
/// @desc In an action or condition: whether the node was given this port.
function behavior_tree_has_port(tree, port) {
    var names = tree.c.pn[tree.node];
    for (var j = 0; j < array_length(names); j++) if (names[j] == port) return true;
    return false;
}

/// @func behavior_tree_blackboard_key(tree, name)
/// @desc A number for a blackboard entry of the tree (made when it doesn't exist). Pass it instead of the name to
/// behavior_tree_blackboard_get and _set: faster when you read or write every step.
/// @returns {Real}
function behavior_tree_blackboard_key(tree, name) {
    return __behavior_tree_slot(tree.c, 0, name);
}

/// @func behavior_tree_blackboard_set(tree, key, value)
/// @desc Writes an entry of the tree's blackboard. key is a name or a number from behavior_tree_blackboard_key.
function behavior_tree_blackboard_set(tree, key, value) {
    var sl = is_string(key) ? __behavior_tree_slot(tree.c, 0, key) : key;
    tree.bb[sl] = value;
}

/// @func behavior_tree_blackboard_get(tree, key, [default])
/// @desc Reads an entry of the tree's blackboard; default when it has no value.
function behavior_tree_blackboard_get(tree, key, def = undefined) {
    var sl = is_string(key) ? __behavior_tree_slot(tree.c, 0, key, false) : key;
    if (sl < 0 || sl >= array_length(tree.bb)) return def;
    var v = tree.bb[sl];
    return is_undefined(v) ? def : v;
}

/// @func behavior_tree_blackboard_has(tree, key)
/// @desc Whether an entry of the tree's blackboard has a value.
function behavior_tree_blackboard_has(tree, key) {
    return !is_undefined(behavior_tree_blackboard_get(tree, key));
}

/// @func behavior_tree_blackboard_unset(tree, key)
/// @desc Removes the value of an entry (it reads undefined again).
function behavior_tree_blackboard_unset(tree, key) {
    var sl = is_string(key) ? __behavior_tree_slot(tree.c, 0, key, false) : key;
    if (sl >= 0 && sl < array_length(tree.bb)) tree.bb[sl] = undefined;
}

/// @func behavior_tree_blackboard_names(tree, [deep])
/// @desc The names of the entries of the tree's blackboard. With deep, also those of its subtrees, as "Subtree/name".
/// @returns {Array<String>}
function behavior_tree_blackboard_names(tree, deep = false) {
    var c = tree.c, out = [], i;
    for (i = 0; i < c.slots; i++) if (deep || c.slot_scope[i] == 0) array_push(out, c.slot_names[i]);
    return out;
}

/// @func behavior_tree_blackboard_copy(from, to)
/// @desc Copies all values of one tree's blackboard into another's, entry by entry with the same name (top level only).
function behavior_tree_blackboard_copy(from, to) {
    var names = behavior_tree_blackboard_names(from), i;
    for (i = 0; i < array_length(names); i++) behavior_tree_blackboard_set(to, names[i], behavior_tree_blackboard_get(from, names[i]));
}

// ---- looking inside ---------------------------------------------------------------------------------------------------

/// @func behavior_tree_node_count(tree)
function behavior_tree_node_count(tree) { return tree.n; }

/// @func behavior_tree_node_name(tree, node)
/// @desc The name of a node (its name attribute, else its type). Nodes are numbered from 0, the root, in the order of the file.
function behavior_tree_node_name(tree, node) { return tree.c.label[node]; }

/// @func behavior_tree_node_type(tree, node)
/// @desc The type of a node: "Sequence", "Timeout", your action's name, "SubTree"...
function behavior_tree_node_type(tree, node) { return tree.c.type_name[node]; }

/// @func behavior_tree_node_status(tree, node)
function behavior_tree_node_status(tree, node) { return tree.status[node]; }

/// @func behavior_tree_node_parent(tree, node)
/// @desc The parent of a node, -1 for the root.
function behavior_tree_node_parent(tree, node) { return tree.c.up[node]; }

/// @func behavior_tree_node_level(tree, node)
/// @desc How deep a node is: 0 for the root.
function behavior_tree_node_level(tree, node) { return tree.c.level[node]; }

/// @func behavior_tree_node_children(tree, node)
/// @returns {Array<Real>}
function behavior_tree_node_children(tree, node) {
    var out = [];
    array_copy(out, 0, tree.c.kids[node], 0, array_length(tree.c.kids[node]));
    return out;
}

/// @func behavior_tree_watch(tree, [on])
/// @desc Keeps track of which nodes each tick reached, for behavior_tree_node_ticked and the faded nodes of the debug view.
/// Drawing a tree or logging it turns this on by itself; off, a tick is a little faster.
function behavior_tree_watch(tree, on = true) { tree.watch = on; }

/// @func behavior_tree_node_ticked(tree, node)
/// @desc Whether the node was ticked in the last tick of the tree (see behavior_tree_watch).
function behavior_tree_node_ticked(tree, node) { return tree.seen[node] == tree.ticks; }

/// @func behavior_tree_find(tree, name)
/// @desc The first node with this name (or type), -1 if none.
function behavior_tree_find(tree, name) {
    for (var i = 0; i < tree.n; i++) if (tree.c.label[i] == name) return i;
    for (i = 0; i < tree.n; i++) if (tree.c.type_name[i] == name) return i;
    return -1;
}

/// @func behavior_tree_current(tree)
/// @desc The deepest running node: the action the agent is busy with. -1 when nothing runs.
function behavior_tree_current(tree) {
    var c = tree.c, st = tree.status, i = 0, ch, j, deeper;
    if (st[0] != BT_RUNNING) return -1;
    while (true) {
        ch = c.kids[i];
        deeper = -1;
        for (j = 0; j < array_length(ch); j++) if (st[ch[j]] == BT_RUNNING) { deeper = ch[j]; break; }
        if (deeper < 0) return i;
        i = deeper;
    }
}

/// @func behavior_tree_current_name(tree)
/// @desc The name of behavior_tree_current, "" when nothing runs.
function behavior_tree_current_name(tree) {
    var i = behavior_tree_current(tree);
    return i < 0 ? "" : tree.c.label[i];
}

// ---- the log of status changes -------------------------------------------------------------------------------------

/// @func behavior_tree_log_enable(tree, [capacity], [callback])
/// @desc Starts writing down every change of a node's status: the last capacity changes are kept (0 stops it). callback, if
/// given, is called for each change as callback(tree, node, from, to).
function behavior_tree_log_enable(tree, capacity = 256, callback = undefined) {
    tree.log_cap = max(0, capacity);
    tree.log_head = 0;
    tree.log_count = 0;
    tree.log_node = array_create(tree.log_cap, 0);
    tree.log_from = array_create(tree.log_cap, 0);
    tree.log_to = array_create(tree.log_cap, 0);
    tree.log_tick = array_create(tree.log_cap, 0);
    tree.log_time = array_create(tree.log_cap, 0);
    tree.on_change = callback;
    tree.logging = tree.log_cap > 0 || !is_undefined(callback);
    if (tree.logging) tree.watch = true;
}

/// @ignore Writes down one change.
function __behavior_tree_note(t, i, from, to) {
    if (t.log_cap > 0) {
        var h = t.log_head;
        t.log_node[h] = i;
        t.log_from[h] = from;
        t.log_to[h] = to;
        t.log_tick[h] = t.ticks;
        t.log_time[h] = t.time;
        t.log_head = (h + 1) mod t.log_cap;
        if (t.log_count < t.log_cap) t.log_count++;
    }
    if (!is_undefined(t.on_change)) t.on_change(t, i, from, to);
}

/// @func behavior_tree_log_count(tree)
/// @desc How many changes are kept.
function behavior_tree_log_count(tree) { return tree.log_count; }

/// @func behavior_tree_log_get(tree, index)
/// @desc One change, 0 the oldest kept: {node, name, from, to, tick, time} (time in seconds).
function behavior_tree_log_get(tree, index) {
    if (index < 0 || index >= tree.log_count) return undefined;
    var h = (tree.log_head - tree.log_count + index + tree.log_cap) mod tree.log_cap, i = tree.log_node[h];
    return { node: i, name: tree.c.label[i], from: tree.log_from[h], to: tree.log_to[h], tick: tree.log_tick[h], time: tree.log_time[h] / 1000000 };
}

/// @func behavior_tree_log_text(tree, [last])
/// @desc The last changes as lines of text ("12 3.200s Chase: IDLE -> RUNNING"), oldest first.
/// @returns {String}
function behavior_tree_log_text(tree, last = 1000000) {
    var out = "", n = tree.log_count, k, h, i;
    for (k = max(0, n - last); k < n; k++) {
        h = (tree.log_head - n + k + tree.log_cap) mod tree.log_cap;
        i = tree.log_node[h];
        out += string(tree.log_tick[h]) + " " + string_format(tree.log_time[h] / 1000000, 1, 3) + "s " + tree.c.label[i] + ": "
            + behavior_tree_status_name(tree.log_from[h]) + " -> " + behavior_tree_status_name(tree.log_to[h]) + "\n";
    }
    return out;
}

/// @func behavior_tree_log_clear(tree)
function behavior_tree_log_clear(tree) {
    tree.log_head = 0;
    tree.log_count = 0;
}
