class_name StarGatherFx
extends Node2D
## 성좌진 몰아치기 '모이는 별빛' (33): 다 그은 별자리의 별들이 굵은 금빛 붓 꼬리를 끌며 한쪽으로 감겨 센 적에게 빨려 들고,
## 그 몸에서 큰 붓 별 하나로 터진다 (긴 빛살 넷 + 짧은 넷, 먹 테). 32의 가는 줄은 걷음: 줄 몇 가닥이 미끄러지는 것으로만 보였다.
## 닿기 gather_lock초 전에 자리를 못박는다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그 적만 한 번. 그리기 셋까지 (붓 획 그물, 가운데 별, 별빛).

const DOTS := 7
const SEG := 9
const STAR := preload("res://assets/vfx/star_burst.png")  ## 세종이 도는 별로 쓰는 그 별

var ctx: SkillContext
var pts := PackedVector2Array()  # 빛점이 떠나는 별 (세계)
var foe: Enemy
var damage := 0
var gold := Color(1.0, 0.82, 0.35)  ## 완성의 줄 색 (ConstellationSkill.fx_color)
var d: StarFormData
var hits := 0
var struck := false
var _from := Vector2.ZERO  ## 고른 때의 자리 (여기서 PICK 안에서만)
var _t := 0.0
var _tall := 90.0
var _turn := VfxRng.range_f(-0.2, 0.2)  # 큰 별이 조금 기운다
var _locked := false
var _dots: Node2D
var _brush: MeshInstance2D  # 별의 붓 꼬리들 → 터지면 큰 별의 빛살 (그물 하나)


static func spawn(p_ctx: SkillContext, s: ConstellationSkill, p_pts: PackedVector2Array, p_foe: Enemy, p_damage: int) -> StarGatherFx:
	var fx := StarGatherFx.new()
	fx.ctx = p_ctx
	fx._from = p_pts[-1]
	fx.pts = p_pts.slice(maxi(p_pts.size() - DOTS, 0))
	fx.foe = p_foe
	fx.damage = p_damage
	fx.gold = s.fx_color
	fx.d = StarFormData.get_default()
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, p_foe.global_position)
	fx._brush = MeshInstance2D.new()
	fx._brush.show_behind_parent = true  # 가운데 별이 앞에
	fx._brush.material = SjBrushMesh.material({"kind": 1, "thick": fx.d.gather_brush, "fly": 1.0, "age": 1.0, "tail": 1.0, "heat": 0.35,
		"hot": StarThread.WHITE, "ink": Color(StarThread.INK, 1.0)})
	fx.add_child(fx._brush)
	fx._dots = StarThread.light(fx, fx._draw_dots)
	fx._dots.z_as_relative = false
	fx._dots.z_index = 5
	return fx


func strike_at() -> float:
	return d.wait + d.gather_late + d.gather_flow


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if not _locked:
		_track()
		if _t >= strike_at() - d.gather_lock:
			_locked = true
	if not struck and _t >= strike_at():
		struck = true
		_strike()
	_paint()
	queue_redraw()
	_dots.queue_redraw()
	if _t >= strike_at() + d.gather_glow:
		queue_free()


## 고른 적을 따라간다. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(global_position, d.gather_reach), _from))
		if next == null:
			return
		foe = next
	_tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	global_position = _from + (foe.global_position - _from).limit_length(StrongestFoe.PICK)


## 터지는 별 안에 그 적이 있나 (몸 반지름까지).
func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.gather_hit + foe.body_radius * foe.size_mult


