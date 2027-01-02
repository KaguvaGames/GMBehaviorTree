# GMBehaviorTree

Behaviour trees for the characters of your GameMaker game: guards that patrol, notice the player, chase, search and go back
to their rounds, without a tangle of `if` and state variables. Draw the trees in the free editor
[Groot2](https://www.behaviortree.dev/groot/) or write them in GML, give each character its copy, and tick it every step.
Every function starts with `behavior_tree_`.

![A museum at night: a guard's torch has found the thief, another one searches, and the guard's tree shows what it does](docs/museum.jpg)

The demo, in 3D: guards look for you with their torches, red when they chase and amber when they search, while you take the gems. The button Museum changes to the flat view, which shows the same guards and trees. The light and its shadows are the demo's own shader.

![The demo: guards with the tree of the selected one](docs/picture.png)

- **The nodes you know from BehaviorTree.CPP:** Sequence, Fallback, Parallel and their reactive and "with memory" kinds,
  IfThenElse, WhileDoElse, and the decorators Inverter, Repeat, Retry, Timeout, Delay, Cooldown, ForceSuccess,
  ForceFailure, KeepRunningUntilFailure and RunOnce. Subtrees, each with its own blackboard.
- **Your actions and conditions are GML functions.** They run with `self` = the character, as if written in its events. An
  action that takes time is told when it starts, runs and is stopped, so a walk can end its path when a chase takes over.
- **A blackboard for each character**, with ports: `goal="{target}"` in the tree, `behavior_tree_input(bt, "goal")` in the
  action. Subtrees map their entries to the parent's.
- **Reads and writes Groot2's files** (BehaviorTree.CPP's XML, formats 3 and 4, with `<include>` and the node palette).
  `behavior_tree_nodes_xml()` writes your nodes' palette for Groot2.
- **See what a tree thinks:** draw the live tree or an indented list with each node's status, and keep a log of every change.
- **Fast enough for hundreds of characters:** a tree is built once into flat arrays; ticking creates nothing new for the
  garbage collector. A 25-node guard tree takes 10 to 23 µs a tick on desktops (numbers below).
- **The same results everywhere:** the trees' own clock moves only with `behavior_tree_tick`, so pausing pauses them, and the
  same ticks give the same results on every platform.

It is all GML: nothing to build for each platform.

```gml
// once, at the start of the game
behavior_tree_register_condition("SeePlayer", function(bt) {
    return point_distance(x, y, obj_player.x, obj_player.y) < 200
        && collision_line(x, y, obj_player.x, obj_player.y, obj_wall, false, true) == noone;
});
behavior_tree_register_stateful("MoveTo",
    function(bt) { goal = behavior_tree_input(bt, "goal"); return BT_RUNNING; },   // starts
    function(bt) { return walk_towards(goal) ? BT_SUCCESS : BT_RUNNING; },        // runs
    function(bt) { speed = 0; },                                                   // stopped
    ["goal"]);
behavior_tree_load_file("trees/guard.xml");   // drawn in Groot2

// Create
bt = behavior_tree_create("Guard", id);

// Step
behavior_tree_tick(bt);

// Draw GUI, while you look for a mistake
behavior_tree_draw_list(bt, 10, 10);

// Clean Up
behavior_tree_destroy(bt);
```

**Start here:** [from Groot2 to GameMaker](docs/GUIDE.md). All 89 functions: [docs/API.md](docs/API.md).

## When to use it

**A good choice for:**

- Enemies with many habits: patrol, notice, chase, search and go back, without a tangle of if and state variables.
- Teams where a designer draws the behaviour in the free Groot2 editor and a programmer writes the actions.
- Finding out why an enemy did something: you can draw its tree live and keep a log.

**Better with something else:**

- Enemies with two or three states: a state variable and a switch are simpler and faster.
- Finding a way around walls: it only decides what to do, so use mp_grid or GMRecast for the path.
- Many hundreds of thinkers each step: 500 with a 25-node tree cost 5 to 11 ms on desktops, so use simple states or think less often.

## The demo

Open `source/GMBehaviorTree_gml/GMBehaviorTree.yyp` and run it. Seven guards walk their rounds through a maze. Move the green
player with the arrow keys, W A S D or a finger. A guard that sees you shouts to the others, chases you, searches where it
last saw you, looks around, and walks back to its round. Their tree is `datafiles/trees/guard.xml`; open it in Groot2.

Click a guard to see its tree. The buttons show the tree, the list or the log, pause or step the game, add 50 guards and let
a small bot play. The keys are T, L, G, P, space, N, Tab and B.

![The tree view](docs/tree_view.png)

**More scenes** opens four small 3D scenes, each with the tree of its main character lit up beside it. They play by themselves until
you take over. They need a good graphics card: in a browser with an Intel HD Graphics 630 they ran at only 2 to 9 frames
a second. They were not tried on phones.

