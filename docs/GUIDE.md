# From Groot2 to GameMaker

A short guide to GMBehaviorTree. All functions are in [API.md](API.md).

## 1. What a behaviour tree is

A tree of nodes that the game *ticks*, for example once a step. Each tick goes down from the root and every node it reaches
answers with a status:

- `BT_SUCCESS` and `BT_FAILURE`: done.
- `BT_RUNNING`: not done yet, tick me again. Walking somewhere takes many ticks.

Leaves are your **actions** ("walk to the door") and **conditions** ("do I see the player?"). Above them, **controls**
decide which children run and in which order, and **decorators** change what one child says. The game never writes
"if chasing then ... else if searching then ...": the tree decides, and a designer can change it without touching code.

## 2. Your actions and conditions

Register them once, at the start of the game, under the names the trees use:

```gml
behavior_tree_register_condition("SeePlayer", function(bt) {
    return collision_line(x, y, obj_player.x, obj_player.y, obj_wall, false, true) == noone
        && point_distance(x, y, obj_player.x, obj_player.y) < 200;
});

// an action that takes time: start, then every tick while it runs, and what to do when it is stopped
behavior_tree_register_stateful("MoveTo",
    function(bt) { start_walking(behavior_tree_input(bt, "goal")); return BT_RUNNING; },
    function(bt) { return arrived() ? BT_SUCCESS : BT_RUNNING; },
    function(bt) { stop_walking(); },
    ["goal", "speed=1"]);   // its ports, for Groot2: names, "out:" for outputs, "=" before a default
```

Give each agent a copy of the tree with itself as the owner: then the functions run with `self` = that agent, as if they
were written in its own events.

```gml
// Create
bt = behavior_tree_create("Guard", id);

// Step
behavior_tree_tick(bt);

// Clean Up
behavior_tree_destroy(bt);
```

A condition can return `true` or `false`; `BT_FAILURE` is 0 and `BT_SUCCESS` is 1.

## 3. Drawing trees in Groot2

