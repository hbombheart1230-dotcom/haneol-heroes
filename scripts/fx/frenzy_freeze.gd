class_name FrenzyFreeze
extends Node
## 광폭 멈춤 연출 (BossFrenzyData.freeze_*, 사용자 시험판 12 "광폭에서는 다 멈춰야겠어 플레이 멈추고 보스에 줌"):
## 광폭 외침이 시작될 때(BossFrenzy._roar) 판 전체를 나무 일시정지로 멈춘다 — 영웅·적·탄·장판·입력·피해 모두 (설정 화면·강화 고르기와 같은 멈춤).
## 그동안 카메라만 우두머리 쪽으로 당겼다가 돌아오고, 우두머리 그림(스프라이트·3D 리그)만 돌아 광폭 자세를 보인다.
## 실제 시간 freeze_time초 뒤 풀고, 쉬는 적 모두 resume_guard초 새 공격을 시작하지 않는다 (풀리자마자 억울하게 맞지 않게).
## 그사이 설정·고르기 화면이 열렸으면 닫힐 때까지 기다렸다 푼다 (그 화면이 닫으며 '멈춤'으로 되돌려 놓으니).
## 게임 장면(Feedback)에서만 — 시뮬은 판 시각이라 실제 멈춤을 걸지 않는다 (공격 쉼은 원래대로 게임 시간).

## 판을 멈추는 다른 화면 (설정·강화 고르기·도움말): 열려 있으면 풀지 않는다. is_open()이 있으면 그것, 없으면 visible.
const SCREENS := &"pause_screen"

static var current: FrenzyFreeze

var boss: Enemy
var data: BossFrenzyData
## 남은 멈춤 (실제 시간 초 — 카메라 트윈과 같은 시계: 프레임 시간에서 시간 배율을 뺀 것).
var _left := 0.0
var _done := false
var _cam: Camera2D
var _cam_mode := Node.PROCESS_MODE_INHERIT
var _cam_offset := Vector2.ZERO
var _cam_zoom := Vector2.ONE
var _tw: Tween
## 우두머리 그림 노드와 원래 process_mode (멈춘 동안만 늘 돌게).
var _shown: Array = []


## 광폭 외침 시작 (BossFrenzy._roar): 게임 장면이고 아직 멈춰 있지 않으면 멈춤 연출. 걸었으면 그 노드.
static func start(e: Enemy, d: BossFrenzyData) -> FrenzyFreeze:
	if sim_clock():
		return null
	var fb := Feedback.instance
	if fb == null or not is_instance_valid(fb) or not fb.is_inside_tree():
		return null
	return begin(e, d, fb.get_parent(), fb.camera)


## 시뮬·시험 시계가 걸려 있나 (판 시각으로 도는 판에는 실제 멈춤을 걸지 않는다).
static func sim_clock() -> bool:
	return EnemyAttack.clock.is_valid() or GameTime.clock.is_valid()


## 멈춤을 건다 (start의 거름 없이 — 시험이 직접 부른다). parent가 사라지면(판 다시 시작) 연출도 같이 사라진다.
static func begin(e: Enemy, d: BossFrenzyData, parent: Node, cam: Camera2D = null) -> FrenzyFreeze:
	if d == null or d.freeze_time <= 0.0 or not is_instance_valid(e) or not e.is_inside_tree() or parent == null:
		return null
	var tree := e.get_tree()
	if tree.paused or is_instance_valid(current):  # 이미 다른 화면이 멈춰 둠: 그 위에 겹치지 않는다
		return null
	var f := FrenzyFreeze.new()
	f.name = "FrenzyFreeze"
	f.boss = e
	f.data = d
	f.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(f)
	current = f
	f._begin(cam)
	return f


func _begin(cam: Camera2D) -> void:
	var tree := get_tree()
	tree.call_group(TouchController.GROUP, &"drop_pending_release")  # 멈추기 전에 (강화 고르기와 같게): 기다리던 손 뗌 발동이 풀린 뒤 늦게 나가지 않게
	tree.call_group(TouchController.GROUP, &"arm_pause_log")  # 멈춘 동안 온 누름·뗌을 적어 풀릴 때 넣는다 (12-13)
	tree.paused = true
	_left = data.freeze_time
	_show_boss()
	_zoom(cam)


## 우두머리 그림만 돌린다: 광폭 자세를 멈춤 + 외침 동안 보이게 다시 걸고 지금 고른다 (몸의 물리는 멈춰 있어 스스로 안 고른다).
func _show_boss() -> void:
	var feel := boss.data.boss_feel if boss.data else null
	if feel and feel.phase_anim != &"":
		EnemySprite.show_pose(boss, feel.phase_anim, data.freeze_time + data.heal_time)
	boss._flash = 0.0  # 문턱을 넘긴 한 대의 피격 번쩍임: 몸의 물리가 멈춰 안 빠지니 지운다 (안 지우면 멈춘 내내 크림색 덩어리, 캡처 47000267602)
	EnemyHitLean.clear(boss)  # 문턱을 넘긴 한 대에 넘어간 채 멈춰 있지 않게
	if boss.sprite:
		EnemySprite.update(boss, false)
		EnemySprite.pose(boss, 0.0)
	var aura := boss.get_node_or_null(^"BossFrenzyAura") as BossFrenzyAura
	if aura:
		aura.flare(data.freeze_time + data.heal_time)  # 기운도 멈춤 동안 번지고 붓 획이 튄다 — 채우기(heal_time) 동안까지 이어서 가라앉는다
	for n: Node in [boss.sprite, EnemySprite3D.rig_of(boss), aura]:
		if n:
			_shown.append([n, n.process_mode])
			n.process_mode = Node.PROCESS_MODE_ALWAYS


