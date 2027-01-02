// The self-test of GMBehaviorTree. It runs with GMBEHAVIORTREE_AUTOTEST=1, the argument -autotest, ?autotest=1 in a browser,
// or the word autotest in an included file demo_switches.txt. The log (gmbehaviortree_log.txt) ends with RESULT=PASS or
// RESULT=FAIL; in a browser it is sent to the test server. "SUM" lines are checksums that must be the same on every platform.

function test_web() {
    return os_browser != browser_not_a_browser;
}

function test_log(line) {
    array_push(global.test.lines, line);
    show_debug_message("[gmbt] " + line);
    if (test_web()) return;
    var f = file_text_open_append("gmbehaviortree_log.txt");  // at once: a crash must not take the log with it
    file_text_write_string(f, line);
    file_text_writeln(f);
    file_text_close(f);
}

function test_ok(good, what) {
    if (good) {
        global.test.pass++;
        return true;
    }
    global.test.fail++;
    if (global.test.fail <= 80) test_log("FAIL " + global.test.title + ": " + what);
    return false;
}

function test_same(a, b, what) {
    return test_ok(typeof(a) == typeof(b) && a == b, what + ": " + string(a) + " (" + typeof(a) + "), expected " + string(b) + " (" + typeof(b) + ")");
}

/// Two hashes of the bytes of a text, as 16 hex digits. Only + * mod on whole numbers below 2^53: the same everywhere.
function test_hash(text) {
    var n = string_byte_length(text), b = buffer_create(n + 1, buffer_fixed, 1), h1 = 5381, h2 = 7, i, c;
    buffer_write(b, buffer_text, text);
    for (i = 0; i < n; i++) {
        c = buffer_peek(b, i, buffer_u8);
        h1 = (h1 * 33 + c) mod 4294967296;
        h2 = (h2 * 131 + c + 1) mod 2147483647;
    }
    buffer_delete(b);
    return test_hex(h1, 8) + test_hex(h2, 8);
}

function test_hex(v, digits) {
    var s = "";
    repeat (digits) {
        s = string_char_at("0123456789abcdef", (v mod 16) + 1) + s;
        v = floor(v / 16);
    }
    return s;
}

/// Writes a checksum line: the same text must give the same line on every platform.
function test_sum(name, text) {
    var h = test_hash(text);
    array_push(global.test.sums, name + " " + h);
    test_log("SUM " + name + " " + h + " (" + string(string_length(text)) + " chars)");
    test_save_text("gmbehaviortree_sum_" + name + ".txt", text);
}

function test_save_text(file, text) {
    if (test_web()) {
        http_request("/save?name=" + file, "POST", ds_map_create(), text);
        return;
    }
    var b = buffer_create(string_byte_length(text) + 1, buffer_grow, 1);
    buffer_write(b, buffer_text, text);
    buffer_save(b, file);
    buffer_delete(b);
}

/// A whole number from 0 to n - 1 (Park and Miller).
function test_rand(o, n) {
    o.rng = (o.rng * 16807) mod 2147483647;
    return o.rng mod n;
}

function test_letter(s) {
    return string_char_at("FSRIK", s + 1);
}

// ---- the queue ------------------------------------------------------------------------------------------------------

function test_begin() {
    global.test = { lines: [], sums: [], pass: 0, fail: 0, jobs: [], done: false, quit_in: 30, title: "", t0: get_timer(), speed: [] };
    if (!test_web() && file_exists("gmbehaviortree_log.txt")) file_delete("gmbehaviortree_log.txt");
    test_log("GMBehaviorTree " + BEHAVIOR_TREE_VERSION + ", GameMaker " + GM_runtime_version + (test_web() ? ", browser" : ", os " + string(os_type)) + (code_is_compiled() ? ", compiled" : ""));
    test_add("statuses and true/false", test_statuses);
    test_add("sequences", test_sequences);
    test_add("fallbacks", test_fallbacks);
    test_add("reactive nodes", test_reactive);
    test_add("parallel", test_parallel);
    test_add("if, while", test_branches);
    test_add("decorators", test_decorators);
    test_add("time", test_time);
    test_add("skipped and run once", test_skipped);
    test_add("halting", test_halting);
    test_add("ports", test_ports);
    test_add("blackboard and subtrees", test_blackboard);
    test_add("XML reading", test_xml_reading);
    test_add("XML files", test_xml_files);
    test_add("XML round trip", test_xml_round_trip);
    test_add("mistakes", test_mistakes);
    test_add("log", test_logging);
    test_add("random trees", test_fuzz);
    test_add("debug view", test_debug_view);
    test_add("demo: guards", test_demo_run);
    test_add("demo: buttons", test_demo_buttons);
    test_add("speed", test_speed);
    test_add("speed of GML itself", test_basics);
    test_add("the scenes with one tree each", test_stages);
}

function test_add(name, f) {
    array_push(global.test.jobs, { title: name, f: f });
}

/// One job a frame, from the Draw event (some draw on surfaces).
function test_step() {
    var T = global.test;
    if (T.done) {
        T.quit_in--;
        if (T.quit_in == 0 && !test_web()) game_end();
        return;
    }
    if (array_length(T.jobs) == 0) {
        test_finish();
        return;
    }
    var job = T.jobs[0];
    array_delete(T.jobs, 0, 1);
    T.title = job.title;
    var p0 = T.pass, f0 = T.fail, t0 = get_timer();
    job.f();
    test_log(job.title + ": " + string(T.pass - p0) + " passed, " + string(T.fail - f0) + " failed, " + string(round((get_timer() - t0) / 1000)) + " ms");
}

function test_finish() {
    var T = global.test, alltext = "";
    for (var i = 0; i < array_length(T.sums); i++) alltext += T.sums[i] + "\n";
    test_log("HASH " + test_hash(alltext) + " of " + string(array_length(T.sums)) + " checksums");
    for (i = 0; i < array_length(T.speed); i++) test_log(T.speed[i]);
    test_log("RESULT=" + (T.fail == 0 ? "PASS" : "FAIL") + " passed " + string(T.pass) + " failed " + string(T.fail) + " in " + string(round((get_timer() - T.t0) / 1000000)) + " s");
    if (test_web()) {
        var text = "";
        for (i = 0; i < array_length(T.lines); i++) text += T.lines[i] + "\n";
        test_save_text("gmbehaviortree_log.txt", text);
    }
    T.done = true;
}

// ---- scripted leaves --------------------------------------------------------------------------------------------------

/// Leaves whose answers are written in the tree: seq="RRS" says RUNNING, RUNNING, then SUCCESS for ever. They write what
/// they did into the owner's trace.
/// The next letter of a scripted leaf's seq port; counts the calls of each node in the owner.
function test_pick(bt) {
    var o = behavior_tree_owner(bt), s = behavior_tree_input_text(bt, "seq", "S"), k = o.calls[bt.node];
    o.calls[bt.node] = k + 1;
    return string_char_at(s, min(k + 1, string_length(s)));
}

/// A scripted leaf's answer, written into the owner's trace with a mark ("", "+" start, "." running).
function test_answer(bt, mark) {
    var o = behavior_tree_owner(bt), ch = test_pick(bt);
    o.trace += behavior_tree_node_name(bt, bt.node) + ":" + mark + ch + " ";
    return string_pos(ch, "FSRIK") - 1;
}

function test_register_nodes() {
    behavior_tree_register_action("T", function(bt) { return test_answer(bt, ""); }, undefined, ["seq=S"]);
    behavior_tree_register_stateful("TA", function(bt) { return test_answer(bt, "+"); }, function(bt) { return test_answer(bt, "."); }, function(bt) {
        var o = behavior_tree_owner(bt);
        o.trace += behavior_tree_node_name(bt, bt.node) + ":~ ";
        o.halts++;
    }, ["seq=R"]);
    behavior_tree_register_condition("TC", function(bt) {
        var o = behavior_tree_owner(bt), v = behavior_tree_input(bt, "v", false) == true;
        o.trace += behavior_tree_node_name(bt, bt.node) + ":" + (v ? "S" : "F") + " ";
        return v;
    }, ["v={v}"]);
    behavior_tree_register_action("TCopy", function(bt) {
        behavior_tree_output(bt, "to", behavior_tree_input(bt, "from"));
        return BT_SUCCESS;
    }, undefined, ["from", "out:to"]);
    behavior_tree_register_action("TPorts", function(bt) {
        var o = behavior_tree_owner(bt);
        o.got = [behavior_tree_input(bt, "num"), behavior_tree_input(bt, "flag"), behavior_tree_input_text(bt, "code"), behavior_tree_input(bt, "code"),
                 behavior_tree_has_port(bt, "num"), behavior_tree_has_port(bt, "zzz"), behavior_tree_output(bt, "lit", 1), behavior_tree_output(bt, "free", 5),
                 behavior_tree_input(bt, "deflt"), behavior_tree_input(bt, "missing", "dflt"), behavior_tree_input(bt, "word")];
        return true;
    }, undefined, ["num", "deflt=42"]);
    behavior_tree_register_action("TModel", function(bt) {
        behavior_tree_owner(bt).got = behavior_tree_input(bt, "speed");
        return BT_SUCCESS;
    });
    behavior_tree_register_action("TReturn", function(bt) {
        var v = behavior_tree_input(bt, "v");
        return (v == "undefined") ? undefined : v;
    }, undefined, ["v"]);
    behavior_tree_register_stateful("TRand", function(bt) { return test_rand_status(bt); }, function(bt) { return test_rand_status(bt); },
        function(bt) { var o = behavior_tree_owner(bt); o.halts++; o.sum = (o.sum * 31 + bt.node + 7) mod 4294967296; });
}

