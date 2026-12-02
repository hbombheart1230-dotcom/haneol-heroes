class_name TutorialDriver
extends RefCounted
## 조작 안내를 실제 손가락 입력(TouchController.handle_event)으로 끝까지 해 보는 도우미 (테스트 전용).
## 단계 event마다 사람이 할 동작을 낸다. 막히면 그 단계 이름을 돌려준다.

var suite: Node
var main: Node
var tc: TouchController
## 단계마다 걸린 시간(초)과 결과.
var log: Array = []
## 이번 단계에서 몇 번째 시도인지 (막히면 사람처럼 다른 쪽으로 피한다).
var tries: int = 0


func _init(s: Node, m: Node) -> void:
	suite = s
	main = m
	tc = m.get_node("TouchController") as TouchController


func _now() -> float:
	return Time.get_ticks_usec() / 1_000_000.0


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	tc.handle_event(e, _now())


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	tc.handle_event(e, _now())


func frames(n: int) -> void:
	for i in n:
		await suite.get_tree().physics_frame


func seconds(s: float) -> void:
	var end := _now() + s
	while _now() < end:
		await suite.get_tree().physics_frame


func center() -> Vector2:
	return tc.viewport_size() * Vector2(0.5, 0.45)


## 손가락을 대는 자리: 기술 단추를 켰으면 단추 가운데 (실제로 단추를 누른다), 아니면 화면 가운데 (제스처).
func press_pos() -> Vector2:
	return tc.skill_button_center() if tc.skill_button_enabled else center()


func tap() -> void:
	_touch(press_pos(), true)
	await frames(2)
	_touch(press_pos(), false)


func hold(s: float) -> void:
	_touch(press_pos(), true)
	await seconds(s)
	_touch(press_pos(), false)


func flick(dir: Vector2) -> void:
	var p := center()
	_touch(p, true)
	await frames(1)
	_drag(p + dir * 60.0)
	await frames(1)
	_drag(p + dir * 140.0)
	_touch(p + dir * 140.0, false)


## 손가락을 대고 천천히 끈다 (걷기).
func walk(dir: Vector2, s: float) -> void:
	var p := center()
	_touch(p, true)
	await frames(2)
	var end := _now() + s
	var t := 0.0
	while _now() < end:
		t += 1.0
		_drag(p + dir * minf(t * 4.0, 90.0))
		await frames(1)
	_touch(p + dir * 90.0, false)


func step() -> TutorialStep:
	return main.tutorial_director.run.current()


## 연습 상대의 예고가 시작될 때까지 (최대 s초).
func wait_windup(s: float) -> bool:
	var end := _now() + s
	while _now() < end:
		var e: Enemy = main.tutorial_director.sparring.enemy
		if e and is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.WINDUP:
			return true
		await frames(1)
	return false


func _away_dir() -> Vector2:
	var e: Enemy = main.tutorial_director.sparring.enemy
	if e == null or not is_instance_valid(e):
		return Vector2.DOWN
	var d: Vector2 = (main.player.global_position - e.global_position).normalized()
	d = d if d != Vector2.ZERO else Vector2.DOWN
	return d.rotated(PI * 0.5 * tries)  # 벽·장애물에 막혔으면 옆으로


## 연습 상대 쪽 (내닫아 치기: 닿아야 둘째 기술). 상대가 아직 없으면 위.
func _toward_dir() -> Vector2:
	var e: Enemy = main.tutorial_director.sparring.enemy
	if e == null or not is_instance_valid(e):
		return Vector2.UP
	var d: Vector2 = (e.global_position - main.player.global_position).normalized()
	return d if d != Vector2.ZERO else Vector2.UP


