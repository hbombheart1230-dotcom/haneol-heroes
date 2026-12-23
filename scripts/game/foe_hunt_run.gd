class_name FoeHuntRun
extends Node
## 적장 사냥 한 전장의 진행 (FoeHunt.begin이 Main에 붙인다): 넘겨받은 것 입히기, 대장을 잡은 뒤 회복·패 → 먹 덮기 → 다음 전장.

const NODE_NAME := "FoeHuntRun"

var main: Node
## 이 전장의 대장까지 잡았는지.
var won_stage := false
var _base := 0
var _leaving := false
var _waiting := false
## 장면을 새로 여는 일 (시뮬·시험은 바꿔 끼운다).
static var reload: Callable


static func attach(m: Node) -> FoeHuntRun:
	var r := FoeHuntRun.new()
	r.name = NODE_NAME
	r.main = m
	r._base = m.build.order.size()
	m.add_child(r)
	if m.run_config and m.run_config.levels:  # 이 판 몫 사본 (Main이 run_config를 판마다 복사한다)
		m.run_config.levels = levels_for(m.run_config.levels, FoeHunt.data())
	FoeHuntCarry.give(m, FoeHunt.carry)
	r._arrive()
	return r


static func levels_for(src: LevelRules, d: FoeHuntData) -> LevelRules:
	var l := src.duplicate() as LevelRules
	l.picks_per_break = d.picks_per_break
	l.cards_per_break = d.cards_per_break
	l.last_break_picks = d.last_break_picks
	return l


static func of(m: Node) -> FoeHuntRun:
	return m.get_node_or_null(NODE_NAME) as FoeHuntRun if m else null


## 대장 처치 연출 뒤: 끝 칸이거나 다음이 잠겼으면 판을 끝내고, 아니면 채우고 고른 뒤 떠난다.
func boss_down() -> void:
	if won_stage or not main.state.is_playing():
		return
	won_stage = true
	if FoeHunt.is_last_stage() or FoeHunt.next_locked():
		main.state.boss_defeated()
		return
	if main.spawner:
		main.spawner.active = false
	var p: Player = main.player
	var tc: Node = main.get_node_or_null("TouchController")
	if tc:  # 승리 동작(HeroVictory)이 잠근 조작을 되돌린다: 떠나기 전 패를 고르고 걸을 수 있게
		tc.set_process_unhandled_input(true)
		tc.set_physics_process(true)
	p.grant_invulnerability(3600.0)  # 떠날 때까지: 남은 졸개·탄에 쓰러지지 않게 (다음 전장은 새 영웅 노드)
	RunLevels.heal_by(p, roundi(p.health.max * FoeHunt.data().heal), true)
	main.major_pending += 1  # 대장을 잡으면 큰 변형 하나
	main.break_picks = main.levels.plan_break(true) + main.major_pending
	_waiting = true
	RunOffers.offer_after_beat(main)


func _process(_delta: float) -> void:
	if _waiting and not _leaving and not main.is_choosing():
		_leave()


func _leave() -> void:
	_leaving = true
	var next := FoeHuntCarry.take(main, _base)
	var view := _view()
	var go := func() -> void:
		FoeHunt.advance(next)
		if reload.is_valid():
			reload.call()
		else:
			main.restart()
	if view == null:
		go.call()
		return
	var t := create_tween()
	t.tween_property(view, "cover", 1.0, FoeHunt.data().cover_time)
	t.tween_callback(go)


## 새 전장에 닿음: 둘째 전장부터 먹이 걷히며 전장 이름.
func _arrive() -> void:
	var view := _view()
	if view == null or FoeHunt.stage_index == 0:
		return
	var d := FoeHunt.data()
	view.cover = 1.0
	create_tween().tween_property(view, "cover", 0.0, d.uncover_time)
	view.title(main.run_config.stage.title, d.title_time)


func _view() -> ZoneHopView:
	for c in main.get_children():
		if c is ZoneHop:
			return (c as ZoneHop).view
	return null
