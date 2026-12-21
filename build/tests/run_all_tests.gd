extends SceneTree
## Headless test runner: godot --headless --path build -s res://tests/run_all_tests.gd

const SUITES: Array[String] = [
	"res://tests/test_data_schema.gd",
	"res://tests/test_classes_ascendancies.gd",
	"res://tests/test_math.gd",
	"res://tests/test_ailments.gd",
	"res://tests/test_gems.gd",
	"res://tests/test_gems_passives.gd",
	"res://tests/test_items.gd",
	"res://tests/test_crafting.gd",
	"res://tests/test_campaign_3acts.gd",
	"res://tests/test_zone_arena.gd",
	"res://tests/test_scene_smoke.gd",
	"res://tests/test_endgame_atlas.gd",
	"res://tests/test_endgame_mechanics.gd",
	"res://tests/test_save_load.gd",
	"res://tests/test_integration_e2e.gd",
	"res://tests/test_trials_weapon_swap.gd",
	"res://tests/test_gems_runes_charms_pinnacles.gd",
	"res://tests/test_feature_loop_iter1.gd",
	"res://tests/test_feature_loop_iter2.gd",
	"res://tests/test_feature_loop_iter3.gd",
	"res://tests/test_feature_loop_iter4.gd",
	"res://tests/test_feature_loop_iter5.gd",
	"res://tests/test_feature_loop_iter6.gd",
	"res://tests/test_feature_loop_iter8.gd",
	"res://tests/test_feature_loop_iter9.gd",
	"res://tests/test_feature_loop_iter10.gd",
	"res://tests/test_feature_loop_iter11.gd",
	"res://tests/test_feature_loop_iter12.gd",
	"res://tests/test_feature_loop_iter13.gd",
	"res://tests/test_feature_loop_iter14.gd",
	"res://tests/test_feature_loop_iter15.gd",
	"res://tests/test_feature_loop_iter16.gd",
	"res://tests/test_feature_loop_iter17.gd",
	"res://tests/test_feature_loop_iter18.gd",
	"res://tests/test_feature_loop_iter19.gd",
	"res://tests/test_feature_loop_iter20.gd",
	"res://tests/test_feature_loop_iter21.gd",
]


func _initialize() -> void:
	var total_passed := 0
	var total_failed := 0
	for suite_path in SUITES:
		var script: GDScript = load(suite_path) as GDScript
		if script == null:
			push_error("Failed to load suite: %s" % suite_path)
			total_failed += 1
			continue
		var inst: Object = script.new()
		if not inst.has_method("run"):
			push_error("Suite missing run(): %s" % suite_path)
			total_failed += 1
			continue
		var result: Dictionary = inst.call("run")
		var p: int = int(result.get("passed", 0))
		var f: int = int(result.get("failed", 0))
		print("SUITE %s passed=%d failed=%d" % [suite_path, p, f])
		total_passed += p
		total_failed += f
	print("TOTAL passed=%d failed=%d" % [total_passed, total_failed])
	quit(0 if total_failed == 0 else 1)