## 지금 단계를 한 번 해 본다.
func act(ev: StringName) -> void:
	match ev:
		&"move":
			await walk(Vector2.RIGHT, 1.2)
		&"dash":
			await flick(Vector2.LEFT)
			await seconds(0.5)
		&"skill_tap":  # 손으로는 톡톡톡 이어 친 뒤 한 번 더 (연타 마무리), 단추는 한 번 누름
			for i in (1 if tc.skill_button_enabled else 4):
				await tap()
				await seconds(0.5)
		&"skill_dash":  # 내닫아 치기: 연습 상대 쪽으로 튕겨 닿게 (DashAutoSkill)
			await flick(_toward_dir())
			await seconds(0.6)
		&"skill_charge":
			await hold(1.2)
			await seconds(0.4)
		&"evade":
			if await wait_windup(5.0):
				await flick(_away_dir())
			await seconds(0.3)
		&"skill_counter":
			if await wait_windup(5.0):
				await flick(_away_dir())
				await frames(3)
				await tap()
			await seconds(0.5)
		&"upgrade":
			var end := _now() + 3.0  # 연습 패는 단계가 시작되고 enter_delay(1.5초) 뒤에 열린다
			while not main.seal_choice.is_open() and _now() < end:
				await frames(2)
			if main.seal_choice.is_open():
				main.seal_choice.pick(0)
			await frames(2)
		_:
			await seconds(0.5)


## 읽힐 시간을 기다리는 최대 벽시계 시간(초). 느린 PC는 게임 시간이 느리게 흘러 몇 초 더 걸린다.
const HELD_LIMIT := 30.0


## 처음부터 끝까지. 반환: 막힌 단계 event (다 되면 &"").
func play_all(max_tries: int = 6) -> StringName:
	var run: TutorialProgress = main.tutorial_director.run
	while not run.is_done():
		var s := step()
		var start := _now()
		var i := run.index
		tries = 0
		while run.index == i and not run.is_done() and tries < max_tries:
			if run.held():  # 해냈고 안내 글이 읽힐 시간(min_show, 게임 시간)을 기다리는 중: 시도 횟수에 넣지 않는다
				var until := _now() + HELD_LIMIT
				while run.held() and run.index == i and _now() < until:
					await frames(1)
				if run.held():
					break  # 끝내 안 넘어가면 막힌 것
				continue
			await act(s.event)
			tries += 1
		log.append([String(s.event), snappedf(_now() - start, 0.1), tries])
		if run.index == i and not run.is_done():
			return s.event
	return &""


## 막혔을 때 남길 진단 한 줄 (시험이 가끔 흔들리는 까닭을 로그로 가르려고): 마지막 튕김 판정, 내닫기 기술이 준비됐는지,
## 연습 상대와의 거리, 영웅이 내닫는 중인지, 내닫기 칸 수, 한 번에 걸린 물리 프레임 시간.
func diagnose() -> String:
	var parts: PackedStringArray = []
	parts.append("튕김 판정 %s" % [tc.touch_input.last_check])
	var caster: SkillCaster = tc.skill_caster
	if caster:
		parts.append("내닫기 기술 준비 %s" % [caster.is_ready(SkillCaster.Slot.DASH)])
	var p: Player = main.player
	if p and is_instance_valid(p):
		parts.append("내닫는 중 %s 내닫기 칸 %s" % [p.is_dashing(), p.dash.charges])
		var e: Enemy = main.tutorial_director.sparring.enemy
		if e and is_instance_valid(e):
			parts.append("연습 상대 거리 %.0f" % p.global_position.distance_to(e.global_position))
	parts.append("프레임당 %.0fms" % (1000.0 * suite.get_process_delta_time()))
	return " | ".join(parts)


## 단계를 차례로 알려 ev 단계까지 건너간다 (판정 없이, 단위 테스트용).
static func skip_to(run: TutorialProgress, ev: StringName) -> void:
	while not run.is_done() and run.current().event != ev:
		run.elapse(60.0)  # 읽힐 시간(min_show)을 기다리는 단계도 건너간다
		run.notify(run.current().event, run.current().amount)
