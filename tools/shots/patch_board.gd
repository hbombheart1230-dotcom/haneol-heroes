extends SceneTree
## 바닥 장판 칸 그림 (27): 진짜 전장 바닥 위에 재질마다 두 장씩 겹쳐 깔고 이름을 단다. 퍼짐 · 깔린 동안 · 밟음 · 마름 네 장.
## godot --path . --resolution 1080x1440 --fixed-fps 60 -s res://tools/shots/patch_board.gd -- <out 폴더> <전장 id> <영웅 id> <줄에 몇 칸>

## 이름 → 장판 또는 장판을 까는 공격 (data/enemies/ 아래). 재질마다 하나.
const LIST := {"점액": "patch/cc_slime", "독진흙": "patch/cc_poison_mud", "연못": "patch/cc_pond", "물웅덩이": "patch/oidang_puddle",
	"진흙": "patch/cc_mud", "얼음": "patch/yodong_ice", "눈": "draw/four_garrisons_chief/snow_ground", "모래먼지": "draw/manchuria/hoof_dust",
	"연기": "draw/hansan_mid/gun_smoke", "그늘": "draw/chochung_mid/hopper_shade", "기름": "draw/noryang_mid/lantern_oil", "불탄 바닥": "patch/myeong_fire_floor"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 330:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in get_nodes_in_group(Enemy.GROUP):
		e.queue_free()
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99.0)
	for c in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false  # 바닥만 보이게
	var cols := int(a[3])
	var rows := ceili(LIST.size() / float(cols))
	var step := Vector2(300, 320)
	for cam in main.find_children("*", "Camera2D", true, false):
		var c := cam as Camera2D
		var view := root.get_visible_rect().size
		c.zoom = Vector2.ONE * minf(view.x / (step.x * cols + 20.0), view.y / (step.y * rows + 60.0))
	var home := p.global_position
	for i in LIST.size():
		var kv: Array = [LIST.keys()[i], LIST.values()[i]]
		var r := load("res://data/enemies/%s.tres" % kv[1])
		var d := ((r as EnemyAttackData).patch if r is EnemyAttackData else r as GroundPatchData).duplicate() as GroundPatchData
		d.duration = 3.0
		d.cap = 99
		d.hurt_frac = 0.0
		var at := home + (Vector2(i % cols, i / cols) - Vector2(cols - 1, rows - 1) * 0.5) * step
		var k := 100.0 / d.radius
		d.radius *= k  # 판에서 견주기 쉽게 같은 크기로
		GroundPatch.lay(sp, d, at + Vector2(-28, -42), p, self)
		GroundPatch.lay(sp, d, at + Vector2(30, 42), p, self)
		var l := Label.new()
		l.text = String(kv[0])
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color(0.12, 0.08, 0.05))
		l.position = at + Vector2(-140, 108)
		l.z_index = 50
		sp.add_child(l)
	for f in 178:
		p.global_position = home + Vector2(-60.0 + 120.0 * clampf((f - 20) / 90.0, 0.0, 1.0), 0)
		p.velocity = Vector2(120, 0)
		await process_frame
		if f in [7, 66, 104, 160]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/p_%03d.png" % [a[0], f])
	# 그리기 수: 장판 없음 · 새 재질 · 예전 (번짐 + 고리)
	for n in get_nodes_in_group(GroundPatch.GROUP):
		n.queue_free()
	var none := await _draws()
	for old: bool in [false, true]:
		for i in LIST.size() * 2:
			var d := GroundPatchData.new()
			d.look = null if old else load("res://data/vfx/patch/%s.tres" % ["slime", "mud", "ice"][i % 3])
			d.duration = 9.0
			d.cap = 99
			GroundPatch.lay(sp, d, home + Vector2(-480 + 85 * (i % 12), -200 + 300 * (i / 12)), p, self)
		var with := await _draws()
		print("PATCH draws old=%s none %d with %d patches %d" % [old, none, LIST.size() * 2, with])
		for n in get_nodes_in_group(GroundPatch.GROUP):
			n.queue_free()
		await _draws()
	quit()


func _draws() -> int:
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
