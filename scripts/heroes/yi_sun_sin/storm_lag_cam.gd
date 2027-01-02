class_name StormLagCam
extends Node
## 칼바람 도중 떠나면 그림자가 베는 동안 화면이 시전 자리 쪽으로 조금 덜 따라간다 (37 시험판, 사용자 36 "이동하면 막타만 보임").
## 01-02: 뒤로 멀리 달아나면 막타가 화면 밖이던 것 → 위아래로는 cam_py까지, 막타 뒤 cam_after초까지 잡는다.
## 물결은 시전 자리에 다 그어지는데 화면이 영웅을 따라가 밖으로 나가던 것. 막타 뒤 BACK초에 부드럽게 돌아오고,
## 다시 내닫거나 맞거나 필살 예고가 뜨면 QUIT초에 놓는다. 그림자가 화면 안에 들어올 만큼만, 많아야 cam_px: 펼친 폴드처럼 넓으면 안 움직인다.
## 적 등장·탄 지우기는 늘 눈에 보이는 화면으로 센다 (원래 화면으로 떼면 보이는 데서 적이 나타나고 탄이 사라진다, 독립 검토). 자리(position)만 옮겨 지도 끝 막힘·흔들림(offset)은 엔진이 하던 대로.
## 거인 화면·필살 가운데 카메라·기꺾 카메라가 있으면 그쪽이 먼저. 카메라가 없는 판·시뮬에서는 안 한다.

const NODE := "StormLagCam"
const BACK := 0.3
const QUIT := 0.12
const SPEED := 800.0  ## 잡는 자리가 이보다 빨리 옮겨 가지 않는다 (px/초), 멀리 잡았으면 돌아오는 것도 그만큼 길게 (QUIT는 두 배 빠르게)

var run: YiStormRun
var cam: Camera2D
var hero: Player
var limit := Vector2(90.0, 230.0)  ## 옆, 위아래
var after := 0.15
var ahead := 260.0
var margin := 110.0
var _k := 1.0  ## 놓은 뒤 남은 몫
var _by := Vector2.ZERO
var _over := 0.0  ## 막타 뒤 지난 초
var _out := BACK
var _letting_go := false
var _quit := false


static func start(r: YiStormRun) -> StormLagCam:
	var fb := Feedback.instance
	var look := r.skill.look
	if GameTime.clock.is_valid() or fb == null or fb.camera == null or look == null or look.shadow == null or look.shadow.cam_px <= 0.0 \
			or r.elapsed >= r.total or r.player.has_meta(&"ally_hero") or fb.camera.get_parent() != r.player or _taken(fb.camera):
		return null
	var n := StormLagCam.new()
	var old := fb.camera.get_node_or_null(NODE) as StormLagCam
	if old:
		n._by = old._by * smoothstep(0.0, 1.0, old._k)  # 돌아오던 자리에서 잇는다
		fb.camera.remove_child(old)
		old.queue_free()
	n.name = NODE
	n.run = r
	n.cam = fb.camera
	n.hero = r.player
	n.limit = Vector2(look.shadow.cam_px, look.shadow.cam_py)
	n.after = look.shadow.cam_after
	n.ahead = look.shadow.cam_ahead
	n.margin = look.shadow.cam_margin
	fb.camera.add_child(n)
	r.player.dash_started.connect(n._on_dash)
	r.player.hurt.connect(n._on_hurt)
	return n


## 다른 손이 카메라를 옮기는 중인가.
static func _taken(c: Camera2D) -> bool:
	if c.get_node_or_null(GiantFrame.NODE) or c.get_node_or_null(PilsalMidCam.NODE):
		return true
	var tw: Variant = c.get_meta(SlumpLook.TWEEN) if c.has_meta(SlumpLook.TWEEN) else null
	return tw is Tween and (tw as Tween).is_valid()


## 순수: 시전 자리(화면 중심에서 d)가 화면 끝(반폭 half)에서 edge만큼 안에 들어오게 옮길 몫, 많아야 most(옆, 위아래).
static func need(d: Vector2, half: Vector2, edge: float, most: Vector2) -> Vector2:
	return (d.sign() * (d.abs() + Vector2(edge, edge) - half).clamp(Vector2.ZERO, most))


## 순수: 그림자(시전 자리 d)와 그 앞 칼바람(d + storm)이 함께 들어오게: 뒤로 달아나면 칼바람이, 앞으로 달려 나가면 그림자가 먼저 벗어난다.
static func both(d: Vector2, storm: Vector2, half: Vector2, edge: float, most: Vector2) -> Vector2:
	var a := need(d, half, edge, most)
	var b := need(d + storm, half, edge, most)
	return Vector2(a.x if absf(a.x) > absf(b.x) else b.x, a.y if absf(a.y) > absf(b.y) else b.y)


func _on_dash(_d: Vector2) -> void:
	_quit = true


func _on_hurt(_n: int) -> void:
	_quit = true


## 기꺾 카메라가 이어받는다 (SlumpLook.frame): 지금 자리에서 손을 뗀다. 이어받을 것이 있었으면 true.
static func hand_over(c: Camera2D) -> bool:
	var n := c.get_node_or_null(NODE)
	if n == null:
		return false
	c.remove_child(n)
	n.queue_free()
	return true


func _process(delta: float) -> void:
	if _taken(cam):  # 그쪽이 지금 자리에서 이어받는다
		queue_free()
		return
	if not _quit and (run.cancelled or hero.is_dead() or _pilsal()):
		_quit = true
	_over += delta if run.finished or run.elapsed >= run.total else 0.0
	_letting_go = _letting_go or _quit or _over >= after
	_out = maxf(QUIT, _by.length() / (SPEED * 1.25)) if _quit else maxf(BACK, _by.length() / (SPEED * 0.625))
	if _letting_go:
		_k = move_toward(_k, 0.0, delta / _out)
	var half := CameraView.half(cam.get_viewport(), cam)
	var mid := CameraView.held(cam, half, hero.global_position)
	if not _letting_go:
		_by = _by.move_toward(both(run.center - mid, Vector2(0.0, run.dir.y * ahead), half, margin, limit), SPEED * delta)
	cam.position = (mid - hero.global_position + _by) * smoothstep(0.0, 1.0, _k) if _by != Vector2.ZERO else Vector2.ZERO  # 지도 끝에 막힌 화면에서부터 센다
	if _letting_go and _k <= 0.0:
		cam.position = Vector2.ZERO
		queue_free()


## 대장이 필살을 예고하는가.
func _pilsal() -> bool:
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.data == null or not e.data.is_boss or e.attack == null:
			continue
		if BossPilsalAnswer.answering(e) or BossBigBeat.gathering(e) or (e.attack.state == EnemyAttack.State.WINDUP and EnemyAttackFx.is_pilsal(e, e.attack.data)):
			return true
	return false
