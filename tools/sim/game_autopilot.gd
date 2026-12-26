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
## env: HH_AP_STAGE (기본 hansan_1592), HH_AP_SEEDS (_ 또는 쉼표, 기본 11_23_37), HH_AP_MISS (기본 0_0.2), HH_AP_SPEED, HH_AP_LIMIT (초, 기본 600)
## 클라우드 gdunit.yml의 scripts 칸은 HH_ 환경을 넘기지 않는다 → 묶음마다 작은 감싼 스크립트 (tools/sim/ap/*.gd: plan()만 덮음).
## 돌리기: godot --headless --path . -s res://tools/sim/game_autopilot.gd

const MAIN := "res://scenes/main.tscn"

var K := 4
var _stage := "hansan_1592"
var _limit := 600.0
var _spawned := 0
var _game_seed := 0
var _tr := ApTrace.new()  # 같은 씨앗 = 같은 판 찾기·시험 (HH_AP_TRACE·HH_AP_DETCHECK, ApTrace)
var _det_bad := 0
## 잘하는 봇 (probe 가지의 tests/sim_skilled.gd, 없으면 null): 반격 열리면 반격 — 시뮬 루프와 같게.
var _skilled: Script = load("res://tests/sim_skilled.gd") if ResourceLoader.exists("res://tests/sim_skilled.gd") else null


## 영웅 아래 SkillCaster 다음 자리에서 기술 틱을 대신 돈다 (게임 차례 그대로, 시각만 '실제 × K').
class CasterTicker extends Node:
	var caster: SkillCaster
	var k := 4
	var g0 := -1  # 판 시계 시작 틱 (_g0) — 봇 제스처 시각(bot._t)과 같은 시계 (예전 절대 틱은 둘째 판부터 봇 시계와 어긋나 모으기가 달라짐, 12-08).
	# Callable 칸 + 람다로 두면 bench_loop가 이 스크립트를 extends로 풀지 못했다 (18.8 test_bench_loop, 클라우드 가르기로 확인)

	func _physics_process(delta: float) -> void:
		if caster == null or not is_instance_valid(caster):
			return
		var now := (int((Engine.get_physics_frames() - g0) * 1000 / 60) + 10000) / 1000.0 if g0 >= 0 else Engine.get_physics_frames() / 60.0
		caster.tick(delta, now)  # = _wall_ms() / 1000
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
	SceneBeat.enabled = false  # 장면 끝 박자(패·안내 미룸)는 봇에서 건너뜀 (판정·결과 같음)
	node_added.connect(_on_node_added)
	# 엔진 인자(--fixed-fps)는 get_cmdline_args에 안 남는다 → 워크플로가 넘긴 HH_FIXED_FPS로 알림. CPU 이름: 다른 기계끼리는 수학 함수
	# (FMA 여부)가 끝자리까지 달라 판이 갈릴 수 있다 — 같은 기계 안에서 같은 씨앗 두 번으로 확인.
	print("[vs-det] fixed-fps %s, cpu %s" % [OS.get_environment("HH_FIXED_FPS") if OS.get_environment("HH_FIXED_FPS") != "" else "OFF", OS.get_processor_name()])
	if BotHands.allowed(self): _run()  # 재기는 손 이름(HH_BOT)이 있어야 (12-24)


func _list(name: String, fallback: Array) -> Array:
	var v := OS.get_environment(name).replace(",", "_")
	if v == "":
		return fallback
	return Array(v.split("_", false)).map(func(x: String) -> float: return float(x))


## 판마다 같게 (결정 모드, 시험 판만 — 게임 코드는 그대로): 적 버릇 씨앗 = 나온 차례 (시뮬 BossSim._on_spawned와 같음,
## 없으면 FirstWait가 섞고 EnemyBrain이 인스턴스 id를 씀), 생성기 난수 = 판 씨앗 (_ready 전에, 첫 등장보다 먼저).
func _on_node_added(n: Node) -> void:
	BotAlly.on_node(n)  # HH_BOT_ALLY (12-26): 저절로 누르던 아군 장면 단추를 봇 손에 맡긴다
	if n is Enemy and (n as Enemy).ai_seed < 0:
		_spawned += 1
		(n as Enemy).ai_seed = _spawned
	elif n is EnemySpawner:
		(n as EnemySpawner).rng.seed = _game_seed
	elif n is Feedback:  # 화면 흔들림 난수: 흔들린 화면 중심을 적 등장 자리(SpawnEntry)·주머니(PocketGuard)가 써서 판이 갈렸다
		(n as Feedback)._rng.seed = _game_seed + 31
		(n as Feedback)._shake_rng.seed = _game_seed + 37  # 흔들림 전용 줄 (12-21)


