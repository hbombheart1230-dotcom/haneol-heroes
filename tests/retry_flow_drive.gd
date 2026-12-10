extends SceneTree
## 쓰러짐 → 다시 하기 뒤 (가르침 패 + 다시 하기 패, 그다음) 경지 오름 패 화면이 뜨는지, 실제 흐름 그대로 (시험판 11 사용자: "패 고르는 화면 자체가 안 떴어. 순신, 보통").
## 진짜 main.tscn: 전장 목록에서 전장 패를 눌러 판 시작 → 적을 잡아 경지 오름·숨 고르기 → 패 화면이 저절로 뜸 → 패를 눌러 고름 →
## 체력이 다해 쓰러짐 → 결과 화면 "다시 하기" 단추를 누름 → 같은 것을 다시. 판마다 "[retry-flow]" 줄.
## 영웅은 맞지 않게만 해 두고 (피해 0), 싸움·경지·숨 고르기는 게임이 스스로 한다. 시계는 프레임 시계 (--fixed-fps 60으로 빨리).
## godot --headless --fixed-fps 60 --path . -s res://tests/retry_flow_drive.gd

## 판마다 패 화면이 저절로 뜰 때까지 기다리는 최대 프레임 (게임 시간 150초).
const WAIT_FRAMES := 9000

var _fails := 0


func _initialize() -> void:
	LessonAsk.auto_take_all = true  # 진 뒤 판 시작 물음: 시뮬은 늘 다 받기 (2026-12-04)
	create_timer(280.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog 280s")
		_quit(2))
	GameTime.clock = func() -> int: return int(Engine.get_process_frames() * 1000 / 60)
	_run()


## 정적 시계의 람다를 풀고 끝낸다 (남긴 채 quit하면 double free, 종료코드 134).
func _quit(code: int) -> void:
	GameTime.clock = Callable()
	quit(code)