/// The answer of a random leaf: from the owner's generator, with the chances in port "p" (percent for SUCCESS, FAILURE).
function test_rand_status(bt) {
    var o = behavior_tree_owner(bt), r = test_rand(o, 100), ps = behavior_tree_input(bt, "ps", 40), pf = behavior_tree_input(bt, "pf", 30), s;
    if (r < ps) s = BT_SUCCESS;
    else if (r < ps + pf) s = BT_FAILURE;
    else s = BT_RUNNING;
    o.sum = (o.sum * 31 + bt.node * 5 + s + 1) mod 4294967296;
    return s;
}

/// Ticks a tree and returns the root's statuses, a space and the trace: "RRS A:S B:R | ...".
function test_run(tree_id, ticks, before = undefined, seconds = 1 / 60) {
    var o = { calls: array_create(256, 0), trace: "", halts: 0, got: undefined, rng: 1, sum: 0 }, bt = behavior_tree_create(tree_id, o), out = "", k;
    if (is_undefined(bt)) {
        test_ok(false, "can't create " + tree_id + ": " + behavior_tree_last_error());
        return "";
    }
    for (k = 0; k < ticks; k++) {
        if (!is_undefined(before)) before(k, bt);
        out += test_letter(behavior_tree_tick(bt, seconds));
        o.trace += "| ";
    }
    global.test.last_tree = bt;
    global.test.last_owner = o;
    return string_trim(out + " " + o.trace);
}

/// Defines a tree, runs it, compares.
function test_case(name, root, ticks, expected, before = undefined) {
    behavior_tree_define(name, root);
    var got = test_run(name, ticks, before);
    test_same(got, expected, name);
    array_push(global.test.trace, name + "=" + got);
    return got;
}

function L(name, seq = "S") { return behavior_tree_leaf("T", { seq: seq }, name); }
function LA(name, seq = "R") { return behavior_tree_leaf("TA", { seq: seq }, name); }
function LC(name) { return behavior_tree_leaf("TC", undefined, name); }

/// before-tick functions that set the blackboard entry v from a list of answers.
function test_v(list) {
    return method({ list: list }, function(k, bt) { behavior_tree_blackboard_set(bt, "v", list[min(k, array_length(list) - 1)]); });
}

// ---- the tests ------------------------------------------------------------------------------------------------------

function test_statuses() {
    test_register_nodes();
    global.test.trace = [];
    test_same(BT_FAILURE, 0, "FAILURE is 0");
    test_same(BT_SUCCESS, 1, "SUCCESS is 1");
    test_ok(BT_RUNNING != BT_IDLE && BT_RUNNING != BT_SKIPPED && BT_IDLE != BT_SKIPPED, "statuses differ");
    test_same(behavior_tree_status_name(BT_RUNNING), "RUNNING", "name of RUNNING");
    test_same(behavior_tree_status_name(BT_SKIPPED), "SKIPPED", "name of SKIPPED");
    test_same(behavior_tree_status_name(99), "?", "name of 99");
    behavior_tree_define("ret_true", behavior_tree_leaf("TReturn", { v: true }));
    behavior_tree_define("ret_false", behavior_tree_leaf("TReturn", { v: false }));
    behavior_tree_define("ret_two", behavior_tree_leaf("TReturn", { v: 2 }));
    behavior_tree_define("ret_word", behavior_tree_leaf("TReturn", { v: "word" }));
    behavior_tree_define("ret_undef", behavior_tree_leaf("TReturn", { v: "undefined" }));
    var bt = behavior_tree_create("ret_true");
    test_same(behavior_tree_status(bt), BT_IDLE, "IDLE before the first tick");
    test_same(behavior_tree_tick(bt), BT_SUCCESS, "true is SUCCESS");
    test_same(behavior_tree_tick(behavior_tree_create("ret_false")), BT_FAILURE, "false is FAILURE");
    test_same(behavior_tree_tick(behavior_tree_create("ret_two")), BT_RUNNING, "2 is RUNNING");
    test_same(behavior_tree_tick(behavior_tree_create("ret_word")), BT_FAILURE, "a word counts as FAILURE");
    test_ok(string_pos("not a status", behavior_tree_last_error()) > 0, "and says so: " + behavior_tree_last_error());
    test_same(behavior_tree_tick(behavior_tree_create("ret_undef")), BT_FAILURE, "undefined counts as FAILURE");
    var cmp = (3 > 2);
    test_same(real(cmp), BT_SUCCESS, "a comparison is SUCCESS");
    test_same(behavior_tree_ticks(bt), 1, "ticks");
    test_same(behavior_tree_time(bt), 0.016667, "the clock counts microseconds");
    behavior_tree_tick(bt, 0.5);
    test_same(behavior_tree_time(bt), 0.516667, "seconds given to tick");
    test_same(behavior_tree_name(bt), "ret_true", "name");
}

function test_sequences() {
    test_case("seq", behavior_tree_sequence([L("A"), L("B", "RRS"), L("C")]), 4, "RRSS A:S B:R | B:R | B:S C:S | A:S B:S C:S |");
    test_case("seq_fail", behavior_tree_sequence([L("A"), L("B", "F"), L("C")]), 2, "FF A:S B:F | A:S B:F |");
    test_case("seq_mem", behavior_tree_sequence_with_memory([L("A"), L("B", "FS"), L("C")]), 3, "FSS A:S B:F | B:S C:S | A:S B:S C:S |");
    test_case("seq_star", behavior_tree_node("SequenceStar", undefined, [L("A"), L("B", "FS")]), 2, "FS A:S B:F | B:S |");
}

function test_fallbacks() {
    test_case("fb", behavior_tree_fallback([L("A", "F"), L("B", "RS"), L("C")]), 3, "RSS A:F B:R | B:S | A:F B:S |");
    test_case("fb_all_fail", behavior_tree_fallback([L("A", "F"), L("B", "F")]), 1, "F A:F B:F |");
    test_case("fb_mem", behavior_tree_fallback_with_memory([L("A", "F"), L("B", "SF"), L("C")]), 2, "SS A:F B:S | B:F C:S |");
    test_case("selector", behavior_tree_node("Selector", undefined, [L("A", "F"), L("B")]), 1, "S A:F B:S |");
}

function test_reactive() {
    test_case("rseq", behavior_tree_reactive_sequence([LC("C"), LA("X")]), 3, "RRF C:S X:+R | C:S X:.R | C:F X:~ |", test_v([true, true, false]));
    test_case("rseq_later", behavior_tree_reactive_sequence([LA("Y", "SR"), LA("X")]), 2, "RR Y:+S X:+R | Y:+R X:~ |");
    test_case("rfb", behavior_tree_reactive_fallback([LC("C"), LA("X")]), 3, "RRS C:F X:+R | C:F X:.R | C:S X:~ |", test_v([false, false, true]));
    test_case("rfb_done", behavior_tree_reactive_fallback([LC("C"), L("A", "F")]), 1, "F C:F A:F |", test_v([false]));
}

function test_parallel() {
    test_case("par", behavior_tree_parallel([L("A", "RS"), L("B", "RRS"), LA("X")], 2, 1), 3, "RRS A:R B:R X:+R | A:S B:R X:.R | B:S X:~ |");
    test_case("par_fail", behavior_tree_parallel([L("A"), L("B", "RF")]), 2, "RF A:S B:R | B:F |");
    test_case("par_any", behavior_tree_parallel([L("A", "RS"), LA("X"), LA("Y")], 1, 1), 2, "RS A:R X:+R Y:+R | A:S X:~ Y:~ |");
    test_case("par_hopeless", behavior_tree_parallel([L("A", "F"), L("B", "R")], 2, 2), 1, "F A:F |");
    test_case("par_all", behavior_tree_parallel_all([L("A", "F"), L("B", "RF"), L("C")], 2), 2, "RF A:F B:R C:S | B:F |");
    test_case("par_all_ok", behavior_tree_parallel_all([L("A", "F"), L("B", "RS")], 2), 2, "RS A:F B:R | B:S |");
    test_case("par_v3", behavior_tree_node("Parallel", { success_threshold: 1, failure_threshold: 2 }, [L("A", "R"), L("B", "RS")]), 2, "RS A:R B:R | A:R B:S |");
}

