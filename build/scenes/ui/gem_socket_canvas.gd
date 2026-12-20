extends Control


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.08, 0.12, 0.95), true)
	var session: RefCounted = SaveManager.active_session
	var hosts: Array = []
	var stash: Array = []
	if session != null:
		hosts = session.gem_hosts
		stash = session.gem_stash_ids
	draw_string(ThemeDB.fallback_font, Vector2(12, 20), "Weapon sockets", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.9, 0.82, 0.55))
	_draw_socket_row(Vector2(24, 36), 3, Color(0.75, 0.25, 0.2), "main")
	var y := 100.0
	draw_string(ThemeDB.fallback_font, Vector2(12, y), "Linked supports", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.82, 0.78, 0.62))
	y += 16
	if not hosts.is_empty() and hosts[0] is Dictionary:
		var d: Dictionary = hosts[0]
		var skill := String(d.get("skill_gem_id", "skill"))
		draw_string(ThemeDB.fallback_font, Vector2(24, y + 20), skill.replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.88, 0.78))
		var sups: Array = d.get("support_gem_ids", [])
		for i in 3:
			var col := Color(0.45, 0.55, 0.95) if i < sups.size() else Color(0.18, 0.2, 0.28)
			_draw_socket(Vector2(40 + i * 52, y + 52), col, i < sups.size())
	else:
		_draw_socket_row(Vector2(24, y + 20), 3, Color(0.35, 0.5, 0.85), "gem")
	y = h - 80
	draw_string(ThemeDB.fallback_font, Vector2(12, y), "Stash (%d)" % stash.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.72, 0.65))


func _draw_socket_row(origin: Vector2, count: int, col: Color, _tag: String) -> void:
	for i in count:
		_draw_socket(origin + Vector2(i * 52, 18), col, true)


func _draw_socket(center: Vector2, fill: Color, lit: bool) -> void:
	draw_circle(center, 18.0, fill if lit else Color(0.14, 0.16, 0.22, 0.95))
	draw_arc(center, 18.0, 0, TAU, 32, Color(0.85, 0.7, 0.35, 0.9), 2.0)