[Groot2](https://www.behaviortree.dev/groot/) is the free editor of BehaviorTree.CPP. GMBehaviorTree reads the XML it saves
(format 4, and the older format 3).

1. Let the game write the palette of your nodes once: `behavior_tree_nodes_xml()` gives a file with all registered actions
   and conditions and their ports. Save it and import it in Groot2 (*Import models from file*), or put it inside the
   tree's file as its `<TreeNodesModel>`.
2. Draw the trees. Use the names of your nodes; give blackboard entries as `{name}`.
3. Save the file into the game's **Included Files** and load it:

```gml
demo_register_nodes();                 // first the nodes...
behavior_tree_load_file("trees/guard.xml");
if (!behavior_tree_check("Guard")) show_debug_message(behavior_tree_last_error());
```

`behavior_tree_check` builds the tree once and tells you about unknown nodes, wrong numbers of children and loops of
subtrees, with the node's name, before any agent uses it.

## 4. Trees in GML

The same trees can be written in code, and `behavior_tree_to_xml()` writes them for Groot2:

```gml
behavior_tree_define("Guard",
    behavior_tree_reactive_fallback([
        behavior_tree_reactive_sequence([
            behavior_tree_leaf("SeePlayer", { seen: "{clue}" }),
            behavior_tree_leaf("MoveTo", { goal: "{clue}", speed: 1.9 }, "Run")
        ], "Chase"),
        behavior_tree_subtree("Patrol", undefined, true)
    ]));
```

## 5. The blackboard and ports

Every copy has a blackboard: named values that its nodes share. A port written `"{target}"` reads and writes the entry
`target`; anything else is a fixed value (numbers and `true`/`false` arrive as such).

```gml
var goal = behavior_tree_input(bt, "goal");          // in an action
behavior_tree_output(bt, "path", my_path);            // writes the entry the port names
behavior_tree_blackboard_set(bt, "target", obj_player); // from outside
```

A **subtree** has a blackboard of its own. `<SubTree ID="Patrol" wp="{waypoint}"/>` makes its entry `wp` the parent's
`waypoint`; `wp="3"` gives it a fixed value; `_autoremap="true"` shares every other entry by name; `{@name}` always means
the top tree's entry. For speed, read an entry with a number from `behavior_tree_blackboard_key` instead of its name.

## 6. The nodes

| Node | What it does |
|---|---|
| `Sequence` | Children in order while they succeed. After a failure it starts again from the first. |
| `SequenceWithMemory` | After a failure it goes on from the child that failed. |
| `ReactiveSequence` | Checks all children from the first on every tick, and stops a running child when an earlier one fails. |
| `Fallback` (`Selector`) | Tries children in order until one succeeds. |
| `FallbackWithMemory` | After a success it goes on from that child next time. |
| `ReactiveFallback` | Tries children from the first on every tick, and stops a running child when an earlier one succeeds. |
| `Parallel` | All children each tick; succeeds when `success_count` succeeded, fails when `failure_count` failed (-1: all). |
| `ParallelAll` | All children until each has finished; fails if `max_failures` or more failed. |
| `IfThenElse` | Condition once, then the second or the third child. |
| `WhileDoElse` | Condition on every tick; the branch that no longer applies is stopped. |
| `Inverter`, `ForceSuccess`, `ForceFailure` | Change what the child said. |
| `Repeat` | `num_cycles` runs while it succeeds (-1: for ever, one run a tick). |
| `RetryUntilSuccessful` | Up to `num_attempts` tries while it fails. |
| `KeepRunningUntilFailure` | RUNNING while the child succeeds. |
| `Timeout` | Stops the child and fails after `msec`. |
| `Delay` | Waits `delay_msec`, then runs the child. |
| `Cooldown` | After the child finished, fails at once for `msec` (not in BehaviorTree.CPP). |
| `RunOnce` | Runs the child until it finishes once; after that SKIPPED, or what it said with `then_skip="false"`. |
| `Sleep`, `AlwaysSuccess`, `AlwaysFailure`, `SetBlackboard` | Leaves. |
| `SubTree` | Another tree, with its own blackboard. |

Settings can come from the blackboard too: `<Repeat num_cycles="{n}">`.

## 7. Time and ticking

`behavior_tree_tick(bt, seconds)` advances the tree's own clock, which `Timeout`, `Delay`, `Cooldown` and `Sleep` use. Left
out, it is one step at the game's speed. Tick as often as your game needs: many games think 10 times a second and move every
step; with 500 agents you can tick a fifth of them each step.

## 8. Seeing what a tree does

```gml
// Draw (or Draw GUI)
behavior_tree_draw_fit(bt, 0, 0, display_get_gui_width(), 400);   // boxes from the top down
behavior_tree_draw_list(bt, 10, 420);                               // or an indented list
behavior_tree_log_enable(bt, 200, function(bt, node, from, to) {    // or every change, as it happens
    show_debug_message(behavior_tree_node_name(bt, node) + ": " + behavior_tree_status_name(to));
});
```

Nodes the last tick reached are drawn bright, the others faded with the status they had last.
`behavior_tree_current_name(bt)` names the action the agent is busy with: handy above its head.

## 9. From BehaviorTree.CPP

What is the same: the XML formats 3 and 4, the node names and their ports, `{key}`, `{=}` and `{@key}`, `_autoremap`,
`<include>`, `<TreeNodesModel>`, the five statuses with `SKIPPED`, halting.

What differs:

- No scripting language: `<Script>`, `<Precondition>` and the attributes `_skipIf`, `_successIf`, `_failureIf`, `_while`,
  `_onSuccess`, `_onFailure`, `_onHalted`, `_post` are refused with a message. Use a condition node.
- No `Switch2`..`Switch6`, `LoopInt`/`LoopDouble` queues, `EntryUpdated` or `WasEntryUpdated`.
- Time is the tree's own clock, moved by `behavior_tree_tick`, not the wall clock: pausing the game pauses the trees, and the
  same ticks always give the same results.
- `Repeat` and `RetryUntilSuccessful` with -1 go round once a tick instead of without end inside one tick.
- No Groot2 live monitor (it needs ZeroMQ) and no `.btlog` files: use the debug view and the log.
- `Cooldown` and `FallbackWithMemory` are additions.
