class_name VineFence
extends Node2D
## 덩굴 울타리 (VineFenceData): 막는 원 몸(물리 5번 층)이 한 줄. 빈틈 하나. duration 뒤 사라지고, 영웅 내닫기가 닿은 토막은 부서진다.
## 제어로 치지 않는다 (가두지 않고 길만 막는다, 빈틈이 늘 있다).

const GROUP := &"vine_fence"

var data: VineFenceData
var player: Player
var _age := 0.0
var _bodies: Array[StaticBody2D] = []


## 우두머리(from)와 영웅 예고 자리(target) 사이, 영웅 쪽에서 stand_off 앞에 선다. 같은 때 울타리는 하나만 (먼저 것을 지운다).
static func raise_between(parent: Node, d: VineFenceData, from: Vector2, target: Vector2, p: Player, gap_index: int = -1) -> VineFence:
	for n in parent.get_tree().get_nodes_in_group(GROUP):
		n.queue_free()
	var dir := (target - from).normalized() if target.distance_squared_to(from) > 1.0 else Vector2.UP
	var f := VineFence.new()
	f.data = d
	f.player = p
	parent.add_child(f)
	parent.move_child(f, 0)
	f.add_to_group(GROUP)
	f.global_position = target - dir * d.stand_off
	var area := (parent as EnemySpawner).walk_area if parent is EnemySpawner else PackedVector2Array()
	f.build(dir.orthogonal(), gap_index if gap_index >= 0 else pick_gap(d, f.global_position, dir.orthogonal(), area, target))
	return f


## 빈틈 자리: 빈틈 가운데가 걸을 수 있는 곳(area) 안인 자리 중 하나를 고른다 (전장 밖 빈틈은 지나갈 수 없다).
## 안에 드는 자리가 없으면 영웅 자리(target)에 가장 가까운 것. area가 비면 모든 자리.
static func pick_gap(d: VineFenceData, center: Vector2, along: Vector2, area: PackedVector2Array, target: Vector2) -> int:
	var inside: Array[int] = []
	var best := 0
	var best_d := INF
	for s in maxi(d.pieces - d.gap_pieces + 1, 1):
		var at := gap_center(d, center, along, s)
		if WalkArea.contains(area, at):
			inside.append(s)
		var dist := at.distance_squared_to(target)
		if dist < best_d:
			best_d = dist
			best = s
	return inside[randi() % inside.size()] if not inside.is_empty() else best


## gap_start칸부터 비울 때 빈틈 가운데 (월드 좌표).
static func gap_center(d: VineFenceData, center: Vector2, along: Vector2, gap_start: int) -> Vector2:
	var span := float(d.pieces) * 2.0 * d.piece_radius
	return center + along * (-span * 0.5 + (float(gap_start) + float(d.gap_pieces) * 0.5) * 2.0 * d.piece_radius)


## 줄 방향 along으로 pieces개. gap_start부터 gap_pieces칸은 비운다.
func build(along: Vector2, gap_start: int) -> void:
	var span := float(data.pieces) * 2.0 * data.piece_radius
	for i in data.pieces:
		if i >= gap_start and i < gap_start + data.gap_pieces:
			continue
		var body := StaticBody2D.new()
		body.collision_layer = Obstacles.LAYER
		body.collision_mask = 0
		body.position = along * (-span * 0.5 + (float(i) + 0.5) * 2.0 * data.piece_radius)
		var shape := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = data.piece_radius
		shape.shape = c
		body.add_child(shape)
		add_child(body)
		_bodies.append(body)


func piece_count() -> int:
	return _bodies.size()


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= data.duration:
		queue_free()
		return
	if is_instance_valid(player) and player.is_dashing():
		for b in _bodies.duplicate():
			if player.global_position.distance_to(b.global_position) < data.piece_radius + player.body_radius + data.break_margin:
				_bodies.erase(b)
				b.queue_free()
	queue_redraw()


func _draw() -> void:
	var k := clampf((data.duration - _age) / maxf(data.fade, 0.001), 0.0, 1.0)
	var st := InkUiStyle.default()
	for b in _bodies:
		if is_instance_valid(b):
			InkPaint.wash(self, b.position, data.piece_radius, Color(data.color, data.alpha * k * st.wash_alpha_mult))
			InkPaint.ring(self, b.position, data.piece_radius, Color(data.color, data.alpha * 1.6 * k * st.ring_alpha_mult))