## 물리 틱 n개 (그리기 프레임은 기계마다 틱 수가 달라 판 시작이 흔들린다).
func _ticks(n: int) -> void:
	for i in n:
		await physics_frame


func _wait(n: int) -> void:
	for i in n:
		await process_frame


## 게임 시계 = 물리 틱 수 (틱 하나 = 게임 1/60초 = 실제 1/(60K)초). 예전엔 '실제 시각 × K'라 클라우드 기계가 바쁘면
## 히트스톱·적 공격 시각·기술 제스처가 판마다 달라졌다 (같은 씨앗 12판 중 3판이 갈림, 끊김 세션 12-04). 기계가 따라오면 둘은 같다.
## 판 시계 (ms): 첫 판 첫 틱(_g0)부터 센 물리 틱 + 10초 — 프로세스마다 같은 시각에서 시작하고 판 사이엔 늘어나기만 한다
## (판마다 0으로 되돌리면 앞 판 시각이 남은 곳이 '미래'가 되어 셋째 판부터 갈렸다, 난이도 세션 12-08).
var _g0 := -1


func _wall_ms() -> int:
	return int((Engine.get_physics_frames() - _g0) * 1000 / 60) + 10000


func _run() -> void:
	BotPull.prepare()  # 재기 가지 전용: 정예 자료를 베끼기 전에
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
	quit(1 if _det_bad > 0 or RushAp.wrong_diff > 0 else 0)  # 같은 씨앗 시험(HH_AP_DETCHECK)이 갈렸거나 청한 난이도와 다르게 돈 판이 있으면 실패


func _hero_runs(st: StageTheme, hero: String, seeds: Array, misses: Array) -> void:
	var lab := "%s/%s" % [_stage, hero.get_file().get_basename()]  # 줄의 전장 칸에 영웅도 (vs_compare가 칸별로 나눔)
	print("[vs-game] start stage %s hero %s speed x%d seeds %s miss %s difficulty %s learned %s skilled %s" % [_stage, hero.get_file(), K, str(seeds), str(misses),
		plan().get("difficulty", "normal"), SimDodge.LEARNED, _skilled != null and bool(_skilled.get("on"))])
	# 씨앗 바깥 (난이도 세션 12-08): 조각이 40분에 잘리면 맨 뒤 씨앗들이 통째로 빠짐 — miss 바깥이면 높은 miss 칸이 통째로 빠져
	# miss50 맞춤이 한쪽으로 기움 (노량 36씨앗 84/180판, miss 25·30 빔). 씨앗마다 모든 miss가 있으면 잘려도 고르게 남는다.
	for s in seeds:
		for m in misses:
			var t0 := Time.get_ticks_msec()
			var r: Dictionary = await _one(st, hero, int(s), float(m))
			print(VsTally.line("game", lab, float(m), int(s), r) + " | wall %.0fs | ran_diff %d want %d" % [(Time.get_ticks_msec() - t0) / 1000.0, RushAp.last_ran, RushAp.diff_want()])
			RushAp.flush("%s miss %d" % [lab, roundi(float(m) * 100.0)])  # 맞은 몫 (HH_AP_RUSH·HH_AP_STATE일 때만)
			if _tr.det:  # 같은 프로세스에서 같은 씨앗을 한 번 더 — 결과 줄·상태 줄 해시가 같아야 함
				var a := [VsTally.line("game", lab, float(m), int(s), r), _tr.digest]
				var r2: Dictionary = await _one(st, hero, int(s), float(m))
				var b := [VsTally.line("game", lab, float(m), int(s), r2), _tr.digest]
				_det_bad += 0 if a == b else 1
				print("[vs-det-check] seed %d miss %d: %s" % [int(s), roundi(float(m) * 100.0), "same" if a == b else "DIFF %s | %s" % [str(a), str(b)]])
			var ty: VsTally = r.get("_tally")
			if ty:
				print(ty.report_lines("game", lab, float(m), int(s), r))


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
	if _g0 < 0 or OS.get_environment("HH_AP_CLOCK") == "game":  # game: 판마다 0에서 (판 사이 남는 상태 찾기용)
		_g0 = Engine.get_physics_frames()
	# 판 사이에 남던 정적 상태·씨앗 없는 난수 (비결정 찾기 12-08): 앞 판이 넘어오지 않게, 그림 난수도 판 씨앗으로.
	EnemyFling.reset(); SimDeflect.reset()
	DeflectOld.apply_if_asked()  # 짝 측정 '전' (HH_AP_DEFLECT_OLD=1, 시험 판만)
	CatchupOff.apply_if_asked()  # 짝 측정 '전' (HH_AP_CATCHUP_OFF=1, 화면 밖 따라붙기 끔)
	GgtTankOff.apply_if_asked()  # 짝 측정 '전' (HH_AP_GGT_OFF=dash_rally_poise_smarts — 광개토 G안 조각 끄기)
	BladeBite.reset(); FinisherBite.reset()
	SkillMultiHit.reset(); SkillCutin.reset()
	RushAp.apply_if_asked(self, _game_seed)  # 대장 바로 견주기 (HH_AP_RUSH·HH_AP_STATE, 12-15)
	LookTier.reset()
	VfxRng.seed_for_test(_game_seed)
	if is_instance_valid(Feedback.instance):  # 판 밖에 남아 있는 흔들림 (판 안에 새로 생기면 _on_node_added)
		Feedback.instance._rng.seed = _game_seed + 31
		Feedback.instance._shake_rng.seed = _game_seed + 37
	GameTime.clock = func() -> int: return _wall_ms()
	EnemyAttack.clock = func() -> float: return _wall_ms() / 1000.0
	DashStyleRunner.clock = func() -> float: return _wall_ms() / 1000.0
	EnemySprite.step_clock = func() -> int: return Engine.get_physics_frames() - _g0  # 잡몹 그림 걸음 짝·홀을 판 시작 기준으로 (12-20 결정성)