function test_branches() {
    test_case("ite", behavior_tree_if_then_else(LC("C"), L("A"), L("B", "F")), 2, "SF C:S A:S | C:F B:F |", test_v([true, false]));
    test_case("ite_no_else", behavior_tree_if_then_else(LC("C"), L("A")), 1, "F C:F |", test_v([false]));
    test_case("ite_running", behavior_tree_if_then_else(LC("C"), L("A", "RS")), 2, "RS C:S A:R | A:S |", test_v([true, false]));
    test_case("wde", behavior_tree_while_do_else(LC("C"), LA("X"), LA("Y")), 4, "RRRR C:S X:+R | C:S X:.R | C:F X:~ Y:+R | C:S Y:~ X:+R |", test_v([true, true, false, true]));
}

function test_decorators() {
    test_case("inv_s", behavior_tree_inverter(L("A")), 1, "F A:S |");
    test_case("inv_f", behavior_tree_inverter(L("A", "F")), 1, "S A:F |");
    test_case("inv_r", behavior_tree_inverter(L("A", "R")), 1, "R A:R |");
    test_case("force_s", behavior_tree_force_success(L("A", "F")), 1, "S A:F |");
    test_case("force_f", behavior_tree_force_failure(L("A")), 1, "F A:S |");
    test_case("force_r", behavior_tree_force_success(L("A", "R")), 1, "R A:R |");
    test_case("rep3", behavior_tree_repeat(3, L("A")), 1, "S A:S A:S A:S |");
    test_case("rep_fail", behavior_tree_repeat(3, L("A", "SF")), 1, "F A:S A:F |");
    test_case("rep_ever", behavior_tree_repeat(-1, L("A")), 2, "RR A:S | A:S |");
    test_case("rep_async", behavior_tree_repeat(2, LA("X", "RS")), 2, "RS X:+R | X:.S X:+S |");
    test_case("rep_zero", behavior_tree_repeat(0, L("A")), 1, "S |");
    test_case("retry", behavior_tree_retry(3, L("A", "FFS")), 1, "S A:F A:F A:S |");
    test_case("retry_out", behavior_tree_retry(2, L("A", "F")), 1, "F A:F A:F |");
    test_case("retry_v3", behavior_tree_node("RetryUntilSuccesful", { num_attempts: 2 }, L("A", "FS")), 1, "S A:F A:S |");
    test_case("kruf", behavior_tree_keep_running_until_failure(L("A", "SSF")), 3, "RRF A:S | A:S | A:F |");
}

function test_time() {
    test_case("timeout", behavior_tree_timeout(50, LA("X")), 4, "RRRF X:+R | X:.R | X:.R | X:~ |");
    test_case("timeout_ok", behavior_tree_timeout(50, LA("X", "RS")), 2, "RS X:+R | X:.S |");
    test_case("delay", behavior_tree_delay(50, L("A")), 4, "RRRS | | | A:S |");
    test_case("cooldown", behavior_tree_cooldown(50, L("A")), 4, "SFFS A:S | | | A:S |");
    test_case("sleep", behavior_tree_sleep(50), 4, "RRRS | | | |");
    test_case("sleep0", behavior_tree_sleep(0), 1, "S |");
    // settings from the blackboard
    test_case("timeout_bb", behavior_tree_timeout("{ms}", LA("X")), 3, "RRF X:+R | X:.R | X:~ |",
        function(k, bt) { if (k == 0) behavior_tree_blackboard_set(bt, "ms", 20); });
    test_case("repeat_bb", behavior_tree_repeat("{n}", L("A")), 1, "S A:S A:S |", function(k, bt) { behavior_tree_blackboard_set(bt, "n", "2"); });
    // slow and uneven ticks: one tick of 0.1 s is past a timeout of 50 ms
    behavior_tree_define("timeout_slow", behavior_tree_timeout(50, LA("X")));
    var o = { calls: array_create(8, 0), trace: "", halts: 0 }, bt = behavior_tree_create("timeout_slow", o);
    behavior_tree_tick(bt, 0.01);
    behavior_tree_tick(bt, 0.1);
    test_same(o.trace, "X:+R X:~ ", "a long tick ends a timeout");
    test_same(behavior_tree_status(bt), BT_FAILURE, "and it failed");
}

function test_skipped() {
    test_case("once", behavior_tree_run_once(L("A")), 2, "SK A:S | |");
    test_case("once_keep", behavior_tree_run_once(L("A", "F"), false), 2, "FF A:F | |");
    test_case("once_in_seq", behavior_tree_sequence([behavior_tree_run_once(L("A")), L("B")]), 2, "SS A:S B:S | B:S |");
    test_case("once_alone", behavior_tree_sequence([behavior_tree_run_once(L("A"))]), 2, "SK A:S | |");
    test_case("once_fb", behavior_tree_fallback([behavior_tree_run_once(L("A", "F"), true), L("B", "F")]), 2, "FF A:F B:F | B:F |");
    test_case("always", behavior_tree_sequence([behavior_tree_always_success(), behavior_tree_inverter(behavior_tree_always_failure()), L("A")]), 1, "S A:S |");
    // reset: run once runs again
    behavior_tree_define("once_reset", behavior_tree_run_once(L("A")));
    var o = { calls: array_create(8, 0), trace: "", halts: 0 }, bt = behavior_tree_create("once_reset", o);
    behavior_tree_tick(bt);
    behavior_tree_tick(bt);
    behavior_tree_reset(bt);
    test_same(behavior_tree_status(bt), BT_IDLE, "IDLE after reset");
    behavior_tree_tick(bt);
    test_same(o.trace, "A:S A:S ", "runs again after reset");
}

function test_halting() {
    behavior_tree_define("halt_me", behavior_tree_sequence([L("A"), behavior_tree_parallel([LA("X"), LA("Y"), L("B", "R")], -1, 1)]));
    var o = { calls: array_create(16, 0), trace: "", halts: 0 }, bt = behavior_tree_create("halt_me", o);
    behavior_tree_tick(bt);
    test_same(behavior_tree_current_name(bt), "X", "the deepest running node");
    behavior_tree_halt(bt);
    test_same(o.trace, "A:S X:+R Y:+R B:R X:~ Y:~ ", "halt stops every running action once");
    test_same(behavior_tree_status(bt), BT_IDLE, "IDLE after halt");
    test_same(behavior_tree_current(bt), -1, "nothing runs");
    behavior_tree_halt(bt);
    test_same(o.halts, 2, "a second halt does nothing");
    behavior_tree_tick(bt);
    test_same(o.trace, "A:S X:+R Y:+R B:R X:~ Y:~ A:S X:+R Y:+R B:R ", "starts afresh");
    behavior_tree_destroy(bt);
    test_same(o.halts, 4, "destroy halts too");
    // a sequence with memory forgets where it was when halted
    behavior_tree_define("halt_mem", behavior_tree_sequence_with_memory([L("A"), L("B", "FS"), LA("X")]));
    o = { calls: array_create(16, 0), trace: "", halts: 0 };
    bt = behavior_tree_create("halt_mem", o);
    behavior_tree_tick(bt);
    behavior_tree_tick(bt);
    behavior_tree_halt(bt);
    behavior_tree_tick(bt);
    test_same(o.trace, "A:S B:F B:S X:+R X:~ A:S B:S X:+R ", "halt sends a sequence with memory back to its first child");
    // halting the tree of a guard-like reactive fallback: the chase interrupts the patrol
    behavior_tree_define("interrupt", behavior_tree_reactive_fallback([behavior_tree_reactive_sequence([LC("See"), LA("Chase")]), behavior_tree_sequence([LA("Walk"), LA("Wait")])]));
    test_same(test_run("interrupt", 4, test_v([false, false, true, false])), "RRRR See:F Walk:+R | See:F Walk:.R | See:S Chase:+R Walk:~ | See:F Chase:~ Walk:+R |", "interrupt");
}

function test_ports() {
    behavior_tree_define("ports", behavior_tree_leaf("TPorts", [["num", "3.5"], ["flag", "true"], ["code", "007"], ["lit", "9"], ["word", "-1e3"]]));
    var o = { got: undefined }, bt = behavior_tree_create("ports", o);
    behavior_tree_tick(bt);
    var g = o.got;
    test_same(g[0], 3.5, "a number in the tree is a number");
    test_same(g[1], true, "true is true");
    test_same(g[2], "007", "input_text keeps what was written");
    test_same(g[3], 7, "input reads it as a number");
    test_same(g[4], true, "has_port");
    test_same(g[5], false, "has_port of a missing port");
    test_same(g[6], false, "output to a fixed value is refused");
    test_same(g[7], true, "output to a port not given");
    test_same(behavior_tree_blackboard_get(bt, "free"), 5, "writes the entry of the same name");
    test_same(g[8], 42, "the default of a registered port");
    test_same(g[9], "dflt", "a default for a missing port");
    test_same(g[10], -1000, "an exponent");
    // literals
    var cases = [["12", 12], ["-0.5", -0.5], [".5", 0.5], ["1e2", 100], ["abc", "abc"], ["1.2.3", "1.2.3"], ["", ""], ["-", "-"], ["1e", "1e"], ["false", false], ["True", "True"], ["+4", 4]];
    for (var i = 0; i < array_length(cases); i++) test_same(__behavior_tree_literal(cases[i][0]), cases[i][1], "literal '" + cases[i][0] + "'");
    // ports pointing at the blackboard
    behavior_tree_define("ports_bb", behavior_tree_sequence([behavior_tree_set_blackboard("src", "hello"), behavior_tree_leaf("TCopy", { from: "{src}", to: "{dst}" }),
        behavior_tree_leaf("TCopy", { from: "{=}", to: "{=}" })]));
    bt = behavior_tree_create("ports_bb");
    behavior_tree_blackboard_set(bt, "from", "same name");
    behavior_tree_tick(bt);
    test_same(behavior_tree_blackboard_get(bt, "dst"), "hello", "from {src} to {dst}");
    test_same(behavior_tree_blackboard_get(bt, "to"), "same name", "{=} is the entry of the port's name");
}

