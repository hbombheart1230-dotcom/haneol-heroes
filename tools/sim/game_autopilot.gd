extends SceneTree
## 진짜 게임 판 자동 조작 (시뮬 점검 2026-12-02, build/plan/sim_audit.md): main.tscn을 그대로 띄우고, 시뮬 봇과 똑같은 판단
## (StageSim·BossSim·SimDodge·SimCharge 코드 그대로)으로 영웅을 움직여 한 판을 끝까지. 물리 충돌·접촉 감지·히트스톱·탕약 항아리·
## 구역 건너뛰기·강화 고르기 화면이 모두 게임 그대로 돈다. 결과는 [vs-game] 줄 (tests/test_game_vs_sim_sim.gd의 [vs-sim]과 같은 모양).
## 같은 씨앗이라도 게임과 시뮬은 난수 차례가 달라 판이 똑같지 않다 → 판 하나가 아니라 씨앗 여럿의 분포를 견준다 (tools/sim/vs_compare.py).
##
## 빠르게 돌리기 (HH_AP_SPEED=K, 기본 4): 물리 틱을 초당 60K번, 시간 배율 K → 틱 하나는 늘 게임 1/60초. 실제 시각을 읽는 게임 시계
## (히트스톱 GameTime, 적 EnemyAttack.now_sec, 내닫기 모습 DashStyleRunner, 기술 제스처 SkillCaster)는 '실제 시각 × K'로 바꿔
## 사람이 보는 시간 흐름과 같게 둔다. K=1이면 게임 그대로 (느림: 한 판 3~6분).
## 고르기 화면은 열리자마자 첫 장 (시뮬 RunGrowth와 같음). 조작 손가락(TouchController)은 끈다 (봇이 대신).
##
## env: HH_AP_STAGE (기본 hansan_1592), HH_AP_SEEDS (_ 또는 쉼표, 기본 11_23_37), HH_AP_MISS (기본 0_0.2), HH_AP_SPEED, HH_AP_LIMIT (초, 기본 600)
## 클라우드 gdunit.yml의 scripts 칸은 HH_ 환경을 넘기지 않는다 → 묶음마다 작은 감싼 스크립트 (tools/sim/ap/*.gd: plan()만 덮음).
## 돌리기: godot --headless --path . -s res://tools/sim/game_autopilot.gd

const MAIN := "res://scenes/main.tscn"

var K := 4
var _stage := "hansan_1592"
var _limit := 600.0
## 잘하는 봇 (probe 가지의 tests/sim_skilled.gd, 없으면 null): 반격 열리면 반격 — 시뮬 루프와 같게.
var _skilled: Script = load("res://tests/sim_skilled.gd") if ResourceLoader.exists("res://tests/sim_skilled.gd") else null


## 영웅 아래 SkillCaster 다음 자리에서 기술 틱을 대신 돈다 (게임 차례 그대로, 시각만 '실제 × K').
class CasterTicker extends Node:
	var caster: SkillCaster
	var k := 4

	func _physics_process(delta: float) -> void:
		if caster == null or not is_instance_valid(caster):
			return
		caster.tick(delta, Time.get_ticks_usec() / 1_000_000.0 * k)
		ChargeView.tick(caster, delta)
		caster.finisher_cue.tick(caster, delta)
		caster.queue_redraw()


## 묶음 (감싼 스크립트가 덮는다): stage, difficulty, learned, portrait, seeds, miss, speed. 빈 칸은 env (아래 _env_plan).
func plan() -> Dictionary:
	return _env_plan()


