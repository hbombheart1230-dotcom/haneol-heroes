class_name BossFlingView
extends Node2D
## 오이당 배 튕기기 그림 (BossFling, 27): 예고 동안 청개구리 울음주머니처럼 희멀건 배가 꿀렁꿀렁 부풀고 (부푼 만큼이 곧 남은 때),
## 치는 순간 출렁 튕기며 겨눈 쪽으로 바람 줄기가 뻗는다. 튕긴 영웅 뒤로 길 한 획. 고리는 안 그린다.
## 셰이더 둘 (배 · 바람), 꼭짓점은 처음 한 번, 틀마다 값만. 몸이 부풀고 튕기는 것은 body() (EnemySprite.pose).

const BODY := &"boss_fling_body"  # 우두머리 meta: 친 때 (-1 = 부푸는 중)
const SAC := preload("res://shaders/frog_belly.gdshader")
const GUST := preload("res://shaders/belly_gust.gdshader")
const TRAIL := preload("res://data/vfx/element/oidang_fling_trail.tres")
const BELLY := Vector2(0, -118)  ## 배 가운데 (대장 발에서)
const SAC_R := 118.0
const LIFE := 0.5

var boss: WeakRef
var _serial := 0
var _hit := -1.0
var _t := 0.0
var _r := 400.0
var _half := 1.0
var _aim := Vector2.DOWN
var _sac: Node2D
var _gust: Node2D


static func make(e: Enemy) -> BossFlingView:
	var host := e.get_parent()
	var b := e.attack.data.debuff
	if host == null or b.palette == null:
		return null
	var v := BossFlingView.new()
	v.boss = weakref(e)
	v._serial = e.attack.windup_serial
	v._r = e.attack.data.radius
	v._half = deg_to_rad(e.attack.data.angle_degrees) * 0.5
	v._gust = _quad(v, b.palette.material(GUST), v._r + 30.0)
	v._sac = _quad(v, b.palette.material(SAC), SAC_R * 1.5)
	host.add_child(v)
	v.global_position = e.global_position
	v._gust.visible = false
	v._gust.z_as_relative = false
	v._gust.z_index = 6
	v._sac.position = BELLY
	e.set_meta(BODY, -1.0)
	return v


static func _quad(v: Node2D, m: ShaderMaterial, h: float) -> Node2D:
	var n := Node2D.new()
	n.material = m
	n.draw.connect(func() -> void:
		var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
		n.draw_polygon(q, PackedColorArray([Color.WHITE]), q, InkNoise.texture()))
	v.add_child(n)
	return n


## 튕겼다: 영웅이 맞았으면 뒤로 길 한 획.
func strike(p: Player, way: Vector2, px: float) -> void:
	_burst()
	if Feedback.instance and p:
		ElementStrokeFx.band(get_parent(), TRAIL, p.global_position, way, px * 0.8, 84.0)
		Feedback.instance.add_trauma(0.5, way)


func miss(_at: Vector2) -> void:
	_burst()


func land(_broken: bool) -> void:
	pass


func _burst() -> void:
	var e := boss.get_ref() as Enemy
	if e == null or _hit >= 0.0:
		return
	_hit = _t
	_aim = e.attack.aim_dir
	e.set_meta(BODY, EnemyAttack.now_sec())
	_gust.visible = true
	(_gust.material as ShaderMaterial).set_shader_parameter("aim", _aim.angle())
	(_gust.material as ShaderMaterial).set_shader_parameter("half_a", _half)
	(_gust.material as ShaderMaterial).set_shader_parameter("reach", _r)
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_buk", 0.0, 0.62)
		fb.play(&"mat_water", 0.0, 0.7)
		fb.add_trauma(0.35, _aim)


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy
	var telling := e != null and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_serial == _serial
	if e == null or (_hit < 0.0 and not telling and _t > 0.05) or (_hit >= 0.0 and _t - _hit > LIFE):
		queue_free()
		return
	global_position = e.global_position
	if _hit < 0.0:
		_aim = e.attack.aim_dir
	var face := _aim if _aim.length_squared() > 0.01 else Vector2.DOWN
	_sac.position = BELLY + Vector2(face.x * 46.0, 14.0 * face.y)
	_sac.z_as_relative = false
	_sac.z_index = e.z_index + (1 if face.y > -0.35 else -1)  # 등을 보이면 몸 뒤에서 비어져 나온다
	var m := _sac.material as ShaderMaterial
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("size", SAC_R * swell(e.attack.windup_ratio() if _hit < 0.0 else 1.0, _t - _hit if _hit >= 0.0 else -1.0))
	m.set_shader_parameter("fade", 1.0 if _hit < 0.0 else 1.0 - smoothstep(0.16, 0.34, _t - _hit))
	if _hit >= 0.0:
		(_gust.material as ShaderMaterial).set_shader_parameter("t", _t - _hit)


func _exit_tree() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e:
		e.remove_meta(BODY)


## 순수: 배 크기 0~1.3 — 예고 k 동안 세 번 꿀렁이며 커지고, 친 뒤 since초엔 확 튀어나왔다 꺼진다.
static func swell(k: float, since: float) -> float:
	if since >= 0.0:
		return 1.0 + 0.32 * sin(minf(since / 0.12, 1.0) * PI) - 0.75 * smoothstep(0.1, 0.32, since)
	var step := k * 3.0
	return clampf((floorf(step) + smoothstep(0.0, 0.55, fposmod(step, 1.0))) / 3.0, 0.0, 1.0) + 0.05 * sin(k * 40.0) * k


## 몸 그림: [기울기, 가로 배, 세로 배] — 부풀며 옆으로 퍼지고, 튕기면 출렁인다.
static func body(e: Enemy) -> Vector3:
	var at := float(e.get_meta(BODY))
	if at < 0.0:
		var s := swell(e.attack.windup_ratio(), -1.0) if e.attack else 0.0
		return Vector3(0.0, 1.0 + 0.2 * s, 1.0 + 0.08 * s)
	var t := maxf(EnemyAttack.now_sec() - at, 0.0)
	var q := exp(-7.0 * t) * cos(t * 25.0)
	return Vector3(0.03 * sin(t * 25.0) * exp(-6.0 * t), 1.0 + 0.2 * q, 1.0 - 0.13 * q)
