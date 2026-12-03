class_name StuckBlade
extends Node2D
## 바닥에 꽂힌 칼 (명량 쌍칼 무사 '꽂힌 칼 터뜨리기'): 빗나간 탄(EnemyAttackData.stick_on_miss)이 쏠 때 영웅이 있던 자리에 꽂혀 먹빛으로 남는다.
## 주인의 이어치기 marks(BossMarkData.Place.STUCK)가 예고를 시작하면 arm()이 자리를 넘기고, 예고가 끝날 무렵 사라진다 (터지는 건 BossMark).
## 예고가 아니라 빨강을 쓰지 않는다. 주인이 죽거나 오래(life) 안 터지면 사라진다.

const GROUP := &"stuck_blades"
## 터지지 않고 남는 최대 초.
const LIFE := 4.0

var source: Enemy
var dir: Vector2 = Vector2.RIGHT
var _left: float = LIFE
var _armed: bool = false


## 빗나간 탄이 꽂힌다. source가 없으면(쏜 적이 먼저 쓰러짐) 꽂지 않는다.
static func plant(source: Enemy, at: Vector2, p_dir: Vector2, parent: Node) -> StuckBlade:
	if source == null or parent == null:
		return null
	var b := StuckBlade.new()
	b.source = source
	b.dir = p_dir if p_dir.length_squared() > 0.01 else Vector2.RIGHT
	b.position = at if not (parent is Node2D) else (parent as Node2D).to_local(at)
	b.z_index = -1  # 적 몸 아래
	b.add_to_group(GROUP)
	parent.add_child(b)
	return b


## 이 적이 꽂아 둔 칼 자리들 (아직 안 쓴 것). 넘긴 칼은 windup초 뒤 사라진다 (그 자리에서 BossMark가 터진다).
static func arm(e: Enemy, windup: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if e == null or not e.is_inside_tree():
		return out
	for n in e.get_tree().get_nodes_in_group(GROUP):
		var b := n as StuckBlade
		if b and not b._armed and b.source == e and not b.is_queued_for_deletion():
			b._armed = true
			b._left = maxf(windup, 0.05)
			out.append(b.global_position)
	return out


## 시험용: 이 적이 꽂아 둔 (안 쓴) 칼 수.
static func count_of(e: Enemy) -> int:
	if e == null or not e.is_inside_tree():
		return 0
	var n := 0
	for c in e.get_tree().get_nodes_in_group(GROUP):
		var b := c as StuckBlade
		if b and b.source == e and not b._armed and not b.is_queued_for_deletion():
			n += 1
	return n


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(source) or source.health.is_dead():
		queue_free()


## 비스듬히 꽂힌 칼 한 자루: 화살 붓 그림을 짧게, 먹빛으로 (붓 그림만, 기본 도형 금지 12-02).
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, dir.angle(), Vector2(0.6, 0.8))
	draw_texture_rect(InkPaint.ARROW, Rect2(-96.0, -15.0, 120.0, 30.0), false, Color(0.12, 0.1, 0.1, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
