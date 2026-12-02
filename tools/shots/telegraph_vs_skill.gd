extends "res://tools/shots/telegraph_looks.gd"
## 적 예고가 영웅 기술(4단계)에 묻히는지: telegraph_looks와 같은 예고 무리(근접 원·부채·돌진 띠·사격 선·우두머리 큰 원)를
## 무대 바닥 위에 세우고, 영웅 1번 기술을 쓴 순간에 멈춰(Engine.time_scale 0) 예고 그림새 안마다 찍는다.
## 줄: 기술 없음 진행 0.6 / 기술 겹침 진행 0.6 / 기술 겹침 치기 직전 0.98. 칸: 안 (지금 · 가 먹 테 · 나 인주 · 다 가+나+번쩍).
## 또렷함 숫자: 같은 멈춘 순간에 예고 켬/끔 두 장의 차이 — 예고가 바꾼 화소 비율(cover)과 그 화소의 평균 색 차(delta, 0~1).
## 그리는 양: 칸마다 draw call (예고 켬). 결과 줄 TLVIS, 한 장 <출력 폴더>/a_<무대>.png.
## godot --path . --resolution 720x1280 -s res://tools/shots/telegraph_vs_skill.gd -- <무대 id> <영웅 id> <출력 폴더>

## 안: 이름 → TelegraphStyleData 값 (지금 값에서 바꿀 것만).
const OPTIONS := {
	"now": {},
	"a_ink": {"brush_width": 20.0, "brush_alpha": 1.0, "under_extra": 8.0, "under_alpha": 0.6, "dark_under_alpha": 0.85},
	"b_seal": {"rim_tint": 0.6, "fill_tint": 1.0, "ink_alpha": Vector2(0.35, 0.7)},
	"c_all": {"brush_width": 20.0, "brush_alpha": 1.0, "under_extra": 8.0, "under_alpha": 0.6, "dark_under_alpha": 0.85,
		"rim_tint": 0.6, "fill_tint": 1.0, "ink_alpha": Vector2(0.35, 0.7), "flash_width_mult": 2.2, "stamp_flash_scale": 1.8},
}
const TILE := Vector2i(240, 330)

