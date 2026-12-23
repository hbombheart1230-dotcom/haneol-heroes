extends SceneTree
## 영웅 기술마다 스크립트가 어디서 시간을 쓰나 (메인 12-23 '유성과 같은 병 다 찾기'): 그 기술 패를 다 붙이고 적 12에게 되풀이한다.
## 두 번 돈다: 먼저 틀마다 처리·물리 ms (가만히와 견줌), 이어 같은 장면을 엔진 스크립트 재개(-d의 "scripts")로 함수마다 가른다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/perf/skill_script_cost.gd -- <영웅 id> [적수=12]
## 끝에 split을 붙이면 재개 없이 HitSpread 끔 → 켬을 같은 기계에서 두 번씩 번갈아 재고, 가장 무거운 다섯 틀의 평균(물리 / 물리+처리)도 적는다.
## 줄: [skill-ms] <영웅> <기술> proc=평균/최대 phys=평균/최대 (idle 줄이 바탕) · 그 뒤 [prof] <영웅> <기술> 다음에 엔진이 낸 함수 줄.
## 정리: python tools/perf/skill_script_report.py <godot.log>

const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const CASTS := 3
const SPAN := 70

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var spot: Vector2
var hero: StringName
var count := 12
var prof := false
var _t_phys := 0
var _t_proc := 0
var _t_draw := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	prof = args.has("prof")
	args.erase("prof")
	var split := args.has("split")
	args.erase("split")
	hero = StringName(args[0]) if args.size() > 0 else &"sejong"
	count = int(args[1]) if args.size() > 1 else 12
	GameSettings.settings_path = OS.get_user_data_dir() + "/skill_cost_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	seed(7)
	main = await ShotStage.open(self, &"gyeongbokgung_1433", hero)
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	physics_frame.connect(func() -> void: _t_phys = Time.get_ticks_usec())
	process_frame.connect(func() -> void: _t_proc = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _t_draw = Time.get_ticks_usec())
	await _frames(200)
	spot = ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	_take_cards()
	await _frames(20)
	if split:
		for round in 2:
			for on: bool in [false, true]:
				HitSpread.on = on
				for label: String in (["dash", "charge"] if count > 12 else SLOTS.keys()):  # 많으면 오래 걸려 둘만
					await _scene(label + ("_나눔" if on else "_그대로"), SLOTS[label])
		quit()
		return
	await _scene("idle", SkillCaster.Slot.NONE)
	for label: String in SLOTS:
		await _scene(label, SLOTS[label])
	if not prof:  # 같은 장면을 재개 붙여 한 번 더
		var out: Array = []
		OS.execute(OS.get_executable_path(), ["-d", "--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3",
			"--resolution", "540x960", "--fixed-fps", "60", "-s", "res://tools/perf/skill_script_cost.gd", "--", String(hero), str(count), "prof"], out, true)
		print("".join(out))
	quit()


## 네 기술을 건드리는 패 전부 (겹칠 수 있는 만큼), 갈래 보상까지. 능력치만 바꾸는 패는 뺀다.
func _take_cards() -> void:
	var b := main.get("build") as RunBuild
	var pool: Array = []
	pool.append_array(b.hero.upgrade_pool.upgrades)
	pool.append_array(b.hero.major_pool.upgrades)
	for br in b.hero.upgrade_pool.branches:
		if br.reward:
			pool.append(br.reward)
	var names := PackedStringArray()
	for u: UpgradeDef in pool:
		if u == null or not u.mods.any(func(m: Resource) -> bool: return m.target in [&"tap", &"dash", &"charge", &"counter"]):
			continue
		for i in maxi(u.max_stacks, 1):
			b.apply(u)
		names.append("%sx%d" % [u.id, u.max_stacks])
	print("[skill-cards] %s %s" % [hero, " ".join(names)])


func _scene(label: String, slot: int) -> void:
	_crowd()
	await _frames(60)
	if prof:
		print("[prof] %s %s" % [hero, label])
		EngineDebugger.profiler_enable("scripts", true)
	var rows: Array = []
	for c in CASTS:
		if slot != SkillCaster.Slot.NONE:
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.COUNTER:
				caster.on_evade()
			caster.cast(slot, 1.0)
		for f in SPAN:
			await RenderingServer.frame_post_draw
			rows.append([(_t_draw - _t_proc) / 1000.0, maxf((_t_proc - _t_phys) / 1000.0, 0.0)])
	if prof:
		EngineDebugger.profiler_enable("scripts", false)
		print("[prof-end]")
	var sum := [0.0, 0.0]
	var top := [0.0, 0.0]
	var over := 0
	for r: Array in rows:
		for i in 2:
			sum[i] += float(r[i]) / rows.size()
			top[i] = maxf(top[i], float(r[i]))
		over += int(r[0] + r[1] > 8.0)
	print("[skill-ms]%s %s %s proc=%.2f/%.2f phys=%.2f/%.2f over8=%d/%d top5=%.2f/%.2f" % ["(재개)" if prof else "", hero, label, sum[0], top[0], sum[1], top[1], over, rows.size(),
		_top5(rows.map(func(r: Array) -> float: return r[1])), _top5(rows.map(func(r: Array) -> float: return r[0] + r[1]))])
	GameTime.reset()
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	await _frames(150)
	ShotStage.move_hero(main, spot)


## 가장 큰 다섯의 평균.
static func _top5(list: Array) -> float:
	list.sort()
	return list.slice(-5).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 5.0


func _crowd() -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0  # 경지 오름 창이 끼지 않게
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (70.0 + (i % 4) * 45.0))
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999


func _frames(n: int) -> void:
	for i in n:
		await process_frame
