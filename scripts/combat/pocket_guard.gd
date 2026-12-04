class_name PocketGuard
extends RefCounted
## 주머니 지킴 (2026-12-04 한산 짐 상자 너머 총수, 사용자 폰 14.1 물결 2): 생성기마다 하나 (EnemySpawner.pockets).
## 영웅이 못 닿는 주머니(ReachField)에 적이 나오지 않게 옮기고, 주머니·화면 밖에서는 쏘지 못하게 한다.
## 갇힘 풀기(EnemyUnstick)는 '다가가려는데 못 감'만 세서, 제자리에서 쏘는 사수·대형은 주머니에 남았다.
## 주머니가 아니어도 영웅까지 막는 원에 가린 자리에서는 쏘지 않는다 (clear_line).
## 막는 원(Obstacles.version)이나 걸을 곳(walk_area, 구역 넘기)이 바뀌면 다시 만든다. 난수를 쓰지 않는다.

var spawner: EnemySpawner
## 막는 원 (StageApply가 넣는다). 없으면 주머니 검사 없음.
var obstacles: Obstacles
var _field: ReachField
var _version: int = -1
var _area_version: int = -1


func _init(sp: EnemySpawner) -> void:
	spawner = sp


## 지금 막는 원·걸을 곳의 칸 지도 (없으면 null).
func field() -> ReachField:
	if obstacles == null or not is_instance_valid(obstacles) or spawner == null:
		return null
	if _field == null or _version != obstacles.version or _area_version != spawner.walk_area_version:  # 수만 견줌 (적마다 매 틱 불림)
		_version = obstacles.version
		_area_version = spawner.walk_area_version
		_field = ReachField.build(obstacles.circles, spawner.walk_area.duplicate(), spawner.arena_rect, Enemy.ai_data().pocket_hero_r)
	return _field


func in_pocket(p: Vector2) -> bool:
	var f := field()
	return f != null and f.in_pocket(p)


## 주머니면 가장 가까운 영웅이 다니는 곳으로 (아니면 그대로).
func out(p: Vector2) -> Vector2:
	var f := field()
	return f.out_of_pocket(p) if f else p


## 여기서 쏴도 되는지: 주머니가 아니고, 영웅까지 막는 원에 가리지 않고, 화면 안 (보이는 가장자리 밖 shot_screen_margin px까지, 음수 = 화면 검사 끔).
func can_shoot(p: Vector2) -> bool:
	if in_pocket(p):
		return false
	var hero := MetaRef.valid(spawner.target if spawner else null) as Node2D
	if hero and not clear_line(p, hero.global_position):
		return false
	var margin := Enemy.ai_data().shot_screen_margin
	if margin < 0.0 or spawner == null or not spawner.is_inside_tree():
		return true
	var half := spawner.view_half()
	var cam := spawner.get_viewport().get_camera_2d()
	if half == Vector2.INF or cam == null:
		return true
	var d := p - cam.get_screen_center_position()
	return absf(d.x) <= half.x + margin and absf(d.y) <= half.y + margin


## EnemyAttack.shot_gate (Enemy가 bind로 건다): 우두머리·중간 우두머리는 따로 (BossStaging이 화면 안을 맞춘다).
static func shot_ok(p: Vector2, e: Enemy) -> bool:
	if not is_instance_valid(e) or CritterSwat.is_boss_tier(e):
		return true
	var sp := e.get_parent() as EnemySpawner
	return sp == null or sp.pockets.can_shoot(p)


## a→b 선이 막는 원(반지름 × shot_cover_frac 안)을 지나지 않는지. 원이 없으면 true.
## 한산 짐 상자 너머 총수: 영웅은 비집고 들어갈 수 있는 컵이라 '못 닿는 곳'은 아니었고, 화살이 궤짝 위로 지나갔다.
func clear_line(a: Vector2, b: Vector2) -> bool:
	if obstacles == null or not is_instance_valid(obstacles):
		return true
	var k := Enemy.ai_data().shot_cover_frac
	var lo := a.min(b)
	var hi := a.max(b)
	for c in obstacles.circles:
		var r := c.z * k
		if c.x + r < lo.x or c.x - r > hi.x or c.y + r < lo.y or c.y - r > hi.y:  # 선분을 싼 네모에서 r 넘게 떨어지면 닿을 수 없다 (같은 답, 사수마다 매 틱이라)
			continue
		var o := Vector2(c.x, c.y)
		if Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < r:
			return false
	return true

