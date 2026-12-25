extends SceneTree
## 들불의 맞는 자리와 보이는 불을 견준다: 그 전장 풀밭마다 (다 탈 때 · 조금 번졌을 때) 불난 자리만 그려 보이는 넓이를 세고,
## 영웅이 데는 넓이와 견준다. 그림 = 첫 풀밭의 불에 데는 자리 끝(흰 줄)을 얹은 것: 왼쪽 여느 불, 오른쪽 예고에 비켜 작아진 불.
## godot --path . --resolution 720x720 --fixed-fps 60 -s res://tools/shots/fire_reach.gd -- <out.png> [들불 자료]
## 줄: REACH <풀밭> <다 탐|번짐> 물러남 <px> 맞는/보이는 <%> 보이는 불 밖에서 데는 몫 <%>

const SIZE := 720
const STEP := 2
const SEEN := 0.3  ## 이보다 진하면 보이는 불

var vp: SubViewport
var fire: GrassFire


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var d := load(a[1] if a.size() > 1 else "res://data/stages/hazards/manchuria_fire.tres") as FireData
	VfxRng.seed_for_test(7)
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var tex := InkNoise.texture()
	if tex.get_image() == null:
		await tex.changed
	for i in d.patches.size():
		for whole: bool in [true, false]:
			await _light(d, i, whole)
			await _measure(i, "다 탐" if whole else "번짐")
	await _light(d, 0, true)
	var out := Image.create_empty(SIZE * 2, SIZE, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.85, 0.72, 0.5))
	for k in 2:
		var lines := Node2D.new()
		lines.draw.connect(_outline.bind(lines))
		vp.add_child(lines)
		if k == 1:
			fire.view._hush.fill(1)
		for f in 60:
			if k == 1:
				fire.view._next_look = fire.view._clock + 0.1  # 다시 살피지 않게
			fire.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		out.blend_rect(img, Rect2i(0, 0, SIZE, SIZE), Vector2i(SIZE * k, 0))
		lines.queue_free()
	out.save_png(a[0])
	quit()


func _light(d: FireData, i: int, whole: bool) -> void:
	if fire:
		fire.free()
	fire = GrassFire.new(d)
	fire.set_physics_process(false)
	vp.add_child(fire)
	var mid := Vector2(d.patches[i].x, d.patches[i].y)
	vp.canvas_transform = Transform2D(0.0, Vector2(SIZE, SIZE) * 0.5 - mid)
	fire.grid.ignite(mid, 9999.0 if whole else 60.0)
	if not whole:
		fire.grid.step(d.spread_delay + 0.05)
	await process_frame


## 불난 자리만 (불길·풀 없이) 그려 센다.
func _measure(i: int, name: String) -> void:
	await process_frame
	fire.view.set_process(false)
	RenderingServer.canvas_item_clear(fire.get_canvas_item())
	RenderingServer.canvas_item_clear(fire.view.get_canvas_item())
	var c := fire.data.cell
	var done := {}
	for k in fire.grid.size():
		if fire.grid.state[k] == FireGrid.State.BURNING:
			for y in range(-1, 2):
				for x in range(-1, 2):
					done[fire.grid.at[k] + Vector2(x, y) * c] = true
	for p: Vector2 in done:
		fire.view.art.ground(p, c)
	fire.view.art.flush(fire.view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var back := vp.canvas_transform.affine_inverse()
	for inset: int in [0, 4, 6, 8, 10, 12, 14]:
		var seen := 0
		var hit := 0
		var blind := 0
		for y in range(0, SIZE, STEP):
			for x in range(0, SIZE, STEP):
				var s := img.get_pixel(x, y).a > SEEN
				var h := _depth(back * (Vector2(x, y) + Vector2(0.5, 0.5))) > inset
				seen += int(s)
				hit += int(h)
				blind += int(h and not s)
		print("REACH %d %s 물러남 %d 맞는/보이는 %.1f 불 밖에서 데는 몫 %.1f" % [i, name, inset, 100.0 * hit / maxi(seen, 1), 100.0 * blind / maxi(hit, 1)])


## p가 타는 칸 안으로 들어온 깊이 (px, 안 타는 이웃 칸까지의 거리). 타는 칸이 아니면 -1.
func _depth(p: Vector2) -> float:
	if not fire.grid.burning_at(p):
		return -1.0
	var c := fire.data.cell
	var q := p.posmod(c)
	var least := c
	for y in range(-1, 2):
		for x in range(-1, 2):
			if (x != 0 or y != 0) and not fire.grid.burning_at(p + Vector2(x, y) * c):
				least = minf(least, Vector2(q.x if x < 0 else (c - q.x if x > 0 else 0.0), q.y if y < 0 else (c - q.y if y > 0 else 0.0)).length())
	return least


## 영웅이 데는 자리의 끝.
func _outline(on: Node2D) -> void:
	var g := fire.grid
	var c := fire.data.cell
	for p in g.at:
		for y in range(0, int(c), 4):
			for x in range(0, int(c), 4):
				var q := p + Vector2(x, y) - Vector2(c, c) * 0.5 + Vector2(1, 1)
				if _burns(q) and not (_burns(q + Vector2(4, 0)) and _burns(q - Vector2(4, 0)) and _burns(q + Vector2(0, 4)) and _burns(q - Vector2(0, 4))):
					on.draw_rect(Rect2(q, Vector2(3, 3)), Color.WHITE)


func _burns(p: Vector2) -> bool:
	return bool(fire.grid.call(&"burns_hero", p)) if fire.grid.has_method(&"burns_hero") else fire.grid.burning_at(p)
