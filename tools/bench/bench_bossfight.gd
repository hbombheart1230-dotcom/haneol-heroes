extends SceneTree
## PC 끊김 조사용: 우두머리전을 처음부터 쓰러질 때까지 (단계 전환·광폭·부르기가 게임대로 일어나게). 게임에는 안 들어간다.
## 영웅(무적)이 0.9초마다 기술 네 칸을 돌아가며 쓰고, 0.5초마다 우두머리 최대 체력의 STEP만큼 더 깎는다.
## --fixed-fps 60: 프레임마다 게임 시간이 1/60초 → 판끼리 같은 장면, 프레임 길이 = CPU 일.
## 실행: godot --headless --fixed-fps 60 --path . -s res://tools/bench/bench_bossfight.gd -- tag=x stage=gyeongbokgung_1433 seed=23
## 클라우드(capture.yml): out={OUT}/이름. 결과: user://bench_pc/<tag>/bossfight_<전장>_s<씨앗>_split.csv (+ ev 열: 단계·광폭)

const OUT := "user://bench_pc"
const MAX_F := 60 * 40
const CAST_F := 54
const HIT_F := 30
const STEP := 0.025
const SPIKE_MS := 8.0

var _split: BenchSplit
var _main: Node
var _boss: Enemy
var _record := false
var _last := 0
var _t := 0.0
var _ev := PackedStringArray()
var _slots := 4


func _initialize() -> void:
	_run()


func _run() -> void:
	var cfg := {"tag": "bossfight", "stage": "gyeongbokgung_1433", "seed": "23", "reps": "1", "slots": "4"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			cfg[kv[0]] = kv[1].replace("+", ",")
	for i in 10:
		await process_frame
	var dir: String = cfg["out"] if cfg.has("out") else OUT.path_join(cfg["tag"])
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = "user://bench_scene_settings.cfg"
	_split = BenchSplit.new(self)
	process_frame.connect(_tick)
	_slots = clampi(int(cfg["slots"]), 1, 4)  # 2면 톡·내닫기만 (기 모으기·반격은 HUD를 매 틀 다시 그리게 한다)
	for rep in int(cfg["reps"]):
		for st in String(cfg["stage"]).split(",", false):
			for sd in String(cfg["seed"]).split(",", false):
				await _one(dir, rep + 1, StringName(st), int(sd))
	print("[bench] done")
	quit()


func _one(dir: String, rep: int, stage: StringName, seed_n: int) -> void:
	_ev.clear()
	_t = 0.0
	seed(seed_n)
	_main = await ShotStage.open(self, stage, BenchScenes._hero_of(stage))
	var sp := _main.get_node("EnemySpawner") as EnemySpawner
	var player := _main.get_node("Player") as Player
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	sp.rng.seed = seed_n
	for i in 90:
		await process_frame
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	sp.active = true
	sp.waves.phase = WaveRunner.Phase.BOSS
	_boss = sp.spawn_boss()
	_boss.global_position = player.global_position + Vector2(0, -260)
	BenchScenes._ring(sp, BenchScenes._trash(sp), player.global_position, 12, 300.0)
	_split.reset()
	_record = true
	var f := 0
	var i_cast := 0
	while f < MAX_F and is_instance_valid(_boss) and not _boss.health.is_dead():
		await process_frame
		f += 1
		if caster and f % CAST_F == 0:
			caster.cast(BenchScenes.SLOTS[i_cast % _slots], 1.0)
			i_cast += 1
		if f % HIT_F == 0 and _boss.phase_invuln <= 0.0:
			_boss.health.damage(ceili(_boss.health.max * STEP))
	_record = false
	var head := "stage=%s scene=bossfight rep=%d seed=%d frames=%d dead=%s" % [stage, rep, seed_n, f, not is_instance_valid(_boss) or _boss.health.is_dead()]
	var path := dir.path_join("r%d_bossfight_%s_s%d_frames.csv" % [rep, stage, seed_n])
	_split.write(path, head)
	var ev := FileAccess.open(path.replace("_frames.csv", "_ev.csv"), FileAccess.WRITE)
	ev.store_string("
".join(_ev) + "
")
	ev.close()
	print("[bench] %s" % head)
	_main.queue_free()
	_main = null
	for i in 30:
		await process_frame


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0 if _last > 0 else 0.0
	var sp := _main.get_node_or_null("EnemySpawner") as EnemySpawner if is_instance_valid(_main) else null
	var rec := _record and _last > 0
	if rec:
		_t += 1.0 / 60.0
		var b := _boss if is_instance_valid(_boss) else null
		_ev.append("%d,%d,%d" % [b.phase_index if b else -1, int(b.phase_invuln > 0.0) if b else 0, sp.alive_count() if sp else 0])
	_split.cut(rec, _t + 2.01, ms, sp.alive_count() if sp else 0, 0, 0, true)
	if rec and ms > SPIKE_MS:  # 끊긴 프레임: 그 프레임에 그린 항목 상위 다섯
		var items: Array = _split.last_frame_draw.keys()
		items.sort_custom(func(a: String, b: String) -> bool: return _split.last_frame_draw[a][0] > _split.last_frame_draw[b][0])
		var top := PackedStringArray()
		for k: String in items.slice(0, 5):
			top.append("%s=%.1f" % [k, _split.last_frame_draw[k][0] / 1000.0])
		print("[spike] f=%d ms=%.1f %s" % [_ev.size(), ms, " ".join(top)])
	_last = now
