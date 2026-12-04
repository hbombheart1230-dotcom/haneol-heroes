class_name BenchScenes
extends SceneTree
## PC 끊김 비교용: 같은 장면을 판(가지)끼리 같은 씨앗으로 되풀이한다. 게임에는 안 들어간다.
## 장면 = 전장마다 둘:
##   crowd — 잡몹 20이 영웅을 둘러싸고, 4초에 12 더. 영웅(무적)은 0.9초마다 기술 네 칸을 돌아가며 쓴다.
##   boss  — 우두머리 + 잡몹 12, 4초에 우두머리가 게임의 부르기 줄로 대형 둘을 부른다 (bench_boss와 같은 틀).
## 4초 뒤부터 7초를 BenchSplit으로 잰다. 결과: user://bench_pc/<tag>/NN_<전장>_<장면>_s<씨앗>_split.csv + _drawby.csv
## --fixed-fps 60로 돌린다: 프레임마다 게임 시간이 1/60초씩 가므로 판끼리 같은 장면이 되고, 쉬는 시간 없이 돌아
## 프레임 길이 = 그 프레임의 CPU 일이다 (헤드리스라 그리기 제출은 없음: 스크립트·물리·_draw 기록만).
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/bench/bench_scenes.gd -- tag=base stages=a,b scenes=crowd,boss seeds=23,41 reps=1
## 클라우드(capture.yml): args에 out={OUT}/이름, 목록은 + 로 (stages=a+b).
## 끝에 [bench] 줄마다 p50/p95/p99와 스크립트 합(ms)을 찍는다. 표는 tools/bench/bench_scenes_report.py.

const OUT := "user://bench_pc"
const DEFAULTS := {"tag": "run", "out": "", "stages": "hansan_1592,manchuria_395,gyeongbokgung_1433,chochungdo",
	"scenes": "crowd,boss", "seeds": "23,41,7", "reps": "1", "prof": "0"}
const SETUP_F := 240  # --fixed-fps 60 기준 4초
const RECORD_F := 420  # 7초
const CAST_F := 54  # 0.9초
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]

var _cfg := {}
var _split: BenchSplit
var _main: Node
var _record := false
var _last := 0
var _t := 0.0
var _max_alive := 0
var _ms := PackedFloat32Array()
var _script := PackedFloat32Array()


static func parse(args: PackedStringArray) -> Dictionary:
	var out := DEFAULTS.duplicate()
	for a in args:
		var kv := a.split("=")
		if kv.size() == 2 and out.has(kv[0]):
			out[kv[0]] = kv[1].replace("+", ",")  # 클라우드 capture.yml 인자에는 쉼표를 못 써서 +로도
	return out


func _initialize() -> void:
	_cfg = parse(OS.get_cmdline_user_args())
	_run()


func _run() -> void:
	for i in 10:
		await process_frame
	var dir: String = _cfg["out"] if _cfg["out"] != "" else OUT.path_join(_cfg["tag"])
	DirAccess.make_dir_recursive_absolute(dir)
	for old in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(old))
	GameSettings.settings_path = "user://bench_scene_settings.cfg"
	_split = BenchSplit.new(self)  # 장면보다 먼저
	process_frame.connect(_tick)
	print("[bench] start %s debug_build=%s" % [str(_cfg), OS.is_debug_build()])
	print("[bench] calib=%.2f" % calib_ms())
	var n := 0
	for rep in int(_cfg["reps"]):
		for stage in String(_cfg["stages"]).split(",", false):
			for scene in String(_cfg["scenes"]).split(",", false):
				for s in String(_cfg["seeds"]).split(",", false):
					n += 1
					await _one(dir, n, StringName(stage), scene, int(s))
	FileAccess.open(dir.path_join("done"), FileAccess.WRITE).store_string(str(n))
	print("[bench] done %d → %s" % [n, ProjectSettings.globalize_path(dir)])
	quit()