func _say(ok: bool, what: String) -> void:
	print(("STEP ok " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _tap(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = root.get_final_transform() * p
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _wait(2)


func _state(tag: String) -> void:
	var m := current_scene
	print("[retry-flow] %s: playing %s, paused %s, time_scale %.2f, level %d, pending %d, break_picks %d, major %d, kills %d, choosing %s, waiting_pick %s, offer_ok %s" % [tag,
		m.state.is_playing(), paused, Engine.time_scale, m.progress.level, m.progress.pending, m.break_picks, m.major_pending,
		m.state.kills if "kills" in m.state else -1, m.is_choosing(), m.waiting_pick, m.spawner.can_offer() if m.spawner else false])


## 패 화면이 저절로 뜰 때까지 (맞지 않게만 해 둔 채로). 뜨면 화면이 보이는지 보고 패 한 장을 눌러 고른다.
func _play_until_cards(tag: String, required := true, frames := WAIT_FRAMES) -> bool:
	var m := current_scene
	m.player.health.damageable = false
	for i in frames:
		await process_frame
		_chase(m, i)
		if m.is_choosing():
			var cards: UpgradeCards = m.seal_choice.cards
			_say(cards.is_visible_in_tree(), "%s: 패 화면 보임 (프레임 %d)" % [tag, i])
			_state(tag + " cards")
			await _wait(40)
			m.seal_choice.pick(0)
			await _wait(10)
			return true
		if i % 1200 == 0:
			_state("%s t%d" % [tag, i / 60])
	_state(tag + " timeout")
	if not required:
		print("[retry-flow] %s: 패 화면 없이 %d프레임 (조작 안내 판, 그대로 쓰러짐으로)" % [tag, frames])
		return false
	var left := []
	for e in get_nodes_in_group(Enemy.GROUP):
		left.append("%s@%s" % [e.name, str((e as Node2D).global_position.round())])
	print("[retry-flow] %s left: hero %s, enemies %s" % [tag, str(m.player.global_position.round()), str(left)])
	_say(false, "%s: %d프레임 안에 패 화면이 안 뜸" % [tag, WAIT_FRAMES])
	return false


## 가장 가까운 적 쪽으로 걷는다 (서 있으면 멀리 선 적이 남아 물결이 안 끝난다). 3초마다 아직 멀면 그 옆으로 옮긴다.
func _chase(m: Node, i: int) -> void:
	var p: Player = m.player
	var best: Node2D = null
	for e in get_nodes_in_group(Enemy.GROUP):
		var n := e as Node2D
		if n and n.is_inside_tree() and (best == null or p.global_position.distance_to(n.global_position) < p.global_position.distance_to(best.global_position)):
			best = n
	if best == null:
		p.set_move_input(Vector2.ZERO)
		return
	var to := best.global_position - p.global_position
	p.set_move_input(to.normalized() if to.length() > 70.0 else Vector2.ZERO)
	if i % 180 == 179 and to.length() > 300.0:
		p.global_position = best.global_position - to.normalized() * 80.0


func _die() -> void:
	var m := current_scene
	m.player.health.damageable = true
	m.player.health.kill()
	await _wait(240)  # 쓰러짐 연출 → 결과 화면 (다시 하기 입력은 restart_delay 뒤)


func _run() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.want_stage_list = true
	GameSettings.stage_picked = false
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = OS.get_environment("HH_FLOW_TUTORIAL") == "1"
	GameSettings.tutorial_done = OS.get_environment("HH_FLOW_TUTORIAL") != "1"
	GameSettings.coach_seen = true
	GameSettings.save_settings()
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(20)
	var m := current_scene
	await _tap(m.stage_select.card_rect(0).get_center())
	await _wait(60)
	_state("run 1 start")
	var tut := OS.get_environment("HH_FLOW_TUTORIAL") == "1"
	if tut:  # 처음 깐 시험자: 조작 안내 판 도중 쓰러짐 (봇은 안내를 따르지 않는다)
		print("[retry-flow] tutorial running %s" % str(m.tutorial_director != null and m.tutorial_director.running()))
	await _play_until_cards("run 1", not tut, 2400 if tut else WAIT_FRAMES)
	await _die()
	_state("run 1 dead")
	var id0 := m.get_instance_id()
	await _tap(ResultDrawer.replay_rect(m.get_viewport().get_visible_rect().size).get_center())
	await _wait(60)
	var n := current_scene
	_say(n != null and n.get_instance_id() != id0, "다시 하기로 새 판")
	if n == null or n.get_instance_id() == id0:
		print("DRIVE DONE fails=%d" % _fails)
		_quit(1)
		return
	_state("run 2 start")
	# 지난 판의 가르침: 진 다음 판은 첫 물결 전에 패 한 장 (조작 안내 판에서 진 것은 빼고)
	var lesson: bool = n.is_choosing() and n.seal_choice.cards.headline == DefeatLesson.HEADLINE
	_say(lesson != tut, "run 2: 지난 판의 가르침 패 %s (조작 안내 판 %s)" % ["뜸" if lesson else "안 뜸", tut])
	var lessons := 0
	while n.is_choosing() and n.seal_choice.cards.headline == DefeatLesson.HEADLINE and lessons < 10:
		_say(n.state.kills == 0, "run 2: 가르침 패 %d는 첫 물결 전" % (lessons + 1))
		await _wait(40)
		n.seal_choice.pick(0)
		await _wait(10)
		lessons += 1
	# 다시 하기 덤 replay_picks장 (2026-12-03 "맨 처음부터 고르게")은 가르침 패가 없을 때만.
	# 7122e224 (사용자 15판 "다시하기 패가 2번 죽었는데 3장"): 가르침 물음을 띄운 판엔 덤을 붙이지 않는다 — 고른 수 = 받는 장 수.
	var extra: int = 0 if lessons > 0 else n.run_config.replay_picks
	for i in extra:
		_say(n.is_choosing() and n.state.kills == 0, "run 2: 다시 하기 패 %d (첫 물결 전, 이어서)" % (i + 1))
		if not n.is_choosing():
			break
		await _wait(40)
		n.seal_choice.pick(0)
		await _wait(10)
	_say(not n.is_choosing(), "run 2: 판 맨 처음 패는 가르침 %d장 + 다시 하기 덤 %d장, 더 없음" % [lessons, extra])
	await _play_until_cards("run 2")
	print("DRIVE DONE fails=%d" % _fails)
	_quit(1 if _fails > 0 else 0)
