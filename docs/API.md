# GMBehaviorTree API

Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file.

Parameters in [brackets] can be left out. `tree` is a copy made by `behavior_tree_create`.

Statuses: `BT_SUCCESS` (1), `BT_FAILURE` (0), `BT_RUNNING` (2), `BT_IDLE` (3, not ticked yet or halted), `BT_SKIPPED` (4).

## The library of trees and node types

### behavior_tree_last_error

`behavior_tree_last_error()`

What went wrong in the last call that returned undefined or false: loading, building or creating a tree.

Returns `String`

### behavior_tree_status_name

`behavior_tree_status_name(status)`

"SUCCESS", "FAILURE", "RUNNING", "IDLE" or "SKIPPED".

Returns `String`

## Your actions and conditions

### behavior_tree_register_action

`behavior_tree_register_action(name, on_tick, [on_halted], [ports])`

Makes an action that trees can use by name. on_tick(tree) returns BT_SUCCESS, BT_FAILURE or BT_RUNNING (true and false work too) and is called on every tick while the action runs. on_halted(tree) is called when the action was running and the tree stops it. ports lists its ports for Groot2, such as ["target", "out:path", "in:speed=3"] (a default after "="). When the tree has an owner, the functions run with self = the owner.

### behavior_tree_register_stateful

`behavior_tree_register_stateful(name, on_start, on_running, [on_halted], [ports])`

An action that takes time, as in BehaviorTree.CPP: on_start(tree) is called on its first tick, on_running(tree) on the ticks after it while it returns BT_RUNNING, on_halted(tree) when the tree stops it while it runs.

### behavior_tree_register_condition

`behavior_tree_register_condition(name, check, [ports])`

A condition: check(tree) returns true or false (or BT_SUCCESS / BT_FAILURE). Conditions should not take time.

### behavior_tree_registered

`behavior_tree_registered(name)`

Whether a node type of this name exists: built in, or one of your actions and conditions.

Returns `Bool`

## Describing trees in GML

### behavior_tree_node

`behavior_tree_node(type, [ports], [children], [name])`

Describes a node of any type, built in or registered: behavior_tree_node("Repeat", {num_cycles: 3}, child). ports is a struct or an array of [name, value] pairs; a value "{key}" is the blackboard entry key. children is one node or an array of them. Use the result in other nodes and in behavior_tree_define.

Returns `Struct`

### behavior_tree_sequence

`behavior_tree_sequence(children, [name])`

Ticks its children in order while they succeed. Fails at the first child that fails; next time it starts again from the first.

### behavior_tree_sequence_with_memory

`behavior_tree_sequence_with_memory(children, [name])`

A sequence that, after a failure, goes on from the child that failed instead of from the first.

### behavior_tree_reactive_sequence

`behavior_tree_reactive_sequence(children, [name])`

A sequence that checks its children again from the first on every tick, and stops a running child when an earlier one fails.

### behavior_tree_fallback

`behavior_tree_fallback(children, [name])`

Also called a selector: tries its children in order until one succeeds. Fails when all fail.

### behavior_tree_fallback_with_memory

`behavior_tree_fallback_with_memory(children, [name])`

A fallback that, after a success, goes on from the child that succeeded next time.

### behavior_tree_reactive_fallback

`behavior_tree_reactive_fallback(children, [name])`

A fallback that tries its children again from the first on every tick, and stops a running child when an earlier one succeeds.

### behavior_tree_parallel

`behavior_tree_parallel(children, [success_count], [failure_count], [name])`

Ticks all children on every tick. Succeeds when success_count of them succeeded, fails when failure_count failed. A negative count counts from the number of children: -1 means all of them. Defaults: -1 and 1.

### behavior_tree_parallel_all

`behavior_tree_parallel_all(children, [max_failures], [name])`

Ticks all children until every one has finished, then fails if max_failures or more failed (-1: all), else succeeds.

### behavior_tree_if_then_else

`behavior_tree_if_then_else(condition, then_node, [else_node], [name])`

Ticks condition once, then then_node if it succeeded or else_node if it failed (fails without one).

### behavior_tree_while_do_else

`behavior_tree_while_do_else(condition, do_node, [else_node], [name])`

Checks condition on every tick: while it succeeds do_node runs, else else_node; the other one is stopped.

### behavior_tree_inverter

