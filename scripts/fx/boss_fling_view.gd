class_name BossFlingView
extends Node2D
## 오이당 배 튕기기 그림 (BossFling, 27): 예고 동안 제 배가 꿀렁꿀렁 부풀고 (3D 몸의 살을 공처럼 밂, Live3DBelly — 부푼 만큼이 곧 남은 때),
## 치는 순간 출렁 튕기며 겨눈 쪽으로 바람 줄기가 뻗는다. 튕긴 영웅 쪽 줄기는 날아간 데까지. 고리도 덧그린 공도 없다.
## 바람은 셰이더 하나, 꼭짓점은 처음 한 번, 틀마다 값만. 몸 전체의 출렁임은 body() (EnemySprite.pose).

const BODY := &"boss_fling_body"  # 우두머리 meta: 친 때 (-1 = 부푸는 중)
const GUST := preload("res://shaders/belly_gust.gdshader")
const LIFE := 0.8
const FLASH_DIM := 0.66  ## 치기 직전 번쩍일 때 배 밝기 (몸 번쩍임 1.6배를 거의 되돌림)
const PUFF := 1.0

var boss: WeakRef
var _serial := 0
var _hit := -1.0
var _t := 0.0
var _r := 400.0
var _half := 1.0
var _aim := Vector2.DOWN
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
	v._gust = _quad(v, b.palette.material(GUST), v._r + BossDebuffData.at(b.fling_px, e.difficulty_mode) + 30.0)
	host.add_child(v)
	v.global_position = e.global_position
	v._gust.visible = false
	v._gust.z_as_relative = false
	v._gust.z_index = 6
	e.set_meta(BODY, -1.0)
	EnemySprite.show_pose(e, &"idle", e.attack.windup_left() + LIFE)  # 배를 내밀고 마주 선다 (휘두르는 동작은 몸을 돌려 배가 안 보였다)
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
	var from := p.global_position.distance_to(global_position)
	(_gust.material as ShaderMaterial).set_shader_parameter("hero", Vector2(way.angle(), from + px))
	if Feedback.instance:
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
	var rig := EnemySprite3D.rig_of(e) if e else null
	var telling := e != null and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_serial == _serial
	if e == null or (_hit < 0.0 and not telling and _t > 0.05) or (_hit >= 0.0 and _t - _hit > LIFE):
		queue_free()
		return
	global_position = e.global_position
	if rig:
		if not BossBreak.broken(e) and not e.is_stunned():
			rig.play_body("idle", false, 0.0, 0.0)  # 숨 쉬는 동작이 몸을 돌리지 않게: 마주 선 채 배만 움직인다
		var lit := _hit < 0.0 and e.attack.is_flashing(TellShowData.get_default().flash_time_for(e.difficulty_level, Enemy.ai_data().strike_flash_time))
		rig.set_puff(PUFF * swell(e.attack.windup_ratio() if _hit < 0.0 else 1.0, _t - _hit if _hit >= 0.0 else -1.0), FLASH_DIM if lit else 1.0)
	if _hit >= 0.0:
		(_gust.material as ShaderMaterial).set_shader_parameter("t", _t - _hit)


func _exit_tree() -> void:
	var e := boss.get_ref() as Enemy if boss else null
	if e and (MetaRef.live(e, BossDebuff.VIEW) == self or MetaRef.live(e, BossDebuff.VIEW) == null):  # 새 예고가 이미 제 그림을 걸었으면 그대로
		e.remove_meta(BODY)
		var rig := EnemySprite3D.rig_of(e)
		if rig:
			rig.set_puff(0.0)


## 순수: 배 크기 0~1.3 — 예고 k 동안 세 번 꿀렁이며 커지고, 친 뒤 since초엔 확 튀어나왔다가 두 번 출렁이며 꺼진다 (끊기지 않게 한 곡선).
static func swell(k: float, since: float) -> float:
	if since >= 0.0:
		if since < 0.07:
			return 1.0 + 0.28 * sin(since / 0.07 * PI * 0.5)
		var u := since - 0.07
		return 1.28 * exp(-5.0 * u) * (0.66 + 0.34 * cos(u * 21.0)) * (1.0 - smoothstep(0.45, 0.7, u))
	var step := k * 3.0
	return clampf((floorf(step) + smoothstep(0.0, 0.55, fposmod(step, 1.0))) / 3.0, 0.0, 1.0) + 0.05 * sin(k * 40.0) * k


## 몸 그림: [기울기, 가로 배, 세로 배] — 부풀며 옆으로 퍼지고, 튕기면 출렁인다.
static func body(e: Enemy) -> Vector3:
	var at := float(e.get_meta(BODY))
	if at < 0.0:
		var s := swell(e.attack.windup_ratio(), -1.0) if e.attack else 0.0
		return Vector3(0.0, 1.0 + 0.05 * s, 1.0 + 0.03 * s)
	var t := maxf(EnemyAttack.now_sec() - at, 0.0)
	var q := exp(-7.0 * t) * cos(t * 25.0)
	return Vector3(0.03 * sin(t * 25.0) * exp(-6.0 * t), 1.0 + 0.12 * q, 1.0 - 0.1 * q)
