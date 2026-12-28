class_name GaleThrust
extends Node2D
## 모였다가 한 번에 치는 바람 (34, 와키자카 광폭 "바람 타고 세 번"의 돌진): 치기 직전 앞과 옆의 바람이 활시위처럼 몸 뒤로 당겨져 뭉치고 (draw_in),
## 치는 순간 띠를 따라 창끝 하나로 꿰뚫고 나가 꼬리부터 풀린다 (loose). 예고 띠 위로는 지나가지 않는다.
## 겉모습만: 판정·때는 건드리지 않고 시뮬(GameTime.clock)에는 없음. 움직임은 셰이더가 나이로 셈한다. 하나에 그리기 하나. 난수는 VfxRng.

const SHADER := preload("res://shaders/gale_thrust.gdshader")
const LIFE := 0.55  ## 친 뒤 다 풀리는 초
const LET_GO := 0.14  ## 당긴 바람이 치는 순간 몸 양옆을 스쳐 앞으로 빨려 나가는 초
const PULLED := 7  ## 당겨지는 바람 줄
const STRANDS := 9  ## 창을 이루는 바람 줄

var _t := 0.0
var _boss: WeakRef  # 당기는 동안 따라다닐 몸 (없으면 이미 친 것)
var _serial := 0
var _strikes := 0
var _fade := 0.0  # 예고가 끊긴 뒤 옅어진 몫
var _mat: ShaderMaterial


## 치기까지 남은 동안 (data.gale_lead초 전부터) 바람을 몸 뒤로 당긴다.
static func draw_in(e: Enemy, k: BossFrenzySkillData) -> GaleThrust:
	var fx := _new(e.get_parent(), k, true)
	if fx == null:
		return null
	fx._boss = weakref(e)
	fx._serial = e.attack.windup_serial
	fx._strikes = e.attack.strikes
	fx._mat.set_shader_parameter("size", Vector2(e.attack.data.length, e.attack.data.width * 0.5))
	fx._mat.set_shader_parameter("lead", maxf(e.attack.strike_left(), 0.05))
	fx._mat.set_shader_parameter("reach", k.gale_reach)
	fx._fill(PULLED, [24])
	fx._follow(0.0)
	return fx


## 친 순간: 몸에서 띠 끝까지 한 줄기.
static func loose(parent: Node, k: BossFrenzySkillData, from: Vector2, aim: Vector2, length: float, width: float) -> GaleThrust:
	var fx := _new(parent, k, false)
	if fx == null:
		return null
	fx._t = 0.03  # 맞는 틀에 이미 앞끝이 뻗어 있다
	fx.global_position = from
	fx.rotation = aim.angle()
	fx._mat.set_shader_parameter("size", Vector2(length, width * 0.5))
	fx._mat.set_shader_parameter("t", fx._t)
	fx._fill(STRANDS, [20, 1, 1])
	return fx


static func _new(parent: Node, k: BossFrenzySkillData, pull: bool) -> GaleThrust:
	if parent == null or k == null or k.gale == null or GameTime.clock.is_valid():
		return null
	var fx := GaleThrust.new()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("tone_tex", k.gale)
	m.set_shader_parameter("pull", pull)
	fx._mat = m
	var at := SoilWake.slot(parent, GaleThrust)
	parent.add_child(fx)
	parent.move_child(fx, at)
	return fx


## 줄마다 INSTANCE_CUSTOM = (가운데에서 벗어난 몫 -1..1, 늦음, 씨, 굵기 몫). 굵은 가운데가 먼저, 가는 바깥이 위에.
func _fill(many: int, parts: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = StrikeField.strips(parts)
	mm.instance_count = many
	for i in many:
		var off := float(i) / (many - 1) * (1.0 if i % 2 == 0 else -1.0)
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		mm.set_instance_custom_data(i, Color(off, VfxRng.f(), VfxRng.f(), VfxRng.f()))
	var n := MultiMeshInstance2D.new()
	n.multimesh = mm
	n.material = _mat
	RenderingServer.canvas_item_set_custom_rect(n.get_canvas_item(), true, Rect2(-2000, -2000, 4000, 4000))
	add_child(n)


## 예열: 당김과 창은 같은 셰이더, 창 한 번이면 된다.
static func warm(parent: Node) -> void:
	var k := BossFrenzySkillData.new()
	k.gale = GradientTexture1D.new()
	k.gale.gradient = Gradient.new()
	var fx := loose(parent, k, Vector2.ZERO, Vector2.RIGHT, 80.0, 40.0)
	if fx:
		fx.set_process(false)
		fx._mat.set_shader_parameter("t", 0.12)


func _process(delta: float) -> void:
	if _boss:
		_follow(delta)
	else:
		_t += delta
	_mat.set_shader_parameter("t", _t)
	if _t >= (LET_GO if _boss else LIFE) or _fade >= 1.0:
		queue_free()


## 당기는 동안: 몸을 따라다니며 치기까지 남은 초를 센다. 치면 앞으로 놓이고, 예고가 끊기면 놓이지 않고 그 자리에서 옅어진다.
func _follow(delta: float) -> void:
	var e := _boss.get_ref() as Enemy
	var a := e.attack if e else null
	if a and a.state == EnemyAttack.State.WINDUP and a.windup_serial == _serial and _t <= 0.0:
		_t = minf(-a.strike_left(), 0.0)
		global_position = e.global_position
		rotation = a.aim_dir.angle()
	elif _t > 0.0 or (a and a.strikes != _strikes):
		_t = maxf(_t, 0.0) + delta
	else:
		_fade += delta / LET_GO
		_mat.set_shader_parameter("fade", clampf(_fade, 0.0, 1.0))
