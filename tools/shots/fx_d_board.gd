extends SceneTree
## 짜인 연출 안 D 비교판 (12-15, 해룡참·울돌목·정복자의 일격): 무리 장면에서 '지금' vs 'D'를 같은 장면으로 찍는다.
## 지금 = 데이터에서 D가 바꾼 값만 메모리에서 되돌린 것 (박자 끔, 용머리 테두리 끔, 울돌목 맞음 표시·소용돌이 자리, 정복자 본 그림 값).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/fx_d_board.gd -- <out> <haeryong|uldolmok|conqueror|pado|kalbaram|quake|trail|bolt|critter|balmuk|canvas|plum> [적 수=8] [적 거리=170] [안=now+D] [vfx_level=1+6] [찍는 시각 ms=50+100+…]
## 결과: <out>/<안>_<단계 차례>_<n>.png (n = TIMES 차례), <안>_<단계 차례>_base.png (쓰기 직전, 화면 변화 비교용),
## 줄: DFX <안> <단계 차례> draws_avg <n> draws_max <n> frames <n>

var TIMES := [0.05, 0.1, 0.2, 0.3, 0.45, 0.65, 0.9, 1.3]  ## 7번째 인자로 바꿈 (ms, +로: 칼바람처럼 늦게 끝나는 기술)
const CROP := 760
const COST_S := 1.3
const SKILLS := {
	"haeryong": {"hero": &"yi_sun_sin", "stage": &"hansan_1592", "slot": SkillCaster.Slot.TAP, "ahead": 120.0, "front": true},
	"uldolmok": {"hero": &"yi_sun_sin", "stage": &"hansan_1592", "slot": SkillCaster.Slot.COUNTER, "ahead": 100.0, "front": false},
	"conqueror": {"hero": &"gwanggaeto", "stage": &"manchuria_395", "slot": SkillCaster.Slot.COUNTER, "ahead": 0.0, "front": false},
	"pado": {"hero": &"yi_sun_sin", "stage": &"hansan_1592", "slot": SkillCaster.Slot.DASH, "ahead": 150.0, "front": true, "line": true},
	"kalbaram": {"hero": &"yi_sun_sin", "stage": &"hansan_1592", "slot": SkillCaster.Slot.CHARGE, "ahead": 120.0, "front": true},
	"quake": {"hero": &"gwanggaeto", "stage": &"manchuria_395", "slot": SkillCaster.Slot.TAP, "ahead": 60.0, "front": true},
	"trail": {"hero": &"gwanggaeto", "stage": &"manchuria_395", "slot": SkillCaster.Slot.DASH, "ahead": 150.0, "front": true, "line": true},
	"bolt": {"hero": &"gwanggaeto", "stage": &"manchuria_395", "slot": SkillCaster.Slot.CHARGE, "ahead": 0.0, "front": false},
	"critter": {"hero": &"shin_saimdang", "stage": &"mukpodo_garden", "slot": SkillCaster.Slot.TAP, "ahead": 60.0, "front": true},
	"balmuk": {"hero": &"shin_saimdang", "stage": &"mukpodo_garden", "slot": SkillCaster.Slot.DASH, "ahead": 150.0, "front": true, "line": true},
	"canvas": {"hero": &"shin_saimdang", "stage": &"mukpodo_garden", "slot": SkillCaster.Slot.CHARGE, "ahead": 0.0, "front": true},
	"plum": {"hero": &"shin_saimdang", "stage": &"mukpodo_garden", "slot": SkillCaster.Slot.COUNTER, "ahead": 0.0, "front": false},
}

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var skill := "uldolmok"
var _d := {}  ## D 값 (파일 그대로) — 'D' 안에서 되돌린다


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://fx_d_board"
	skill = a[1] if a.size() > 1 else "uldolmok"
	var cfg: Dictionary = SKILLS[skill]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	SkillGrowthData.top_open = true
	main = await ShotStage.open(self, cfg["stage"], cfg["hero"])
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
	_save_d()
	var n := int(a[2]) if a.size() > 2 else 8
	var dist := float(a[3]) if a.size() > 3 else 170.0
	if a.size() > 6:
		TIMES = Array(a[6].split("+")).map(func(x: String) -> float: return float(x) / 1000.0)
	var levels: Array = []
	for s in (a[5] if a.size() > 5 else "1+6").split("+"):
		levels.append(int(s))
	for tag in (a[4] if a.size() > 4 else "now+D").split("+"):
		_apply(tag)
		for i in levels.size():
			await _case(tag, levels[i], i + 1, out, n, dist)
	quit()


func _def() -> SkillDef:
	return caster.def_of(SKILLS[skill]["slot"])


