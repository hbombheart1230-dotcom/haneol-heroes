class_name GwLiftedGround
extends Node2D
## 들렸다 내려앉는 땅 (37, 사용자 12-29 "땅솟음은 … 지면 들어올리는거 저건 바위 솟음이자나"): 정복자가 갈라 놓은 금 조각마다 그 자리 바닥 그대로
## 가운데서 바깥으로 차례로 들썩 들린다. 바깥이 높게 기울고, 피해가 지나는 때 가장 높다. 잠깐 버틴 뒤 바깥부터 털썩 내려앉고 금만 남는다.
## 바닥에 놓인 것(불, 단지, 화약통 …)이 있는 자리는 안 들린다 (GroundThings). 셈과 그물은 GwLiftPlan (번지는 땅, 완성 솟는 땅), 짝패 무너지는 땅은 통째로 GwLiftSlab. 큰 판 하나가 아니라 바닥에 그려진 금의 칸 그대로다. 옥새가 누른 땅은 안 들린다. 그물 하나, 그리기 하나, 몸 아래 층. 그림뿐, 난수 없는 셈.

const SHADER := preload("res://shaders/gw_lifted_ground.gdshader")
const INK := 0.83    ## 하늘 그림(ink_wash_rect)의 평균 진하기
const FADE := 0.14   ## 앉은 뒤 제 바닥으로 스며드는 시간 (셰이더의 SEEP)

var life := 0.0
var _t := 0.0
var _mat: ShaderMaterial
var _glow: LightPools.HeroGlow
var _ride: GwSlabRide  # 짝패의 땅덩이에 올라선 몸들
var _things: GwSlabThings  # 그 땅 위에 선 물건
var _hero: Player
var _pair := false  # 짝패가 든 땅: 물결이 뒤늦게 빼앗지 않는다


## 갈라진 땅(ground)의 조각들을 든다 (plan = 미리 셈한 것). 짝패가 이미 든 땅이면 아무 일도 안 한다.
static func raise(ctx: SkillContext, ground: GwQuakeGround, plan: GwLiftPlan) -> GwLiftedGround:
	if ground == null or plan == null or clear(ground, plan is GwLiftSlab):
		return null
	while plan.step():
		pass
	var home := Transform2D(0.0, -ground.center)
	var area := Rect2(ground.center, Vector2.ZERO).grow(ground.reach + 90.0)
	var things: Array[Rect2] = []
	for r in GroundThings.in_area(ctx.fx.get_parent(), area):
		things.append(home * r)
	plan.bake(things)
	if plan.mesh == null:
		return null
	var g := _make(plan)
	g._mat.set_shader_parameter("seed", ground.mark)
	g._mat.set_shader_parameter("reach", ground.reach)
	g._mat.set_shader_parameter("wood", 1.0 if GroundHitFx.floor_kind() == &"wood" else 0.0)
	GwFloorLook.dress(g._mat, ctx.fx, ground.center)
	g._lights(ctx.fx, ground)
	g._hero = ctx.player
	g._pair = plan is GwLiftSlab
	if g._pair:
		g._ride = GwSlabRide.new(ctx, plan, ground.center, g)
		g._things = GwSlabThings.new(plan)
		g._things.gather(ctx.fx.get_parent(), ground.center)
		g.add_child(g._things)
	g.life = plan.settled() + plan.fade()
	var host := ground.get_parent()
	host.add_child(g)
	g.z_as_relative = ground.z_as_relative
	g.z_index = ground.z_index
	host.move_child(g, ground.get_index() + 1)
	g.global_position = ground.center
	if g._ride:
		g._ride.adopt()
	g._dim()
	return g


## 하늘은 바닥 바로 위 층이라 그 위에 그리는 들린 땅과 물건은 안 덮는다: 그만큼 스스로 어두워진다.
func _dim() -> void:
	var a := sky(_hero, get_tree())
	_mat.set_shader_parameter("sky", a)
	if _things:
		_things.modulate = Color(1.0 - a, 1.0 - a, 1.0 - a)