func _one(dir: String, n: int, stage: StringName, scene: String, seed_n: int) -> void:
	seed(seed_n)
	_main = await ShotStage.open(self, stage, _hero_of(stage))
	var sp := _main.get_node("EnemySpawner") as EnemySpawner
	var player := _main.get_node("Player") as Player
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	sp.rng.seed = seed_n
	for i in 90:
		await process_frame
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var trash := _trash(sp)
	var boss: Enemy = null
	sp.active = true  # crowd: 1물결이 게임대로 나온다
	if scene == "boss":
		sp.waves.phase = WaveRunner.Phase.BOSS
		boss = sp.spawn_boss()
		boss.global_position = player.global_position + Vector2(0, -260)
	_ring(sp, trash, player.global_position, 12 if boss else 20, 300.0)
	_split.reset()
	_t = 0.0
	_max_alive = 0
	_ms.clear()
	_script.clear()
	var f := 0
	var next_cast := 0
	var i_cast := 0
	var called := false
	while true:
		await process_frame
		f += 1
		var now := f
		if now >= SETUP_F + RECORD_F:
			break
		if is_instance_valid(boss):
			boss.health.heal(boss.health.max)
		if caster and now >= next_cast:
			caster.cast(SLOTS[i_cast % SLOTS.size()], 1.0)
			i_cast += 1
			next_cast += CAST_F
		if not called and now >= SETUP_F:
			called = true
			_record = true
			if _cfg["prof"] == "1" and EngineDebugger.is_active():  # -d 로 띄웠을 때: 재는 7초 동안만 스크립트 프로파일러 (끝나면 ACCUMULATED 표)
				print("[prof] on %s %s %d" % [stage, scene, seed_n])
				EngineDebugger.profiler_enable("scripts", true)
			if is_instance_valid(boss):
				var who: WeakRef = weakref(boss)
				BossCalls.call_out(sp, sp.waves.data, 2, func() -> Enemy: return who.get_ref() as Enemy)
			else:
				_ring(sp, trash, player.global_position, 12, 380.0)
	_record = false
	if _cfg["prof"] == "1" and EngineDebugger.is_active():
		EngineDebugger.profiler_enable("scripts", false)
		print("[prof] off frames=%d" % _ms.size())
	var head := "stage=%s scene=%s run=%d seed=%d max_alive=%d" % [stage, scene, n, seed_n, _max_alive]
	_split.write(dir.path_join("%02d_%s_%s_s%d_frames.csv" % [n, stage, scene, seed_n]), head)
	print("[bench] %s %s" % [head, _summary()])
	_main.queue_free()
	for i in 30:
		await process_frame


## 기계 빠르기 재기: 같은 GDScript 일(벡터 셈·배열·사전)을 다섯 번 돌린 가장 짧은 ms. 클라우드 러너마다 속도가 달라(1.7배까지)
## 판끼리 프레임을 견줄 때 이 값으로 나눈다. 판(가지)이 달라도 이 함수가 같으면 같은 일이다.
static func calib_ms() -> float:
	var best := INF
	for r in 5:
		var t := Time.get_ticks_usec()
		var acc := Vector2.ZERO
		var arr: Array = []
		var d := {}
		for i in 60000:
			var v := Vector2.from_angle(i * 0.01) * float(i % 97)
			acc += v.normalized() * v.length()
			arr.append(v)
			d[i % 512] = acc.x
		arr.clear()
		best = minf(best, (Time.get_ticks_usec() - t) / 1000.0)
	return best


static func _hero_of(stage: StringName) -> StringName:
	match stage:
		&"manchuria_395": return &"gwanggaeto"
		&"gyeongbokgung_1433": return &"sejong"
		&"chochungdo": return &"shin_saimdang"
	var st := load("res://data/stages/%s.tres" % stage) as StageTheme
	if st and "hero" in st and st.get("hero") != null and String(st.get("hero")) != "":
		return StringName(st.get("hero"))
	return &"yi_sun_sin"


static func _trash(sp: EnemySpawner) -> Array:
	var out: Array = []
	for w: WaveData in sp.waves.data.waves:
		for e in w.enemies:
			if e and not e.is_boss and not e.is_elite and not out.has(e):
				out.append(e)
	return out


static func _ring(sp: EnemySpawner, trash: Array, at: Vector2, count: int, r: float) -> void:
	for i in count:
		sp.warn_spawn(trash[i % trash.size()], at + Vector2.from_angle(i * TAU / count) * r, false, i * 0.05)


func _summary() -> String:
	var a := Array(_ms)
	a.sort()
	if a.is_empty():
		return "frames=0"
	var sc := 0.0
	for v in _script:
		sc += v
	var over := a.filter(func(v: float) -> bool: return v > 25.0).size()
	return "frames=%d p50=%.1f p95=%.1f p99=%.1f max=%.1f over25=%d script_mean=%.2f" % [a.size(),
		a[int(a.size() * 0.5)], a[int(a.size() * 0.95)], a[mini(int(a.size() * 0.99), a.size() - 1)], a[-1], over, sc / a.size()]


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0 if _last > 0 else 0.0
	var sp := _main.get_node_or_null("EnemySpawner") as EnemySpawner if is_instance_valid(_main) else null
	var alive := sp.alive_count() if sp else 0
	var rec := _record and _last > 0
	if rec:
		_t += ms / 1000.0
		_max_alive = maxi(_max_alive, alive)
		_ms.append(ms)
	var before := _split.rows.size()
	_split.cut(rec, _t + 2.01, ms, alive, 0, 0, true)
	if rec and _split.rows.size() > before:
		_script.append(_script_ms(_split.rows[-1]))
	_last = now


## BenchSplit 줄에서 스크립트·물리 13칸 합 (ph_other..draw_hero, render·rest 빼고).
static func _script_ms(row: String) -> float:
	var p := row.split(",")
	var sum := 0.0
	for i in range(7, 7 + 13):
		sum += float(p[i])
	return sum
