extends SceneTree
func _init() -> void:
	for p in ["res://shaders/enemy_rim.gdshader", "res://shaders/enemy_live.gdshader", "res://shaders/silhouette.gdshader"]:
		var s := Sprite2D.new()
		s.texture = load("res://icon.svg")
		var m := ShaderMaterial.new()
		m.shader = load(p)
		s.material = m
		s.position = Vector2(100, 100)
		root.add_child(s)
		print("[sh] added ", p)
	await process_frame
	await process_frame
	await process_frame
	print("[sh] done")
	quit()
