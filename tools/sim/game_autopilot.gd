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
var _spawned := 0
var _game_seed := 0
## 잘하는 봇 (probe 가지의 tests/sim_skilled.gd, 없으면 null): 반격 열리면 반격 — 시뮬 루프와 같게.
var _skilled: Script = load("res://tests/sim_skilled.gd") if ResourceLoader.exists("res://tests/sim_skilled.gd") else null


## 영웅 아래 SkillCaster 다음 자리에서 기술 틱을 대신 돈다 (게임 차례 그대로, 시각만 '실제 × K').
class CasterTicker extends Node:
	var caster: SkillCaster
	var k := 4

	func _physics_process(delta: float) -> void:
		if caster == null or not is_instance_valid(caster):
			return
		caster.tick(delta, Engine.get_physics_frames() / 60.0)  # 틱 시계 (= 실제 초 × K, 기계가 바빠도 같은 판)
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
	node_added.connect(_on_node_added)
	# 엔진 인자(--fixed-fps)는 get_cmdline_args에 안 남는다 → 워크플로가 넘긴 HH_FIXED_FPS로 알림. CPU 이름: 다른 기계끼리는 수학 함수
	# (FMA 여부)가 끝자리까지 달라 판이 갈릴 수 있다 — 같은 기계 안에서 같은 씨앗 두 번으로 확인.
	print("[vs-det] fixed-fps %s, cpu %s" % [OS.get_environment("HH_FIXED_FPS") if OS.get_environment("HH_FIXED_FPS") != "" else "OFF", OS.get_processor_name()])
	_run()


func _list(name: String, fallback: Array) -> Array:
	var v := OS.get_environment(name).replace(",", "_")
	if v == "":
		return fallback
	return Array(v.split("_", false)).map(func(x: String) -> float: return float(x))


## 판마다 같게 (결정 모드, 시험 판만 — 게임 코드는 그대로): 적 버릇 씨앗 = 나온 차례 (시뮬 BossSim._on_spawned와 같음,
## 없으면 FirstWait가 섞고 EnemyBrain이 인스턴스 id를 씀), 생성기 난수 = 판 씨앗 (_ready 전에, 첫 등장보다 먼저).
func _on_node_added(n: Node) -> void:
	if n is Enemy and (n as Enemy).ai_seed < 0:
		_spawned += 1
		(n as Enemy).ai_seed = _spawned
	elif n is EnemySpawner:
		(n as EnemySpawner).rng.seed = _game_seed


## 물리 틱 n개 (그리기 프레임은 기계마다 틱 수가 달라 판 시작이 흔들린다).
func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(n: int) -> void:
	for i in n:
		await process_frame


