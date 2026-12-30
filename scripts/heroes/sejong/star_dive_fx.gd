class_name StarDiveFx
extends Node2D
## 유성 몰아치기 '꽂히는 별' (32, 메인 12-26 다시): 영웅 둘레를 돌던 별 셋이 하늘로 솟아 하나로 뭉치고, 큰 유성 하나가 가장 센 적에게 내리꽂힌다.
## 박자: 모임 0.25 → 짧은 숨 0.1 → 떨어짐 0.12 → 쾅. 쾅 = 유성이 그대로 박힌다: 하늘에서 그어진 한 획이 비스듬히 선 채 발밑으로 빨려 들고, 불꽃이 걷힌 자리에 하늘에서 뭉친 별 하나가 박혀 남으며, 0장 유성의 금백색 터짐이 발밑에 한 번 (33: 솟는 주황 가시는 걷음, 아스트라 "갈색 가시").
## 떨어지기 dive_lock초 전에 자리를 정한다 (뛰어 피하면 빗나간다). 피해는 그 적에게만 한 번. 그리기 몇 번뿐 (획, 별, 유성, 빛, 바닥 터짐).

const STARS := 3
const SPIN := 5.0  ## 솟으며 도는 빠르기 (라디안/초)

var ctx: SkillContext
var skill: MeteorSkill
var foe: Enemy
var damage := 0
var d: MeteorFormData
var hits := 0
var landed := false
var _t := 0.0
var _turn := 0.0
var _center := Vector2.ZERO  # 큰 유성이 떨어진 자리 (여기서 StrongestFoe.PICK 안에서만)
var _aim := Vector2.ZERO     # 꽂힐 땅 (세계)
var _home := Vector2.ZERO    # 별이 떠난 자리 (영웅)
var _light: Node2D
var _head: Node2D
var _ground := Node2D.new()
var _stroke: MeshInstance2D  # 하늘에서 그은 붓 획
var _ramp: VfxRamp


static func spawn(p_ctx: SkillContext, s: MeteorSkill, p_foe: Enemy, p_damage: int, at: Vector2) -> StarDiveFx:
	var fx := StarDiveFx.new()
	fx.ctx = p_ctx
	fx.skill = s
	fx.foe = p_foe
	fx.damage = p_damage
	fx.d = MeteorFormData.get_default()
	fx._turn = VfxRng.f() * TAU
	fx._center = at
	fx._home = p_ctx.player.global_position + Vector2(0, -40)
	fx._track()
	fx.z_as_relative = false
	fx.z_index = 5
	p_ctx.add_to_world(fx, Vector2.ZERO)
	fx._stroke = fx._make_stroke()
	fx._light = StarThread.light(fx, fx._draw_light)
	fx._light.show_behind_parent = true  # 불덩이가 꼬리 앞에
	fx._head = StarThread.light(fx, fx._draw_head)  # 불덩이 앞의 금빛 흰 덩이
	p_ctx.add_to_world(fx._ground, Vector2.ZERO)
	SjBrushMesh.under(fx._ground)
	fx._ramp = s.vfx_impact.ramp if s.vfx_impact else null
	if Feedback.instance and Feedback.instance.decals:  # 첫 유성의 터짐과 같은 먹·금 칠
		fx._ground.material = Feedback.instance.decals.material
	fx._ground.draw.connect(fx._draw_ground)
	return fx


func _exit_tree() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()


## 유성이 떨어지기 시작하는 때, 닿는 때.
func drop_at() -> float:
	return d.dive_gather + d.dive_breath


func land_at() -> float:
	return drop_at() + d.dive_fall


## 꽂힐 자리: 그 적의 발밑. 쓰러졌으면 둘레의 다음 센 적, 없으면 그 자리.
func _track() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next: Enemy = StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(_aim, 260.0), _center)) if is_instance_valid(ctx.player) else null
		if next == null:
			return
		foe = next
	_aim = _center + (foe.global_position - _center).limit_length(StrongestFoe.PICK)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < land_at() - d.dive_lock:
		_track()
	if not landed and _t >= land_at():
		landed = true
		_land()
	queue_redraw()
	_light.queue_redraw()
	_head.queue_redraw()
	_ground.queue_redraw()
	if _t >= land_at() + d.dive_glow:
		queue_free()


func _land() -> void:
	if not JeongForms.alive(ctx):
		return
	if Feedback.instance:
		Feedback.instance.play(&"gugak_big", 0.0)
	ctx.shake(d.dive_shake)
	if is_instance_valid(foe) and foe.global_position.distance_to(_aim) <= d.dive_hit and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
		ctx.hit_stop(d.dive_stop)


## 별들이 뭉치는 하늘 자리.
func sky() -> Vector2:
	return _aim + d.dive_from


## 별 i가 나이 t에 있는 자리: 영웅 둘레에서 돌며 솟아 하늘 한 점으로.
func spot(i: int, t: float) -> Vector2:
	var k := clampf(t / d.dive_gather, 0.0, 1.0)
	var e := k * k * (3.0 - 2.0 * k)
	return _home.lerp(sky(), e) + Vector2.from_angle(_turn + TAU * i / STARS + SPIN * t) * skill.orbit_radius * (1.0 - e)


func _fall(t: float) -> Vector2:
	var k := clampf((t - drop_at()) / d.dive_fall, 0.0, 1.0)
	return sky().lerp(_aim, pow(k, 1.4))


