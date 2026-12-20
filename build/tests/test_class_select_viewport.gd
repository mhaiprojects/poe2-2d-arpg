extends SceneTree
## Headless layout check: Play button inside 1280x720.

const _SUITE_NAME := "test_class_select_viewport"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var passed := 0
	var failed := 0
	var win := Window.new()
	win.title = "layout"
	win.size = Vector2i(1280, 720)
	root.add_child(win)
	var sel_ps: PackedScene = load("res://scenes/ui/class_select.tscn")
	if sel_ps == null:
		print("SUITE %s passed=0 failed=1" % _SUITE_NAME)
		quit(1)
		return
	var sel: Control = sel_ps.instantiate()
	win.add_child(sel)
	for _i in 3:
		await process_frame
	var grid := sel.find_child("ClassGrid", true, false)
	if grid == null:
		failed += 1
	else:
		for child: Node in grid.get_children():
			if child is PanelContainer:
				var cid := String(child.get_meta("class_id", "warrior"))
				sel.call("_on_select", cid, child)
				break
		await process_frame
		var play := sel.find_child("PlayButton", true, false) as Button
		if play == null or play.disabled:
			failed += 1
		else:
			var rect := play.get_global_rect()
			var vp := sel.get_viewport_rect().size
			if rect.size.y > 6.0 and rect.end.y <= vp.y + 1.0 and rect.end.x <= vp.x + 1.0:
				passed += 1
			else:
				failed += 1
				print("FAIL play rect %s vp %s" % [rect, vp])
	sel.queue_free()
	win.queue_free()
	print("SUITE %s passed=%d failed=%d" % [_SUITE_NAME, passed, failed])
	quit(0 if failed == 0 else 1)