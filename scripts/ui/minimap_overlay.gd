extends Control
## Draws blips over the minimap texture (north-up: +X right, +Z down, matching the ortho cam).

const TOWN_COLOR := Color("c9b6ff")
const NPC_COLOR := Color("ff9cc6")
const QUEST_COLOR := Color("ffcf4d")

var player: Node3D
var ortho := 90.0
var npcs: Array = []


func _draw() -> void:
	if player == null or size.x <= 0.0:
		return
	var c := size * 0.5
	var k := size.x / ortho
	var origin := Vector2(player.global_position.x, player.global_position.z)

	# Moonwell Town marker.
	var tp := c + (Vector2(Town.PLAZA.x, Town.PLAZA.z) - origin) * k
	if Rect2(Vector2.ZERO, size).has_point(tp):
		draw_rect(Rect2(tp - Vector2(3, 3), Vector2(6, 6)), TOWN_COLOR)

	for npc in npcs:
		if not is_instance_valid(npc):
			continue
		var p := c + (Vector2(npc.global_position.x, npc.global_position.z) - origin) * k
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue
		var marker: String = Quests.npc_marker(npc.id)
		var col := QUEST_COLOR if marker == "!" else (TOWN_COLOR if marker == "?" else NPC_COLOR)
		draw_circle(p, 4.0 if marker != "" else 2.6, col)
		if marker != "":
			draw_arc(p, 6.0, 0.0, TAU, 12, col, 1.0)

	# Player arrow pointing where she faces.
	var f := -player.global_transform.basis.z
	var dir := Vector2(f.x, f.z).normalized()
	if dir.length() < 0.01:
		dir = Vector2(0, -1)
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([c + dir * 7.0, c - dir * 4.0 + side * 4.5, c - dir * 4.0 - side * 4.5]), Color.WHITE)

	draw_string(ThemeDB.fallback_font, Vector2(c.x - 4, 13), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("f3ecff"))
