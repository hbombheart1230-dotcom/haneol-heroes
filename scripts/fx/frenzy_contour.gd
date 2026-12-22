class_name FrenzyContour
extends Node2D
## 광폭 기운 (FrenzyContourData): 지금 틀의 몸 그림(3D 화면) 윤곽에서 마른 붓결이 자라 오른다. 획을 따로 띄우지 않고
## 몸 그림을 바탕으로 셰이더 하나(frenzy_contour.gdshader)가 그리니 늘 몸에 붙어 있다 — 그리기 호출 1.
## 가만히 있으면 위로, 움직이면 뒤로 끌리고, 치기 직전 몸에 붙었다가 치는 순간 길어진다.
## 몸 스프라이트의 자식이고 몸 뒤에 그린다. 3D 몸이 아니거나 시뮬(GameTime.clock)이면 붙지 않는다.

const NAME := "FrenzyContour"
const SHADER := preload("res://shaders/frenzy_contour.gdshader")

var enemy: Enemy
var data: FrenzyContourData
var _mat: ShaderMaterial
var _clock := 0.0
var _lag := Vector2.ZERO
var _was := Vector2.ZERO
var _grow := 0.0
var _burst := 0.0
var _strikes := 0
var _tex: Texture2D
var _drawn := Vector2.ZERO


static func attach(e: Enemy, d: FrenzyContourData) -> FrenzyContour:
	if e == null or d == null or GameTime.clock.is_valid() or e.sprite == null or EnemySprite3D.rig_of(e) == null:
		return null
	var n := FrenzyContour.new()
	n.name = NAME
	n.enemy = e
	n.data = d
	n._was = e.global_position
	n._strikes = e.attack.strikes if e.attack else 0
	n.show_behind_parent = true
	n._mat = material_for(d)
	n.material = n._mat
	e.sprite.add_child(n)
	return n


static func material_for(d: FrenzyContourData) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("rise", d.rise)
	m.set_shader_parameter("low_share", d.low_share)
	m.set_shader_parameter("ink", d.ink)
	m.set_shader_parameter("ember", d.ember)
	m.set_shader_parameter("grain", d.grain)
	m.set_shader_parameter("flow", d.flow)
	m.set_shader_parameter("sway", d.sway)
	return m


func _process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		visible = false
		return
	var a := enemy.attack
	var near := a != null and a.state == EnemyAttack.State.WINDUP and a.windup_left() <= data.gather
	var hit := a != null and a.strikes > _strikes
	_strikes = a.strikes if a else 0
	var moved := enemy.global_position - _was
	_was = enemy.global_position
	if moved.length() > 120.0:  # 순간 이동·판 되돌림
		moved = Vector2.ZERO
	step(delta, moved / maxf(delta, 0.001), near, hit)
	_mat.set_shader_parameter("seconds", _clock)
	_mat.set_shader_parameter("grow", length_now())
	_mat.set_shader_parameter("drag", _lag)
	var t := _frame()
	var s := enemy.sprite.scale
	if t != _tex or s != _drawn:
		_tex = t
		_drawn = s
		if t:
			_mat.set_shader_parameter("uv_px", Vector2.ONE / (t.get_size() * s.abs().max(Vector2(0.001, 0.001))))
		queue_redraw()


## 한 걸음: 끌림은 빠르기를 부드럽게 따라가고, 모일 때 짧아지고, 친 순간 길어졌다 돌아온다.
func step(delta: float, vel: Vector2, near: bool, hit: bool) -> void:
	_clock += delta
	_lag = _lag.lerp((-vel * data.drag).limit_length(data.drag_max), 1.0 - exp(-delta * data.drag_ease))
	_grow = lerpf(_grow, data.gather_to if near else 1.0, 1.0 - exp(-delta * (16.0 if near else 6.0)))
	_burst = maxf(_burst - delta / data.release_time, 0.0)
	if hit:
		_burst = 1.0
		_grow = 1.0


## 지금 길이 몫 (1 = 보통).
func length_now() -> float:
	return _grow * lerpf(1.0, data.release, _burst * _burst)


func _frame() -> Texture2D:
	var s := enemy.sprite
	return s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames and s.sprite_frames.has_animation(s.animation) else null


## 몸 그림 칸보다 둘레를 넓혀 그린다 (칸 밖 UV는 셰이더가 빈 자리로 읽는다).
func _draw() -> void:
	if _tex == null:
		return
	var s := enemy.sprite
	var size := _tex.get_size()
	var at := s.offset - (size * 0.5 if s.centered else Vector2.ZERO)
	var pad := Vector2.ONE * maxf(data.rise.y * data.release, data.drag_max * 1.4) / s.scale.abs().max(Vector2(0.001, 0.001))
	var r := Rect2(at, size).grow_individual(pad.x, pad.y, pad.x, pad.y)
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var uv := PackedVector2Array()
	for q in p:
		var u := (q - at) / size
		uv.append(Vector2(1.0 - u.x, u.y) if s.flip_h else u)
	draw_polygon(p, PackedColorArray([Color.WHITE]), uv, _tex)
