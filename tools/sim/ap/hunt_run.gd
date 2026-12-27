extends "res://tools/sim/game_autopilot.gd"
## 적장 사냥 자동 진행 (메인 12-23): 진짜 게임 판으로 적장 사냥을 쓰러질 때까지, 몇 칸까지 가는지와 칸마다 걸린 시간을 적는다.
## 영웅 HH_AP_HERO (- 로 여럿, 비면 넷), 씨앗 HH_AP_SEED_BASE·HH_AP_SEED_N, HH_AP_MISS. 세로 HH_AP_PORTRAIT=1. 난이도는 차례가 정한다 (늘 보통에서 시작, 12-26).
## HH_HUNT_AT=k: k째 싸움 (0부터)에서 시작. HH_HUNT_LAST=k: k째 싸움까지 이기면 끝. HH_HUNT_FELL=초: 싸움마다 그 초 뒤 적장을 쓰러뜨리고 영웅 체력은 채운다 (오류·남는 것 찾기 전용, 세기 재기 아님).
## 촬영: HH_HUNT_FILM=1 + 인자 <출력 폴더> — HH_HUNT_AT째 싸움에서 시작해 HH_HUNT_FILM_SECS초 (기본 30)를 그리기 두 프레임마다 한 장
## (HH_HUNT_BOSSES=전장-전장 이면 그 싸움의 대장을 정해서) <출력>/film/f_NNN.png + times.txt (capture.yml fixed_fps=60, HH_AP_SPEED=1 → 초당 30장 제 속도). 찍는 동안 영웅 체력은 채워 둔다.
## 줄: [hunt] 영웅 miss % seed s from 시작 싸움 steps n at 난이도 secs t end LOSE|TIMEOUT|LAST died 적장 | 싸움마다 이긴 시각:남은 체력%:경지:입은 패 수 ...
## 줄: [hunt-left] 싸움이 시작될 때마다: 생성기 밑의 것·노드·자료 수와 메모리 (앞 적장 것이 쌓이면 여기서 늘어난다)

## 재기 전용 (메모리에서만, 게임 자료 그대로): HH_HUNT_ARMOR 갑옷 바닥 · HH_HUNT_START 첫 패 수 · HH_HUNT_RUNG 싸움마다 더하는 적립 (중장_대장) · HH_HUNT_CARDS 한 번에 쓰는 적립 (중장_대장) · HH_HUNT_HEAL 채움 · HH_HUNT_DMG 넘은 칸마다 공격 곱.
const Held := preload("res://tools/sim/ap/held_art.gd")
const SETS := {"HH_HUNT_ARMOR": &"armor", "HH_HUNT_START": &"start_picks", "HH_HUNT_RUNG": &"rung_cards", "HH_HUNT_DMG": &"damage_growth",
	"HH_HUNT_CARDS": &"cards", "HH_HUNT_HEAL": &"heal"}
var _kept: FoeHuntData  # 쥐고 있어야 바꾼 값이 남는다 (load는 아무도 안 쥐면 새로 읽는다)
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _marks: Array = []
var _at_step := -1
var _full := 0.0  # 원래 시간 한도 (HH_HUNT_LAST로 끝낸 판 뒤 되돌린다)
var _fight_from := 0.0
## 이 전장에서 잃은 체력: "적:까닭" → [합, 번 수, 거리 합]. 마지막에 맞은 것과 그때 거리.
var _dmg := {}
var _hp := -1
var _last := ""
var _film := ""
var _frames := 0
var _times := PackedStringArray()
var _film_m: Node


const NEAR := 110.0  # 붙어 있다고 보는 거리 (대장 몸 반지름 밖으로)
var _f := {}
var _f_at := 0.0
var _f_boss := 0
var _f_hp := 0.0
var _f_stag := false

func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11, 23, 37]))
	var misses: Array = plan().get("miss", _list("HH_AP_MISS", [0.2]))
	var picks := OS.get_environment("HH_AP_HERO").split("-", false)
	_kept = FoeHunt.data()
	for k: String in SETS:
		if OS.get_environment(k) != "":
			var v := OS.get_environment(k)  # 두 칸 값 (중장 뒤 · 대장 뒤)은 2_1처럼
			FoeHunt.data().set(SETS[k], Vector2i(int(v.get_slice("_", 0)), int(v.get_slice("_", 1))) if v.contains("_") else float(v))
	print("[hunt-set] hand %s armor %s start %s rung %s cards %s heal %s dmg %s" % [BotHands.RAW, FoeHunt.data().armor, FoeHunt.data().start_picks, FoeHunt.data().rung_cards, FoeHunt.data().cards, FoeHunt.data().heal, FoeHunt.data().damage_growth])
	if OS.get_environment("HH_HUNT_FILM") == "1":
		var args := OS.get_cmdline_user_args()
		_film = (args[0] if args.size() > 0 else "user://") + "/film"
		DirAccess.make_dir_recursive_absolute(_film)
		process_frame.connect(_grab)
		seeds = seeds.slice(0, 1)
		picks = picks.slice(0, 1) if not picks.is_empty() else PackedStringArray([HEROES[0]])
		misses = misses.slice(0, 1)
	for s in seeds:
		for h in (Array(picks) if not picks.is_empty() else HEROES):
			for ms in misses:
				await _hunt("res://data/heroes/%s.tres" % h, int(s), float(ms))
	if _film != "":
		FileAccess.open(_film + "/times.txt", FileAccess.WRITE).store_string("\n".join(_times))
		print("[hunt] film frames %d" % _frames)
	print("[hunt] done")
	FoeHunt.stop()
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(0)


