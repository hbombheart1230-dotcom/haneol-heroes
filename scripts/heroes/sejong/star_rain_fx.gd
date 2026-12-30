class_name StarRainFx
extends Node2D
## 유성 쓸어버리기 '쏟아지는 별' (32, 메인 12-26 다시): 큰 유성이 떨어진 자리에서 바깥으로 세 물결, 작은 유성이 비스듬히 떨어지며 붓 꼬리를 남긴다.
## 유성은 몸 위 (짧게), 닿은 자리의 터짐은 바닥 층. 적마다 한 번만 맞고 졸병은 바깥으로 넘어진다. 그리기 셋 (꼬리, 유성, 바닥 터짐).

const BURST := preload("res://assets/vfx/explosion.png")  ## 0장 유성이 터지는 그림 그대로
const FLAT := 0.9  ## 터짐을 누르는 몫: 맞는 자리는 둥그니 조금만 (0.8은 위아래가 맞는 반경보다 28% 짧았다, 37)

var ctx: SkillContext
var art: Texture2D
var tilt := 0.0  # 유성 그림이 떨어지는 쪽을 보게 돌리는 각
var radius := 130.0
var damage := 0
var d: MeteorFormData
var hits := 0
var stars: Array[Vector4] = []  # x, y = 떨어질 자리, z = 닿는 때, w = 크기 배
var _turns := PackedFloat32Array()  # 터짐마다 돌림 (음수 = 뒤집음)
var _landed := 0
var _t := 0.0
var _end := 0.0
var _done := {}
var _ground := Node2D.new()
var _light: Node2D
var _ramp: VfxRamp


static func spawn(p_ctx: SkillContext, s: MeteorSkill, at: Vector2, p_damage: int) -> StarRainFx:
	var fx := StarRainFx.new()
	fx.ctx = p_ctx
	fx.art = s.fall_art
	fx.radius = s.radius
	fx.damage = p_damage
	fx.d = MeteorFormData.get_default()
	fx.tilt = (-fx.d.rain_from).angle() - deg_to_rad(s.fall_angle_deg)
	fx.stars = plan(fx.radius, fx.d, FightRng.f() * TAU)  # 떨어지는 자리 = 맞는 자리: 싸움 난수
	for i in fx.stars.size():
		fx._turns.append(VfxRng.f() * TAU * (1.0 if i % 2 == 0 else -1.0))
	fx._end = fx.stars[-1].z + fx.d.rain_glow
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, at)
	fx._light = StarThread.light(fx, fx._draw_tails)
	fx._light.show_behind_parent = true
	p_ctx.add_to_world(fx._ground, at)
	SjBrushMesh.under(fx._ground)
	fx._ramp = s.vfx_impact.ramp if s.vfx_impact else null
	if Feedback.instance and Feedback.instance.decals:  # 큰 유성의 터짐과 같은 먹·금 칠 (같은 재질)
		fx._ground.material = Feedback.instance.decals.material
	fx._ground.draw.connect(fx._draw_ground)
	return fx


## 떨어질 자리와 닿는 때 (순수): 물결마다 둘레에 고르게, 물결은 안에서 밖으로. 닿는 차례대로.
static func plan(r: float, f: MeteorFormData, turn: float) -> Array[Vector4]:
	var out: Array[Vector4] = []
	var fit := 1.0
	for w in f.rain_waves.size():
		fit = minf(fit, (f.rain_edge - f.rain_radius * f.rain_sizes[w]) / (r * f.rain_rings[w]))
	for w in f.rain_waves.size():
		var n := f.rain_waves[w]
		for i in n:
			var p := Vector2.from_angle(turn + w * 0.5 + TAU * i / n) * r * f.rain_rings[w] * fit * (1.0 if i % 2 == 0 else 0.88)
			out.append(Vector4(p.x, p.y, f.rain_wait + f.rain_fall + f.rain_wave_gap * w + f.rain_scatter * fposmod(i * 0.618, 1.0), f.rain_sizes[w]))
	out.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z < b.z)
	return out


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


