class_name PushStrokeFx
extends Node2D
## 밀어내는 찌르기 (30, PushStrokeData): 둥근 앞날 하나가 띠를 따라 앞으로 밀고 나가고 뒤로 붓결이 끌린다. 멎으면 몸 쪽부터 마른다.
## 네모 한 장 + 셰이더 = 그리기 한 번, 몸 아래. 판정·때는 그대로 (자리와 폭을 읽기만).

const SHADER := preload("res://shaders/push_stroke.gdshader")
const OUT_PX := 5.0  # 앞날 바깥 먹 한 올이 들어갈 자리

var data: PushStrokeData
var _len := 100.0
var _w := 60.0
var _t := 0.0


## 치는 순간 (EnemyAttackFx.strike): 미는 찌르기이고 그 대장에 자료가 있으면 이것만 긋고 true.
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	var s := e.data.attack_fx.element if e.data and e.data.attack_fx else null  # 제 원소만: 무대 원소를 빌려 쓰는 중장·졸병에게는 안 번지게
	var f := Feedback.instance
	if s == null or s.push == null or not pushes(d) or e.attack == null or f == null or f.fx == null:
		return false
	var ax := d.long_axis(e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position, e.attack.aim_dir)
	return play(f.fx, s.push, ax[0], ax[1], float(ax[2]), FxWeightData.tier_of(e, d)) != null


## 앞으로 미는 띠인가 (가로로 쓰는 띠는 베기).
static func pushes(d: EnemyAttackData) -> bool:
	return d != null and d.kind == EnemyAttackData.Kind.THRUST and d.push_distance > 0.0 and not d.swept()


static func play(parent: Node, d: PushStrokeData, from: Vector2, to: Vector2, width: float, tier: int = 0) -> PushStrokeFx:
	if parent == null or d == null or d.palette == null or from.distance_to(to) <= 1.0:
		return null
	var w := FxWeightData.data()
	d = w.thick(d, tier, ["depth", "edge_px"])
	if w.again(tier) > 0:  # 4단계: 옆에 가는 획 한 줄 더
		var side := (to - from).orthogonal().normalized() * width * w.SIDE_AGAIN
		play(parent, d, from + side, to + side, width * w.THICK_AGAIN)
	var fx := PushStrokeFx.new()
	fx.data = d
	fx._len = from.distance_to(to)
	fx._w = width
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("len", fx._len)
	m.set_shader_parameter("band_w", width)
	for k: String in ["bow", "depth", "edge_px"]:
		m.set_shader_parameter(k, d.get(k))
	fx.material = m
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = from
	fx.rotation = (to - from).angle()
	fx._step()
	return fx


## 그 순간의 값 (순수, 시험용): x = 앞날이 간 몫, y = 마른 몫.
static func at_time(d: PushStrokeData, t: float) -> Vector2:
	var k := clampf(t / maxf(d.draw, 0.001), 0.0, 1.0)
	return Vector2(lerpf(d.start_k, 1.0, 1.0 - (1.0 - k) * (1.0 - k)), clampf((t - d.draw - d.hold) / maxf(d.dry, 0.001), 0.0, 1.0))


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	_step()


func _step() -> void:
	var k := at_time(data, _t)
	var m := material as ShaderMaterial
	m.set_shader_parameter("head", k.x)
	m.set_shader_parameter("burn", k.y)


func _draw() -> void:
	draw_rect(Rect2(0.0, -_w * 0.5, _len + OUT_PX, _w), Color.WHITE)  # 셰이더가 VERTEX로 자리를 잰다
