class_name FoeHuntRun
extends Node
## 적장 사냥 한 칸의 진행 (FoeHunt.begin이 Main에 붙인다): 넘겨받은 것 입히기, 같이 오는 적장 세우기,
## 칸의 적장이 모두 쓰러진 뒤 회복·패 → 먹 덮기 → 다음 칸.
## 칸의 끝 = 그 칸의 적장 (중장·대장)이 모두 쓰러짐 (메인 12-24: 대장 하나가 쓰러졌다고 끝나지 않는다).

const NODE_NAME := "FoeHuntRun"

var main: Node
## 이 칸의 적장을 모두 잡았는지.
var won_stage := false
## 이 칸 (FoeHunt.rung).
var rung := {}
var _seen := false
var _ending := false
var _joined := false
var _base := 0
var _leaving := false
var _waiting := false
var _started := false
var _fetch_in := 0.0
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
	r.rung = FoeHunt.rung(FoeHunt.stage_index)
	var sp: EnemySpawner = m.spawner
	if sp and (r.rung.get("bosses", []) as Array).is_empty():
		sp.boss_data = null  # 중장만 오는 칸: 대장 자리 비움
	elif sp:
		if sp.waves:
			sp.waves.jump_to_boss()  # 대장이 있는 칸: 빈 물결을 건너 바로
		sp.boss_spawned.connect(r._join)
	r._arrive()
	return r


static func levels_for(src: LevelRules, d: FoeHuntData) -> LevelRules:
	var l := src.duplicate() as LevelRules
	l.picks_per_break = d.picks_per_break
	l.cards_per_break = d.cards_per_break
	l.last_break_picks = d.last_break_picks
	l.boss_extra_cards = 0  # 대장을 잡은 뒤에 고르니 미리 줄 몫이 없다 (BossNoCards)
	return l


static func of(m: Node) -> FoeHuntRun:
	return m.get_node_or_null(NODE_NAME) as FoeHuntRun if m else null


## 주인 대장이 나타남: 같이 오는 다른 전장의 대장·중장을 세운다 (대장은 바로 곁에, 중장은 예고를 거쳐 조금 뒤).
func _join(host: Enemy) -> void:
	var sp: EnemySpawner = main.spawner
	if _joined or sp == null or not is_instance_valid(host):
		return
	_joined = true
	var d := FoeHunt.data()
	var at := host.global_position
	var ids: Array = rung.get("bosses", [])
	for k in range(1, ids.size()):
		var st := FoeHuntPlan.theme(ids[k])
		if st == null or st.boss == null:
			continue
		var kit: EnemyData = StageApply.boss_kit(main, st.boss)
		var e := sp.spawn_at(sp.data_scaler.call(kit) if sp.data_scaler.is_valid() else kit, sp.near_point(at, d.join_apart * 0.8, d.join_apart * 1.2))
		if e:
			BossStaging.attach(sp, e)
			var banner := main.get_node_or_null("HUD/BossBanner") as BossBanner
			if banner:
				banner.join(e)  # 둘째 대장 이름도 등장 띠에 (메인 12-24)
	var mids: Array = rung.get("mids", [])
	for k in mids.size():
		SpawnWaves.warn(sp, mids[k], sp.near_point(at, d.join_apart * 0.8, d.join_apart * 1.2), true, d.join_gap * (k + 1))


## 대장 하나가 쓰러짐 (RunOffers): 남은 적장이 있으면 싸움이 이어지고, 마지막이면 처치 연출 → 승리 동작 → 칸 끝.
func commander_down(e: Enemy) -> void:
	if _ending or won_stage or _left(e) > 0:
		return
	_ending = true
	BossStaging.finish(e, func() -> void: HeroVictory.play(main, main.player, boss_down))


## 살아 있는 적장 + 나타나는 중인 적장 (예고).
func _left(except: Enemy = null) -> int:
	var sp: EnemySpawner = main.spawner
	return FoeHunt.commanders_left(sp, except) + (sp._warnings if sp else 0)


