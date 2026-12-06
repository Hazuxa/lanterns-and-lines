extends Node2D
## Draws the fishing line + float into the shadow, with the same flip / slant as the
## player's shadow. Add as a Node2D child of the Player; it moves itself into the ShadowLayer.

@export var fishing_line: Node2D      # drag the FishingLine node here
@export var body_shadow: Sprite2D     # drag the player's shadow (PlayerShadow) here

var host: Node2D = null


func _ready() -> void:
	host = get_parent() as Node2D
	await get_tree().process_frame
	var layer := get_tree().get_first_node_in_group("shadow_layer")
	if layer:
		reparent(layer, false)


func _process(_delta: float) -> void:
	if not is_instance_valid(host):
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if fishing_line == null or body_shadow == null or not is_instance_valid(body_shadow):
		return
	if not body_shadow.visible:
		return
	var col := body_shadow.modulate          # same colour AND the same fade as the body shadow
	var layer := get_tree().get_first_node_in_group("shadow_layer")
	if layer:
		# around noon the long shadows fade and the round ones take over -> follow the round one's darkness
		col.a = maxf(col.a, layer.circle_darkness * smoothstep(0.0, 1.0, layer.circle_amount))
	if not fishing_line.is_visible_in_tree():
		_draw_cast(col)          # the rod is cast -> draw the long line's shadow instead
		return
	var pts: Array = fishing_line.get("_pts")
	if pts == null or pts.size() < 2:
		return
	var prev := _to_shadow(get_parent().to_local(pts[0]) if get_parent() else pts[0])
	for i in range(1, pts.size()):
		var p: Vector2 = get_parent().to_local(pts[i]) if get_parent() else pts[i]
		var cur := _to_shadow(p)
		draw_line(prev, cur, col, 1.0)
		prev = cur
	draw_rect(Rect2(prev - Vector2(1, 0), Vector2(2, 2)), col)


func _to_shadow(p: Vector2) -> Vector2:
	# same mapping the body shadow uses: flip at the feet, flatten, slant
	return body_shadow.transform * (p - body_shadow.position)

func _draw_cast(col: Color) -> void:
	var cast: Node = host.get_node_or_null("FishingCast")
	if cast == null:
		return
	var pairs: Array = cast.shadow_points(body_shadow.global_position)
	if pairs.size() < 2:
		return
	var layer := get_tree().get_first_node_in_group("shadow_layer")
	if layer == null:
		return
	# same sun lean everything else uses (shrinks to nothing around noon)
	var lean: Vector2 = layer.shadow_vec * (1.0 - layer.circle_amount)
	var prev := Vector2.ZERO
	for i in pairs.size():
		var air: Vector2 = pairs[i][0]
		var ground: Vector2 = pairs[i][1]
		var height := maxf(ground.y - air.y, 0.0)      # how high this bit of line is
		var cur := to_local(ground + lean * height)     # where its shadow lands
		if i > 0:
			draw_line(prev, cur, col, 1.0)
		prev = cur
	draw_rect(Rect2(prev - Vector2(1, 0), Vector2(2, 2)), col)   # the bobber's shadow