function test_blackboard() {
    behavior_tree_define("R_Sub", behavior_tree_sequence([behavior_tree_leaf("TCopy", { from: "{arg}", to: "{inner}" }), behavior_tree_leaf("TCopy", { from: "{inner}", to: "{result}" }),
        behavior_tree_leaf("TCopy", { from: "{arg}", to: "{@top}" })]));
    behavior_tree_define("R_Auto", behavior_tree_sequence([behavior_tree_leaf("TCopy", { from: "{seed}", to: "{shared}" }), behavior_tree_set_blackboard("made_here", 1)]));
    behavior_tree_define("R_Deep", behavior_tree_subtree("R_Sub", { arg: "{deep_in}", result: "{deep_out}" }));
    behavior_tree_define("R_Main", behavior_tree_sequence([
        behavior_tree_set_blackboard("a", 7),
        behavior_tree_subtree("R_Sub", { arg: "{a}", result: "{r}" }),
        behavior_tree_subtree("R_Sub", { arg: "12", result: "{r2}" }),
        behavior_tree_set_blackboard("seed", "hello"),
        behavior_tree_subtree("R_Auto", undefined, true),
        behavior_tree_set_blackboard("arg", 3),
        behavior_tree_subtree("R_Sub", { arg: "{=}", result: "{r3}" }),
        behavior_tree_subtree("R_Deep", { deep_in: "{a}", deep_out: "{r4}" }, false, "deep")
    ]));
    var bt = behavior_tree_create("R_Main");
    test_same(behavior_tree_tick(bt), BT_SUCCESS, "runs");
    test_same(behavior_tree_blackboard_get(bt, "r"), 7, "remapped in and out");
    test_same(behavior_tree_blackboard_get(bt, "r2"), 12, "a fixed value for a subtree's entry");
    test_same(behavior_tree_blackboard_get(bt, "shared"), "hello", "autoremap shares by name");
    test_same(behavior_tree_blackboard_get(bt, "made_here"), 1, "autoremap writes back by name");
    test_same(behavior_tree_blackboard_get(bt, "r3"), 3, "{=} remaps to the same name");
    test_same(behavior_tree_blackboard_get(bt, "r4"), 7, "two levels of subtrees");
    test_same(behavior_tree_blackboard_get(bt, "top"), 7, "{@top} is the top blackboard, from any depth");
    test_same(behavior_tree_blackboard_get(bt, "inner", "none"), "none", "a subtree's own entries stay inside");
    var names = behavior_tree_blackboard_names(bt), alltext = behavior_tree_blackboard_names(bt, true);
    test_ok(array_contains(names, "a") && array_contains(names, "r") && array_contains(names, "shared") && !array_contains(names, "inner"), "names: " + string(names));
    test_ok(array_contains(alltext, "R_Sub/inner") && array_contains(alltext, "R_Deep/R_Sub/inner"), "all names: " + string(alltext));
    test_same(behavior_tree_node_name(bt, behavior_tree_find(bt, "deep")), "deep", "a named subtree node");
    test_same(behavior_tree_node_type(bt, behavior_tree_find(bt, "deep")), "SubTree", "its type");
    // two copies don't share
    var b2 = behavior_tree_create("R_Main");
    test_same(behavior_tree_blackboard_get(b2, "r"), undefined, "each copy has its own blackboard");
    // keys as numbers
    var k = behavior_tree_blackboard_key(bt, "speed");
    behavior_tree_blackboard_set(bt, k, 4);
    test_same(behavior_tree_blackboard_get(bt, "speed"), 4, "set by number, get by name");
    test_same(behavior_tree_blackboard_get(bt, k), 4, "get by number");
    test_same(behavior_tree_blackboard_has(bt, "speed"), true, "has");
    behavior_tree_blackboard_unset(bt, "speed");
    test_same(behavior_tree_blackboard_has(bt, "speed"), false, "unset");
    test_same(behavior_tree_blackboard_get(b2, "speed", -1), -1, "a key made later, in an older copy");
    behavior_tree_blackboard_set(bt, "id", 5);
    behavior_tree_blackboard_set(bt, "x", 6);
    test_same(behavior_tree_blackboard_get(bt, "id"), 5, "entry named id (a built-in name)");
    test_same(behavior_tree_blackboard_get(bt, "x"), 6, "entry named x");
    behavior_tree_blackboard_copy(bt, b2);
    test_same(behavior_tree_blackboard_get(b2, "r3"), 3, "copy");
    behavior_tree_reset(bt, true);
    test_same(behavior_tree_blackboard_get(bt, "r"), undefined, "reset with clearing");
    test_same(behavior_tree_blackboard_get(bt, "x"), undefined, "reset clears entries made later too");
    // a subtree's fixed values come back with reset
    behavior_tree_define("R_Init", behavior_tree_subtree("R_Sub", { arg: "5", result: "{out}" }));
    bt = behavior_tree_create("R_Init");
    behavior_tree_tick(bt);
    test_same(behavior_tree_blackboard_get(bt, "out"), 5, "fixed value in");
    // owners: self in the functions
    behavior_tree_register_condition("TSelf", function(bt) { return variable_struct_exists(self, "marker") && marker == behavior_tree_owner(bt).marker; });
    behavior_tree_define("R_Self", behavior_tree_leaf("TSelf"));
    test_same(behavior_tree_tick(behavior_tree_create("R_Self", { marker: 77 })), BT_SUCCESS, "functions run with self = the owner");
}

function test_xml_reading() {
    var doc = "<?xml version=\"1.0\"?>\n<!-- a comment <with> brackets -->\n<root BTCPP_format=\"4\" main_tree_to_execute=\"X1\">\n"
        + "  <BehaviorTree ID=\"X1\">\n    <Sequence name=\"top &amp; &lt;first&gt;\">\n      <Action ID=\"T\" seq=\"S\" name=\"&#65;&#x42;\"/>\n"
        + "      <Control ID=\"Fallback\">\n        <T seq='F' name=\"q&quot;q\"/>\n        <Decorator ID=\"Inverter\"><T name=\"C\" seq=\"F\"></T></Decorator>\n"
        + "      </Control>\n      <![CDATA[ <ignored/> ]]>\n      <SubTree ID=\"X2\" in=\"{a}\"/>\n    </Sequence>\n  </BehaviorTree>\n"
        + "  <BehaviorTree ID=\"X2\">\n    <TCopy from=\"{in}\" to=\"{@got}\"/>\n  </BehaviorTree>\n</root>";
    var ids = behavior_tree_load_xml(doc);
    test_ok(is_array(ids), "loads: " + behavior_tree_last_error());
    if (!is_array(ids)) return;
    test_same(string(ids), string(["X1", "X2"]), "tree names");
    test_same(behavior_tree_main(), "X1", "main_tree_to_execute");
    var o = { calls: array_create(32, 0), trace: "", halts: 0 }, bt = behavior_tree_create("X1", o);
    test_ok(!is_undefined(bt), "builds: " + behavior_tree_last_error());
    if (is_undefined(bt)) return;
    behavior_tree_blackboard_set(bt, "a", "in");
    test_same(behavior_tree_tick(bt), BT_SUCCESS, "runs");
    test_same(o.trace, "AB:S q\"q:F C:F ", "entities and both kinds of quotes");
    test_same(behavior_tree_node_name(bt, 0), "top & <first>", "a name with entities");
    test_same(behavior_tree_blackboard_get(bt, "got"), "in", "subtree from XML");
    test_same(behavior_tree_node_count(bt), 8, "nodes");
    test_same(behavior_tree_node_type(bt, 2), "Fallback", "Control ID=Fallback");
    test_same(behavior_tree_node_level(bt, 5), 3, "level");
    test_same(behavior_tree_node_parent(bt, 5), 4, "parent");
    test_same(string(behavior_tree_node_children(bt, 2)), string([3, 4]), "children");
    // format 3
    doc = @'<root BTCPP_format="3" main_tree_to_execute="V3">
  <BehaviorTree ID="V3">
    <SequenceStar>
      <SetBlackboard output_key="k" value="v3"/>
      <SubTree ID="V3sub" inner="k"/>
      <SubTree ID="V3shared" __shared_blackboard="true"/>
    </SequenceStar>
  </BehaviorTree>
  <BehaviorTree ID="V3sub"><TCopy from="{inner}" to="{@copied}"/></BehaviorTree>
  <BehaviorTree ID="V3shared"><SetBlackboard output_key="from_shared" value="yes"/></BehaviorTree>
</root>';
    ids = behavior_tree_load_xml(doc);
    test_ok(is_array(ids), "format 3 loads: " + behavior_tree_last_error());
    bt = behavior_tree_create("V3");
    test_ok(!is_undefined(bt), "format 3 builds: " + behavior_tree_last_error());
    if (!is_undefined(bt)) {
        behavior_tree_tick(bt);
        test_same(behavior_tree_blackboard_get(bt, "copied"), "v3", "format 3 SubTree maps names without braces");
        test_same(behavior_tree_blackboard_get(bt, "from_shared"), "yes", "format 3 __shared_blackboard");
    }
    // TreeNodesModel defaults
    doc = @'<root BTCPP_format="4"><BehaviorTree ID="M"><TModel/></BehaviorTree>
<TreeNodesModel><Action ID="TModel"><input_port name="speed" default="2.5" type="double">how fast</input_port></Action></TreeNodesModel></root>';
    test_ok(is_array(behavior_tree_load_xml(doc)), "model loads");
    test_same(behavior_tree_main(), "M", "one tree without main_tree_to_execute is the main one");
    o = { got: undefined };
    behavior_tree_tick(behavior_tree_create("M", o));
    test_same(o.got, 2.5, "a default from TreeNodesModel");
    // the parser alone
    var el = __behavior_tree_xml_parse("<a b='1'  c = \"2\" ><d/><e></e>text</a>");
    test_same(el.tag, "a", "tag");
    test_same(string(el.attrs), string([["b", "1"], ["c", "2"]]), "attributes");
    test_same(array_length(el.kids), 2, "children");
    test_same(__behavior_tree_xml_decode("&lt;&#233;&#x20AC;&unknown;&"), "<" + chr(233) + chr(8364) + "&unknown;&", "entities");
}