![The four scenes: a giant of stone, a dragon, two hundred sheep with a wolf, and a village](docs/scenes.jpg)

- **The dragon:** it sleeps on its gold, hears the thief, breathes fire, hunts, searches, gives up and goes home. You are the thief.
- **Two hundred sheep:** each has its own copy of a 14-node tree. Press "Change the tree" while it runs: the card "runs away" becomes
  "charges", and the flock turns on the wolf. The scene defines the tree again and gives each sheep a new copy with its old blackboard.
- **A village and its day:** fifteen people work, eat, hide from the rain, dance at the fire and go to bed, all with one tree.
- **The giant of stone:** it smashes, throws rocks, brings down a rain of stones when it is hurt, and falls apart. You are the knight.

## Tested

The self-test checks every node type step by step, halting, ports, blackboards and subtrees, the XML reader and writer (also
with mistakes in the files, which must give a clear message), the log, the debug view, 300 random trees, the demo played by a
bot for three minutes, 107 guards at once, every button and the four scenes. Seven checksums of what happened must be the same on every
platform: all eight gave `d7a00c1a5f84c19b`.

| Platform | Passed | Failed | |
|---|---|---|---|
| Windows 11 | 692 | 0 | with the four scenes (2027-01-01) |
| macOS (Apple silicon) | 692 | 0 | with the four scenes (2027-01-01) |
| Linux (Ubuntu, virtual machine) | 692 | 0 | with the four scenes (2027-01-01) |
| HTML5 (Edge) | 691 | 0 | with the four scenes (2027-01-01); one check fewer: a browser can't count the garbage collector's objects |
| iOS (simulator) | 662 | 0 | with the museum (2026-12-27) |
| Android (emulator) | 658 | 0 |  |
| iPhone 13 (real phone) | 692 | 0 | with the museum and the four scenes, each at 60 frames a second (2027-01-02) |
| Pixel 9 (real phone, Android 17) | 658 | 0 |  |

All are VM builds of GameMaker 2024.14.4.268. The demo was played by its bot and its buttons were pressed by the self-test; no
person played it. On both real phones the self-test started by itself and asked for no permissions.

**Never tried:** other phones and tablets, YYC builds, Firefox and Safari, consoles, gamepads, touch by a person, trees made in
Groot2 by other people, more than 600 agents in a game.

### Speed

Microseconds for one tick, VM builds:

| | bare guard tree, 25 nodes | one-node tree | each more node | demo, a guard a step* |
|---|---|---|---|---|
| Windows 11 (desktop PC) | 22.5 | 2.3 | 2.0 | 47 |
| iPhone 13 | 9.6 | 1.1 | 1.0 | 20 |
| Pixel 9 | 12.0 | 1.3 | 1.2 | 25 |
| macOS (Mac mini, Apple silicon) | 10.5 | 1.2 | 1.0 | 21 |
| HTML5 (Edge on a Windows laptop) | 8.4 | 0.9 | 0.8 | 22 |
| iOS (simulator on the Mac mini) | 12.9 | 1.2 | 1.2 | 31 |
| Android (emulator on the Mac mini) | 15.1 | 1.5 | 1.3 | 25 |
| Linux (virtual machine) | 52.6 | 6.5 | 5.7 | 108 |

\* with the guards' own actions: seeing, finding the way and walking, for 500 guards.

So 500 characters ticking a 25-node tree every step cost about 5 to 11 ms a step on a desktop, and 5 to 6 ms on the two phones. Most games don't need that:
tick each character 10 times a second, or a fifth of them each step. A tree costs about as much as a dozen GML function
calls a node it reaches; nodes it doesn't reach cost nothing.

## How it compares

Checked on 24 December 2026.

- **GameMaker itself** has no behaviour trees, and YoYo Games publishes none.
- **BehaviorTree.CPP** is the C++ library whose XML format and nodes GMBehaviorTree follows. It is for C++ programs (robots
  and games); a GameMaker game can't use it directly. It has a scripting language, which GMBehaviorTree hasn't (see the
  [guide](docs/GUIDE.md#9-from-behaviortreecpp)).
- **Groot2**, its editor, draws and saves the trees GMBehaviorTree reads. Its live view of a running tree needs ZeroMQ, so
  it can't watch a GameMaker game: use GMBehaviorTree's own debug view.
- **[Gizmo199/BehaviorTree](https://github.com/Gizmo199/BehaviorTree)** and
  **[vitorestevam/GML-Behavior-Tree](https://github.com/vitorestevam/GML-Behavior-Tree)** are small behaviour-tree systems
  in GML, with trees written as code. We didn't test them, so we don't compare features or speed.

## Support

GMBehaviorTree is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits: "Uses GMBehaviorTree by Kaguva". See
[LICENSE](LICENSE).

GMBehaviorTree isn't made or endorsed by the makers of BehaviorTree.CPP or Groot2, or by YoYo Games. No part of them is in
here: see [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
