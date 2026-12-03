extends SceneTree
## 탐침 (시험판 12 사용자, 사임당: "중간 보스 장에서 죽어서 다시하기 — 또 패 안 주네"): 진짜 main.tscn으로
## 판 1 = 물결을 깨며 패를 고르다가 중간 우두머리(boss_feel 있고 is_boss 아님)가 나오면 그 앞에서 쓰러짐 → "다시 하기" →
## 판 2 = 지난 판의 가르침 패가 첫 물결 전에 뜨는지, 그 뒤 숨 고르기 패가 뜨는지. 줄은 "[retry-mid]".
## HH_PROBE_HERO (기본 shin_saimdang), HH_PROBE_STAGE_CARD (전장 목록 칸, 기본 0), HH_PROBE_STORY=1이면 이야기 켬.
## godot --headless --fixed-fps 60 --path . -s res://tools/probe/retry_midboss_drive.gd

const WAIT_FRAMES := 18000

var _fails := 0


func _initialize() -> void:
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog 900s")
		quit(2))
	GameTime.clock = func() -> int: return int(Engine.get_process_frames() * 1000 / 60)
	_run()


func _env(k: String, d: String) -> String:
	var v := OS.get_environment(k)
	return v if v != "" else d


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
	var w: WaveRunner = m.spawner.waves if m.spawner else null
	print("[retry-mid] %s: playing %s, paused %s, time_scale %.2f, level %d, pending %d, break_picks %d, major %d, kills %d, choosing %s, waiting_pick %s, offer_ok %s, wave %s phase %s, lesson %s" % [tag,
		m.state.is_playing(), paused, Engine.time_scale, m.progress.level, m.progress.pending, m.break_picks, m.major_pending,
		m.state.kills, m.is_choosing(), m.waiting_pick, m.spawner.can_offer() if m.spawner else false,
		str(w.index) if w and "index" in w else "?", str(w.phase) if w else "?", str(GameSettings.lesson_heroes)])


static func _mid_alive(t: SceneTree) -> Enemy:
	for e in t.get_nodes_in_group(Enemy.GROUP):
		var n := e as Enemy
		if n and n.data and n.data.boss_feel and not n.data.is_boss and n.health and not n.health.is_dead():
			return n
	return null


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


## 구역 끝 물결을 깨고 화살을 기다리면 (ZoneHop AWAIT) 바로 넘긴다 (봇은 난간 쪽으로 내닫지 않는다).
func _hop_if_waiting(m: Node) -> void:
	for c in m.get_children():
		var z := c as ZoneHop
		if z and z.state == ZoneHop.State.AWAIT and not m.is_choosing():
			print("[retry-mid] zone hop from %d" % z.plan.current)
			z._hop()


## 판 1: 패를 고르며 물결을 깨다가 중간 우두머리가 1초 살아 있으면 멈춘다. 고른 패 수를 돌려준다.
func _play_to_mid(tag: String) -> int:
	var m := current_scene
	m.player.health.damageable = false
	var picks := 0
	var seen := 0
	for i in WAIT_FRAMES:
		await process_frame
		_chase(m, i)
		if m.is_choosing():
			_state("%s cards #%d" % [tag, picks + 1])
			await _wait(20)
			m.seal_choice.pick(0)
			picks += 1
			await _wait(10)
			continue
		_hop_if_waiting(m)
		seen = seen + 1 if _mid_alive(self) else 0
		if seen >= 60:
			_state(tag + " mid boss up")
			return picks
		if i % 1800 == 0:
			_state("%s t%d" % [tag, i / 60])
	_say(false, tag + ": 중간 우두머리를 못 만남")
	return picks


func _until_cards(tag: String, frames: int) -> bool:
	var m := current_scene
	m.player.health.damageable = false
	for i in frames:
		await process_frame
		_chase(m, i)
		if m.is_choosing():
			_state(tag + " cards")
			return true
		if i % 1800 == 0:
			_state("%s t%d" % [tag, i / 60])
	_state(tag + " timeout")
	return false


func _run() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = StringName(_env("HH_PROBE_HERO", "shin_saimdang"))
	GameSettings.want_stage_list = true
	GameSettings.stage_picked = false
	GameSettings.story_enabled = _env("HH_PROBE_STORY", "0") == "1"
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(20)
	var m := current_scene
	await _tap(m.stage_select.card_rect(int(_env("HH_PROBE_STAGE_CARD", "0"))).get_center())
	await _wait(60)
	_state("run 1 start")
	var picks := await _play_to_mid("run 1")
	print("[retry-mid] run 1 picks %d" % picks)
	m.player.health.damageable = true
	m.player.health.kill()
	await _wait(240)
	_state("run 1 dead")
	_say(GameSettings.lesson_heroes.has(String(GameSettings.hero_id)), "진 표시가 남음")
	var id0 := m.get_instance_id()
	await _tap(ResultDrawer.replay_rect(m.get_viewport().get_visible_rect().size).get_center())
	await _wait(60)
	var n := current_scene
	_say(n != null and n.get_instance_id() != id0, "다시 하기로 새 판")
	if n == null or n.get_instance_id() == id0:
		print("DRIVE DONE fails=%d" % _fails)
		quit(1)
		return
	_state("run 2 start")
	var lesson: bool = n.is_choosing() and n.seal_choice.cards.headline == DefeatLesson.HEADLINE
	_say(lesson, "run 2: 지난 판의 가르침 패 뜸")
	if n.is_choosing():
		await _wait(20)
		n.seal_choice.pick(0)
		await _wait(10)
	_say(await _until_cards("run 2", WAIT_FRAMES), "run 2: 숨 고르기 패 뜸")
	print("DRIVE DONE fails=%d" % _fails)
	quit(1 if _fails > 0 else 0)