function test_xml_files() {
    var ids = behavior_tree_load_file("trees/test_main.xml");
    test_ok(is_array(ids), "a file with <include>: " + behavior_tree_last_error());
    if (is_array(ids)) {
        test_ok(array_contains(ids, "IncMain") && array_contains(ids, "IncPart"), "trees of both files: " + string(ids));
        var bt = behavior_tree_create("IncMain");
        test_ok(!is_undefined(bt), "builds: " + behavior_tree_last_error());
        if (!is_undefined(bt)) {
            behavior_tree_tick(bt);
            test_same(behavior_tree_blackboard_get(bt, "from_part"), "included", "the included tree runs");
        }
    }
    ids = behavior_tree_load_file("trees/test_bom.xml");
    test_ok(is_array(ids), "a file with a byte order mark: " + behavior_tree_last_error());
    if (is_array(ids)) {
        var bom = behavior_tree_create("Bom");
        test_same(behavior_tree_node_name(bom, 0), "caf" + chr(233), "a letter outside ASCII in a file");
        behavior_tree_destroy(bom);
    }
    test_same(behavior_tree_load_file("trees/no_such_file.xml"), undefined, "a missing file");
    test_ok(string_pos("can't read", behavior_tree_last_error()) > 0, "says so");
    ids = behavior_tree_load_file("trees/guard.xml");
    test_ok(is_array(ids) && array_length(ids) == 2, "guard.xml");
    // Groot2's own project file shape: a .btproj with includes is read the same way
    ids = behavior_tree_load_file("trees/test_project.btproj");
    test_ok(is_array(ids) && array_contains(ids, "IncPart"), "a Groot2 project file: " + behavior_tree_last_error());
}

/// A tree's description as text, for comparing.
function test_dump(d) {
    var s = d.type + "(" + (is_string(d.name) ? d.name : "") + (d.subtree != "" ? "@" + d.subtree : ""), i;
    for (i = 0; i < array_length(d.ports); i++) s += " " + d.ports[i][0] + "=" + __behavior_tree_value_text(d.ports[i][1]);
    s += "){";
    for (i = 0; i < array_length(d.kids); i++) s += test_dump(d.kids[i]);
    return s + "}";
}

function test_xml_round_trip() {
    behavior_tree_forget_all();
    demo_register_nodes();
    behavior_tree_load_file("trees/guard.xml");
    var before = test_dump(behavior_tree_description("Guard")) + test_dump(behavior_tree_description("Patrol"));
    var xml = behavior_tree_to_xml();
    test_save_text("gmbehaviortree_guard_out.xml", xml);
    behavior_tree_forget_all();
    var ids = behavior_tree_load_xml(xml);
    test_ok(is_array(ids), "what to_xml wrote loads: " + behavior_tree_last_error());
    var after = test_dump(behavior_tree_description("Guard")) + test_dump(behavior_tree_description("Patrol"));
    test_same(after, before, "the same trees after writing and reading");
    test_same(behavior_tree_to_xml(), xml, "writing again gives the same text");
    test_same(behavior_tree_main(), "Guard", "main tree kept");
    test_sum("guard_xml", xml);
    test_ok(string_pos("<Action ID=\"MoveTo\">", xml) > 0 && string_pos("<input_port name=\"speed\" default=\"1\"/>", xml) > 0, "TreeNodesModel with ports");
    test_ok(string_pos("<Condition ID=\"SeePlayer\">", xml) > 0, "conditions as Condition");
    // trees built in GML, written for Groot2
    test_register_nodes();
    behavior_tree_define("Coded", behavior_tree_reactive_fallback([behavior_tree_timeout(1500, behavior_tree_leaf("TCopy", { from: "{a}", to: "{b}" }, "copy \"it\"")),
        behavior_tree_parallel([behavior_tree_sleep(0.25), behavior_tree_set_blackboard("k", 1.125)], 1, -1), behavior_tree_subtree("Patrol", { wp: "{w}" }, true)]));
    xml = behavior_tree_to_xml(["Coded"]);
    test_sum("coded_xml", xml);
    before = test_dump(behavior_tree_description("Coded"));
    ids = behavior_tree_load_xml(xml);
    test_ok(is_array(ids), "loads again: " + behavior_tree_last_error());
    test_same(test_dump(behavior_tree_description("Coded")), before, "a tree made in GML survives the trip");
    var nodes = behavior_tree_nodes_xml();
    test_ok(string_pos("<Action ID=\"TA\">", nodes) > 0 && string_pos("<Condition ID=\"TC\">", nodes) > 0 && string_pos("default=\"{v}\"", nodes) > 0, "the palette of all nodes");
    test_same(__behavior_tree_value_text(0.1), "0.1", "numbers are written in full");
    test_same(__behavior_tree_value_text(-3), "-3", "whole numbers");
    test_same(__behavior_tree_value_text(123456.789), "123456.789", "long numbers");
}

