class_name StarPopFx
extends Node2D
## 성좌진 쓸어버리기 '터지는 별' (32): 다 그은 별자리의 별이 한꺼번에 부풀었다가 같은 순간에 모두 터진다.
## 별은 바닥 층 (몸을 덮지 않음), 터지는 빛살은 StarRayFx. 적마다 한 번, 졸병은 가까운 별 바깥으로 튕긴다. 그리기 하나.

var ctx: SkillContext
var pts := PackedVector2Array()  # 세계 자리
var damage := 0
var d: StarFormData
var hits := 0
var popped := false
var _t := 0.0


static func spawn(p_ctx: SkillContext, p_pts: PackedVector2Array, p_damage: int) -> StarPopFx:
	var fx := StarPopFx.new()
	fx.ctx = p_ctx
	fx.pts = p_pts
	fx.damage = p_damage
	fx.d = StarFormData.get_default()
	p_ctx.add_to_world(fx, p_pts[-1])
	SjBrushMesh.under(fx)
	return fx


func pop_at() -> float:
	return d.wait + d.pop_swell


func _physics_process(delta: float) -> void:
	_t += delta
	if not popped and _t >= pop_at():
		popped = true
		_pop()
	queue_redraw()
	if _t >= pop_at() + d.pop_glow:
		queue_free()


func _pop() -> void:
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return
	var done := {}
	for p in pts:
		StarRayFx.burst(p, d.pop_radius, d.pop_glow)
		for en in ctx.enemies_in_radius(p, d.pop_radius):
			if done.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			done[en.get_instance_id()] = true
			if JeongForms.strike(ctx, en, damage, false):
				hits += 1
				if not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
					var way := en.global_position - p
					ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, d.pop_push)
	ctx.shake(d.pop_shake)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)


func _draw() -> void:
	if _t < d.wait:
		return
	var size := 0.0
	var a := 1.0
	if not popped:
		var k := clampf((_t - d.wait) / d.pop_swell, 0.0, 1.0)
		size = lerpf(d.pop_px.x, d.pop_px.y, k * k)
		a = clampf(k * 4.0, 0.0, 1.0)
	else:
		var k := clampf((_t - pop_at()) / d.pop_glow, 0.0, 1.0)
		size = lerpf(d.pop_px.y, d.pop_px.z, 1.0 - pow(1.0 - k, 4.0))
		a = 1.0 - k * k
	for p in pts:
		StarTail.star(self, StarForms.STAR, p - global_position, Vector2(1.0, d.pop_flat) * size, Color(1, 1, 1, a))
