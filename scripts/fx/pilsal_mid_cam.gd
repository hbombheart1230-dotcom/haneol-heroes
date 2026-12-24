class_name PilsalMidCam
extends Node
## 필살 답 창 동안 카메라를 영웅과 대장 사이 가운데로 (메인 12-24, 갈로한: 크게 돌면 그가 화면 끝에 잘렸다). EASE초에 걸쳐 가고, 창이 닫히면 돌아온다.
## 답이 풀려 기꺾이면 SlumpLook이 이어받는다 (한 번에 한 손만 카메라를 옮기게). 그림만 — 시뮬·카메라 없는 판·거인 화면(GiantFrame)에서는 안 함.

const NODE := "PilsalMidCam"
const EASE := 0.3
const GRACE := 0.12  ## 창이 닫힌 뒤 기꺾 카메라가 이어받길 기다리는 시간

var boss: Enemy
var cam: Camera2D
var _k := 0.0
var _closed := 0.0
var _mid := Vector2.ZERO


static func start(e: Enemy) -> PilsalMidCam:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.camera == null or fb.camera.get_node_or_null(GiantFrame.NODE):
		return null
	SlumpLook.drop(fb.camera)
	var n := fb.camera.get_node_or_null(NODE) as PilsalMidCam
	if n == null:
		n = PilsalMidCam.new()
		n.name = NODE
		n.cam = fb.camera
		fb.camera.add_child(n)
	n.boss = e
	n._closed = 0.0
	return n


const HERO_TALL := 95.0
const BOSS_TALL := 215.0
const LOW := 34.0  ## 위쪽 글·체력 막대만큼 두 몸을 화면 아래로 (px)


## 순수: 카메라 자리 (영웅 발 기준) — 두 몸(머리까지)을 담는 네모의 가운데로 k만큼 부드럽게 (12-24: 발만 보면 대장 머리가 글에 가렸다).
static func at(hero: Vector2, boss_at: Vector2, k: float) -> Vector2:
	var top := minf(hero.y - HERO_TALL, boss_at.y - BOSS_TALL)
	var low := maxf(hero.y, boss_at.y)
	return (Vector2((hero.x + boss_at.x) * 0.5, (top + low) * 0.5 - LOW) - hero) * smoothstep(0.0, 1.0, k)


func _process(delta: float) -> void:
	var live := is_instance_valid(boss) and boss.health != null and not boss.health.is_dead()
	if live and BossPilsalAnswer.answering(boss):
		_closed = 0.0
	else:
		_closed += delta
	var hero := cam.get_parent() as Node2D
	if live and hero:
		_mid = boss.global_position - hero.global_position
	_k = move_toward(_k, 1.0 if _closed <= GRACE else 0.0, delta / EASE)
	cam.position = at(Vector2.ZERO, _mid, _k)
	if _k <= 0.0 and _closed > GRACE:
		cam.position = Vector2.ZERO
		queue_free()


## 기꺾 카메라가 이어받는다: 지금 자리에서 손을 뗀다. 이어받을 것이 있었으면 true.
static func hand_over(c: Camera2D) -> bool:
	var n := c.get_node_or_null(NODE)
	if n == null:
		return false
	c.remove_child(n)
	n.queue_free()
	return true