function test_mistakes() {
    var bad = [
        ["<root><BehaviorTree ID=\"A\"><Sequence></BehaviorTree></root>", "closes <Sequence>"],
        ["<root><BehaviorTree ID=\"A\"><AlwaysSuccess x=1/></BehaviorTree></root>", "needs quotes"],
        ["<root><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree></root><root/>", "second top element"],
        ["<root>\n<!-- open\n", "line 2: '-->' missing"],
        ["<root>\n\n<BehaviorTree ID=\"A\">", "is never closed"],
        ["", "no XML element"],
        ["<tree/>", "not <root>"],
        ["<root BTCPP_format=\"2\"><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree></root>", "BTCPP_format 2"],
        ["<root><BehaviorTree ID=\"A\"><AlwaysSuccess/><AlwaysSuccess/></BehaviorTree></root>", "exactly one node"],
        ["<root><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree></root>", "two trees named 'A'"],
        ["<root main_tree_to_execute=\"Nope\"><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree></root>", "no such tree"],
        ["<root><BehaviorTree ID=\"A\"><AlwaysSuccess _skipIf=\"x\"/></BehaviorTree></root>", "scripting"],
        ["<root><BehaviorTree ID=\"A\"><Action/></BehaviorTree></root>", "without an ID"],
        ["<root><TreeNodesModel/></root>", "no <BehaviorTree>"],
        ["<root><include path=\"nothing_here.xml\"/><BehaviorTree ID=\"A\"><AlwaysSuccess/></BehaviorTree></root>", "can't read the included file"],
        ["<root><BehaviorTree ID=\"A\" a=\"1\" a=\"2\"><AlwaysSuccess/></BehaviorTree></root>", "a twice"]
    ], i;
    behavior_tree_forget_all();
    behavior_tree_define("Keep", behavior_tree_always_success());
    for (i = 0; i < array_length(bad); i++) {
        var r = behavior_tree_load_xml(bad[i][0]);
        test_same(r, undefined, "refused: " + bad[i][1]);
        test_ok(string_pos(bad[i][1], behavior_tree_last_error()) > 0, "message '" + behavior_tree_last_error() + "' tells: " + bad[i][1]);
    }
    test_same(string(behavior_tree_names()), string(["Keep"]), "nothing was added by a bad file");
    // building
    var built = [
        ["E1", behavior_tree_leaf("NoSuchNode"), "no node type 'NoSuchNode'"],
        ["E2", behavior_tree_inverter([behavior_tree_always_success(), behavior_tree_always_success()]), "needs 1 child, has 2"],
        ["E3", behavior_tree_subtree("E3"), "contains itself"],
        ["E4", behavior_tree_subtree("Missing"), "no tree named 'Missing'"],
        ["E5", behavior_tree_repeat("abc", behavior_tree_always_success()), "num_cycles must be a number"],
        ["E6", behavior_tree_sequence([]), "at least 1"],
        ["E7", behavior_tree_if_then_else(behavior_tree_always_success(), behavior_tree_always_success(), behavior_tree_always_success()), ""],
        ["E8", behavior_tree_node("SetBlackboard", { value: 1 }), "needs output_key"],
        ["E9", behavior_tree_node("Sleep", undefined, behavior_tree_always_success()), "needs 0 children"],
        ["E10", behavior_tree_leaf("T", { seq: "{}" }), "empty blackboard key"]
    ];
    test_register_nodes();
    for (i = 0; i < array_length(built); i++) {
        behavior_tree_define(built[i][0], built[i][1]);
        var ok = behavior_tree_check(built[i][0]);
        if (built[i][2] == "") {
            test_ok(ok, built[i][0] + " is fine: " + behavior_tree_last_error());
            continue;
        }
        test_same(ok, false, "refused: " + built[i][2]);
        test_ok(string_pos(built[i][2], behavior_tree_last_error()) > 0, "message '" + behavior_tree_last_error() + "' tells: " + built[i][2]);
        test_same(behavior_tree_create(built[i][0]), undefined, "create gives undefined: " + built[i][0]);
    }
    behavior_tree_define("E11", behavior_tree_subtree("E12"));
    behavior_tree_define("E12", behavior_tree_sequence([behavior_tree_subtree("E11")]));
    test_same(behavior_tree_check("E11"), false, "two trees that contain each other");
    test_same(behavior_tree_create("nothing by that name"), undefined, "no such tree");
    test_ok(string_pos("no tree named", behavior_tree_last_error()) > 0, "says so");
    test_same(behavior_tree_registered("Sequence"), true, "registered: a built-in");
    test_same(behavior_tree_registered("TA"), true, "registered: ours");
    test_same(behavior_tree_registered("Nope"), false, "registered: not");
    behavior_tree_forget("E1");
    test_same(behavior_tree_exists("E1"), false, "forget");
    // a deep tree
    var d = behavior_tree_always_success();
    repeat (300) d = behavior_tree_inverter(d);
    behavior_tree_define("Deep", d);
    var bt = behavior_tree_create("Deep");
    test_same(behavior_tree_tick(bt), BT_SUCCESS, "300 levels");
}

function test_logging() {
    test_register_nodes();
    behavior_tree_define("logged", behavior_tree_sequence([L("A"), LA("X", "RRS")], "Top"));
    var o = { calls: array_create(8, 0), trace: "", halts: 0 }, bt = behavior_tree_create("logged", o), seen = { n: 0, last: "" };
    behavior_tree_log_enable(bt, 4, method(seen, function(t, node, from, to) {
        n++;
        last = behavior_tree_node_name(t, node) + " " + behavior_tree_status_name(from) + ">" + behavior_tree_status_name(to);
    }));
    repeat (3) behavior_tree_tick(bt);
    // tick 1: A IDLE>S, X IDLE>R, Top IDLE>R; tick 2: nothing; tick 3: X R>S, Top R>S
    test_same(seen.n, 5, "each change once");
    test_same(seen.last, "Top RUNNING>SUCCESS", "the last change");
    test_same(behavior_tree_log_count(bt), 4, "keeps the last 4");
    var e = behavior_tree_log_get(bt, 0);
    test_same(e.name, "X", "oldest kept");
    test_same(e.tick, 1, "its tick");
    test_same(behavior_tree_status_name(e.to), "RUNNING", "its new status");
    test_same(behavior_tree_log_get(bt, 4), undefined, "past the end");
    test_same(behavior_tree_log_text(bt, 2), "3 0.050s X: RUNNING -> SUCCESS\n3 0.050s Top: RUNNING -> SUCCESS\n", "as text");
    behavior_tree_halt(bt);
    test_same(seen.n, 5, "halting what doesn't run changes nothing");
    behavior_tree_log_clear(bt);
    test_same(behavior_tree_log_count(bt), 0, "clear");
    behavior_tree_log_enable(bt, 0);
    behavior_tree_watch(bt, true);
    behavior_tree_tick(bt);
    test_same(behavior_tree_log_count(bt), 0, "off");
    test_same(behavior_tree_node_ticked(bt, 0), true, "ticked in the last tick");
}

/// A random tree: controls, decorators and random leaves.
function test_fuzz_node(o, level) {
    static types = ["Sequence", "SequenceWithMemory", "ReactiveSequence", "Fallback", "FallbackWithMemory", "ReactiveFallback", "Parallel", "ParallelAll",
        "IfThenElse", "WhileDoElse", "Inverter", "ForceSuccess", "ForceFailure", "Repeat", "RetryUntilSuccessful", "KeepRunningUntilFailure", "Timeout",
        "Delay", "Cooldown", "RunOnce", "Sleep", "AlwaysSuccess", "AlwaysFailure", "SetBlackboard"];
    var r = test_rand(o, 100), i, kids = [], n;
    if (level >= 4 || r < 28) {
        var ps = test_rand(o, 70);
        var pf = test_rand(o, 100 - ps);
        return behavior_tree_leaf("TRand", { ps: ps, pf: pf });
    }
    var t = types[test_rand(o, array_length(types))];
    switch (t) {
        case "Sleep": return behavior_tree_sleep(test_rand(o, 4) * 20);
        case "AlwaysSuccess": case "AlwaysFailure": return behavior_tree_node(t);
        case "SetBlackboard":
            // one random number a statement: arguments are worked out in a different order on HTML5
            var key = "k" + string(test_rand(o, 3));
            return behavior_tree_set_blackboard(key, test_rand(o, 10));
        case "IfThenElse": case "WhileDoElse": n = 2 + test_rand(o, 2); break;
        case "Inverter": case "ForceSuccess": case "ForceFailure": case "Repeat": case "RetryUntilSuccessful": case "KeepRunningUntilFailure":
        case "Timeout": case "Delay": case "Cooldown": case "RunOnce": n = 1; break;
        default: n = 1 + test_rand(o, 4);
    }
    for (i = 0; i < n; i++) array_push(kids, test_fuzz_node(o, level + 1));
    switch (t) {
        case "Parallel":
            var sc = test_rand(o, n + 2) - 1;
            return behavior_tree_node(t, [["success_count", sc], ["failure_count", test_rand(o, n + 2) - 1]], kids);
        case "ParallelAll": return behavior_tree_node(t, [["max_failures", test_rand(o, n + 2) - 1]], kids);
        case "Repeat": return behavior_tree_node(t, [["num_cycles", test_rand(o, 5) - 1]], kids);
        case "RetryUntilSuccessful": return behavior_tree_node(t, [["num_attempts", test_rand(o, 5) - 1]], kids);
        case "Timeout": case "Cooldown": return behavior_tree_node(t, [["msec", 10 + test_rand(o, 6) * 20]], kids);
        case "Delay": return behavior_tree_node(t, [["delay_msec", test_rand(o, 4) * 20]], kids);
        case "RunOnce": return behavior_tree_node(t, [["then_skip", test_rand(o, 2) == 0]], kids);
    }
    return behavior_tree_node(t, undefined, kids);
}

function test_fuzz() {
    test_register_nodes();
    var g = { rng: 4242 }, trace = "", i, k, o, bt, roots, total = 0, halts = 0, nodes = 0;
    for (i = 0; i < 300; i++) {
        behavior_tree_define("fuzz", test_fuzz_node(g, 0));
        o = { rng: 1 + i, sum: 0, halts: 0 };
        bt = behavior_tree_create("fuzz", o);
        if (!test_ok(!is_undefined(bt), "random tree " + string(i) + ": " + behavior_tree_last_error())) continue;
        behavior_tree_log_enable(bt, 16);
        roots = "";
        for (k = 0; k < 60; k++) roots += test_letter(behavior_tree_tick(bt, (k mod 3 == 0) ? 0.02 : 0.01));
        if (i mod 7 == 0) behavior_tree_halt(bt);
        for (k = 0; k < bt.n; k++) roots += test_letter(bt.status[k]);
        trace += string(i) + ":" + string(bt.n) + ":" + roots + ":" + test_hex(o.sum, 8) + ":" + string(o.halts) + ":" + string(behavior_tree_log_count(bt)) + "\n";
        total += behavior_tree_ticks(bt);
        halts += o.halts;
        nodes += bt.n;
        // nothing may still run after a halt
        if (i mod 7 == 0) test_same(behavior_tree_current(bt), -1, "nothing runs after halt");
    }
    test_ok(halts > 50, "random trees halted actions: " + string(halts));
    test_log("random trees: " + string(nodes) + " nodes, " + string(total) + " ticks, " + string(halts) + " halts");
    test_sum("random_trees", trace);
    var alltext = "";
    for (i = 0; i < array_length(global.test.trace); i++) alltext += global.test.trace[i] + "\n";
    test_sum("node_cases", alltext);
}