## 게임 시계 = 물리 틱 수 (틱 하나 = 게임 1/60초 = 실제 1/(60K)초). 예전엔 '실제 시각 × K'라 클라우드 기계가 바쁘면
## 히트스톱·적 공격 시각·기술 제스처가 판마다 달라졌다 (같은 씨앗 12판 중 3판이 갈림, 끊김 세션 12-04). 기계가 따라오면 둘은 같다.
func _wall_ms() -> int:
	return int(Engine.get_physics_frames() * 1000 / 60)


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
	if current_scene:  # 장면을 먼저 내리고 끝낸다
		current_scene.queue_free()
	await _wait(5)
	# 게임의 정적 시계에 남은 이 스크립트의 람다를 풀고 끝낸다. 남긴 채 quit하면 스크립트가 먼저 내려간 뒤 람다가 풀려
	# double free (종료코드 134, 2026-12-04 탐침: 판 없이 람다 하나만 남겨도 같다). -s 스크립트는 모두 같다.
	BossSim.reset_globals()
	quit(0)


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var variants := str(OS.get_environment("HH_AP_VARIANTS")).split("-", false)  # 측정 가지만: 같은 러너에서 씨앗마다 번갈아 (on·off·rhythm·heavy·midstop)
	if variants.is_empty():
		variants = PackedStringArray([""])
	print("[vs-game] start stage %s hero %s speed x%d seeds %s miss %s difficulty %s learned %s skilled %s" % [_stage, hero.get_file(), K, str(seeds), str(misses),
		plan().get("difficulty", "normal"), SimDodge.LEARNED, _skilled != null and bool(_skilled.get("on"))])
	for m in misses:
		for s in seeds:
			for v in variants:
				_variant(hero, v)
				var lab := "%s%s/%s" % [_stage, ("~" + v) if v != "" else "", hero.get_file().get_basename()]
				var t0 := Time.get_ticks_msec()
				var r: Dictionary = await _one(st, hero, int(s), float(m))
				print(VsTally.line("game", lab, float(m), int(s), r) + " | wall %.0fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
				var ty: VsTally = r.get("_tally")
				if ty:
					print(ty.hits_line("game", lab, float(m), int(s)))
					print(ty.waves_line("game", lab, float(m), int(s)))
					print("[vs-kills] game %s miss %d%% seed %d: k60 %d" % [lab, roundi(float(m) * 100.0), int(s), int(r.get("kills60", -1))])
					var bl := ty.boss_line("game", lab, float(m), int(s))
					if bl != "":
						print(bl)
					var dl := ty.death_line("game", lab, float(m), int(s))
					if dl != "":
						print(dl)


## 광개토 손맛 v3 몫 빼기 (측정 가지 probe/gw-v3-parts-ap만, 메인 12-05): 캐시된 영웅 자원을 판마다 고친다 (판 시작에 deep 복사됨).
## on = v3 그대로 · off = v3 전 (평타 0.76, 묵직함 없음) · rhythm = 평타만 0.76 · heavy = 멈춤·밀침 0 · midstop = 중간 우두머리 멈춤 공용 값.
var _sf_base := {}


func _variant(hero_path: String, v: String) -> void:
	if v == "":
		return
	var h := load(hero_path) as HeroData
	if not _sf_base.has(hero_path):
		_sf_base[hero_path] = {"interval": h.attack.melee_interval, "hard": h.hard_hit, "launch": h.attack.heavy_launch_px,
			"pool": h.attack.heavy_pool_time, "gaps": h.attack.step_gap_mults.duplicate(),
			"delay": h.kit.charge.get("delay") if h.kit and h.kit.charge else null}
	var b: Dictionary = _sf_base[hero_path]
	h.attack.melee_interval = b["interval"]
	h.hard_hit = b["hard"]
	h.attack.heavy_launch_px = b["launch"]
	h.attack.heavy_pool_time = b["pool"]
	h.attack.step_gap_mults = b["gaps"].duplicate()
	if b["delay"] != null:
		h.kit.charge.set("delay", b["delay"])
	if h.id == &"shin_saimdang":
		if v == "off":  # v3 전 (af133082): 3타 날림 110, 먹 웅덩이 없음, 1타 앞 0.909, 화폭 박자 = 스크립트 기본값
			h.attack.heavy_launch_px = 110.0
			h.attack.heavy_pool_time = 0.0
			var g := h.attack.step_gap_mults.duplicate()
			g[0] = 0.909
			h.attack.step_gap_mults = g
			h.kit.charge.set("delay", h.kit.charge.get_script().get_property_default_value("delay"))
		print("[vs-variant] %s %s launch %.0f pool %.1f gap0 %.3f delay %s" % [h.id, v, h.attack.heavy_launch_px, h.attack.heavy_pool_time,
			h.attack.step_gap_mults[0], str(h.kit.charge.get("delay"))])
		return
	var hh: HardHitData = b["hard"]
	if v == "off" or v == "rhythm":
		h.attack.melee_interval = 0.76  # v3 전 값 (ee925234: 0.76→0.70)
	if v == "off":
		h.hard_hit = null
	elif hh and v == "heavy":
		var c := hh.duplicate() as HardHitData
		c.stop = 0.0
		c.push_px = 0.0
		h.hard_hit = c
	elif hh and v == "midstop":
		var c2 := hh.duplicate() as HardHitData
		c2.mid_freeze_scale = -1.0
		h.hard_hit = c2
	print("[vs-variant] %s %s interval %.2f hard_hit %s" % [h.id, v, h.attack.melee_interval, "none" if h.hard_hit == null else "stop %.2f push %.0f mid %.1f" % [h.hard_hit.stop, h.hard_hit.push_px, h.hard_hit.mid_freeze_scale]])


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
	LessonAsk.auto_take_all = true  # 진 뒤 물음: 자동 플레이는 늘 다 받기 (측정 그대로)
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
	_spawned = 0
	_game_seed = s
	BossDraw._rng = RandomNumberGenerator.new()  # 우두머리 기술 뽑기 (어려움+): 프로세스마다 섞던 것을 판 씨앗으로
	BossDraw._rng.seed = s
	# main.tscn의 stages에 없는 전장(2·3장)은 RunPick이 영웅의 1장으로 되돌린다 — 고른 전장을 목록에 넣고 띄운다 (시험 판만)
	var node := (load(MAIN) as PackedScene).instantiate()
	if "stages" in node and not node.stages.has(st):
		node.stages.append(st)
	change_scene_to_node(node)
	var guard := 0
	while current_scene != node and guard < 600:  # 장면이 바뀐 뒤 첫 틱부터 센다
		guard += 1
		await physics_frame
	await _ticks(3)
	var m: Node = current_scene
	var r := {"result": "?", "total": 0.0, "boss_at": -1.0, "boss": 0.0, "potions": 0, "hops": 0, "died": ""}
	if m == null or m.player == null or m.state == null:
		r["result"] = "NOSTART"
		return r
	var ran: StringName = m.run_config.stage.id if m.run_config and m.run_config.stage else &""
	if ran != st.id:
		push_error("[vs-stage] asked %s ran %s" % [st.id, ran])
		r["result"] = "WRONGSTAGE"
		return r
	if bool(plan().get("portrait", false)):
		root.size = Vector2i(720, 1280)  # 장면을 연 뒤에 (처음 _initialize에서 건 것은 headless 창이 정사각으로 되돌렸다 — 46833625400)
		await _ticks(2)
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
	while m.state.is_playing() and m.state.elapsed < _limit and is_instance_valid(p):
		if m.is_choosing():
			m.seal_choice.pick(0)  # 첫 장 (시뮬 RunGrowth와 같음)
		if absf(GameTime.base - K) > 0.001 and not m.is_choosing():
			GameTime.set_base(K)
		await physics_frame  # 고르기·끝 판정도 틱마다 (그리기 프레임마다면 기계 따라 틱 수가 다름)
	physics_frame.disconnect(step)
	bot.charge.stop(bot)
	if int(r.get("kills60", -1)) < 0:
		r["kills60"] = m.state.kills  # 1분 전에 끝난 판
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
	if int(r.get("kills60", -1)) < 0 and m.state.elapsed >= 60.0:  # 첫 1분 처치 수 (스킬 세션 2026-12-04 영웅 박자 전/후)
		r["kills60"] = m.state.kills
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
