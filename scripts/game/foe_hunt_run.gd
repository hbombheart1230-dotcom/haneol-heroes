class_name FoeHuntRun
extends Node
## 적장 사냥의 진행 (FoeHunt.begin이 Main에 붙인다): 한 판이 끊기지 않고 이어진다 (사용자 12-26 "이어 싸우게").
## 싸움 → 적장이 모두 쓰러짐 → 짧은 처치 연출 → 그 자리에서 패 → 닫히고 rest_time 뒤 다음 적장이 화면 밖에서 걸어 들어옴.
## 장면을 다시 열지 않으므로 앞 적장의 것은 FoeHuntSweep이, 난이도와 적 자료는 FoeHuntLevel이 바꾼다.
## 물결 흐름은 쓰지 않는다: 싸우는 동안 WaveRunner는 BOSS, 그 사이는 끝나지 않는 BOSS_WAIT (패를 고를 수 있는 때).

const NODE_NAME := "FoeHuntRun"

enum Step { OPEN, REST, FIGHT, FALL, CARDS }

var main: Node
var step := Step.OPEN
## 이 싸움을 이겼는지 (마지막 적장이 쓰러진 때부터 다음 차례로 넘어갈 때까지 참: 기록의 이긴 수가 여기서 하나 는다).
var won_stage := false
## 이 싸움 (FoeHunt.rung).
var rung := {}
var words: FoeHuntWords
var _left_s := 0.0
## 아직 안 나온 적장: [남은 초, 자료, 대장인가].
var _queue: Array = []
var _last: Enemy
var _fetch_in := 0.0
## 난이도가 오르는 싸움: 바닥이 아직 안 바뀌었다 (FoeHuntFloor).
var _floor_due := false


static func attach(m: Node) -> FoeHuntRun:
	var r := FoeHuntRun.new()
	r.name = NODE_NAME
	r.main = m
	r.process_mode = Node.PROCESS_MODE_PAUSABLE  # main은 ALWAYS: 패·설정으로 멈춘 동안 다음 적장이 나오지 않게
	m.add_child(r)
	if m.run_config and m.run_config.levels:  # 이 판 몫 사본 (Main이 run_config를 판마다 복사한다)
		m.run_config.levels = levels_for(m.run_config.levels, FoeHunt.data(), true)
	r.rung = FoeHunt.rung(FoeHunt.stage_index)
	r.words = FoeHuntWords.attach(m)
	r._wait()
	return r


## 싸움 뒤 숨 고르기의 패 규칙 (사본). had_boss: 대장을 이긴 뒤인가.
static func levels_for(src: LevelRules, d: FoeHuntData, had_boss: bool) -> LevelRules:
	var l := src.duplicate() as LevelRules
	l.picks_per_break = FoeHuntData.of(d.picks, had_boss)
	l.cards_per_break = FoeHuntData.of(d.cards, had_boss)
	l.last_break_picks = l.picks_per_break
	l.boss_extra_cards = 0  # 대장을 잡은 뒤에 고르니 미리 줄 몫이 없다 (BossNoCards)
	return l


static func of(m: Node) -> FoeHuntRun:
	return m.get_node_or_null(NODE_NAME) as FoeHuntRun if m else null


func _physics_process(delta: float) -> void:
	if not main.state.is_playing():
		return
	_ahead(delta)
	if _floor_due:  # 예고 때문에 밀렸으면 이 싸움이 끝난 뒤에라도
		_floor_due = not FoeHuntFloor.spread(main, rung)
	match step:
		Step.OPEN:  # 첫 싸움 앞: 패 몇 장 (장면이 다 선 뒤)
			if not main.is_choosing():
				RunOffers.offer_lesson(main, 0, FoeHunt.data().start_picks)
				_rest()
		Step.REST:
			if main.is_choosing():
				return
			_left_s -= delta
			if _left_s <= 0.0:
				_fight()
		Step.FIGHT:
			_enter(delta)
			if _queue.is_empty() and FoeHunt.commanders_left(main.spawner) == 0:
				_fall()
		Step.FALL:
			_left_s -= delta
			if _left_s <= 0.0:
				_cards()
		Step.CARDS:
			if not main.is_choosing():
				_next()


func had_boss() -> bool:
	return not (rung.get("bosses", []) as Array).is_empty()


## 물결 흐름을 세워 둔다: 저절로 아무것도 안 나오고 패는 고를 수 있다.
func _wait() -> void:
	var w: WaveRunner = main.spawner.waves if main.spawner else null
	if w:
		w.jump_to_boss()
		w._timer = INF


func _rest() -> void:
	step = Step.REST
	_left_s = FoeHunt.data().rest_time


## 싸움 시작: 적장들을 join_gap씩 띄워 들인다.
func _fight() -> void:
	var sp: EnemySpawner = main.spawner
	var d := FoeHunt.data()
	step = Step.FIGHT
	_fetch_in = 0.0
	_last = null
	sp.active = true
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
		sp.waves.data.boss_xp_mult = sp.waves.data.xp_mult * d.xp_of(FoeHunt.stage_index)
	_queue = []
	var ids: Array = rung.get("bosses", [])
	for k in ids.size():
		var kit: EnemyData = sp.boss_data
		if k > 0:
			kit = StageApply.boss_kit(main, FoeHuntPlan.boss(ids[k]))
			kit = sp.data_scaler.call(kit)
		_queue.append([d.join_gap * _queue.size(), kit, true])
	for e in FoeHuntPlan.mids(rung):
		_queue.append([d.join_gap * _queue.size(), sp.elite_scaler.call(e), false])
	if words:
		words.names(FoeHuntPlan.names(rung))
		if bool(rung.get("opens", false)):
			words.level(int(rung["level"]))
	_floor_due = not FoeHuntFloor.spread(main, rung)
	_enter(0.0)


