class_name BufferMark
extends Sprite2D
## 버퍼 머리 위 붓 표시 (TroopLinkData.marks: 적 id → 북·나팔·방울·징 그림): 살아 있는 동안 늘 떠 있어 '저놈부터'로 읽힌다.
## 울리면 살짝 커지고, 끊기면(쓰러짐·기절) 두 동강 나며 떨어진다. 기절이 풀려 다시 치면 새로 뜬다.
## 자리·크기·위 칸 피하기는 막힘 방패(GuardIcon)와 같은 셈. 판정은 건드리지 않는다 (그림만).

const NAME := &"BufferMark"

var _e: Enemy
var _pulse := 0.0
var _a := 0.0
var _off := Vector2.ZERO
var _broken := false


static func attach(e: Enemy) -> BufferMark:
	var tex: Texture2D = null
	if e and e.data:
		tex = TroopLink.data().marks.get(e.data.id)
	if tex == null or of(e) != null:
		return of(e)
	var m := BufferMark.new()
	m.name = NAME
	m._e = e
	m.texture = tex
	m.z_index = TroopLink.data().mark_z
	e.add_child(m)
	e.killed.connect(snap, CONNECT_ONE_SHOT)
	return m


static func of(e: Enemy) -> BufferMark:
	return e.get_node_or_null(NodePath(NAME)) as BufferMark if e and is_instance_valid(e) else null


## 북이 없는 버퍼(나팔·방울·징): 제 공격을 시작할 때 커진다 (EnemyActions.on_windup).
static func on_windup(e: Enemy) -> void:
	if of(e) and e.get_node_or_null(^"DrumVolley") == null:
		beat(e)


static func beat(e: Enemy) -> void:
	var m := of(e)
	if m:
		m._broken = false
		m._pulse = TroopLink.data().pulse_time


## 끊겨 두 동강 났던 표시를 다시 띄운다 (울리지는 않음).
static func mend(e: Enemy) -> void:
	var m := of(e)
	if m:
		m._broken = false


static func snap(e: Enemy) -> void:
	var m := of(e)
	if m == null or m._broken:
		return
	m._broken = true
	m.visible = false
	m._a = 0.0
	for side in [-1.0, 1.0]:
		var h := Half.new()
		h.setup(m, side)
		e.get_parent().add_child(h)


func is_broken() -> bool:
	return _broken


func _process(delta: float) -> void:
	if _broken or not is_instance_valid(_e):
		return
	var g := GuardIconData.get_default()
	var d := TroopLink.data()
	var hide_it := _e.health.is_dead() or _e.has_meta(EnemyDeathPose.META) or EnemyLeap.is_hidden(_e)
	_a = move_toward(_a, 0.0 if hide_it else 1.0, delta / maxf(g.fade_time, 0.01))
	_pulse = maxf(_pulse - delta, 0.0)
	visible = _a > 0.01
	if not visible:
		return
	var inv := Vector2.ONE / _e.global_scale.abs().max(Vector2(0.01, 0.01))
	var px := g.size_px * d.size_k
	var top := GuardIcon.head_top(_e, g) * d.head_k - d.lift_px - float(d.lifts.get(_e.data.id, 0.0))
	var off := Vector2(0, top - g.gap_px - px * 0.5 - EnemyNameTag.stack(_e))
	var vp := get_viewport()
	var ct := vp.get_canvas_transform() if vp else Transform2D.IDENTITY
	var zoom := ct.get_scale().y
	_off = GuardIcon.hud_nudge(off, top, GuardIcon.half_width(_e, g),
		(ct * (_e.global_position + off)).y - px * 0.5 * zoom, vp.get_visible_rect().size.y if vp else 0.0, zoom, g)
	var k := sin(PI * (1.0 - _pulse / maxf(d.pulse_time, 0.01))) if _pulse > 0.0 else 0.0
	var s := px / maxf(float(texture.get_width()), 1.0) * (1.0 + (d.pulse_scale - 1.0) * k)
	scale = Vector2(s, s) * inv
	position = _off * inv
	modulate.a = g.alpha * _a


## 두 동강 난 한쪽: 벌어지며 돌고 떨어져 사라진다 (북잡이가 지워져도 끝까지).
class Half extends Sprite2D:
	var _t := 0.0
	var _side := 1.0
	var _from := Vector2.ZERO

	func setup(m: BufferMark, side: float) -> void:
		_side = side
		texture = m.texture
		region_enabled = true
		var w := texture.get_width() * 0.5
		region_rect = Rect2(0.0 if side < 0.0 else w, 0.0, w, texture.get_height())
		offset = Vector2(side * w * 0.5, 0.0)
		var d := TroopLink.data()
		var s := GuardIconData.get_default().size_px * d.size_k * d.pulse_scale / maxf(float(texture.get_width()), 1.0)
		scale = Vector2(s, s)
		z_index = m.z_index
		_from = m._e.global_position + m._off
		position = _from

	func _process(delta: float) -> void:
		var d := TroopLink.data()
		_t += delta
		var k := _t / maxf(d.break_time, 0.01)
		if k >= 1.0:
			queue_free()
			return
		global_position = _from + Vector2(_side * d.break_apart * (1.0 - (1.0 - k) * (1.0 - k)), d.break_fall * k * k)
		rotation = _side * k * 1.1
		modulate.a = 1.0 - k * k * k
