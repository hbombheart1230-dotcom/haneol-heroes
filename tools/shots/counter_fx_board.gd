extends SceneTree
## 울돌목(순신 3번 반격) 시간 흐름 전후 판 (사용자 12-15 "울돌목 잘 안 보여", A+B):
## 한산 무대, 영웅 둘레에 적 8(멈춤)을 세우고 반격을 단계 1·2·3(vfx_level 1·3·6)으로 한 번씩 써서
## 쓴 순간부터 TIMES초마다 영웅 둘레를 잘라 찍는다. '전'은 12-14 값(한 장·빛 0.08·0.55초·겹 0.33/0.38·얹기 0.55)을
## 메모리에서만 되돌려 같은 장면으로 찍는다 (파일은 그대로).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/counter_fx_board.gd -- <out 폴더> [적 수=8] [적 거리=170] [안=before+after]
## 안 AC = after + 짜인 연출 박자 (data fx_beats). 안 long = after + 본 그림 1.07초 (큰 그림 시간 줄임 big_time 0.75를 거쳐 실제 0.8초).
## 결과: <out>/<전|후>_<단계>_<n>.png (n = TIMES 차례), 줄: ULFX <전|후> <단계> draws_avg <n> draws_max <n> frames <n>

const TIMES := [0.05, 0.1, 0.2, 0.3, 0.45, 0.65, 0.9, 1.3]  # 12-15 AC: 0.1초 몸 위 획과 1.3초 바닥 자국까지
const LEVELS := [1, 6]  ## 단계 1·3 (SkillGrowthData.stage_from)
const CROP := 760  ## 쓴 자리 둘레 자르는 한 변 (px, 720 너비 기준). 순간이동으로 카메라가 따라가도 세계 자리 기준으로 자른다.
const COST_S := 1.3

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var _now := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://counter_board"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	SkillGrowthData.top_open = true
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 240:
		await process_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 평타 그림이 섞이지 않게
	_save_now()
	var n := int(a[1]) if a.size() > 1 else 8
	var dist := float(a[2]) if a.size() > 2 else 170.0
	for tag in (a[3] if a.size() > 3 else "before+after").split("+"):
		_apply(tag)
		for lv in LEVELS:
			await _case(tag, lv, out, n, dist)
	quit()


func _def() -> CounterSlashSkill:
	return caster.def_of(SkillCaster.Slot.COUNTER) as CounterSlashSkill


func _save_now() -> void:
	var d := _def()
	var v := d.vfx_impact
	_now = {"growth_layers": v.growth_layers, "glow": v.glow, "decal_time": v.decal_time,
		"delays": v.stack.delays.duplicate(), "acc": d.accents.map(func(x: StageAccent) -> float: return x.delay),
		"beats": d.fx_beats}


func _apply(tag: String) -> void:
	var d := _def()
	var v := d.vfx_impact
	var old := tag == "before"
	v.growth_layers = false if old else bool(_now["growth_layers"])
	v.glow = 0.08 if old else float(_now["glow"])
	v.decal_time = 0.55 if old else (1.07 if tag == "long" else float(_now["decal_time"]))
	v.stack.delays = PackedFloat32Array([0.33, 0.38]) if old else _now["delays"]
	for i in d.accents.size():
		d.accents[i].delay = 0.55 if old else float(_now["acc"][i])
	d.fx_beats = _now["beats"] if tag == "AC" else null  # AC = 짜인 연출 (안 A + C 몸 위 0.1초), 나머지는 박자 없이


func _case(tag: String, level: int, out: String, count: int, dist: float) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	_ring(count, dist)
	for i in 90:  # 앞 기술의 남은 효과가 사라지게
		await process_frame
	var def := _def()
	def.vfx_level = level
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.COUNTER)
	var world_at := player.global_position + Vector2.UP * 100.0  # 소용돌이가 앞(위)에 터진다
	caster.cast(SkillCaster.Slot.COUNTER, 1.0)
	var shot := 0
	var draws := 0.0
	var mx := 0
	var n := 0
	var f := 0
	while f < int(COST_S * 60.0) or shot < TIMES.size():
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if f < int(COST_S * 60.0):
			draws += dc
			mx = maxi(mx, dc)
			n += 1
		if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
			var img := root.get_texture().get_image()
			var k := img.get_width() / root.get_visible_rect().size.x
			var at := root.get_canvas_transform() * world_at
			var r := Rect2i(Vector2i((at - Vector2.ONE * CROP * 0.5) * k), Vector2i.ONE * int(CROP * k))
			r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png("%s/%s_%d_%d.png" % [out, tag, LEVELS.find(level) + 1, shot])
			shot += 1
		f += 1
	print("ULFX %s %d draws_avg %.1f draws_max %d frames %d" % [tag, LEVELS.find(level) + 1, draws / maxf(n, 1.0), mx, n])


func _ring(n: int, dist: float) -> void:
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in n:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n - PI * 0.5) * dist)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
