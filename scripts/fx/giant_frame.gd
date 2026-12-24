class_name GiantFrame
extends Node
## 거인 화면 맞추기 (GiantFrameData, 12-17 사용자 승인): 카메라 밑에 붙어 매 프레임 거인과의 거리로 맞춤 정도 k(0~1)를
## ease_time 동안 부드럽게 올리고 내린다. k만큼 zoom을 물리고(쉬는 배율 = base_zoom 메타, 다른 당김 연출이 돌아올 기준도 같이)
## 카메라 자리를 거인 쪽으로 당긴다. 다른 연출의 zoom 트윈(zoom_tween 메타)이 도는 동안은 zoom을 건드리지 않는다.
## 우두머리가 쓰러지거나 사라지면 원래 화면으로 돌아온 뒤 스스로 빠진다.

const NODE := "GiantFrame"

var data: GiantFrameData
var cam: Camera2D
var player: Node2D
var boss: Enemy
var k: float = 0.0
var _rest: Vector2 = Vector2.ONE


## 거인인가 (자료 ids, 또는 거인 변신이 시작됨).
static func is_giant(e: Enemy, d: GiantFrameData) -> bool:
	if e == null or not is_instance_valid(e) or e.data == null or d == null:
		return false
	return d.ids.has(e.data.id) or GiantForm.on(e)


## BossStaging이 우두머리를 붙일 때. 게임 장면에서만 (시뮬·카메라 없으면 안 함). 거인이 아니어도 붙여 둔다 (모용희는 나중에 변신).
static func attach(e: Enemy) -> GiantFrame:
	var d := GiantFrameData.get_default()
	var fb := Feedback.instance
	if d == null or GameTime.clock.is_valid() or fb == null or fb.camera == null:
		return null
	if (not d.ids.has(e.data.id) and GiantForm.data_of(e) == null) or FoeHunt.on():  # 적장 사냥은 큰 대장을 줄여 섞는다: 화면 넓히기 없음
		return null
	var old := fb.camera.get_node_or_null(NODE) as GiantFrame
	if old:
		old.boss = e
		return old
	var g := GiantFrame.new()
	g.name = NODE
	g.data = d
	g.cam = fb.camera
	g.player = fb.camera.get_parent() as Node2D
	g.boss = e
	g._rest = fb.camera.get_meta(&"base_zoom", fb.camera.zoom)
	fb.camera.add_child(g)
	return g


## 맞춤 목표 0/1 (순수): 거인이 살아 있고 near_px 안.
static func want(giant: bool, alive: bool, dist: float, d: GiantFrameData) -> float:
	return 1.0 if giant and alive and dist <= d.near_px else 0.0


## k를 목표로 (순수): ease_time에 95% (지수 따라가기).
static func step(k0: float, target: float, delta: float, d: GiantFrameData) -> float:
	var rate := 3.0 / maxf(d.ease_time, 0.01)
	return lerpf(k0, target, 1.0 - exp(-rate * delta))


## k일 때 쉬는 배율 (순수).
static func zoom_for(rest: Vector2, k0: float, d: GiantFrameData) -> Vector2:
	return rest / (1.0 + d.zoom_out * k0)


## k일 때 카메라 당김 (순수, 카메라 지역 좌표 = 영웅 기준).
static func pull_for(from: Vector2, to: Vector2, k0: float, d: GiantFrameData) -> Vector2:
	return ((to - from) * d.bias).limit_length(d.bias_max) * k0


func _process(delta: float) -> void:
	if not is_instance_valid(cam) or not is_instance_valid(player):
		return
	var has_boss := is_instance_valid(boss)  # 풀린 우두머리를 형 있는 인자로 넘기지 않게 (출시 엔진 SIGSEGV, test_freed_cast)
	if not has_boss:
		boss = null
	var live := has_boss and boss.health != null and not boss.health.is_dead()
	var dist := boss.global_position.distance_to(player.global_position) if has_boss else INF
	k = step(k, want(has_boss and is_giant(boss, data), live, dist, data), delta, data)
	var z := zoom_for(_rest, k, data)
	cam.set_meta(&"base_zoom", z)
	var tw: Tween = cam.get_meta(&"zoom_tween") if cam.has_meta(&"zoom_tween") else null
	if tw == null or not tw.is_valid() or not tw.is_running():
		cam.zoom = z
	cam.position = pull_for(player.global_position, boss.global_position, k, data) if has_boss else cam.position * (1.0 - k)
	if not live and k < 0.01:
		cam.position = Vector2.ZERO
		cam.set_meta(&"base_zoom", _rest)
		if tw == null or not tw.is_valid() or not tw.is_running():
			cam.zoom = _rest
		queue_free()