func _hunt(hero_path: String, s: int, miss: float) -> void:
	var hero := load(hero_path) as HeroData
	_marks = []
	_f = {"secs": 0.0, "near": 0.0, "stag": 0.0, "stag_n": 0, "dealt": 0.0}
	var r := {}
	var heroes: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
	var have: Array = []
	for h: HeroData in heroes:
		for slot in h.campaign.slots:
			have.append(slot.id)
	FoeHunt.setup(hero, heroes, have, s)
	SideMode.active = SideMode.HUNT
	FoeHunt.stage_index = int(OS.get_environment("HH_HUNT_AT"))
	RushAp.course = true  # 난이도가 판 가운데 바뀐다: 고른 난이도와 견주지 않는다
	FoeHunt._aim()
	if _film != "":
		var g := FoeHunt.rung(FoeHunt.stage_index)
		var want := OS.get_environment("HH_HUNT_BOSSES").split("-", false)  # 찍을 대장을 정한다 (전장 id, - 로 여럿)
		if not want.is_empty():
			g = g.merged({"host": StringName(want[0]), "bosses": Array(want).map(func(x: String) -> StringName: return StringName(x)), "mids": []}, true)
			FoeHunt.rungs[FoeHunt.stage_index] = g
		print("[hunt] film 칸 %d 대장 %s 중장 %s" % [FoeHunt.stage_index, g["bosses"], FoeHuntPlan.mids(g).map(func(e: EnemyData) -> StringName: return e.id)])
	_full = maxf(_full, _limit)
	_limit = _full
	_at_step = -1
	_dmg = {}
	_hp = -1
	_last = "-"
	_stage = String(FoeHunt.stage_id())
	var from := FoeHunt.stage_index
	r = await _one(load("res://data/stages/%s.tres" % _stage) as StageTheme, hero_path, s, miss)
	print("[hunt] %s miss %d seed %d from %d steps %d at %s secs %.0f end %s died %s | %s" % [hero.id, roundi(miss * 100.0), s, from,
		_marks.size(), FoeHunt.difficulty_id, float(r["total"]), r["result"], ",".join(FoeHuntPlan.names(FoeHunt.rung(FoeHunt.stage_index))), " ".join(_marks)])
	print("[hunt-dmg] %s seed %d %s/%s %s" % [hero.id, s, _stage, r["died"], _dmg_line()])
	var t := maxf(_f["secs"], 0.001)  # 대장이 살아 있던 동안: 붙어 있던 몫 · 휘청 수와 시간 · 깎은 양
	print("[hunt-fight] %s seed %d boss_secs %.0f near %d%% stag_n %d stag_secs %.1f dealt %d per_sec %.1f per_near_sec %.1f" % [hero.id, s, _f["secs"],
		roundi(100.0 * _f["near"] / t), _f["stag_n"], _f["stag"], roundi(_f["dealt"]), _f["dealt"] / t, _f["dealt"] / maxf(_f["near"], 0.001)])


## 진 전장에서 가장 많이 잃은 까닭 셋: 몫%·번 수·평균 거리, 그리고 마지막 한 방.
func _dmg_line() -> String:
	var keys := _dmg.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return _dmg[a][0] > _dmg[b][0])
	var sum := 0.0
	for k in keys:
		sum += _dmg[k][0]
	var out := PackedStringArray()
	for k in keys.slice(0, 3):
		out.append("%s=%d%%/%d번/%dpx" % [k, roundi(100.0 * _dmg[k][0] / maxf(sum, 1.0)), _dmg[k][1], roundi(_dmg[k][2] / _dmg[k][1])])
	return "%s last=%s" % [" ".join(out), _last]


