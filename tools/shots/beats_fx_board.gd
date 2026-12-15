extends SceneTree
## 해룡참(순신 1번 4타) 짜인 연출 시제품 전후 판 (사용자 12-15 "그림 한 덩이가 날아간다"):
## 한산 무대, 영웅 앞쪽에 적을 세우고 해룡참을 단계 1·3(vfx_level 1·6)으로 한 번씩 써서 쓴 순간부터 TIMES초마다
## 쓴 세계 자리 둘레를 잘라 찍는다. 안은 메모리에서만 바꾼다 (파일 그대로):
##   now = 20.5 그대로 (짜인 연출 없음, 용이 단계로 커지고 물마루·터짐·쌍용·물기둥이 얹힘)
##   A   = 짜인 연출 켬 (FxBeatSeq) + 용 크기 거의 고정 + 커지는 얹기(물마루 8·터짐·쌍용·3단계 물기둥) 끔. 4단계 바다 용은 그대로.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/beats_fx_board.gd -- <out 폴더> [적 수=5] [적 거리=200] [안=now+A]
## 결과: <out>/<안>_<단계>_<n>.png, 줄: BEATFX <안> <단계> draws_avg <n> draws_max <n> frames <n>

const TIMES := [0.03, 0.08, 0.14, 0.2, 0.28, 0.38, 0.5, 0.7]
const LEVELS := [1, 6]  ## 단계 1·3
const CROP := 760
const COST_S := 1.0

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var _now := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://beats_board"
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
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	_save_now()
	var n := int(a[1]) if a.size() > 1 else 5
	var dist := float(a[2]) if a.size() > 2 else 200.0
	for tag in (a[3] if a.size() > 3 else "now+A").split("+"):
		_apply(tag)
		for lv in LEVELS:
			await _case(tag, lv, out, n, dist)
	quit()


func _def() -> HaeryongSkill:
	return caster.def_of(SkillCaster.Slot.TAP) as HaeryongSkill


func _save_now() -> void:
	var d := _def()
	var look := d.vfx_impact.stage_look
	_now = {"beats": d.fx_beats, "size": d.dragon.size_by_stage, "crests": d.dragon.crests_from_stage,
		"burst": d.dragon.burst_from_stage, "extra": d.dragon.extra_by_stage,
		"pillar": look.a[0].from_stage if look and not look.a.is_empty() else -1}


func _apply(tag: String) -> void:
	var d := _def()
	var a_on := tag == "A"
	d.fx_beats = _now["beats"] if a_on else null
	d.dragon.size_by_stage = PackedFloat32Array([1.55, 1.6, 1.6, 1.65, 1.7]) if a_on else _now["size"]
	d.dragon.crests_from_stage = -1 if a_on else int(_now["crests"])
	d.dragon.burst_from_stage = -1 if a_on else int(_now["burst"])
	d.dragon.extra_by_stage = PackedInt32Array([0, 0, 0, 0, 0]) if a_on else _now["extra"]
	var look := d.vfx_impact.stage_look
	if look and not look.a.is_empty():
		look.a[0].from_stage = 9 if a_on else int(_now["pillar"])


func _case(tag: String, level: int, out: String, count: int, dist: float) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	_ring(count, dist)
	for i in 90:
		await process_frame
	var def := _def()
	def.vfx_level = level
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.TAP)
	var world_at := player.global_position + Vector2.UP * 120.0
	caster.cast(SkillCaster.Slot.TAP, 1.0)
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
	print("BEATFX %s %d draws_avg %.1f draws_max %d frames %d" % [tag, LEVELS.find(level) + 1, draws / maxf(n, 1.0), mx, n])


## 적: 영웅 앞(위) 반원에 count명 (멈춤, 안 죽음).
func _ring(n: int, dist: float) -> void:
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in n:
		var ang := -PI * 0.5 + lerpf(-1.1, 1.1, 0.5 if n <= 1 else float(i) / float(n - 1))
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(ang) * dist)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