func _save_d() -> void:
	var d := _def()
	_d = {"beats": d.get("fx_beats")}
	if d is HaeryongSkill and (d as HaeryongSkill).dragon:
		_d["rim"] = (d as HaeryongSkill).dragon.head_rim
	if d is CounterSlashSkill:
		_d["ahead"] = (d as CounterSlashSkill).vfx_ahead
		_d["hit"] = d.vfx_hit
	if d is ConquerorSkill:
		var v := d.vfx_impact
		_d["hit"] = d.vfx_hit
		_d["heavy"] = (d as ConquerorSkill).beat_heavy
		_d["v"] = [v.decal_layers, v.glow, v.bolt_from_stage, v.piece_count, v.ground_time, v.ground_color, v.flicker, v.decal_grow, v.decal_time, v.decal_from_stage]


func _apply(tag: String) -> void:
	var now := tag == "now"
	var d := _def()
	d.set("fx_beats", null if now or tag == "Dnobeat" else _d["beats"])  # Dnobeat = D 본 그림 값만 (비용 나눠 재기)
	if _d.has("rim"):
		(d as HaeryongSkill).dragon.head_rim = Color(0, 0, 0, 0) if now else _d["rim"]
	if _d.has("ahead"):  # 20.7 값: 소용돌이 0.78, 흰 맞음 표시
		(d as CounterSlashSkill).vfx_ahead = 0.78 if now else float(_d["ahead"])
		d.vfx_hit = load("res://data/vfx/yi_sun_sin_hit.tres") if now else _d["hit"]
	if _d.has("v"):  # 20.7 값: 겹 2, 빛 0.5, 번개 늘, 조각 10, 바닥 2.2초 0.55, 깜빡임 0.6, 흰 맞음 표시
		d.vfx_hit = load("res://data/vfx/gwanggaeto_hit.tres") if now else _d["hit"]
		(d as ConquerorSkill).beat_heavy = true if now else bool(_d["heavy"])
		var v := d.vfx_impact
		var w: Array = [2, 0.5, 0, 10, 2.2, Color(0.1, 0.08, 0.06, 0.55), 0.6, 1.35, 0.55, 0] if now else _d["v"]
		v.decal_layers = w[0]
		v.glow = w[1]
		v.bolt_from_stage = w[2]
		v.piece_count = w[3]
		v.ground_time = w[4]
		v.ground_color = w[5]
		v.flicker = w[6]
		v.decal_grow = w[7]
		v.decal_time = w[8]
		v.decal_from_stage = w[9]


func _case(tag: String, level: int, idx: int, out: String, count: int, dist: float) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	_ring(count, dist)
	for i in 90:
		await process_frame
	var slot: int = SKILLS[skill]["slot"]
	_def().vfx_level = level
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(slot)
	var world_at := player.global_position + Vector2.UP * float(SKILLS[skill]["ahead"])
	await RenderingServer.frame_post_draw
	_crop(world_at).save_png("%s/%s_%d_base.png" % [out, tag, idx])
	caster.cast(slot, 1.0)
	var shot := 0
	var draws := 0.0
	var mx := 0
	var n := 0
	var f := 0
	while f < int(maxf(COST_S, TIMES[-1]) * 60.0) or shot < TIMES.size():
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if f < int(maxf(COST_S, TIMES[-1]) * 60.0):
			draws += dc
			mx = maxi(mx, dc)
			n += 1
		if shot < TIMES.size() and f >= int(round(float(TIMES[shot]) * 60.0)):
			_crop(world_at).save_png("%s/%s_%d_%d.png" % [out, tag, idx, shot])
			shot += 1
		f += 1
	print("DFX %s %d draws_avg %.1f draws_max %d frames %d" % [tag, idx, draws / maxf(n, 1.0), mx, n])


## 세계 자리 둘레 CROP (순간이동으로 카메라가 따라가도 같은 자리).
func _crop(world_at: Vector2) -> Image:
	var img := root.get_texture().get_image()
	var k := img.get_width() / root.get_visible_rect().size.x
	var at := root.get_canvas_transform() * world_at
	var r := Rect2i(Vector2i((at - Vector2.ONE * CROP * 0.5) * k), Vector2i.ONE * int(CROP * k))
	return img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())))


## 적 n명 (멈춤, 안 죽음): 해룡참·칼바람은 앞 반원, 파도격은 물길 위 (line, 좌우 번갈아), 나머지는 둘레.
func _ring(n: int, dist: float) -> void:
	var st: StageTheme = load("res://data/stages/%s.tres" % SKILLS[skill]["stage"])
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in n:
		var ang := -PI * 0.5 + lerpf(-1.1, 1.1, 0.5 if n <= 1 else float(i) / float(n - 1)) if SKILLS[skill]["front"] \
			else TAU * i / n - PI * 0.5
		var off := Vector2.from_angle(ang) * dist
		if SKILLS[skill].get("line", false):
			off = Vector2((28.0 if i % 2 == 0 else -28.0), -lerpf(60.0, 300.0, float(i) / maxf(n - 1, 1)))
		var e := spawner.spawn_at(d, player.global_position + off)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