function test_debug_view() {
    behavior_tree_forget_all();
    demo_register_nodes();
    behavior_tree_load_file("trees/guard.xml");
    demo_world(7);
    repeat (120) demo_step();
    var bt = global.demo.guards[0].bt, sz, s = surface_create(1280, 720), L, i, j, ok = true;
    draw_set_font(-1);
    sz = behavior_tree_draw_size(bt);
    test_ok(sz[0] > 200 && sz[1] > 100, "size of the drawing: " + string(sz));
    L = bt.c.layout;
    for (i = 0; i < bt.n && ok; i++) for (j = i + 1; j < bt.n && ok; j++) {
        if (L.ny[i] != L.ny[j]) continue;
        if (abs(L.nx[i] - L.nx[j]) < (L.w[i] + L.w[j]) / 2) ok = false;
    }
    test_ok(ok, "boxes in a row don't overlap");
    for (i = 1; i < bt.n; i++) if (L.ny[i] <= L.ny[bt.c.up[i]]) ok = false;
    test_ok(ok, "children below their parents");
    surface_set_target(s);
    draw_clear_alpha(c_black, 0);
    var scale = behavior_tree_draw_fit(bt, 0, 0, 1280, 400);
    var h1 = behavior_tree_draw_list(bt, 0, 400, 16, 10);
    behavior_tree_log_enable(bt, 50);
    repeat (60) demo_step();
    var h2 = behavior_tree_draw_log(bt, 640, 400, 8);
    surface_reset_target();
    test_ok(scale > 0 && scale <= 1, "fits: scale " + string(scale));
    test_same(h1, 160, "list height");
    test_ok(h2 > 0, "log drawn");
    // what was drawn: some colour of each kind of status that shows
    var b = buffer_create(1280 * 720 * 4, buffer_fixed, 1), filled = 0;
    buffer_get_surface(b, s, 0);
    for (i = 0; i < 1280 * 720; i += 97) if (buffer_peek(b, i * 4 + 3, buffer_u8) > 0) filled++;
    buffer_delete(b);
    test_ok(filled > 50, "something was drawn: " + string(filled));
    if (!test_web()) surface_save(s, "gmbehaviortree_tree.png");
    surface_free(s);
    behavior_tree_draw_colour(BT_RUNNING, c_orange);
    test_same(__behavior_tree_look().colours[BT_RUNNING], c_orange, "colours can be changed");
    behavior_tree_draw_colour(BT_RUNNING, #f0ad4e);
}

/// The demo, played by its bot for three minutes of game time.
function test_demo_run() {
    behavior_tree_forget_all();
    demo_load_trees();
    demo_world(7);
    var D = global.demo, k, i, g, trace = "", moods = [0, 0, 0, 0];
    D.bot = true;
    for (k = 1; k <= 10800; k++) {
        demo_step();
        if (k mod 300 == 0) {
            trace += string(k) + " p " + string_format(D.player.px * 64, 0, 0) + "," + string_format(D.player.py * 64, 0, 0) + " c" + string(D.catches) + " s" + string(D.shouts) + ":";
            for (i = 0; i < array_length(D.guards); i++) {
                g = D.guards[i];
                trace += " " + string_format(g.px * 64, 0, 0) + "," + string_format(g.py * 64, 0, 0) + "," + string(demo_mood(g)) + "," + string(g.wpi)
                    + "," + string(behavior_tree_current(g.bt));
            }
            trace += "\n";
        }
    }
    test_log("demo: caught " + string(D.catches) + " times, " + string(D.shouts) + " shouts, steps patrolling/chasing/searching/returning " + string(D.visits));
    test_ok(D.catches > 0, "the guards caught the bot at least once");
    test_ok(D.shouts > 0, "guards called others");
    for (i = 0; i < 4; i++) test_ok(D.visits[i] > 0, "every guard mood happened: " + string(D.visits));
    // nobody walked into a wall
    var inside = true;
    for (i = 0; i < array_length(D.guards); i++) if (demo_wall(D.guards[i].px, D.guards[i].py)) inside = false;
    test_ok(inside, "guards stay on the floor");
    test_ok(!demo_wall(D.player.px, D.player.py), "the player stays on the floor");
    test_sum("demo_guards", trace);
    // many guards
    repeat (2) demo_press("+50 guards");
    test_same(array_length(D.guards), 107, "+50 guards, twice");
    trace = "";
    for (k = 1; k <= 1200; k++) demo_step();
    for (i = 0; i < array_length(D.guards); i++) {
        g = D.guards[i];
        trace += string_format(g.px * 64, 0, 0) + "," + string_format(g.py * 64, 0, 0) + "," + string(demo_mood(g)) + "\n";
    }
    test_sum("demo_many", trace);
}

/// Every button of the demo, pressed the way a click presses it.
function test_demo_buttons() {
    demo_world(7);
    var D = global.demo, t, n, trace = "";
    var press = function(label, trace) {
        test_ok(demo_press(label), "button " + label);
        var D = global.demo;
        return trace + label + ":" + (D.show_tree ? "1" : "0") + (D.show_list ? "1" : "0") + (D.show_log ? "1" : "0") + (D.paused ? "1" : "0") + (D.bot ? "1" : "0") + " " + string(D.selected)
            + " " + string(array_length(D.guards)) + " " + string(D.ticks) + "\n";
    };
    trace = press("Tree view", trace);
    test_same(D.show_tree, true, "Tree view on");
    trace = press("Tree view", trace);
    test_same(D.show_tree, false, "Tree view off");
    trace = press("List", trace);
    test_same(D.show_list, false, "List off");
    trace = press("Log", trace);
    test_same(D.show_log, true, "Log on");
    trace = press("Pause", trace);
    test_same(D.paused, true, "Pause");
    t = D.ticks;
    demo_step();
    demo_step();
    test_same(D.ticks, t, "nothing moves while paused");
    trace = press("Step", trace);
    test_same(D.ticks, t + 1, "Step moves once");
    demo_step();
    test_same(D.ticks, t + 1, "and stays paused");
    trace = press("Pause", trace);
    test_same(D.paused, false, "Pause again goes on");
    trace = press("Next guard", trace);
    test_same(D.selected, 1, "Next guard");
    test_same(D.guards[1].bt.log_cap, 400, "its tree is logged");
    test_same(D.guards[0].bt.log_cap, 0, "the other's isn't any more");
    n = array_length(D.guards);
    trace = press("+50 guards", trace);
    test_same(array_length(D.guards), n + 50, "+50 guards");
    trace = press("Bot player", trace);
    test_same(D.bot, true, "Bot player");
    repeat (30) demo_step();
    // clicking a guard shows its tree
    var g = D.guards[4];
    D.fake = [g.px, g.py];
    demo_step();
    test_same(D.selected, 4, "a click on a guard selects it");
    trace = press("Reset", trace);
    D = global.demo;
    test_same(array_length(D.guards), 7, "Reset: 7 guards");
    test_same(D.ticks, 0, "Reset: time back to 0");
    test_same(D.bot, true, "Reset keeps the bot");
    test_same(D.selected, 0, "Reset: the first guard");
    // the museum: the same demo in 3D
    test_ok(demo_press("Museum") && D.museum, "Museum on");
    demo_draw();
    var view = global.museum_view, at = view.seen_at(12.5, 9.5, 0), back = view.floor_at(at[0], at[1]), b = buffer_create(room_width * room_height * 4, buffer_fixed, 1), bright = 0, k;
    test_ok(abs(back[0] / DEMO_CELL - 12.5) < 0.01 && abs((back[1] - DEMO_TOP) / DEMO_CELL - 9.5) < 0.01, "a point of the floor is found again under the mouse");
    buffer_get_surface(b, view.surfaces[0], 0);
    for (k = 0; k < buffer_get_size(b); k += 404) if (buffer_peek(b, k, buffer_u8) + buffer_peek(b, k + 1, buffer_u8) + buffer_peek(b, k + 2, buffer_u8) > 240) bright++;
    buffer_delete(b);
    test_ok(bright > 60, "the torches light the museum (" + string(bright) + " points)");
    test_ok(demo_press("Museum") && !D.museum, "Museum off");
    test_ok(demo_press("No such button") == false, "an unknown button");
    // a click on the map away from guards and buttons walks the player there when held (not with the bot)
    D.bot = false;
    D.fake = [1250, 30];
    demo_step();
    test_same(D.show_tree || D.paused, false, "a click on the bar between buttons does nothing");
    test_sum("buttons", trace);
}

/// How fast: a tree shaped like the guards' with leaves that do almost nothing, then the demo with 500 guards.
function test_speed() {
    behavior_tree_register_condition("BNo", function(bt) { return false; });
    behavior_tree_register_action("BYes", function(bt) { return BT_SUCCESS; });
    behavior_tree_register_stateful("BMove", function(bt) { k = 0; return BT_RUNNING; }, function(bt) { k++; return (k >= 30) ? BT_SUCCESS : BT_RUNNING; });
    behavior_tree_define("BPatrol", behavior_tree_sequence([behavior_tree_leaf("BYes", { waypoint: "{wp}" }),
        behavior_tree_force_success(behavior_tree_sequence([behavior_tree_leaf("BNo", { value: "{off_route}" }), behavior_tree_leaf("BMove", { goal: "{wp}" }), behavior_tree_set_blackboard("off_route", false)])),
        behavior_tree_leaf("BMove", { goal: "{wp}", speed: 1 }), behavior_tree_sleep(300), behavior_tree_leaf("BYes")]));
    behavior_tree_define("BGuard", behavior_tree_reactive_fallback([
        behavior_tree_reactive_sequence([behavior_tree_leaf("BNo", { seen: "{clue}" }), behavior_tree_set_blackboard("off_route", true),
            behavior_tree_force_success(behavior_tree_cooldown(4000, behavior_tree_leaf("BYes"))), behavior_tree_leaf("BMove", { goal: "{clue}" })]),
        behavior_tree_sequence([behavior_tree_leaf("BNo", { value: "{clue}" }), behavior_tree_force_success(behavior_tree_timeout(9000, behavior_tree_leaf("BMove"))), behavior_tree_leaf("BYes")]),
        behavior_tree_subtree("BPatrol", undefined, true)]));
    var trees = [], i, k, n = 500, ticks = 200, t0, us, stats0, stats1;
    for (i = 0; i < n; i++) array_push(trees, behavior_tree_create("BGuard", { k: 0 }));
    for (k = 0; k < 20; k++) for (i = 0; i < n; i++) behavior_tree_tick(trees[i], 1 / 60);  // warm up
    gc_collect();
    stats0 = gc_get_stats();
    t0 = get_timer();
    for (k = 0; k < ticks; k++) for (i = 0; i < n; i++) behavior_tree_tick(trees[i], 1 / 60);
    us = (get_timer() - t0) / (n * ticks);
    stats1 = gc_get_stats();
    var line = "SPEED bare guard tree (" + string(trees[0].n) + " nodes): " + string_format(us, 1, 2) + " us a tick, " + string_format(1000 / us, 1, 0) + " trees a millisecond";
    array_push(global.test.speed, line);
    test_log(line);
    test_log("gc before " + json_stringify(stats0));
    test_log("gc after " + json_stringify(stats1));
    test_ok(us > 0, "measured");
    // what one node costs: a tree of one node, then sequences of 20 built-in nodes and of 20 of your actions
    behavior_tree_define("BOne", behavior_tree_always_success());
    var list = [], list2 = [];
    repeat (20) {
        array_push(list, behavior_tree_always_success());
        array_push(list2, behavior_tree_leaf("BYes"));
    }
    behavior_tree_define("BSeq", behavior_tree_sequence(list));
    behavior_tree_define("BSeqYes", behavior_tree_sequence(list2));
    var cost = [0, 0, 0], names = ["BOne", "BSeq", "BSeqYes"], q;
    for (q = 0; q < 3; q++) {
        var one = behavior_tree_create(names[q], { k: 0 });
        t0 = get_timer();
        repeat (20000) behavior_tree_tick(one, 1 / 60);
        cost[q] = (get_timer() - t0) / 20000;
    }
    line = "SPEED a tick of a one-node tree " + string_format(cost[0], 1, 2) + " us; each more node: built-in " + string_format((cost[1] - cost[0]) / 20, 1, 2)
        + " us, your action " + string_format((cost[2] - cost[0]) / 20, 1, 2) + " us";
    array_push(global.test.speed, line);
    test_log(line);
    // HTML5 has no generations to count (JavaScript's own collector)
    var g0 = stats0.num_objects_in_generation, g1 = stats1.num_objects_in_generation;
    if (is_array(g0) && is_array(g1) && array_length(g0) > 0 && array_length(g1) > 0)
        test_ok(g1[0] - g0[0] < 100, "no new objects while ticking: " + string(g1[0] - g0[0]) + " in " + string(n * ticks) + " ticks");
    // the demo with 500 guards
    behavior_tree_forget_all();
    demo_load_trees();
    demo_world(500);
    global.demo.bot = true;
    repeat (30) demo_step();
    var sum = 0;
    for (k = 0; k < 60; k++) {
        demo_step();
        sum += global.demo.tick_us;
    }
    line = "SPEED demo with 500 guards: " + string_format(sum / 60, 1, 2) + " us a guard a step (tree and actions: seeing, finding the way, walking)";
    array_push(global.test.speed, line);
    test_log(line);
    demo_world(7);
}

function test_three(a, b, c) { return a; }

/// What single GML operations cost here, to judge the tree's speed against.
function test_basics() {
    var n = 200000, i, t0, e, v = 0, s = { a: [1, 2], v: 1 }, arr = [1, 2], fs = [function(a, b, c) { return a; }], line = "SPEED GML here, ns each:";
    t0 = get_timer();
    for (i = 0; i < n; i++) { }
    e = get_timer() - t0;
    t0 = get_timer();
    for (i = 0; i < n; i++) v = test_three(i, s, 2);
    line += " function call " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = fs[0](i, s, 2);
    line += ", method from an array " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = s.v;
    line += ", struct field " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = s.a[1];
    line += ", array in a struct " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) v = arr[1];
    line += ", local array " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    t0 = get_timer();
    for (i = 0; i < n; i++) switch (i mod 4) { case 0: v = 1; break; case 1: v = 2; break; case 2: v = 3; break; default: v = 4; }
    line += ", switch " + string_format((get_timer() - t0 - e) * 1000 / n, 1, 0);
    array_push(global.test.speed, line);
    test_log(line);
    test_ok(v != -1, "measured");
}