## 환경으로 묶음 (클라우드 hh_env, 쉼표 대신 _): HH_AP_STAGE, HH_AP_DIFFICULTY (normal·hard·hell), HH_AP_LEARNED=1, HH_AP_PORTRAIT=1,
## HH_AP_SEEDS, HH_AP_SEED_BASE + HH_AP_SEED_N (base + 7k), HH_AP_MISS, HH_AP_SPEED.
func _env_plan() -> Dictionary:
	var d := {}
	if OS.get_environment("HH_AP_DIFFICULTY") != "":
		d["difficulty"] = OS.get_environment("HH_AP_DIFFICULTY")
	if OS.get_environment("HH_AP_LEARNED") != "":
		d["learned"] = OS.get_environment("HH_AP_LEARNED") == "1"
	if OS.get_environment("HH_AP_PORTRAIT") == "1":
		d["portrait"] = true
	if OS.get_environment("HH_AP_SEED_BASE") != "":
		var base := int(OS.get_environment("HH_AP_SEED_BASE"))
		var n := int(OS.get_environment("HH_AP_SEED_N")) if OS.get_environment("HH_AP_SEED_N") != "" else 12
		d["seeds"] = range(n).map(func(k: int) -> int: return base + 7 * k)
	return d


func _initialize() -> void:
	var pl := plan()
	K = int(pl.get("speed", maxi(int(OS.get_environment("HH_AP_SPEED")), 1) if OS.get_environment("HH_AP_SPEED") != "" else 4))
	_stage = str(pl.get("stage", OS.get_environment("HH_AP_STAGE") if OS.get_environment("HH_AP_STAGE") != "" else _stage))
	if OS.get_environment("HH_AP_LIMIT") != "":
		_limit = float(OS.get_environment("HH_AP_LIMIT"))
	if bool(pl.get("portrait", false)):
		root.size = Vector2i(720, 1280)  # 세로 폰 (headless 기본 창은 정사각이라 보이는 세계가 587×587 — 폰은 330×587)
	Engine.physics_ticks_per_second = 60 * K
	Engine.max_physics_steps_per_frame = 8 * K
	Engine.max_fps = 0
	_run()


func _list(name: String, fallback: Array) -> Array:
	var v := OS.get_environment(name).replace(",", "_")
	if v == "":
		return fallback
	return Array(v.split("_", false)).map(func(x: String) -> float: return float(x))


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _wall_ms() -> int:
	return Time.get_ticks_msec() * K


