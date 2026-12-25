class_name StarRainFx
extends Node2D
## 유성 쓸어버리기 '쏟아지는 별' (32): 유성이 떨어진 자리에서 바깥으로, 작은 별들이 물결처럼 번지며 쏟아진다.
## 떨어지는 별은 몸 위 (짧게), 떨어진 별빛은 바닥 층. 적마다 한 번만 맞고 졸병은 바깥으로 밀린다. 그리기 셋 (꼬리, 별, 바닥 별빛).

var ctx: SkillContext
var art: Texture2D
var radius := 130.0
var damage := 0
var d: MeteorFormData
var hits := 0
var stars: Array[Vector3] = []  # x, y = 떨어질 자리, z = 닿는 때
var _landed := 0
var _t := 0.0
var _end := 0.0
var _done := {}
var _ground := Node2D.new()


static func spawn(p_ctx: SkillContext, s: MeteorSkill, at: Vector2, p_damage: int) -> StarRainFx:
	var fx := StarRainFx.new()
	fx.ctx = p_ctx
	fx.art = s.orbit_art
	fx.radius = s.radius
	fx.damage = p_damage
	fx.d = MeteorFormData.get_default()
	fx.stars = plan(fx.radius, fx.d, VfxRng.f() * TAU)
	fx._end = fx.stars[-1].z + fx.d.rain_glow
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, at)
	p_ctx.add_to_world(fx._ground, at)
	SjBrushMesh.under(fx._ground)
	fx._ground.draw.connect(fx._draw_ground)
	return fx


## 별 자리와 닿는 때 (순수): 물결마다 둘레에 고르게, 물결은 안에서 밖으로. 닿는 차례대로.
static func plan(r: float, f: MeteorFormData, turn: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for w in f.rain_waves.size():
		var n := f.rain_waves[w]
		for i in n:
			var p := Vector2.from_angle(turn + w * 0.7 + TAU * i / n) * r * f.rain_rings[w] * (1.0 if i % 2 == 0 else 0.88)
			out.append(Vector3(p.x, p.y, f.rain_fall + f.rain_wave_gap * w + f.rain_scatter * fposmod(i * 0.618, 1.0)))
	out.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	return out


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


func _physics_process(delta: float) -> void:
	_t += delta
	while _landed < stars.size() and _t >= stars[_landed].z:
		_land(global_position + Vector2(stars[_landed].x, stars[_landed].y))
		_landed += 1
	queue_redraw()
	_ground.queue_redraw()
	if _t >= _end:
		queue_free()


func _land(at: Vector2) -> void:
	if ctx.player == null or not is_instance_valid(ctx.player):
		return
	for en in ctx.enemies_in_radius(at, d.rain_radius):
		if _done.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		_done[en.get_instance_id()] = true
		if JeongForms.strike(ctx, en, damage, false):
			hits += 1
			if not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
				var way := en.global_position - global_position
				ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, d.rain_push)


func _draw() -> void:
	var tails := StarTail.new()
	var heads: Array[Vector3] = []
	for s in stars:
		var k := 1.0 - (s.z - _t) / d.rain_fall
		if k <= 0.0 or k >= 1.0:
			continue
		var to := Vector2(s.x, s.y)
		var at := to + d.rain_from * (1.0 - k)
		tails.add(PackedVector2Array([at, at + d.rain_from * 0.16, at + d.rain_from * 0.32, at + d.rain_from * 0.48]), d.rain_tail_px, minf(k * 4.0, 1.0))
		heads.append(Vector3(at.x, at.y, minf(k * 4.0, 1.0)))
	tails.flush(self)
	for h in heads:
		StarTail.star(self, art, Vector2(h.x, h.y), Vector2.ONE * d.rain_px, Color(1, 1, 1, h.z))


func _draw_ground() -> void:
	for i in _landed:
		var k := (_t - stars[i].z) / d.rain_glow
		if k < 1.0:
			var e := 1.0 - pow(1.0 - k, 3.0)
			StarTail.star(_ground, art, Vector2(stars[i].x, stars[i].y), Vector2(1.0, 0.62) * d.rain_land_px * lerpf(0.45, 1.0, e), Color(1, 1, 1, 1.0 - k * k))
