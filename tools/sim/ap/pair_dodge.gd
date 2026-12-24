extends "res://tools/sim/game_autopilot.gd"
## 협공을 봇이 실제로 피하나 (메인 12-24): 진짜 게임의 적장 사냥 둘째 바퀴 (정예 칸 → 중장 칸)를 봇으로.
## 피하는 손 (miss 0) / 안 피하는 손 (miss 1) × 협공 켬/끔 × 영웅 HH_AP_HERO (- 로 여럿, 비면 넷) × 씨앗 HH_AP_SEED_BASE·HH_AP_SEED_N.
## 안 피하는 손은 맞은 수만 세고 체력을 되채운다 (HH_PAIR_KEEP=0이면 그대로). HH_PAIR_HANDS=1 이면 안 피하는 손만.
## 끔은 이 도구 안에서만 (FoePairData.from_round를 이 프로세스에서 높임 — 게임에 스위치 없음).
## 줄: [pair] 영웅 전장 seed s miss % pair on|off secs t end .. cycles 끝난 협공 broken 깨진 수 herd 쓸기에 맞은 수 ambush 짝에게 맞은 수 hits 모든 맞은 수 dmg 잃은 체력
## 촬영: HH_PAIR_FILM=1 + 인자 <출력 폴더> — 한 판 (첫 영웅·첫 씨앗·피하는 손·켬)을 짝이 생긴 때부터 HH_PAIR_FILM_SECS초 f_NNN.png + times.txt
## (capture.yml fixed_fps=60, HH_AP_SPEED=1: 그리기 한 프레임 = 게임 1/60초, 두 프레임마다 한 장 = 초당 30장 제 속도).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const AFTER := 1.2  # 예고가 떨어진 뒤 이 초 안에 그 적에게 맞으면 그 공격에 맞은 것 (화살이 날아가는 시간)

var _hp := -1
var _n := {}
var _herd_until := -1.0
var _amb_until := -1.0
var _stop_at := 2
var _film := ""
var _frames := 0
var _film_from := -1.0
var _times: PackedStringArray = []
var _m: Node
var _was_step := -1
var _was_broken := 0
var _shot_at := -1.0
var _shot_name := ""
var _shots := 0
var _pd: FoePairData = load("res://data/pairs/herd_ambush.tres")  # 게임이 쓰는 바로 그 자료 (같은 캐시)