func _strike() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	_brush.mesh = rays()
	StarRayFx.burst(global_position + heart(), d.gather_star, 0.0, false)  # 흩어지는 별 부스러기만: 빛살은 큰 붓 별이
	ctx.shake(d.gather_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


## 별 i가 모인 정도: 차례로 떠나 닿는 순간 모두 모인다.
func came(i: int) -> float:
	var late := d.gather_late * i / maxf(pts.size() - 1, 1)
	var k := clampf((_t - d.wait - late) / (d.gather_flow + d.gather_late - late), 0.0, 1.0)
	return k * k  # 갈수록 빨라진다


## 모이는 자리: 그 적의 몸 가운데.
func heart() -> Vector2:
	return Vector2(0, -_tall * 0.5)


func spot(i: int) -> Vector2:
	return way_at(i, came(i))


## 별 i의 길에서 k만큼 온 자리. 모두 한쪽으로 휜다: 감기며 빨려 든다.
func way_at(i: int, k: float) -> Vector2:
	var from := pts[i] - global_position
	return from.lerp(heart(), k) + (heart() - from).orthogonal() * d.gather_bow * sin(PI * k)


## 별마다 붓 꼬리 한 획 (꼬리 끝 → 별). 갓 떠난 별은 아직 없다.
func trails() -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	for i in pts.size():
		var k := came(i)
		var back := maxf(k - d.gather_trail, 0.0)
		if way_at(i, k).distance_to(way_at(i, back)) < d.gather_brush:
			continue
		var way := PackedVector2Array()
		for q in SEG:
			way.append(way_at(i, lerpf(back, k, float(q) / (SEG - 1))))
		ways.append(way)
	return null if ways.is_empty() else SjBrushMesh.ribbons(ways)


## 큰 별의 붓 빛살 여덟 (끝 → 가운데: 가운데가 굵고 끝이 마른다). 가운데를 중심으로, 다 벌어진 크기.
func rays() -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	var wide := PackedFloat32Array()
	for i in 8:
		var out := Vector2.from_angle(_turn + TAU * i / 8.0) * d.gather_star * (d.gather_ray.x if i % 2 == 0 else d.gather_ray.y)
		var way := PackedVector2Array()
		for q in 5:
			way.append(out * (1.0 - q / 4.0))
		ways.append(way)
		wide.append(1.0 if i % 2 == 0 else d.gather_ray_thin)
	return SjBrushMesh.ribbons(ways, wide)


func _paint() -> void:
	if _t < d.wait:
		return
	if not struck:
		_brush.mesh = trails()
		return
	var k := (_t - strike_at()) / d.gather_glow  # 단숨에 벌어졌다 결을 따라 마른다
	var m := _brush.material as ShaderMaterial
	_brush.position = heart()
	_brush.scale = d.gather_ray_tall * lerpf(0.35, 1.0, 1.0 - pow(1.0 - minf(k / 0.2, 1.0), 3.0))
	m.set_shader_parameter("thick", d.gather_ray_px)
	m.set_shader_parameter("heat", 0.8 * maxf(1.0 - k * 4.0, 0.0))  # 치는 칸만 희고 곧 진한 금빛
	m.set_shader_parameter("gone", clampf((k - 0.25) / 0.75, 0.0, 1.0))


func _draw() -> void:
	if struck:  # 빛살이 만나는 가운데의 별: 빛살보다 먼저 꺼진다
		var k := clampf((_t - strike_at()) / (d.gather_glow * 0.6), 0.0, 1.0)
		var px := d.gather_star * 0.9 * (1.0 - 0.35 * k)
		draw_texture_rect(STAR, Rect2(heart() - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(gold.lightened(0.35), 1.0 - k * k))


func _draw_dots(c: Node2D) -> void:
	if _t < d.wait:
		return
	var out := StarThread.new()
	if struck:  # 큰 별 하나로 터지는 순간의 빛: 곧 꺼진다 (빛살은 StarRayFx)
		var gone := clampf((_t - strike_at()) / d.gather_flash, 0.0, 1.0)
		out.dot(heart(), d.gather_dot * lerpf(4.0, 2.0, gone), (1.0 - gone) * (1.0 - gone))
	else:
		var all := 0.0
		for i in pts.size():
			all += came(i) / pts.size()
			out.dot(spot(i), d.gather_dot, 1.0 - 0.6 * came(i))
		out.dot(heart(), d.gather_dot * 3.0, pow(all, 6.0))  # 한 점으로
	out.flush(c, StarThread.glow())