func _note_damage(p: Player) -> void:
	var h := p.health.current
	if _hp > h:
		var src := MetaRef.valid(p.hit_log.src) as Enemy
		var k := "%s:%s" % [src.data.id if src and src.data else &"-", p.hit_log.final_cause]
		var at: float = p.global_position.distance_to(src.global_position) if src else 0.0
		var row: Array = _dmg.get_or_add(k, [0, 0, 0.0])
		row[0] += _hp - h
		row[1] += 1
		row[2] += at
		_last = "%s@%dpx" % [k, roundi(at)]
	_hp = h


## 대장 (칸의 첫 대장)과의 싸움: 시간 · NEAR 안에 붙어 있던 시간 · 휘청 수와 시간 · 깎은 체력.
func _note_fight(m: Node, p: Player) -> void:
	var dt: float = m.state.elapsed - _f_at
	_f_at = m.state.elapsed
	var boss: Enemy = null
	for n in m.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var e := n as Enemy
		if e and e.data and e.data.is_boss and e.health and not e.health.is_dead():
			boss = e
			break
	if boss == null or dt <= 0.0 or dt > 1.0:
		_f_boss = 0
		return
	var hp := float(boss.health.current)
	if _f_boss == boss.get_instance_id():
		_f["dealt"] += maxf(_f_hp - hp, 0.0)
	_f_boss = boss.get_instance_id()
	_f_hp = hp
	_f["secs"] += dt
	if p.global_position.distance_to(boss.global_position) <= NEAR + boss.data.body_radius:
		_f["near"] += dt
	var st: bool = boss.reaction != null and boss.reaction.is_staggered()
	if st:
		_f["stag"] += dt
		if not _f_stag:
			_f["stag_n"] += 1
	_f_stag = st


func _cards(m: Node) -> int:
	var n := 0
	for k in m.progress.stacks:
		n += int(m.progress.stacks[k])
	return n


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	_note_damage(bot.player)
	_note_fight(m, bot.player)
	if _film != "":
		_film_m = m
		bot.player.health.current = bot.player.health.max
		var secs := float(OS.get_environment("HH_HUNT_FILM_SECS")) if OS.get_environment("HH_HUNT_FILM_SECS") != "" else 30.0
		if m.state.elapsed > secs or _frames >= 999:
			r["result"] = "FILM"
			m.state.player_died()
			return
	var run := FoeHuntRun.of(m)
	if run == null:
		return
	if run.step == FoeHuntRun.Step.FIGHT and _at_step != FoeHunt.stage_index:
		_at_step = FoeHunt.stage_index
		_fight_from = m.state.elapsed
		_dmg = {}
		_stage = String(FoeHunt.stage_id())
		_left_line(m, run)
	var n := FoeHunt.steps_won(m.spawner.waves, run.won_stage) - int(OS.get_environment("HH_HUNT_AT"))
	while _marks.size() < n:
		_marks.append("%.0f:%d:%d:%d" % [m.state.elapsed, roundi(100.0 * bot.player.health.current / maxf(bot.player.health.max, 1.0)), m.progress.level, _cards(m)])
	var last := OS.get_environment("HH_HUNT_LAST")
	if last != "" and run.won_stage and FoeHunt.stage_index >= int(last):
		_limit = 0.0
		return
	var fell := OS.get_environment("HH_HUNT_FELL")
	if fell != "":
		bot.player.health.current = bot.player.health.max
		if run.step == FoeHuntRun.Step.FIGHT and run._queue.is_empty() and m.state.elapsed - _fight_from > float(fell):
			for e: Enemy in bot.enemies():
				if e.data.is_boss or e.data.boss_feel:
					e.health.kill()
	super(m, bot, zh, tally, tap, miss, r)


## 싸움이 시작될 때 남아 있는 것: 앞 적장 것이 쌓이지 않나.
func _left_line(m: Node, run: FoeHuntRun) -> void:
	print("[hunt-left] step %d level %d/%d draws %s foes %s | under %d nodes %d res %d objects %d mem %.0fMB t %.0f" % [FoeHunt.stage_index, int(run.rung["level"]),
		m.spawner.difficulty_mode, run.rung["draws"], ",".join(FoeHuntPlan.names(run.rung)), m.spawner.get_child_count(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), OS.get_static_memory_usage() / 1048576.0, m.state.elapsed])
	if OS.get_environment("HH_HUNT_HELD") == "1":
		Held.report(FoeHunt.stage_index)


## 촬영: 그리기 두 프레임마다 한 장 (세로 반 크기).
func _grab() -> void:
	if _film_m == null or not is_instance_valid(_film_m) or _film_m.state == null or not _film_m.state.is_playing() or _frames >= 999:
		return
	if Engine.get_process_frames() % 2 != 0:
		return
	var im := root.get_texture().get_image()
	im.resize(360, 640, Image.INTERPOLATE_BILINEAR)
	im.save_png("%s/f_%03d.png" % [_film, _frames])
	_times.append("%d" % roundi(_film_m.state.elapsed * 1000.0))
	_frames += 1