func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11, 23, 37]))
	var picks := OS.get_environment("HH_AP_HERO").split("-", false)
	var filming := OS.get_environment("HH_PAIR_FILM") == "1"
	if filming:
		var args := OS.get_cmdline_user_args()
		_film = (args[0] if args.size() > 0 else "user://") + "/film"
		DirAccess.make_dir_recursive_absolute(_film)
		process_frame.connect(_grab)
	var limit := _limit
	for h in (Array(picks) if not picks.is_empty() else HEROES):
		for s in seeds:
			for on: bool in ([true] if filming else [true, false]):
				for ms: float in ([0.0] if filming else _list("HH_PAIR_HANDS", [0.0, 1.0])):
					_limit = limit
					await _game("res://data/heroes/%s.tres" % h, int(s), ms, on)
			if filming:
				break
		if filming:
			break
	if filming:
		FileAccess.open(_film + "/times.txt", FileAccess.WRITE).store_string("\n".join(_times))
		print("[pair] film frames %d" % _frames)
	print("[pair] done")
	_pd.from_round = 1
	FoeHunt.stop()
	FoeHuntRun.reload = Callable()
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _game(hero_path: String, s: int, miss: float, on: bool) -> void:
	var hero := load(hero_path) as HeroData
	var heroes: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
	var have: Array = []
	for h: HeroData in heroes:
		for slot in h.campaign.slots:
			have.append(slot.id)
	FoeHunt.setup(hero, heroes, have, s)
	FoeHunt.difficulty_id = StringName(plan().get("difficulty", "normal"))
	FoeHunt.stage_index = FoeHunt._own  # 둘째 바퀴의 첫 전장: 겹쳐 나온 적장이 짝이 된다
	if _film != "":  # 촬영은 한산 (둘째 바퀴 안에서 한산이 나오는 칸으로)
		for i in range(FoeHunt._own, FoeHunt._own + 24):
			if FoeHunt.stage_id_at(i) == &"hansan_1592":
				FoeHunt.stage_index = i
				break
	SideMode.active = SideMode.HUNT
	_pd.from_round = 1 if on else 9999
	if OS.get_environment("HH_PAIR_STEADY") != "":
		_pd.steady = OS.get_environment("HH_PAIR_STEADY") == "1"
	FoeHuntRun.reload = func() -> void:
		_limit = 0.0
	_hp = -1
	_n = {"herd": 0, "ambush": 0, "hits": 0, "dmg": 0, "cycles": 0, "broken": 0, "delayed": 0}
	_herd_until = -1.0
	_amb_until = -1.0
	_stage = String(FoeHunt.stage_id())
	var r: Dictionary = await _one(load("res://data/stages/%s.tres" % _stage) as StageTheme, hero_path, s, miss)
	print("[pair] %s %s seed %d miss %d pair %s secs %.0f end %s cycles %d broken %d herd %d ambush %d hits %d dmg %d delayed %d" % [hero.id, _stage, s,
		roundi(miss * 100.0), "on" if on else "off", float(r["total"]), r["result"], _n["cycles"], _n["broken"], _n["herd"], _n["ambush"], _n["hits"], _n["dmg"], _n["delayed"]])


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	_m = m
	var p := bot.player
	var now: float = m.state.elapsed
	var pairs := FoePairs.of(m.spawner)
	var both: bool = pairs != null and is_instance_valid(pairs.herder) and is_instance_valid(pairs.waiter) and pairs.paired(pairs.herder)
	var herder: Enemy = pairs.herder if both else null
	var waiter: Enemy = pairs.waiter if both else null
	if pairs:
		_n["cycles"] = pairs.done
		_n["broken"] = pairs.broken
		_n["delayed"] = pairs.delayed
		if _film != "" and _film_from >= 0.0 and _shots < 7:  # 촬영: 고비마다 큰 장면 하나 (그림 검사용)
			if pairs.step != _was_step and pairs.step != FoePairs.Step.REST:
				_shot_at = now + (0.3 if pairs.step == FoePairs.Step.CALL else 0.45)
				_shot_name = "scene_%d_%s.png" % [_shots, String(FoePairs.Step.keys()[pairs.step]).to_lower()]
			elif pairs.broken != _was_broken:
				_shot_at = now + 0.4
				_shot_name = "scene_%d_broken.png" % _shots
			_was_step = pairs.step
			_was_broken = pairs.broken
		if pairs.step == FoePairs.Step.HERD:
			_herd_until = now + AFTER
		elif pairs.step == FoePairs.Step.AMBUSH:
			_amb_until = now + AFTER
		if _film != "" and _film_from < 0.0 and herder and pairs.step == FoePairs.Step.REST and pairs.left < 1.0:  # 첫 외침 1초 전부터
			_film_from = now
	var hp := p.health.current
	if _hp > hp:
		var src := MetaRef.valid(p.hit_log.src) as Enemy
		_n["hits"] += 1
		_n["dmg"] += _hp - hp
		if src and src == herder and now <= _herd_until:
			_n["herd"] += 1
		elif src and src == waiter and now <= _amb_until:
			_n["ambush"] += 1
	_hp = hp
	if miss >= 1.0 and OS.get_environment("HH_PAIR_KEEP") != "0":  # 안 피하는 손: 맞은 수만 세고 체력을 되채운다 (첫 협공 전에 쓰러지지 않게 — 재는 판에서만)
		p.health.current = p.health.max
		_hp = p.health.current
	var run := FoeHuntRun.of(m)
	if FoeHunt.steps_won(m.spawner.waves, run != null and run.won_stage) - FoeHunt.stage_index * FoeHuntPlan.STEPS >= _stop_at:  # 정예 칸·중장 칸까지만 (대장은 협공과 무관)
		_limit = 0.0
		return
	if _film != "" and _film_from >= 0.0 and now - _film_from > float(OS.get_environment("HH_PAIR_FILM_SECS") if OS.get_environment("HH_PAIR_FILM_SECS") != "" else "14"):
		_limit = 0.0
		return
	super(m, bot, zh, tally, tap, miss, r)


## 촬영: 짝이 생긴 뒤 그리기 두 프레임마다 한 장 (세로 반 크기).
func _grab() -> void:
	if _film_from < 0.0 or _limit <= 0.0 or _m == null or not is_instance_valid(_m):
		return
	if _shot_at >= 0.0 and _m.state.elapsed >= _shot_at:
		_shot_at = -1.0
		_shots += 1
		root.get_texture().get_image().save_png(_film.get_base_dir().path_join(_shot_name))
	if Engine.get_process_frames() % 2 != 0:
		return
	var im := root.get_texture().get_image()
	im.resize(360, 640, Image.INTERPOLATE_BILINEAR)
	im.save_png("%s/f_%03d.png" % [_film, _frames])
	_times.append("%d" % roundi((_m.state.elapsed - _film_from) * 1000.0))
	_frames += 1