func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])  # 배우는 봇 (표시도 봄) — miss 측정 가지의 기본
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11, 23, 37]))
	var misses: Array = plan().get("miss", _list("HH_AP_MISS", [0.0, 0.2]))
	var st := load("res://data/stages/%s.tres" % _stage) as StageTheme
	var picks := str(plan().get("hero", OS.get_environment("HH_AP_HERO"))).split("-", false)  # HH_AP_HERO = 영웅 id, 여럿이면 - 로 (빈 칸 = 전장 주인)
	for pick in (picks if not picks.is_empty() else PackedStringArray([""])):
		await _hero_runs(st, StageSim.hero_of(st, pick), seeds, misses)
	print("[vs-game] done")
	if current_scene:  # 장면을 먼저 내리고 끝낸다 (그대로 quit하면 끝날 때 double free로 종료 코드가 0이 아님)
		current_scene.queue_free()
	_clocks()
	await _wait(5)
	quit(0)


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var lab := "%s/%s" % [_stage, hero.get_file().get_basename()]  # 줄의 전장 칸에 영웅도 (vs_compare가 칸별로 나눔)
	print("[vs-game] start stage %s hero %s speed x%d seeds %s miss %s difficulty %s learned %s skilled %s" % [_stage, hero.get_file(), K, str(seeds), str(misses),
		plan().get("difficulty", "normal"), SimDodge.LEARNED, _skilled != null and bool(_skilled.get("on"))])
	for m in misses:
		for s in seeds:
			var t0 := Time.get_ticks_msec()
			var r: Dictionary = await _one(st, hero, int(s), float(m))
			print(VsTally.line("game", lab, float(m), int(s), r) + " | wall %.0fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
			var ty: VsTally = r.get("_tally")
			if ty:
				print(ty.hits_line("game", lab, float(m), int(s)))
				print(ty.waves_line("game", lab, float(m), int(s)))
				var dl := ty.death_line("game", lab, float(m), int(s))
				if dl != "":
					print(dl)


func _settings(hero_path: String) -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = StringName(hero_path.get_file().get_basename())
	GameSettings.stage_id = StringName(_stage)
	GameSettings.stage_picked = true
	GameSettings.difficulty_id = StringName(plan().get("difficulty", "normal"))  # 어려움·지옥은 아래 all_open으로 연다
	DifficultyList.get_default().all_open = true  # 시험 판만: 깬 전장 없이도 고른 난이도 (게임 값 파일은 안 바꿈)
	GameSettings.want_stage_list = false
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()


func _clocks() -> void:
	BossSim.reset_globals()
	GameTime.clock = func() -> int: return _wall_ms()
	EnemyAttack.clock = func() -> float: return _wall_ms() / 1000.0
	DashStyleRunner.clock = func() -> float: return _wall_ms() / 1000.0


## 한 판. 반환: VsTally.line이 읽는 사전.
func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_settings(hero_path)
	_clocks()
	seed(s)
	change_scene_to_file(MAIN)
	await _wait(3)
	var m: Node = current_scene
	var r := {"result": "?", "total": 0.0, "boss_at": -1.0, "boss": 0.0, "potions": 0, "hops": 0, "died": ""}
	if m == null or m.player == null or m.state == null:
		r["result"] = "NOSTART"
		return r
	m.spawner.rng.seed = s
	if bool(plan().get("portrait", false)):
		root.size = Vector2i(720, 1280)  # 장면을 연 뒤에 (처음 _initialize에서 건 것은 headless 창이 정사각으로 되돌렸다 — 46833625400)
		await _wait(2)
	if s == int(plan().get("seeds", [s])[0]):
		print("[vs-game] view half %s (세로 폰 330×587)" % str(SpawnPlace.view_half(m.spawner)))
	var p: Player = m.player
	var caster := p.get_node("SkillCaster") as SkillCaster
	caster.set_physics_process(false)
	var ticker := CasterTicker.new()
	ticker.caster = caster
	ticker.k = K
	p.add_child(ticker)
	p.move_child(ticker, caster.get_index() + 1)
	var tc := m.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	var bot := StageSim.new(m)  # 판단만 빌린다 (setup 없이 게임 노드를 꽂는다)
	bot.stage = st
	var h: Array = StageSim.hero_entry(st, hero_path.get_file().get_basename())
	bot.use_hero(hero_path, h[1], h[2])
	bot.player = p
	bot.caster = caster
	bot.atk = p.get_node("AutoAttack") as AutoAttack
	bot.spawner = m.spawner
	bot.miss_rate = miss
	var arena := m.get_node_or_null("Arena") as Arena
	bot.hazards = arena.hazards if arena else null
	var zh: ZoneHop = null
	for c in m.get_children():
		if c is ZoneHop:
			zh = c
	if m.breakables:
		m.breakables.potion_taken.connect(func(_pos: Vector2, _n: int) -> void: r["potions"] += 1)
	if zh:
		zh.hopped.connect(func(_i: int) -> void: r["hops"] += 1)
	var tally := VsTally.new()
	var tap := [0.0]
	var step := func() -> void:
		_tick(m, bot, zh, tally, tap, miss, r)
	physics_frame.connect(step)
	var stall := {"wave": -9, "since": 0.0, "dumped": false}
	var stuck := StuckProbe.new("%s/%s miss %d%% seed %d" % [_stage, hero_path.get_file().get_basename(), roundi(miss * 100.0), s])
	while m.state.is_playing() and m.state.elapsed < _limit and is_instance_valid(p):
		_stall_check(m, zh, stall, s, miss)
		stuck.check(m)
		if m.is_choosing():
			m.seal_choice.pick(0)  # 첫 장 (시뮬 RunGrowth와 같음)
		if absf(GameTime.base - K) > 0.001 and not m.is_choosing():
			GameTime.set_base(K)
		await process_frame
	physics_frame.disconnect(step)
	bot.charge.stop(bot)
	r["total"] = snappedf(m.state.elapsed, 0.1)
	r["result"] = "WIN" if m.state.result == GameState.Result.VICTORY else ("LOSE" if m.state.result == GameState.Result.DEFEAT else "TIMEOUT")
	if r["boss_at"] >= 0.0:
		r["boss"] = snappedf(r["total"] - r["boss_at"], 0.1)
	r["hp"] = p.health.current
	r["max_hp"] = p.health.max
	r["level"] = m.progress.level if m.progress else 1
	if r["result"] == "LOSE":
		r["died"] = "boss" if r["boss_at"] >= 0.0 else "w%d" % (maxi(m.spawner.waves.index, 0) + 1) if m.spawner.waves else "?"
	tally.write(r)
	r["_tally"] = tally
	GameTime.set_base(1.0)
	return r


## 물리 틱 하나 (노드들의 _physics_process 바로 전): 시뮬 루프와 같은 판단.
func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if paused or not m.state.is_playing() or m.is_choosing():
		return
	var dt := 1.0 / 60.0
	bot._t = _wall_ms() / 1000.0  # 4번 제스처 시각 = 기술 틱 시각 (CasterTicker)
	var list := bot.enemies()
	var w: WaveRunner = m.spawner.waves
	tally.wave = "boss" if m.spawner.boss_spawned_once or (w and w.phase in [WaveRunner.Phase.BOSS_WAIT, WaveRunner.Phase.BOSS]) else "w%d" % (maxi(w.index, 0) + 1 if w else 0)
	tally.tick(list, bot.player)
	if m.spawner.boss_spawned_once and r["boss_at"] < 0.0:
		r["boss_at"] = snappedf(m.state.elapsed, 0.1)
	if zh and zh.state != ZoneHop.State.FIGHT:  # 구역 넘기: 난간 자리로 걸어가 그쪽으로 내닫는다 (시뮬엔 없는 단계)
		if zh.state == ZoneHop.State.AWAIT:  # 물결은 이미 깸 (남은 건 세운 것·깃발뿐일 수 있어 적 수는 안 본다)
			# 난간 자리가 걸을 곳 밖(경계 너머)일 수 있다 → 넘기 판정 거리(exit_reach)의 80% 안이면 내닫고, 3초 넘게 못 넘었으면 그냥 그쪽으로 내닫는다
			# (첫 판: 160px 안까지 걸어가려다 경계에 막혀 600초 끊김 — 초충도 9판·경복궁 2판, 46819044602).
			r["_await"] = float(r.get("_await", 0.0)) + dt
			var p := bot.player.global_position
			var ex: Vector2 = zh.plan.nearest_exit(p)
			var dir: Vector2 = zh._exit_dir(p)
			var reach: float = zh.plan.zone().exit_reach if zh.plan.zone() else 480.0
			if ex == Vector2.INF or p.distance_to(ex) < reach * 0.8 or float(r["_await"]) > 3.0:
				if not bot.player.is_dashing():
					bot.player.request_dash(dir)
			else:
				bot.player.set_move_input(dir)
			return
	r["_await"] = 0.0
	var boss: Enemy = null
	for e: Enemy in list:
		if e.data and e.data.is_boss:
			boss = e
	var target: Enemy
	var charging := false
	if boss:
		bot.boss = boss
		var hz := bot._extra_dodge()
		if not hz:
			bot._steer(BossSim.Bot.DODGE, list)
		charging = _skill_tick(bot.caster) or bot.charge.tick(bot, list, miss > 0.0, dt, hz or bot._standing_danger())
		target = boss
	else:
		var near := bot._nearest(list)
		var evading := bot._dodge(list)
		var hz := false if evading else bot._dodge_hazard()
		if not evading and not hz:
			bot._approach(near)
			bot._dash_attack(near)
		charging = _skill_tick(bot.caster) or bot.charge.tick(bot, list, miss > 0.0, dt, hz or bot._standing_danger())
		target = near
	tap[0] -= dt
	if target and not charging and tap[0] <= 0.0 and bot.player.global_position.distance_to(target.global_position) <= bot.tap_range:
		tap[0] = BossSim.TAP_GAP
		bot.caster.combo_tap()


## 잘하는 봇 반격 한 틱 (SimSkilled.tick, 없는 가지면 false).
func _skill_tick(c: SkillCaster) -> bool:
	return _skilled != null and bool(_skilled.call("tick", c))


## 탐침 (probe/c14*-ap만, 2026-12-03 물결 2 멈춤): 한 물결이 150초 넘게 안 끝나면 그 순간을 한 번 찍는다 ([vs-stall]).
## 물결·구역 넘기 상태, 영웅·난간 자리, 남은 적(종류·자리·체력·화면 안·죽는 중), 솟을 차례(SpawnWarning·RiseDelay).
func _stall_check(m: Node, zh: ZoneHop, st: Dictionary, s: int, miss: float) -> void:
	var w: WaveRunner = m.spawner.waves
	var wi: int = w.index if w else -1
	var now: float = m.state.elapsed
	if wi != int(st["wave"]):
		st["wave"] = wi
		st["since"] = now
		st["dumped"] = false
		return
	if bool(st["dumped"]) or now - float(st["since"]) < 150.0:
		return
	st["dumped"] = true
	var sp: EnemySpawner = m.spawner
	var p: Player = m.player
	var tag := "%s miss %d%% seed %d" % [_stage, roundi(miss * 100.0), s]
	var hz := ""
	if zh:
		var ex: Vector2 = zh.plan.nearest_exit(p.global_position)
		hz = "zone %d state %s cleared %s ends %s exit %s dist %.0f" % [zh.plan.current, ZoneHop.State.keys()[zh.state], str(zh._zone_cleared()),
			str(zh.plan.ends_zone(wi)), str(ex.round()), p.global_position.distance_to(ex) if ex != Vector2.INF else -1.0]
	print("[vs-stall] %s: t %.1f wave w%d phase %s queue %d budget %d warnings %d alive %d spawned %d | hero %s hp %d dashing %s | %s" % [tag, now, wi + 1,
		WaveRunner.Phase.keys()[w.phase] if w else "?", w._queue.size() if w else -1, w._budget if w else -1, sp._warnings, sp.alive_count(),
		w.spawned_in_wave if w else -1, str(p.global_position.round()), p.health.current, str(p.is_dashing()), hz])
	var arena := m.get_node_or_null("Arena") as Arena
	var circ: PackedVector3Array = arena.obstacles.circles if arena and arena.obstacles else PackedVector3Array()
	var spots: Array = [p.global_position]
	for c in sp.get_children():
		if c is Enemy:
			spots.append((c as Enemy).global_position)
	for at: Vector2 in spots:
		var near: Array = []
		for c in circ:
			var d := at.distance_to(Vector2(c.x, c.y))
			if d < 450.0:
				near.append("(%d,%d r%d d%d)" % [roundi(c.x), roundi(c.y), roundi(c.z), roundi(d)])
		print("[vs-stall-ob] %s: near %s: %d circles %s" % [tag, str(at.round()), near.size(), " ".join(near)])
	var half: Vector2 = SpawnPlace.view_half(sp)
	var cam: Vector2 = p.global_position
	var vp := m.get_viewport()
	if vp and vp.get_camera_2d():
		cam = vp.get_camera_2d().get_screen_center_position()
	for c in sp.get_children():
		if c is Enemy:
			var e := c as Enemy
			var d := e.global_position - cam
			var on := absf(d.x) <= half.x and absf(d.y) <= half.y
			print("[vs-stall-e] %s: %s pos %s hp %s on_screen %s dying %s queued_free %s visible %s proc %s phys %s elite %s formation %d" % [tag,
				e.data.id if e.data else e.name, str(e.global_position.round()), str(e.health.current) if e.get("health") else "?", str(on),
				str(EnemyDeathPose.of(e) != null), str(e.is_queued_for_deletion()), str(e.visible), str(e.process_mode), str(e.is_physics_processing()),
				str(e.affix != null), e.formation_slot])
		elif c is SpawnWarning or c is SpawnEntry.RiseDelay:
			print("[vs-stall-w] %s: %s %s %s" % [tag, c.get_class(), c.get_script().resource_path.get_file() if c.get_script() else "", str(c.get("time")) + "/" + str(c.get("_t"))])
		else:
			print("[vs-stall-o] %s: child %s (%s)" % [tag, c.name, c.get_class()])
