extends Control

const NODE_R := 14.0


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.08, 0.12, 0.95), true)
	var session: RefCounted = SaveManager.active_session
	var allocated: Array = []
	var pts := 0
	if session != null:
		allocated = session.passives.allocated
		pts = int(session.campaign.progression.passive_points)
	var nodes: Array[Vector2] = [
		Vector2(w * 0.5, h * 0.18),
		Vector2(w * 0.32, h * 0.38),
		Vector2(w * 0.68, h * 0.38),
		Vector2(w * 0.22, h * 0.58),
		Vector2(w * 0.5, h * 0.55),
		Vector2(w * 0.78, h * 0.58),
		Vector2(w * 0.38, h * 0.78),
		Vector2(w * 0.62, h * 0.78),
	]
	var edges: Array = [
		[0, 1], [0, 2], [1, 3], [1, 4], [2, 4], [2, 5], [3, 6], [4, 6], [4, 7], [5, 7],
	]
	for e: Variant in edges:
		if e is Array and e.size() >= 2:
			var a: int = int(e[0])
			var b: int = int(e[1])
			draw_line(nodes[a], nodes[b], Color(0.35, 0.32, 0.28, 0.85), 2.0)
	for i in nodes.size():
		var filled := i < allocated.size()
		var col := Color(0.55, 0.48, 0.32, 0.95) if filled else Color(0.2, 0.22, 0.3, 0.95)
		draw_circle(nodes[i], NODE_R, col)
		draw_arc(nodes[i], NODE_R, 0, TAU, 24, Color(0.85, 0.72, 0.4, 0.9), 1.5)
		if filled:
			draw_string(
				ThemeDB.fallback_font,
				nodes[i] + Vector2(-10, 4),
				"✓",
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				12,
				Color(0.95, 0.92, 0.7)
			)
	draw_string(
		ThemeDB.fallback_font,
		Vector2(12, h - 12),
		"Unspent points: %d" % pts,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		13,
		Color(0.88, 0.82, 0.62)
	)