## 지금 하늘이 바닥을 어둡게 하는 몫 (0~1): 영웅의 기 모으기와 대장들의 필살.
static func sky(hero: Player, tree: SceneTree) -> float:
	var left := 1.0
	var mine := ChargeBuildupFx.of(hero) if is_instance_valid(hero) else null
	if mine:
		left *= 1.0 - INK * mine.sky_a
	for s in tree.get_nodes_in_group(BossPilsalSky.GROUP):
		left *= 1.0 - INK * (s as BossPilsalSky).sky_a
	return 1.0 - left


## 바닥 위에 깔린 구역 색 덮개와 빛 웅덩이 (가까운 셋과 영웅 발밑)를 조각에도 싣는다: 둘레와 같은 색이라야 그 땅이 들린 것으로 읽힌다.
func _lights(fx: Node, ground: GwQuakeGround) -> void:
	var m := _mat
	var arena := fx.get_parent().get_node_or_null(^"Arena") as Arena if fx.get_parent() else null
	var wash := arena.get_node_or_null(^"ZoneWash") as ZoneWash if arena else null
	if wash and wash.visible:
		m.set_shader_parameter("wash", Vector4(wash.color.r, wash.color.g, wash.color.b, wash.color.a))
	var lights := arena.lights if arena else null
	if lights == null or not lights.visible:
		return
	var near := []
	for p: Array in lights.pools:
		var at: Vector2 = lights.to_global(p[0]) - ground.center
		if at.length() < ground.reach + float(p[1]):
			near.append([at, p[1], p[2], p[3]])
	near.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).length() - float(a[1]) < (b[0] as Vector2).length() - float(b[1]))
	var pools := PackedVector4Array()
	var colors := PackedVector4Array()
	near.resize(mini(near.size(), 3))
	var none := [Vector2.ZERO, 1.0, Color.TRANSPARENT, 1.0]
	while near.size() < 3:
		near.append(none)
	_glow = lights.hero_glow if lights.hero_glow.visible else null
	near.append([Vector2.ZERO, _glow._rect.size.x * 0.5, _glow._color, _glow._rect.size.y / _glow._rect.size.x] if _glow else none)  # 넷째는 영웅을 따라간다
	for p: Array in near:
		pools.append(Vector4(p[0].x, p[0].y, p[1], p[3]))
		colors.append(Vector4(p[2].r, p[2].g, p[2].b, p[2].a))
	m.set_shader_parameter("pool", pools)
	m.set_shader_parameter("pool_color", colors)


## 그 땅에 앞서 들린 것은 새것에 자리를 내준다. 짝패가 든 땅을 물결이 (pair 아님) 들려 하면 그대로 두고 true.
static func clear(ground: GwQuakeGround, pair: bool) -> bool:
	for c in ground.get_parent().get_children():
		var old := c as GwLiftedGround
		if old and not old.is_queued_for_deletion() and old.global_position.is_equal_approx(ground.center):
			if old._pair and not pair:
				return true
			old.queue_free()
	return false


static func _make(plan: GwLiftPlan) -> GwLiftedGround:
	var g := GwLiftedGround.new()
	g._mat = ShaderMaterial.new()
	g._mat.shader = plan.shader()
	plan.dress(g._mat)
	g._mat.set_shader_parameter("noise_tex", InkNoise.texture())
	var m := MeshInstance2D.new()
	m.mesh = plan.mesh
	m.material = g._mat
	g.add_child(m)
	return g


## 판 시작 예열 (GwStorm.warm이 부른다).
static func warm(parent: Node) -> void:
	for plan: GwLiftPlan in [GwLiftPlan.new(110.0, 0.1, Rect2(), 0.0), GwLiftSlab.new(110.0, 0.0)]:
		while plan.step():
			pass
		plan.bake()
		if plan.mesh:
			var g := _make(plan)
			g.life = 0.3
			g._t = 0.1
			parent.add_child(g)


func _process(delta: float) -> void:
	_t += delta
	_mat.set_shader_parameter("t", _t)
	_dim()
	if is_instance_valid(_glow):
		_mat.set_shader_parameter("hero_at", _glow.global_position - global_position)
	if _ride:
		_ride.tick(_t)
		_things.tick(_t)
	if _t >= life:
		queue_free()


func _exit_tree() -> void:
	if _ride:
		_ride.end()
		_ride = null
