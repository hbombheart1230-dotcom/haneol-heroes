class_name StarPopFx
extends Node2D
## 성좌진 쓸어버리기 '터지는 별' (32): 다 그은 별자리의 별이 한꺼번에 부풀었다가 같은 순간에 모두 터진다.
## 별은 바닥 층 (몸을 덮지 않음), 조각은 붓 획. 적마다 한 번, 졸병은 가까운 별 바깥으로 튕긴다. 그리기 둘 (조각, 별).

var ctx: SkillContext
var pts := PackedVector2Array()  # 세계 자리
var damage := 0
var d: StarFormData
var hits := 0
var popped := false
var _t := 0.0
var _turn := 0.0


static func spawn(p_ctx: SkillContext, p_pts: PackedVector2Array, p_damage: int) -> StarPopFx:
	var fx := StarPopFx.new()
	fx.ctx = p_ctx
	fx.pts = apart(p_pts, StarFormData.get_default().pop_apart)
	fx._turn = VfxRng.f() * TAU
	fx.damage = p_damage
	fx.d = StarFormData.get_default()
	p_ctx.add_to_world(fx, p_pts[-1])
	SjBrushMesh.under(fx)
	return fx


## 서로 gap보다 먼 별만 (순수): 마지막 별(겨눈 적)부터 거꾸로.
static func apart(p: PackedVector2Array, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(p.size() - 1, -1, -1):
		var ok := true
		for q in out:
			ok = ok and q.distance_to(p[i]) >= gap
		if ok:
			out.append(p[i])
	return out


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
		for en in ctx.enemies_in_radius(p, d.pop_radius):
			if done.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			done[en.get_instance_id()] = true
			if JeongForms.strike(ctx, en, roundi(damage * (d.pop_boss if CritterSwat.is_boss_tier(en) else 1.0)), false):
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
		_shards(k, a)
	var stars := StarBrush.new()
	for i in pts.size():
		stars.add(pts[i] - global_position, size * (1.0 - 0.12 * (i % 3)), d.pop_flat, _turn + i * 2.4, a)
	stars.flush(self)


## 별마다 사방으로 튀는 붓 획 조각 (머리는 빠르게, 꼬리는 뒤따라 짧아진다).
func _shards(k: float, a: float) -> void:
	var lines := StarTail.new()
	var head := 1.0 - pow(1.0 - k, 3.0)
	var tail := maxf(k * 1.1 - 0.1, 0.1)
	for i in pts.size():
		for n in d.pop_shards:
			var way := Vector2.from_angle(_turn + i * 1.3 + TAU * n / d.pop_shards) * Vector2(1.0, d.pop_flat) * d.pop_fly * (1.0 if n % 2 == 0 else 0.68)
			var at := pts[i] - global_position
			lines.add(PackedVector2Array([at + way * head, at + way * lerpf(head, tail, 0.5), at + way * minf(tail, head)]), d.pop_shard_px, a, true)
	lines.flush(self)