## 한 판. 반환: VsTally.line이 읽는 사전.
func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	_settings(hero_path)
	_game_seed = s
	# 앞 판 끝에 걸린 늦은 멈춤 타이머(마무리·강타 감속·처치 연출, create_timer 무시-배율)가 다음 판 첫 틱에 터지지 않게
	# 판 사이에 5초어치 기다린 뒤 비운다 (같은 프로세스 둘째 판이 느린 시간으로 시작해 갈림, 난이도 세션 12-08)
	await _ticks(300)
	_clocks()
	FightRng.seed_run(s)
	_spawned = 0
	BossDraw._rng = RandomNumberGenerator.new()  # 우두머리 기술 뽑기 (어려움+): 프로세스마다 섞던 것을 판 씨앗으로
	BossDraw._rng.seed = s
	# main.tscn의 stages에 없는 전장(2·3장)은 RunPick이 영웅의 1장으로 되돌린다 — 고른 전장을 목록에 넣고 띄운다 (시험 판만)
	var node := (load(MAIN) as PackedScene).instantiate()
	if "rng" in node:
		(node.rng as RandomNumberGenerator).seed = s + 17  # 패 고르기 난수 (RunOffers가 m.rng로 굴림, 씨앗 없던 것)
	if "stages" in node and not node.stages.has(st):
		node.stages.append(st)
	change_scene_to_node(node)
	var guard := 0
	while current_scene != node and guard < 600:  # 장면이 바뀐 뒤 첫 틱부터 센다
		guard += 1
		await physics_frame
	await _ticks(3)
	var m: Node = current_scene; SimCamera.steady(m)  # 카메라 따라가기를 물리 틱(1/60초)에 — 헤드리스 그리기 프레임이 길어(0.3~0.5초) 부드럽게 따라가기가 ±1000px 출렁였다 (12-16)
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
	ticker.g0 = _g0
	p.add_child(ticker)
	p.move_child(ticker, caster.get_index() + 1)
	FoePairs.sim_off = OS.get_environment("HH_AP_NO_PAIR") == "1"; LandingRead.sim_off = OS.get_environment("HH_AP_NO_LAND") == "1"; var tc := m.get_node_or_null("TouchController")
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
	tally.attach_game(m, r, {"mode": "game", "diff": plan().get("difficulty", "normal"), "view": "%dx%d" % [root.size.x, root.size.y], "speed": "x%d" % K, "limit": "%.0f" % _limit})
	var tell := TellLog.new()  # HH_AP_TELL=1: 예고 빈도·원거리 박자 [vs-tell] (12-09)
	tell.start(self); var reach := ReachTally.begin(self, p)  # HH_AP_REACH=1: 친 적이 화면 안이었나 [vs-reach] (세종 12-16)
	r["_tell"] = tell
	r["_mv"] = BossMoveTally.new(); var cmv := CommanderMovesTally.begin(self, p); var spc := FoeSpaceTally.begin(self, p); var rsn := RushSeenTally.begin(self, p)  # 대장 기술별 셈 [boss-moves] (메인 12-14) + 적장 행동 지표 [cmd-moves] (12-20)
	var tap := [0.0]
	_tr.start(); var hang := ApHang.new()  # 안 끝나는 판 지킴이 (실제 시계, 12-23)
	var step := func() -> void:
		_tick(m, bot, zh, tally, tap, miss, r)
	physics_frame.connect(step)
	while m.state.is_playing() and m.state.elapsed < _limit and is_instance_valid(p) and not hang.stuck(m, bot, s, tally.wave):
		if m.is_choosing():
			BotCardPick.pick(m.seal_choice, r, tally.wave)  # 패 고르는 손 HH_BOT_CARDS=first(기본, 첫 장)|damage|random (12-22)
		if absf(GameTime.base - K) > 0.001 and not m.is_choosing():
			GameTime.set_base(K)
		await physics_frame  # 고르기·끝 판정도 틱마다 (그리기 프레임마다면 기계 따라 틱 수가 다름)
	physics_frame.disconnect(step)
	bot.charge.stop(bot)
	if int(r.get("kills60", -1)) < 0:
		r["kills60"] = m.state.kills  # 1분 전에 끝난 판
	r["total"] = snappedf(m.state.elapsed, 0.1)
	r["result"] = RushAp.checked("WIN" if m.state.result == GameState.Result.VICTORY else ("LOSE" if m.state.result == GameState.Result.DEFEAT else "TIMEOUT"), _game_seed, m.spawner.difficulty_mode)
	if r["boss_at"] >= 0.0:
		r["boss"] = snappedf(r["total"] - r["boss_at"], 0.1)
	r["hp"] = p.health.current
	r["max_hp"] = p.health.max
	r["level"] = m.progress.level if m.progress else 1
	if r["result"] == "LOSE":
		r["died"] = "boss" if r["boss_at"] >= 0.0 else "w%d" % (maxi(m.spawner.waves.index, 0) + 1) if m.spawner.waves else "?"
	if r["boss_at"] >= 0.0:
		var hn := hero_path.get_file().get_basename()  # 무력화 줄 + 대장 기술별 셈 줄 (메인 12-14, 셀 것 없으면 한 줄)
		print(("%s\n%s" % [BossBreakTally.line(hn, r), (r["_mv"] as BossMoveTally).line(hn, p)]).strip_edges(false, true))
	tally.write(r)
	r["_tally"] = tally
	if LandingRead.of(m.spawner): print("[land-read] %s seed %d %s" % [_stage, s, JSON.stringify(LandingRead.of(m.spawner).counts)])
	tell.stop(); reach.finish("%s/%s" % [_stage, hero_path.get_file().get_basename()], miss, s); cmv.finish("%s/%s" % [_stage, hero_path.get_file().get_basename()], miss, s); spc.finish("%s/%s" % [_stage, hero_path.get_file().get_basename()], miss, s); rsn.finish("%s/%s" % [_stage, hero_path.get_file().get_basename()], s)
	if tell.on: print(tell.line("%s/%s" % [_stage, hero_path.get_file().get_basename()], miss, s, float(r["total"])))
	GameTime.set_base(1.0)
	return r


