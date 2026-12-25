class_name OffscreenShotCue
extends Control
## 화면 밖 쏘기 예고 (사용자 12-07 "1·2물결에 저 위에서 뜬금없이 죽는 것" — 졸병 조사: 화면 밖 궁수가 모르게 맞은 피해 1위 까닭 중 하나):
## 화면 밖 적이 화살·탄을 겨누거나 근접 예고가 영웅에 닿는 동안 그쪽 화면 가장자리에 붓 쐐기 하나. 예고라서 예고 색(인주)을 쓰고 먹 테를 두른다.
## 차오름(windup_ratio)에 따라 짙어지고 커진다. 그림만 (판정·시간 그대로). 쏘는 적이 없으면 다시 그리지 않는다.

## 가장자리에서 안쪽으로 들인 거리 (화면 px).
const INSET := 34.0
const SIZE := Vector2(64, 58)
## 이보다 먼 쏘기는 안 보인다 (영웅에서 세계 px — 화살이 닿는 거리 밖은 위험이 아니다).
const REACH := 900.0

var player: Node2D
var _marks: Array = []  # [화면 자리, 각도, 차오름]
var _was := false


static func attach(hud: Control, p: Node2D) -> OffscreenShotCue:
	var c := OffscreenShotCue.new()
	c.name = "OffscreenShotCue"
	c.player = p
	hud.add_child(c)
	return c


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)


func _process(_delta: float) -> void:
	_marks = marks()
	if not _marks.is_empty() or _was:
		queue_redraw()
	_was = not _marks.is_empty()


## 지금 그릴 쐐기들.
func marks() -> Array:
	var out: Array = []
	if not is_instance_valid(player) or not is_inside_tree():
		return out
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	var screen := Rect2(Vector2.ZERO, vp)
	var xf := get_viewport().get_canvas_transform()
	var hero := xf * player.global_position
	for o in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if not due(e, player.global_position):
			continue
		var at := xf * e.global_position
		if screen.has_point(at):
			continue
		out.append([edge_point(hero, at, screen.grow(-INSET)), (at - hero).angle(), e.attack.windup_ratio()])
	return out


## 화면 밖이면 알려야 하는 적인가 (화면 안팎은 부르는 쪽이 본다). 근접은 지금 영웅이 맞을 자리에 서 있을 때만 (예고를 연 뒤 화면이 비켜난 돌진 등, 12-25).
static func due(e: Enemy, hero: Vector2) -> bool:
	if e == null or not is_instance_valid(e) or e.attack == null or e.attack.data == null:
		return false
	var a := e.attack
	return a.state == EnemyAttack.State.WINDUP and (a.is_shoot() or (a.data.damage > 0 and a.contains(hero))) \
			and e.global_position.distance_to(hero) <= REACH


## hero에서 to 쪽으로 가다 r 가장자리에 닿는 자리.
static func edge_point(hero: Vector2, to: Vector2, r: Rect2) -> Vector2:
	var d := to - hero
	if d.length_squared() < 0.01:
		return hero
	var t := INF
	if d.x > 0.0:
		t = minf(t, (r.end.x - hero.x) / d.x)
	elif d.x < 0.0:
		t = minf(t, (r.position.x - hero.x) / d.x)
	if d.y > 0.0:
		t = minf(t, (r.end.y - hero.y) / d.y)
	elif d.y < 0.0:
		t = minf(t, (r.position.y - hero.y) / d.y)
	return (hero + d * clampf(t, 0.0, 1.0)).clamp(r.position, r.end)


func _draw() -> void:
	var fill := TelegraphStyleData.default().fill_color()
	for m in _marks:
		var k: float = m[2]
		var s := SIZE * (0.8 + 0.4 * k)
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, m[0], m[1], s * 1.3, Color(Ink.INK, 0.85))  # 먹 테
		InkPaint.stamp(self, InkPaint.ARROW_HEAD, m[0], m[1], s, Color(fill, 0.55 + 0.45 * k))