var _base := {}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := args[0]
	var hero := args[1]
	var out := args[2]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = StringName(stage)
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings(GameSettings.settings_path)
	SkillGrowthData.top_open = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 40:
		await process_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 200:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	spawner.active = false
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.RUN
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	player.global_position = Vector2.ZERO
	player.facing = Vector2.UP
	player.grant_invulnerability(9999.0)
	SkillGrowthData.top_open = true
	for i in 30:
		await process_frame
	var mook: EnemyData = main.stage_by_id(main.run_stage_id()).waves.waves[0].enemies[0]
	_foe(mook, Vector2(-170, -430), _atk(EnemyAttackData.Kind.SLAM, 100.0), Vector2.DOWN, Vector2(-170, -300))
	var cone := _atk(EnemyAttackData.Kind.CONE, 190.0)
	cone.angle_degrees = 100.0
	_foe(mook, Vector2(190, -450), cone, Vector2(-0.3, 1).normalized(), Vector2.ZERO)
	var ch := _atk(EnemyAttackData.Kind.CHARGE, 0.0)
	ch.length = 400.0
	ch.width = 90.0
	_foe(mook, Vector2(-330, -120), ch, Vector2.RIGHT, Vector2.ZERO)
	var sh := _atk(EnemyAttackData.Kind.SHOOT, 0.0)
	sh.projectile_range = 480.0
	_foe(mook, Vector2(320, -20), sh, Vector2(-1, 0.55).normalized(), Vector2.ZERO)
	var boss := spawner.spawn_boss()
	if boss:
		_setup(boss, Vector2(40, 250), _atk(EnemyAttackData.Kind.SHOCKWAVE, 240.0), Vector2.UP, Vector2.ZERO)
	for i in 420:  # 우두머리 등장 띠가 지나가게
		await process_frame
	var st := TelegraphStyleData.default()
	for opt in OPTIONS.values():
		for key in opt:
			if not _base.has(key):
				_base[key] = st.get(key)
	var rows: Array = []
	# 줄 1: 기술 없음
	Engine.time_scale = 0.0
	rows.append(await _row_of(stage, "plain", 0.6))
	# 줄 2·3: 1번 기술 4단계를 쓰고 효과가 가장 클 무렵 멈춤
	Engine.time_scale = 1.0
	var caster := player.get_node("SkillCaster") as SkillCaster
	var def := caster.def_of(SkillCaster.Slot.TAP)
	def.vfx_level = 9
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.TAP)
	arm([], 0.0)  # 기술 쓰는 동안 예고가 터지지 않게 꺼 둔다
	caster.cast(SkillCaster.Slot.TAP, 1.0)
	var t := 0.0
	while t < 0.3:
		await process_frame
		t += root.get_process_delta_time()
	Engine.time_scale = 0.0
	rows.append(await _row_of(stage, "skill", 0.6))
	rows.append(await _row_of(stage, "skill_flash", 0.98))
	_restore()
	var sheet := Image.create(rows[0].get_width(), (TILE.y + 6) * rows.size() - 6, false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for r in rows.size():
		sheet.blit_rect(rows[r], Rect2i(Vector2i.ZERO, rows[r].get_size()), Vector2i(0, r * (TILE.y + 6)))
	sheet.save_png("%s/a_%s.png" % [out, stage])
	Engine.time_scale = 1.0
	quit()


## 안마다 (예고 켬 한 장 + 끔 한 장) → 또렷함 숫자를 찍고, 켬 칸을 나란히 한 줄로.
func _row_of(stage: String, tag: String, k: float) -> Image:
	var row := Image.create((TILE.x + 6) * OPTIONS.size() - 6, TILE.y, false, Image.FORMAT_RGB8)
	row.fill(Color.WHITE)
	var off := await _grab([], k)
	var i := 0
	for name in OPTIONS:
		_apply(OPTIONS[name])
		var on := await _grab([TelegraphStyleData.default().look, TelegraphStyleData.default().rim_tint,
			TelegraphStyleData.default().fill_tint], k)
		var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var vis := _visibility(on, off)
		print("TLVIS %s %s %s cover=%.3f delta=%.3f draws=%d" % [stage, tag, name, vis.x, vis.y, draws])
		var small := on.duplicate() as Image
		small.convert(Image.FORMAT_RGB8)
		small.resize(TILE.x, TILE.y)
		row.blit_rect(small, Rect2i(Vector2i.ZERO, TILE), Vector2i(i * (TILE.x + 6), 0))
		i += 1
	_restore()
	return row


func _grab(look: Array, k: float) -> Image:
	arm(look, k)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var vk := img.get_width() / 720.0
	return img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk)))


## 예고 켬/끔 차이: 바뀐 화소 비율, 그 화소들의 평균 색 차 (RGB 거리 / √3).
func _visibility(on: Image, off: Image) -> Vector2:
	var w := mini(on.get_width(), off.get_width())
	var h := mini(on.get_height(), off.get_height())
	var n := 0
	var changed := 0
	var sum := 0.0
	for y in range(0, h, 3):
		for x in range(0, w, 3):
			var a := on.get_pixel(x, y)
			var b := off.get_pixel(x, y)
			var d := Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() / sqrt(3.0)
			n += 1
			if d > 0.04:
				changed += 1
				sum += d
	return Vector2(float(changed) / maxf(n, 1), sum / maxf(changed, 1))


func _apply(opt: Dictionary) -> void:
	_restore()
	var st := TelegraphStyleData.default()
	for key in opt:
		st.set(key, opt[key])
	TelegraphPaint.clear_cache()


func _restore() -> void:
	var st := TelegraphStyleData.default()
	for key in _base:
		st.set(key, _base[key])
	TelegraphPaint.clear_cache()
