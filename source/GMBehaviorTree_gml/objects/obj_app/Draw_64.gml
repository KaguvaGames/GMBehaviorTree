// -shots: pictures of the demo for the README, then quit
if (testing || !global.demo.shots) exit;
shot_step++;
switch (shot_step) {
    case 900: surface_save(application_surface, "gmbehaviortree_shot_list.png"); global.demo.show_log = true; break;
    case 1200: surface_save(application_surface, "gmbehaviortree_shot_log.png"); global.demo.show_tree = true; break;
    case 1260: surface_save(application_surface, "gmbehaviortree_shot_tree.png"); break;
    case 1270: game_end(); break;
}