## 물리 틱 하나 (노드들의 _physics_process 바로 전): 시뮬 루프와 같은 판단.
func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	ApCutinClock.tick()  # 컷인 간격은 판 시계로 (고르는 중에도)
	if _tr.on():
		_tr.tick(m, bot, miss, _game_seed, root.get_camera_2d())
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
	for e: Enemy in list:  # 우두머리 묶임·무력화 기록 (핀 고정 점검 12-10, 기술 무력화 12-13)
		if e.data and e.data.is_boss:
			BossBreakTally.tick(e, r, dt, bot.player)
			(r["_mv"] as BossMoveTally).tick(e, bot.player)
			break
	if zh and zh.state != ZoneHop.State.FIGHT:  # 구역 넘기: 난간 자리로 걸어가 그쪽으로 내닫는다 (시뮬엔 없는 단계)
		if zh.state == ZoneHop.State.AWAIT:  # 물결은 이미 깸 (남은 건 세운 것·깃발뿐일 수 있어 적 수는 안 본다)
			# 난간 자리가 걸을 곳 밖(경계 너머)일 수 있다 → 넘기 판정 거리(exit_reach)의 80% 안이면 내닫고, 3초 넘게 못 넘었으면 그냥 그쪽으로 내닫는다
			# (첫 판: 160px 안까지 걸어가려다 경계에 막혀 600초 끊김 — 초충도 9판·경복궁 2판, 46819044602).
			if BotHands.ON and BotHeal.between(bot, bot.player, EnemyAttack.now_sec()): return  # 봇 13: 넘기 전에 보이는 탕약부터
			r["_await"] = float(r.get("_await", 0.0)) + dt
			var p := bot.player.global_position
			var ex: Vector2 = zh.plan.nearest_exit(p)
			var reach: float = zh.plan.zone().exit_reach if zh.plan.zone() else 480.0
			var dir: Vector2 = BotHop.steer(zh._exit_dir(p), p.distance_to(ex), reach, dt)
			if ex == Vector2.INF or p.distance_to(ex) < reach * 0.8 or (float(r["_await"]) > 3.0 and not BotHop.walking()):  # 길을 찾아 돌아가는 동안은 걷는다
				if not bot.player.is_dashing() and not bot.player.request_dash(dir) and float(r["_await"]) > BotHop.LATE:
					bot.player.set_move_input(dir)  # 칸이 찰 때까지 난간 쪽으로 (옛 입력대로 걸어 멀어지면 끝내 못 넘는다, 경복궁 씨앗 6077)
			else:
				bot.player.set_move_input(dir)
			return
	r["_await"] = 0.0
	if BotHands.ON and BotDecision.tick(bot, list, tally.wave, tap, r):  # 손 봇 (HH_BOT, 12-22): 마지막 입력을 한 곳에서
		return
	var boss: Enemy = null
	for e: Enemy in list:
		if e.data and e.data.is_boss:
			boss = e
	var target: Enemy
	var charging := false
	var may := SimHuman.may_hit(boss, EnemyAttack.now_sec()) if boss else true  # 사람 봇 7번 (HH_HUMAN_READ_CHECK): 필살 셈엔 창 안에서만 치고 기술도 아낌
	if boss:
		bot.boss = boss
		var hz := bot._extra_dodge()
		if not hz:
			bot._steer(BossSim.Bot.DODGE, list)
		charging = may and (_skill_tick(bot.caster) or bot.charge.tick(bot, list, miss > 0.0, dt, hz or bot._standing_danger()))
		target = SimAnswerWalk.target(boss, bot.player)  # HH_AP_ANSWER=1 필살 답 물체 · HH_AP_FLAG=1 살아 있는 군기 먼저 (12-22), 아니면 대장
	else:
		var near := bot._nearest(list)
		var evading := bot._dodge(list)
		var hz := false if evading else bot._dodge_hazard()
		if not evading and not hz:
			bot._approach(near)
			bot._dash_attack(near)
		charging = _skill_tick(bot.caster) or bot.charge.tick(bot, list, miss > 0.0, dt, hz or bot._standing_danger())
		target = near
	(r["_tell"] as TellLog).tick(tally.wave, list, bot.player, charging, bot.tap_range)
	tap[0] -= dt
	if target and not charging and may and tap[0] <= 0.0 and bot.player.global_position.distance_to(target.global_position) <= bot.tap_range:
		tap[0] = BossSim.TAP_GAP
		bot.caster.combo_tap()


## 잘하는 봇 반격 한 틱 (SimSkilled.tick, 없는 가지면 false).
func _skill_tick(c: SkillCaster) -> bool:
	return _skilled != null and bool(_skilled.call("tick", c))