`behavior_tree_inverter(child, [name])`

Success becomes failure and failure success.

### behavior_tree_force_success

`behavior_tree_force_success(child, [name])`

Succeeds when the child finished, whatever it said.

### behavior_tree_force_failure

`behavior_tree_force_failure(child, [name])`

Fails when the child finished, whatever it said.

### behavior_tree_repeat

`behavior_tree_repeat(num_cycles, child, [name])`

Runs the child num_cycles times while it succeeds (-1: for ever, one run each tick). Fails when the child fails.

### behavior_tree_retry

`behavior_tree_retry(num_attempts, child, [name])`

Runs the child again when it fails, up to num_attempts times (-1: for ever, one try each tick).

### behavior_tree_keep_running_until_failure

`behavior_tree_keep_running_until_failure(child, [name])`

Says RUNNING while the child succeeds, and fails when it fails.

### behavior_tree_timeout

`behavior_tree_timeout(msec, child, [name])`

Stops the child and fails when it is still running after msec milliseconds of tree time.

### behavior_tree_delay

`behavior_tree_delay(msec, child, [name])`

Waits msec milliseconds (saying RUNNING), then runs the child.

### behavior_tree_cooldown

`behavior_tree_cooldown(msec, child, [name])`

After the child finished, fails at once for msec milliseconds without ticking it.

### behavior_tree_run_once

`behavior_tree_run_once(child, [then_skip], [name])`

Runs the child until it finishes once. After that it says SKIPPED (then_skip true, the default) or what the child said.

### behavior_tree_always_success

`behavior_tree_always_success([name])`

### behavior_tree_always_failure

`behavior_tree_always_failure([name])`

### behavior_tree_sleep

`behavior_tree_sleep(msec, [name])`

Says RUNNING for msec milliseconds of tree time, then succeeds.

### behavior_tree_set_blackboard

`behavior_tree_set_blackboard(key, value, [name])`

Writes value (or "{other}", the value of another entry) into the blackboard entry key, and succeeds.

### behavior_tree_leaf

`behavior_tree_leaf(type, [ports], [name])`

One of your actions or conditions, by the name it was registered with: behavior_tree_leaf("MoveTo", {goal: "{target}"}).

### behavior_tree_subtree

`behavior_tree_subtree(tree_id, [remap], [autoremap], [name])`

Another tree inside this one, with a blackboard of its own. remap connects its entries to this tree's: {goal: "{target}"} makes its entry goal this tree's target; a value without braces is a fixed value. With autoremap, all its other entries are shared with this tree by name.

### behavior_tree_define

`behavior_tree_define(tree_id, root)`

Adds a tree described with the functions above to the library, under a name. A tree of the same name is replaced.

Returns `String` the name

### behavior_tree_exists

`behavior_tree_exists(tree_id)`

Returns `Bool`

### behavior_tree_names

`behavior_tree_names()`

The names of all trees in the library, in the order they were added.

Returns `Array<String>`

### behavior_tree_main

`behavior_tree_main()`

The tree to start with: main_tree_to_execute of the last XML loaded, otherwise the first tree defined.

Returns `String`

### behavior_tree_description

`behavior_tree_description(tree_id)`

The description of a tree, as behavior_tree_node makes them: for tools of your own. undefined when there is none.

### behavior_tree_forget

`behavior_tree_forget(tree_id)`

Removes a tree from the library. Copies made from it keep working.

### behavior_tree_forget_all

`behavior_tree_forget_all()`

Empties the library of trees and of the port lists read from TreeNodesModel. Registered actions stay.

## Copies of trees, one for each agent

### behavior_tree_create

`behavior_tree_create(tree_id, [owner])`

Makes a runnable copy of a tree from the library, with its own blackboard. With an owner (an instance or a struct), every action and condition of the copy runs with self = owner. Returns undefined when the tree can't be built: behavior_tree_last_error says why.

Returns `Struct`

### behavior_tree_tick

`behavior_tree_tick(tree, [seconds])`