func _physics_process(delta: float) -> void:
	_t += delta
	while _landed < stars.size() and _t >= stars[_landed].z:
		_land(global_position + Vector2(stars[_landed].x, stars[_landed].y), stars[_landed].w)
		_landed += 1
	queue_redraw()
	_light.queue_redraw()
	_ground.queue_redraw()
	if _t >= _end:
		queue_free()


func _land(at: Vector2, size: float) -> void:
	if not JeongForms.alive(ctx):
		return
	ctx.shake(d.rain_shake)
	for en in StrongestFoe.within(ctx.enemies_in_radius(at, d.rain_radius * size), global_position):
		if _done.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		_done[en.get_instance_id()] = true
		if JeongForms.strike(ctx, en, damage, false):
			hits += 1
			if not CritterSwat.is_boss_tier(en) and en.health.is_alive() and en.launch and not en.launch.active():
				var way := en.global_position - global_position
				ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, d.rain_push)


## 유성 하나의 자리 (떨어진 몫 k 0~1): 갈수록 빨라진다.
func _fall(s: Vector4, k: float) -> Vector2:
	return Vector2(s.x, s.y) + d.rain_from * (1.0 - k * k)


## 꼬리: 가늘고 끝이 뾰족한 흰 붓빛 (꽂히는 별과 같은 결, 메인 12-26 "나무 널빤지"). 닿은 뒤에는 머리까지 따라붙으며 사라진다.
func _draw_tails(c: Node2D) -> void:
	var out := StarThread.new()
	var lag := d.rain_trail / d.rain_fall
	for s in stars:
		var k := 1.0 - (s.z - _t) / d.rain_fall
		if k <= 0.0 or k >= 1.0 + lag:
			continue
		var way := PackedVector2Array()
		for q in 6:
			way.append(_fall(s, clampf(k - lag * q / 5.0, 0.0, 1.0)))
		if way[0].distance_squared_to(way[5]) > 4.0:
			out.line(way, d.rain_tail_px * s.w, Color(StarThread.WHITE, minf(k * 4.0, 1.0) * clampf(1.0 - (k - 1.0) / lag, 0.0, 1.0)), true)
	out.flush(c, StarThread.LINE)


func _draw() -> void:
	for s in stars:
		var k := 1.0 - (s.z - _t) / d.rain_fall
		if k > 0.0 and k < 1.0:
			ball(self, art, _fall(s, k), tilt, d.rain_px * s.w, minf(k * 4.0, 1.0))
	draw_set_transform(Vector2.ZERO)


## 유성 그림 하나: 불덩이가 at에 오게 (그림의 불덩이는 왼쪽 아래 구석께).
static func ball(c: CanvasItem, tex: Texture2D, at: Vector2, turn: float, px: float, a: float) -> void:
	if tex and a > 0.0 and px > 0.0:
		c.draw_set_transform(at, turn)
		c.draw_texture_rect(tex, Rect2(Vector2(-0.24, -0.76) * px, Vector2.ONE * px), false, Color(1, 1, 1, a))


func _draw_ground() -> void:
	for i in _landed:
		var k := (_t - stars[i].z) / d.rain_glow
		if k < 1.0:
			var px := d.rain_land_px * stars[i].w * lerpf(0.5, 1.0, 1.0 - pow(1.0 - k, 3.0))
			_ground.draw_set_transform(Vector2(stars[i].x, stars[i].y), _turns[i], Vector2(signf(_turns[i]) if _turns[i] != 0.0 else 1.0, FLAT))
			_ground.draw_texture_rect(BURST, Rect2(-Vector2.ONE * px * 0.5, Vector2.ONE * px), false,
				VfxRamp.pack(1.0, 0.8, 0.3, 1.0 - k, _ramp) if _ground.material else Color(1, 1, 1, 1.0 - k * k * k))
	_ground.draw_set_transform(Vector2.ZERO)