/// "More scenes": each one is opened by its button, runs, draws something, and goes back to the menu.
function test_stages() {
    demo_world(7);
    test_ok(demo_press("More scenes"), "button More scenes");
    demo_step();
    var D = global.demo, list = demo_stage_list(), i, k, n, S, c, low, high, lit, names;
    test_ok(is_struct(D.stage), "a scene is open");
    for (i = 0; i < array_length(list); i++) {
        test_ok(demo_stage_press(list[i].title), "button " + list[i].title);
        S = D.stage;
        test_same(S.key, list[i].key, "scene " + list[i].key);
        S.bot = true;
        names = {};
        n = 0;
        repeat (840) {
            S.play();
            c = behavior_tree_current_name(S.shown.tree);
            if (c != "" && !variable_struct_exists(names, c)) { names[$ c] = true; n++; }
        }
        test_ok(n > 1, list[i].key + ": its tree went through " + string(n) + " nodes");
        S.draw(480, 270);
        low = 255;
        high = 0;
        for (k = 0; k < 40; k++) {
            c = surface_getpixel(S.surfaces[4], 20 + (k mod 8) * 50, 30 + (k div 8) * 45);
            lit = colour_get_value(c & $ffffff);
            low = min(low, lit);
            high = max(high, lit);
        }
        test_ok(high > 90 && high - low > 30, list[i].key + ": it drew a picture, from " + string(low) + " to " + string(high));
        // the whole page with its buttons, as a player sees it
        c = surface_create(room_width, room_height);
        surface_set_target(c);
        demo_stage_draw();
        surface_reset_target();
        if (!test_web()) surface_save(c, "gmbehaviortree_scene_" + list[i].key + ".png");
        surface_free(c);
        lit = 0;
        for (k = 0; k < behavior_tree_node_count(S.shown.tree); k++) if (behavior_tree_node_ticked(S.shown.tree, k)) lit++;
        test_ok(lit > 0, list[i].key + ": " + string(lit) + " nodes of its tree are lit");
        for (k = 0; k < array_length(S.buttons); k++) { test_ok(demo_stage_press(S.buttons[k][0]), "button " + S.buttons[k][0]); repeat (60) S.play(); }
        if (S.key == "herd") {
            repeat (240) S.play();
            n = 0;
            for (k = 0; k < array_length(S.flock); k++) if (behavior_tree_find(S.flock[k].bt, "charges") >= 0) n++;
            test_same(n, array_length(S.flock), "every sheep has the new tree");
        }
    }
    test_ok(demo_stage_press("Back to menu"), "button Back to menu");
    test_ok(!is_struct(D.stage), "back in the demo");
    demo_step();
}