Ticks the tree once and returns the status of its root. seconds is the time since the last tick, for Timeout, Delay, Cooldown and Sleep (default: one step at the game's speed). Tick it at the rate your game wants: every step, every few steps, or several times in one step.

Returns `Real`

### behavior_tree_halt

`behavior_tree_halt(tree)`

Stops everything that runs in the tree (actions get their on_halted). The next tick starts afresh.

### behavior_tree_reset

`behavior_tree_reset(tree, [clear_blackboard])`

Halts the tree and forgets the memory of its nodes: RunOnce runs again, Cooldowns are over, SequenceWithMemory starts from the first child. The blackboard keeps its values unless clear_blackboard is true (then it gets its first values back).

### behavior_tree_destroy

`behavior_tree_destroy(tree)`

Halts the tree so that running actions can clean up. The copy may be dropped afterwards; nothing else needs freeing.

### behavior_tree_status

`behavior_tree_status(tree)`

The status of the root after the last tick (BT_IDLE before the first).

### behavior_tree_owner

`behavior_tree_owner(tree)`

The owner given to behavior_tree_create.

### behavior_tree_time

`behavior_tree_time(tree)`

The tree's own clock, in seconds: the sum of the seconds of all its ticks.

### behavior_tree_ticks

`behavior_tree_ticks(tree)`

How many times the tree was ticked.

### behavior_tree_name

`behavior_tree_name(tree)`

The name of the tree the copy was made from.

## Ports and the blackboard

### behavior_tree_input

`behavior_tree_input(tree, port, [default])`

In an action or condition: the value of one of its ports. A port "{key}" gives the blackboard entry key, others the value written in the tree (numbers and true/false as such). default when the port or the entry has no value.

### behavior_tree_input_text

`behavior_tree_input_text(tree, port, [default])`

Like behavior_tree_input, but a value written in the tree comes as the text that was written ("007" stays "007").

### behavior_tree_output

`behavior_tree_output(tree, port, value)`

In an action or condition: writes value through one of its ports into the blackboard. A port the node wasn't given writes to the entry of the same name. Returns false when the port holds a fixed value instead of "{key}".

Returns `Bool`

### behavior_tree_has_port

`behavior_tree_has_port(tree, port)`

In an action or condition: whether the node was given this port.

### behavior_tree_blackboard_key

`behavior_tree_blackboard_key(tree, name)`

A number for a blackboard entry of the tree (made when it doesn't exist). Pass it instead of the name to behavior_tree_blackboard_get and _set: faster when you read or write every step.

Returns `Real`

### behavior_tree_blackboard_set

`behavior_tree_blackboard_set(tree, key, value)`

Writes an entry of the tree's blackboard. key is a name or a number from behavior_tree_blackboard_key.

### behavior_tree_blackboard_get

`behavior_tree_blackboard_get(tree, key, [default])`

Reads an entry of the tree's blackboard; default when it has no value.

### behavior_tree_blackboard_has

`behavior_tree_blackboard_has(tree, key)`

Whether an entry of the tree's blackboard has a value.

### behavior_tree_blackboard_unset

`behavior_tree_blackboard_unset(tree, key)`

Removes the value of an entry (it reads undefined again).

### behavior_tree_blackboard_names

`behavior_tree_blackboard_names(tree, [deep])`

The names of the entries of the tree's blackboard. With deep, also those of its subtrees, as "Subtree/name".

Returns `Array<String>`

### behavior_tree_blackboard_copy

`behavior_tree_blackboard_copy(from, to)`

Copies all values of one tree's blackboard into another's, entry by entry with the same name (top level only).

## Looking inside

### behavior_tree_node_count

`behavior_tree_node_count(tree)`

### behavior_tree_node_name

`behavior_tree_node_name(tree, node)`

The name of a node (its name attribute, else its type). Nodes are numbered from 0, the root, in the order of the file.

### behavior_tree_node_type

`behavior_tree_node_type(tree, node)`

The type of a node: "Sequence", "Timeout", your action's name, "SubTree"...

### behavior_tree_node_status

`behavior_tree_node_status(tree, node)`

### behavior_tree_node_parent

`behavior_tree_node_parent(tree, node)`

The parent of a node, -1 for the root.

### behavior_tree_node_level

`behavior_tree_node_level(tree, node)`

How deep a node is: 0 for the root.

### behavior_tree_node_children

`behavior_tree_node_children(tree, node)`

Returns `Array<Real>`

### behavior_tree_watch

`behavior_tree_watch(tree, [on])`

Keeps track of which nodes each tick reached, for behavior_tree_node_ticked and the faded nodes of the debug view. Drawing a tree or logging it turns this on by itself; off, a tick is a little faster.

### behavior_tree_node_ticked

`behavior_tree_node_ticked(tree, node)`

Whether the node was ticked in the last tick of the tree (see behavior_tree_watch).

### behavior_tree_find

`behavior_tree_find(tree, name)`

The first node with this name (or type), -1 if none.

### behavior_tree_current

`behavior_tree_current(tree)`

The deepest running node: the action the agent is busy with. -1 when nothing runs.

### behavior_tree_current_name

`behavior_tree_current_name(tree)`

The name of behavior_tree_current, "" when nothing runs.

## The log of status changes

### behavior_tree_log_enable

`behavior_tree_log_enable(tree, [capacity], [callback])`

Starts writing down every change of a node's status: the last capacity changes are kept (0 stops it). callback, if given, is called for each change as callback(tree, node, from, to).

### behavior_tree_log_count

`behavior_tree_log_count(tree)`

How many changes are kept.

### behavior_tree_log_get

`behavior_tree_log_get(tree, index)`

One change, 0 the oldest kept: {node, name, from, to, tick, time} (time in seconds).

### behavior_tree_log_text

`behavior_tree_log_text(tree, [last])`

The last changes as lines of text ("12 3.200s Chase: IDLE -> RUNNING"), oldest first.

Returns `String`

### behavior_tree_log_clear

`behavior_tree_log_clear(tree)`

## Reading XML

### behavior_tree_load_xml

`behavior_tree_load_xml(text, [folder])`

Adds the trees of a BehaviorTree.CPP XML document (as Groot2 saves it) to the library, replacing trees of the same names, and reads the port defaults of its TreeNodesModel. folder is where <include path="..."> files are looked for. Returns the names of the trees, or undefined when the text can't be used (then nothing was added; behavior_tree_last_error says why). Trees are checked when they are first created, when every action they use must be registered.

Returns `Array<String>`

### behavior_tree_load_file

`behavior_tree_load_file(file)`

behavior_tree_load_xml for a file: an included file of the game or one in its save area. Included files are looked for next to it.

Returns `Array<String>`

### behavior_tree_check

`behavior_tree_check(tree_id)`

Builds a tree without making a copy, to find mistakes early: true when it's fine, else false and behavior_tree_last_error says what is wrong (an unknown action, a wrong number of children...).

Returns `Bool`

## Writing XML

### behavior_tree_to_xml

`behavior_tree_to_xml([tree_ids], [main])`

Writes trees of the library (all when tree_ids is undefined) as a BehaviorTree.CPP format 4 document, with a TreeNodesModel of the actions and conditions they use, so that Groot2 can open it: build a tree in GML, then draw it on.

Returns `String`

### behavior_tree_nodes_xml

`behavior_tree_nodes_xml()`

A TreeNodesModel of every registered action and condition with its ports: save it and import it in Groot2 as the palette of your game's nodes.

Returns `String`

## The debug view

### behavior_tree_draw_colour

`behavior_tree_draw_colour(status, colour)`

Changes the colour the debug view uses for a status (BT_RUNNING, ...).

### behavior_tree_draw_size

`behavior_tree_draw_size(tree)`

The size of behavior_tree_draw at scale 1 with the font now set: [width, height].

Returns `Array<Real>`

### behavior_tree_draw

`behavior_tree_draw(tree, left, top, [scale])`

Draws the tree from the top down: a box for each node in the colour of its status. Nodes that weren't ticked in the last tick are drawn faded, with the status they had when they last ran. Uses the font that is set.

### behavior_tree_draw_fit

`behavior_tree_draw_fit(tree, left, top, width, height)`

behavior_tree_draw, made smaller (never bigger) to fit the area, centred across it. Returns the scale used.

Returns `Real`

### behavior_tree_draw_list

`behavior_tree_draw_list(tree, left, top, [row_height], [max_rows])`

Draws the tree as an indented list, one node a row, with the colour of its status: narrow, good beside the game. Returns the height drawn.

Returns `Real`

### behavior_tree_draw_log

`behavior_tree_draw_log(tree, left, top, [lines])`

Draws the last changes of the log (see behavior_tree_log_enable), newest at the bottom, each in the colour of its new status. Returns the height drawn.

Returns `Real`