## 카메라: 우두머리 쪽으로 옮기며 당겼다가, 끝 freeze_zoom_out초에 원래 자리·배율로 (실제 시간, 멈춤 중에도 도는 트윈).
func _zoom(cam: Camera2D) -> void:
	if cam == null or not is_instance_valid(cam):
		return
	_cam = cam
	_cam_mode = cam.process_mode
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	_cam_offset = cam.offset
	var old: Tween = cam.get_meta(&"zoom_tween") if cam.has_meta(&"zoom_tween") else null
	if old and old.is_valid():
		old.kill()  # 정예 마무리 등 짧은 확대는 멈춘 채 남지 않게
	_cam_zoom = cam.get_meta(&"base_zoom", cam.zoom)
	cam.set_meta(&"base_zoom", _cam_zoom)
	var half := cam.get_viewport_rect().size / _cam_zoom * 0.5  # 돌아올 기준 배율로 (마무리 확대 중에 걸렸으면 지금 화면은 더 좁다)
	var near := half / data.freeze_zoom
	var rest := CameraView.held(cam, near, cam.get_target_position())  # 당긴 화면이 옮기지 않아도 설 자리: 좁아진 만큼 전장 끝에 더 다가간다
	var goal := CameraView.held(cam, near, rest.lerp(boss.global_position, data.freeze_pan))  # 끝에 선 우두머리에게도 전장 끝까지만 (넘으면 바탕색 띠가 보였다)
	var pan := goal - rest
	var home := Rect2(CameraView.center(cam) - half, half * 2.0)
	var back := Rect2(CameraView.held(cam, half, cam.get_target_position()) - half, half * 2.0)  # 따라가던 카메라가 다 따라온 자리
	var seen := home.merge(back).merge(Rect2(goal - near, near * 2.0))
	get_tree().call_group(StageHazards.GROUP, &"draw_ahead", seen)
	get_tree().call_group(Whiteout.GROUP, &"draw_ahead", seen)
	var t_in := minf(data.freeze_zoom_in, data.freeze_time * 0.5)
	var t_out := minf(data.freeze_zoom_out, data.freeze_time - t_in)
	var tw := cam.create_tween().set_ignore_time_scale(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(cam, "offset", pan, t_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(cam, "zoom", _cam_zoom * data.freeze_zoom, t_in).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.set_parallel(false)
	tw.tween_interval(maxf(data.freeze_time - t_in - t_out, 0.0))
	tw.tween_property(cam, "offset", _cam_offset, t_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(cam, "zoom", _cam_zoom, t_out).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cam.set_meta(&"zoom_tween", tw)
	_tw = tw


func _process(delta: float) -> void:
	if _done:
		return
	_left -= delta / maxf(Engine.time_scale, 0.01)  # 히트스톱·느린 시간이 걸려 있어도 실제 시간으로 (트윈은 ignore_time_scale)
	if is_instance_valid(boss) and boss.sprite and boss.has_meta(FrenzyRoarMotion.META):
		EnemySprite.pose(boss, 0.0)  # 포효 몸짓 (몸의 물리가 멈춰 스스로 안 고른다)
	if _left > 0.0 or screen_open(get_tree()):
		return
	finish()


## 판을 멈추는 다른 화면이 열려 있나.
static func screen_open(tree: SceneTree) -> bool:
	for n in tree.get_nodes_in_group(SCREENS):
		if n.has_method(&"is_open") and n.call(&"is_open"):
			return true
		if not n.has_method(&"is_open") and n is CanvasItem and (n as CanvasItem).visible:
			return true
	return false


## 풀기: 그림·카메라를 되돌리고 판을 다시 돌린 뒤 손 입력을 비우고, 적은 resume_guard초 새 공격을 시작하지 않는다.
func finish() -> void:
	if _done:
		return
	_done = true
	_restore()
	if is_inside_tree():
		var tree := get_tree()
		tree.paused = false
		tree.call_group(TouchController.GROUP, &"resume_after_pause")  # 멈춘 동안 온 누름·뗌을 넣는다 (PauseTouchLog): 쥔 모으기는 이어지고 뗀 것은 지금 나간다 (12-13)
		for n in tree.get_nodes_in_group(Enemy.GROUP):
			var en := n as Enemy
			if en and en.attack:  # 쉬는 적도 회복 중(이어치기 사이)인 적도: 풀린 뒤 resume_guard초 안엔 새 공격을 시작하지 않는다 (독립 검토)
				en.attack.hold(data.resume_guard)
	if current == self:
		current = null
	queue_free()


func _restore() -> void:
	for p: Array in _shown:
		if is_instance_valid(p[0]):
			(p[0] as Node).process_mode = p[1]
	_shown.clear()
	if _tw and _tw.is_valid():
		_tw.kill()  # 남겨 두면 풀린 다음 틀에 카메라를 다시 우두머리 쪽으로 민다 (일찍 풀리거나 틀이 짧을 때, 39)
	if _cam and is_instance_valid(_cam):
		_cam.process_mode = _cam_mode
		_cam.offset = _cam_offset
		_cam.zoom = _cam_zoom


## 판 다시 시작 등으로 연출이 먼저 사라짐: 그림·카메라만 되돌린다 (멈춤은 새 판이 푼다, Main._ready).
func _exit_tree() -> void:
	if not _done:
		_done = true
		_restore()
		if is_inside_tree():  # 멈춤 중 적던 손 기록을 끈다 (다음 고르기·설정 멈춤의 누름이 적히지 않게, 검토 09ab2ea5)
			get_tree().call_group(TouchController.GROUP, &"disarm_pause_log")  # 쥔 손·모으기는 건드리지 않는다
	if current == self:
		current = null
