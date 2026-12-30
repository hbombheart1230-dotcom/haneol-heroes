class_name LateBand
extends BossMark
## 터진 띠의 움직이는 그림이 아직 안 닿은 영웅 (38, 사용자 12-28 '왜 맞는지 모르게'): 그 자리에서 바로 맞지 않고 그림의 앞머리가 몸에 닿을 때 한 번 맞는다.
## 터지는 순간 맞았을 영웅에게만 놓는다 — 예전에 안 맞던 때는 지금도 안 맞고, 기다리는 사이 걸어 나가거나 내달으면 피한 것이다.
## 예고 길이·띠·피해는 BossMark 그대로. 붉은 띠는 앞머리 앞에만 남는다.

## 앞머리로 마주 걸어온 만큼의 여유 (초).
const SLACK := 0.05

var front: BandFront
var _age := 0.0


## 표시가 터졌다 (BossMark._strike): 그림이 LATE초 넘게 늦게 닿을 영웅이면 기다리는 띠를 놓고 true. 아니면 false (부르는 쪽이 지금 맞힌다).
static func take(m: BossMark) -> bool:
	var p := m.player
	if m._must_hidden or m.get_parent() == null or p == null or not is_instance_valid(p) or p.is_dead() or m._evaded and not FlankWait.back(m):
		return false
	var f := BandFront.of(m)
	if f == null or f.lag(p.global_position, p.body_radius) <= BandFront.LATE or not m.contains(p.global_position):
		return false
	p.bite.dash_out()  # 먼저 누른 내닫기는 터지는 순간 나간다 (MarkLand와 같게)
	if p.is_dashing() or p.is_invulnerable():
		return false
	var n := LateBand.new()
	for k: StringName in [&"data", &"source", &"damage", &"big", &"player", &"dir", &"length", &"_seed"]:
		n.set(k, m.get(k))
	n.front = f
	n._was_inside = true
	n._fire_left = f.total()
	m.get_parent().add_child(n)
	m.get_parent().move_child(n, 0)
	n.global_position = m.global_position
	return true


## 앞머리가 지난 자리는 안전하다.
func contains(p: Vector2) -> bool:
	return super(p) and (struck or front.lag(p, player.body_radius if is_instance_valid(player) else 0.0) > _age)


func _strike() -> void:
	pass


func _physics_process(delta: float) -> void:
	if struck:
		return
	if not is_instance_valid(source) or source.health == null or source.health.is_dead():
		_end()
		return
	_age += delta
	_fire_left = maxf(front.total() - _age, 0.0)
	if _touched(delta):
		_end()
		MarkLand.hurt(self)
		return
	_check_escape()
	TelegraphTop.redraw(self, _top)
	if _fire_left <= 0.0:
		_end()


## 이번 틱에 앞머리가 몸에 닿았나.
func _touched(delta: float) -> bool:
	if player == null or not is_instance_valid(player) or player.is_dead() or not super.contains(player.global_position):
		return false
	var due := front.lag(player.global_position, player.body_radius)
	return due <= _age and due >= _age - delta - SLACK


func _end() -> void:
	struck = true
	queue_free()


## 앞머리가 안 지난 곳만 붉다.
func _paint(c: CanvasItem, fill: bool, rim: bool) -> void:
	if struck:
		return
	var k := front.gone(_age)
	var h := dir * band_len() * 0.5
	var n := dir.orthogonal() * data.band_width * 0.5
	if (1.0 - k) * front.span < 10.0:
		return
	match front.way:
		BandFront.Way.ACROSS:
			var mid := front.axis * front.span * k * 0.5
			TelegraphPaint.band(c, mid - h, mid + h, n * (1.0 - k), 1.0, true, fill, rim)
		BandFront.Way.ALONG:
			var x := front.axis * front.span * 0.5
			TelegraphPaint.band(c, x * (2.0 * k - 1.0), x, front.axis.orthogonal() * front.breadth * 0.5, 1.0, true, fill, rim)
		_:
			TelegraphPaint.band(c, -h, h, n, 1.0, true, fill, rim)