## 마지막 적장이 중장이었거나 중장만 오는 칸: 모두 쓰러지면 칸 끝 (대장이 있던 칸은 승리 동작을 거쳐).
func _watch() -> void:
	if won_stage or _ending or main.spawner == null or not main.state.is_playing():
		return
	if _left() > 0:
		_seen = true
	elif _seen:
		_ending = true
		if (rung.get("bosses", []) as Array).is_empty():
			boss_down()
		else:
			HeroVictory.play(main, main.player, boss_down)


## 칸의 적장이 모두 쓰러진 뒤: 다음이 잠겼으면(맛보기 끝) 판을 끝내고, 아니면 채우고 고른 뒤 떠난다.
func boss_down() -> void:
	if won_stage or not main.state.is_playing():
		return
	won_stage = true
	if FoeHunt.next_locked():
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
	main.major_pending = mini(main.major_pending + 1, 2)  # 칸을 깨면 큰 변형 하나 (중장 몫까지 한 칸에 둘까지)
	main.progress.pending += maxi(FoeHunt.data().rung_cards, 0)  # 칸마다 더 고르기 (힘, 메인 12-24)
	main.break_picks = main.levels.plan_break(true) + main.major_pending
	_waiting = true
	RunOffers.offer_after_beat(main)


func _process(_delta: float) -> void:
	_one_text_at_a_time()
	_ahead(_delta)
	if not _started and main.state.is_playing() and not main.is_choosing():  # 첫 칸: 싸우기 전에 패 몇 장 (장면이 다 선 뒤)
		_started = true
		if FoeHunt.stage_index == 0:
			RunOffers.offer_lesson(main, 0, FoeHunt.data().start_picks)
	_watch()
	if _waiting and not _leaving and not main.is_choosing():
		_leave()


## 두 대장의 예고 엇갈림 + 다음 칸 미리 읽기 (싸우는 동안 뒤에서).
func _ahead(delta: float) -> void:
	var d := FoeHunt.data()
	if (rung.get("bosses", []) as Array).size() > 1:
		BossTurns.stagger(get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).filter(func(e: Enemy) -> bool: return e.data and e.data.is_boss), d.tell_gap)
	if _fetch_in < 0.0:
		FoeHuntAhead.poll()
		return
	if not main.state.is_playing() or main.is_choosing():
		return
	_fetch_in += delta
	if _fetch_in >= d.ahead_after:
		_fetch_in = -1.0
		FoeHuntAhead.fetch(FoeHuntPlan.foes(FoeHunt.rung(FoeHunt.stage_index + 1)))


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


## 글은 한 번에 하나: 구역 이름·처음 안내가 떠 있는 동안 칸 알림을 미루고, 패를 고르기 시작하면 '물결 끝' 띠를 거둔다
## (고른 패 이름이 같은 자리에 떠오른다).
func _one_text_at_a_time() -> void:
	if main.hud == null:
		return
	var view := _view()
	var tip := FirstTimeTip.instance if is_instance_valid(FirstTimeTip.instance) else null
	main.hud.banner_hold = (view != null and view.title_showing()) or (tip != null and tip.is_showing())
	if tip:
		tip.wait = main.hud.stage_title_alpha() > 0.0 or main.hud.wave_banner_busy()
	if main.seal_choice and main.seal_choice.is_open():
		main.hud.drop_wave_clear()


## 새 전장에 닿음: 둘째 전장부터 먹이 걷히며 전장 이름.
func _arrive() -> void:
	var view := _view()
	if view == null or FoeHunt.stage_index == 0:
		return
	var d := FoeHunt.data()
	view.cover = 1.0
	create_tween().tween_property(view, "cover", 0.0, d.uncover_time)
	if main.hud:  # 전장 이름 띠를 새 전장에서도 처음처럼 (판 시각은 이어지므로 여기서부터 센다)
		main.hud.stage_title_from = main.state.elapsed


func _view() -> ZoneHopView:
	for c in main.get_children():
		if c is ZoneHop:
			return (c as ZoneHop).view
	return null