## 차례가 된 적장을 화면 밖에 세운다 (걸어 들어온다. 화면 밖 자리가 없으면 화면 안 먼 곳).
func _enter(delta: float) -> void:
	var sp: EnemySpawner = main.spawner
	for q in _queue:
		q[0] -= delta
	while not _queue.is_empty() and _queue[0][0] <= 0.0:
		var q: Array = _queue.pop_front()
		var kit: EnemyData = q[1]
		var at := entry_point(sp, kit)
		if q[2]:
			var e := sp.spawn_at(kit, at)
			if e:
				sp.boss_spawned_once = true  # BossNoCards: 살아 있는 대장을 본다
				BossStaging.attach(sp, e)
				sp.boss_spawned.emit(e)
		else:
			sp.spawn_elite(at, kit)


static func entry_point(sp: EnemySpawner, kit: EnemyData) -> Vector2:
	var center := sp.target.global_position
	var ws: WaveSetData = sp.waves.data if sp.waves else WaveSetData.new()
	var at := SpawnEntry.walk_in_point(sp, center, WaveData.new(), ws, kit)
	return at if at != Vector2.INF else sp.near_point(center, sp.ring_min, sp.ring_max)


## 대장 하나가 쓰러짐 (RunOffers). 끝은 _physics_process가 본다 (남은 적장이 없을 때).
func commander_down(e: Enemy) -> void:
	_last = e
	_drop_tip()


## 쓰러진 대장의 답 띠 (벽 사이 빈틈 등)를 바로 걷는다: 남은 대장과 싸우는 동안이나 다음 싸움 앞까지 남지 않게.
static func _drop_tip() -> void:
	if is_instance_valid(FirstTimeTip.instance):
		FirstTimeTip.instance.drop()


## 마지막 적장이 쓰러짐: 남은 물건을 거두고 잠깐 느려졌다가 패. 조작은 멈추지 않는다.
func _fall() -> void:
	var d := FoeHunt.data()
	step = Step.FALL
	_left_s = d.fall_time
	won_stage = true
	_wait()
	var s := BossStaging.of(_last) if is_instance_valid(_last) else null
	if s:
		s.play_finale(Callable(), false)  # 남은 물건·화살 정리만 (승리 연출 없음)
	main.spawner.finale_until_ms = 0
	FoeHuntSweep.danger(main)
	_drop_tip()
	var p: Player = main.player
	p.grant_invulnerability(d.fall_time)
	if is_inside_tree():
		GameTime.stop_world(get_tree(), d.fall_slow, d.fall_slow_scale, d.fall_slow, false, 0.0, &"hunt_fall")
	RunLevels.heal_by(p, roundi(p.health.max * d.heal), true)


## 그 자리에서 패. 다음이 잠겼으면(맛보기 끝) 판을 끝낸다. 고르는 동안 다음 적장의 난이도와 그림을 바꾼다.
func _cards() -> void:
	var d := FoeHunt.data()
	step = Step.CARDS
	if FoeHunt.next_locked():
		main.state.boss_defeated()
		return
	var boss := had_boss()
	if main.run_config and main.run_config.levels:
		main.run_config.levels = levels_for(main.run_config.levels, d, boss)
	# 큰 변형은 싸움마다 정한 수만: 싸우는 중에 쓰러진 중장 몫(BossNoCards.keeps_major)도 이 안에 든다 (누구를 먼저 잡든 같게)
	main.major_pending = FoeHuntData.of(d.majors, boss)
	main.progress.pending += FoeHuntData.of(d.rung_cards, boss)
	main.break_picks = main.levels.plan_break(false) + main.major_pending
	RunOffers.offer_after_beat(main)
	FoeHuntSweep.art()
	FoeHuntLevel.warm(main, FoeHunt.rung(FoeHunt.stage_index + 1))
	FoeHuntFloor.warm(main, FoeHunt.rung(FoeHunt.stage_index + 1))


func _next() -> void:
	FoeHunt.advance()
	won_stage = false
	rung = FoeHunt.rung(FoeHunt.stage_index)
	FoeHuntSweep.all(main)
	var ally: HomeSummonButton = main.hud.summon_button if main.hud else null
	if ally:
		ally.rules.next_fight()
	FoeHuntLevel.apply(main, rung)
	SheetPreload.foes(FoeHuntPlan.foes(rung))
	FoeHuntSweep.cut_sheets()
	_wait()
	_rest()


## 두 대장의 예고 엇갈림 + 다음 적장 미리 읽기 (싸우는 동안 뒤에서).
func _ahead(delta: float) -> void:
	var d := FoeHunt.data()
	if step == Step.FIGHT and int((rung.get("bosses", []) as Array).size()) > 1:
		BossTurns.stagger(get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).filter(func(e: Enemy) -> bool: return e.data and e.data.is_boss), d.tell_gap)
	if _fetch_in < 0.0:
		FoeHuntAhead.poll()
	elif step == Step.FIGHT:
		_fetch_in += delta
		if _fetch_in >= d.ahead_after:
			_fetch_in = -1.0
			var next := FoeHunt.rung(FoeHunt.stage_index + 1)
			FoeHuntAhead.fetch(FoeHuntPlan.files(next) + FoeHuntFloor.files(next))
