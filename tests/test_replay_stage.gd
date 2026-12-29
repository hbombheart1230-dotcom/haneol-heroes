extends "res://tests/lock_app.gd"
## 결과 화면 "다시 하기"는 어디서든 방금 한 전장 그대로 (37 점검 12-29): 첫 싸움은 전장을 고른 적이 없어, 이기고 다시 하면
## 다음 전장이 열렸다 (새 장면이 저장을 다시 읽어 전장 이름이 비었다). 판 도중 환불로 잠긴 전장이면 다시 하기 대신 목록으로.
## 진짜 main.tscn을 저장을 거쳐 다시 연다. 시험 실행기 장면은 바꾸지 않게 restart만 대신 센다.

class Pressed extends Node:
	var spawner: EnemySpawner
	var player: Player
	var run_config: RunConfig
	var hud: Hud
	var restarts := 0

	func restart() -> void:
		restarts += 1


## 네 영웅 모두 처음부터 고를 수 있게 하고 (영웅 여는 규칙은 다른 시험) 전체판 잠금을 켜거나 끈다.
func _rules(lock: bool) -> void:
	var r := (load(HeroUnlock.RULES_PATH) as HeroUnlockOrder).duplicate() as HeroUnlockOrder
	r.enabled = false
	HeroUnlock.rules_override = r
	FullUnlock.rules_override.enabled = lock


## 판을 끝내고 "다시 하기" → 장면을 새로 연다.
func _replay(won: bool) -> void:
	if main.tutorial_director and main.tutorial_director.running():
		main.tutorial_director.run.skip()
	if won:
		main.state.boss_defeated()
	else:
		main.state.player_died()
	var p: Pressed = auto_free(Pressed.new())
	p.spawner = main.spawner
	p.player = main.player
	p.run_config = main.run_config
	p.hud = main.hud
	assert_bool(RunEnd.press(p, &"replay")).is_true()
	assert_int(p.restarts).is_equal(1)
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame
	await _scene()


func _stage() -> StringName:
	return main.run_config.stage.id


## 새로 깐 사람의 첫 싸움: 이기고 다시, 또 이기고 다시, 지고 다시 — 모두 그 영웅의 첫 전장.
func _first_fight(lock: bool) -> void:
	for i in LockRig.HEROES.size():
		await _quit()
		GameSettings.remove_save_files()
		_rules(lock)
		await _launch()
		_stories()
		await get_tree().process_frame
		await _pick_hero(i)
		var hero: HeroData = main.player.hero
		var what := "%s lock=%s" % [hero.id, lock]
		assert_str(String(hero.id)).is_equal(LockRig.HEROES[i])
		assert_bool(main.waiting_pick).override_failure_message(what).is_false()
		assert_str(String(_stage())).override_failure_message(what).is_equal(String(hero.campaign.ids()[0]))
		for won: bool in [true, true, false]:
			await _replay(won)
			assert_bool(main.waiting_pick).override_failure_message(what).is_false()
			assert_str(String(_stage())).override_failure_message("%s won=%s: %s" % [what, won, _stage()]).is_equal(String(hero.campaign.ids()[0]))


func test_first_fight_replays_the_same_stage_with_the_lock() -> void:
	await _first_fight(true)


func test_first_fight_replays_the_same_stage_in_the_trial_build() -> void:
	await _first_fight(false)


## 산 사람이 고른 전장을 연다.
func _bought_run(hero_id: StringName, stage: StringName, difficulty: StringName = &"normal") -> void:
	await _quit()
	_rules(true)
	LockRig.fresh_memory()
	_save_all_free()
	GameSettings.hero_id = hero_id
	GameSettings.hero_picked = true
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.full_unlocked = true
	PurchaseStore.source = "play"
	shop.server = true
	GameSettings.difficulty_id = difficulty
	GameSettings.stage_id = stage
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	await _scene()
	assert_bool(FullUnlock.owned()).is_true()
	assert_bool(main.waiting_pick).is_false()
	assert_str(String(_stage())).is_equal(String(stage))


func _refund() -> void:
	shop.server = false
	GameSettings.full_unlocked = false
	PurchaseStore.source = ""
	GameSettings.save_settings()
	assert_bool(FullUnlock.enforcing()).is_true()


## 유료 전장(제 2장 · 원정) 도중 환불: 목록으로 가고, 그 판의 이김은 남는다. 환불이 없으면 그대로 다시.
func test_refund_during_a_paid_stage_goes_to_the_list() -> void:
	var gw := LockRig.hero("gwanggaeto")
	for it: Array in [[&"gwanggaeto", gw.campaign.ids()[1]], [&"yi_sun_sin", gw.campaign.ids()[0]]]:
		await _bought_run(it[0], it[1])
		await _replay(true)
		assert_bool(main.waiting_pick).is_false()
		assert_str(String(_stage())).is_equal(String(it[1]))
		_refund()
		await _replay(true)
		assert_bool(main.waiting_pick).override_failure_message("%s %s" % it).is_true()
		assert_bool(main.stage_select.is_open()).is_true()
		assert_bool(PackedStringArray(GameSettings.hero_cleared[String(it[0])]).has(String(it[1]))).is_true()


## 무료 전장이면 환불돼도 같은 전장을 다시 한다 (산 어려움은 보통으로 내려간다).
func test_refund_during_a_free_stage_replays_it() -> void:
	var st := LockRig.hero("yi_sun_sin").campaign.ids()[0]
	await _bought_run(&"yi_sun_sin", st, &"hard")
	assert_int(main.run_config.difficulty_level).is_equal(1)
	_refund()
	await _replay(false)
	assert_bool(main.waiting_pick).is_false()
	assert_str(String(_stage())).is_equal(String(st))
	assert_int(main.run_config.difficulty_level).is_equal(0)