func _draw() -> void:
	var out := clampf((_t - d.dive_gather) / d.dive_breath, 0.0, 1.0)
	if out < 1.0:
		for i in STARS:
			StarTail.star(self, skill.orbit_art, spot(i, _t), Vector2.ONE * d.dive_star_px, Color(1, 1, 1, 1.0 - out))
	if _t >= d.dive_gather and _t < land_at() + d.dive_sink:  # 별빛 속에서 유성이 부풀었다가 떨어지고, 닿으면 불꽃은 곧 걷힌다
		var grow := smoothstep(0.0, 1.0, (_t - d.dive_gather) / d.dive_breath)
		var tilt := (-d.dive_from).angle() - deg_to_rad(skill.fall_angle_deg)
		StarRainFx.ball(self, skill.fall_art, _fall(_t), tilt, d.dive_px * lerpf(0.35, 1.0, grow), minf(grow * 2.0, 1.0) * clampf(1.0 - (_t - land_at()) / d.dive_sink, 0.0, 1.0))
		draw_set_transform(Vector2.ZERO)
	_brush()
	if landed:  # 하늘에서 뭉친 그 별 하나가 발밑에 박혀 남는다
		var k := clampf((_t - land_at()) / d.dive_glow, 0.0, 1.0)
		StarTail.star(self, skill.orbit_art, _aim, Vector2.ONE * d.dive_stuck_px * (1.0 - 0.3 * k), Color(1, 1, 1, 1.0 - k * k * k))


## 하늘(처음)에서 발밑(끝)으로 그은 붓 획 하나: 흩날리는 글자의 꼬리와 같은 붓 (SjBrushMesh) — 옆이 갈라지고, 두께가 고르지 않고, 하늘 쪽이 마른 붓처럼 끊긴다. 색은 별빛의 금·흰빛과 먹 테.
func _make_stroke() -> MeshInstance2D:
	var way := PackedVector2Array()
	for q in 13:
		way.append(d.dive_from * (1.0 - q / 12.0))
	var m := MeshInstance2D.new()
	m.mesh = SjBrushMesh.ribbons([way])
	m.material = SjBrushMesh.material({"kind": 1, "thick": d.dive_tail_px * 0.5, "fly": 1.0, "tail": 1.0, "age": 0.0, "heat": 0.55,
		"hot": StarThread.WHITE, "gold": StarThread.HALO, "deep": StarThread.HALO, "ink": Color(StarThread.INK, 1.0)})
	m.show_behind_parent = true  # 유성과 박힌 별이 앞에
	m.visible = false
	add_child(m)
	return m


## 획은 유성의 머리를 따라 그어지고, 박힌 뒤에는 하늘 끝부터 발밑으로 빨려 들며 결을 따라 마른다.
func _brush() -> void:
	_stroke.visible = _t >= drop_at()
	if not _stroke.visible:
		return
	_stroke.position = _aim
	var k := clampf((_t - land_at()) / d.dive_glow, 0.0, 1.0)
	var head := pow(clampf((_t - drop_at()) / d.dive_fall, 0.0, 1.0), 1.4)  # _fall과 같은 빠르기
	var m := _stroke.material as ShaderMaterial
	m.set_shader_parameter("age", 1.0 - sqrt(1.0 - head))
	m.set_shader_parameter("tail", maxf(1.0 - k * k, 0.02))
	m.set_shader_parameter("gone", k)


## 빛: 솟는 별 셋의 꼬리.
func _draw_light(c: Node2D) -> void:
	if _t >= drop_at():
		return
	var out := StarThread.new()
	var way := PackedVector2Array()
	for i in STARS:
		way.clear()
		for q in 8:
			way.append(spot(i, maxf(_t - q * 0.014, 0.0)))
		if way[0].distance_squared_to(way[7]) > 4.0:
			out.line(way, d.dive_tail_px * 0.6, Color(StarThread.WHITE, 1.0 - clampf((_t - d.dive_gather) / d.dive_breath, 0.0, 1.0)), true)
	out.flush(c, StarThread.LINE)


## 유성 머리의 금백색 빛: 떨어지는 동안, 닿는 순간 가장 크게 번쩍이고 dive_flash 동안 꺼진다 (박힌 별이 드러난다).
func _draw_head(c: Node2D) -> void:
	var gone := clampf((_t - land_at()) / d.dive_flash, 0.0, 1.0)
	var a := clampf((_t - drop_at() + d.dive_breath * 0.5) / (d.dive_breath * 0.5), 0.0, 1.0) * (1.0 - gone * gone)
	if a > 0.0:
		var out := StarThread.new()
		out.dot(_fall(_t), d.dive_head_px * (d.dive_flash_k if landed else 1.0), a)
		out.flush(c, StarThread.glow())


func _draw_ground() -> void:
	if landed:
		var k := clampf((_t - land_at()) / d.dive_glow, 0.0, 1.0)
		var px := d.dive_splat * lerpf(0.6, 1.0, 1.0 - pow(1.0 - k, 3.0))
		_ground.draw_set_transform(_aim, _turn, Vector2(1.0, 0.8))
		_ground.draw_texture_rect(StarRainFx.BURST, Rect2(-Vector2.ONE * px * 0.5, Vector2.ONE * px), false,
			VfxRamp.pack(1.0, 0.8, 0.3, 1.0 - k, _ramp) if _ground.material else Color(1, 1, 1, 1.0 - k * k * k))
		_ground.draw_set_transform(Vector2.ZERO)
