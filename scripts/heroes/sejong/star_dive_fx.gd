class_name StarDiveFx
extends Node2D
## 유성 몰아치기 '꽂히는 별' (32, 메인 12-26 다시): 영웅 둘레를 돌던 별 셋이 하늘로 솟아 하나로 뭉치고, 큰 유성 하나가 가장 센 적에게 내리꽂힌다.
## 박자: 모임 0.25 → 짧은 숨 0.1 → 떨어짐 0.15 → 쾅. 쾅은 적 발밑에서 좁고 높게 솟는 불빛 한 번 (주황 붓 획 + 먹 테) + 바닥 먹 튐: 첫 유성의 둥근 터짐과도, 성좌진의 흰 획과도 갈리게 (메인 12-26).
## 떨어지기 dive_lock초 전에 자리를 정한다 (뛰어 피하면 빗나간다). 피해는 그 적에게만 한 번. 그리기 몇 번뿐 (붓빛, 별, 유성, 바닥 먹 튐).

const STARS := 3
## 솟는 획마다 (옆으로 벌어짐 -1~1, 높이 몫, 굵기 몫).
const RISE: Array[Vector3] = [Vector3(-0.85, 0.42, 0.55), Vector3(-0.4, 0.68, 0.75), Vector3(0.0, 1.0, 1.6), Vector3(0.45, 0.8, 0.9), Vector3(0.9, 0.36, 0.5)]
const FIRE := Color(1.0, 0.45, 0.08)
const CORE := Color(1.0, 0.88, 0.5)
## 떨어지는 꼬리의 끊긴 토막 (머리에서부터의 시작, 끝 몫, 굵기 몫): 짧고 뒤로 갈수록 가늘게.
const DASH: Array[Vector3] = [Vector3(0.0, 0.46, 1.0), Vector3(0.56, 0.76, 0.6), Vector3(0.86, 1.0, 0.35)]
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
	fx._light = StarThread.light(fx, fx._draw_light)
	fx._light.show_behind_parent = true  # 불덩이가 꼬리 앞에
	fx._head = StarThread.light(fx, fx._draw_head)  # 불덩이 앞의 금빛 흰 덩이
	p_ctx.add_to_world(fx._ground, Vector2.ZERO)
	SjBrushMesh.under(fx._ground)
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
	if landed:
		_draw_fire()
	if _t >= d.dive_gather and _t < land_at() + d.dive_sink:  # 별빛 속에서 유성이 부풀었다가 떨어지고, 닿은 뒤 잠깐 스러진다
		var grow := smoothstep(0.0, 1.0, (_t - d.dive_gather) / d.dive_breath)
		var tilt := (-d.dive_from).angle() - deg_to_rad(skill.fall_angle_deg)
		StarRainFx.ball(self, skill.fall_art, _fall(_t), tilt, d.dive_px * lerpf(0.35, 1.0, grow), minf(grow * 2.0, 1.0) * clampf(1.0 - (_t - land_at()) / d.dive_sink, 0.0, 1.0))
		draw_set_transform(Vector2.ZERO)


## 발밑에서 한 뿌리로 솟는 불빛: 먹 테 → 주황 → 밝은 심. 저마다 다른 높이, 가운데 획이 으뜸.
func _draw_fire() -> void:
	var k := clampf((_t - land_at()) / d.dive_glow, 0.0, 1.0)
	var up := 1.0 - pow(1.0 - minf(k * 2.2, 1.0), 3.0)
	var out := StarThread.new()
	for lay: Array in [[1.5, StarThread.INK], [1.0, FIRE], [0.4, CORE]]:
		for r in RISE:
			var foot := _aim + Vector2(r.x * d.dive_hit * 0.3, 8.0)
			var top := _aim + Vector2(r.x * d.dive_hit, -d.dive_rise * r.y * up)
			var way := PackedVector2Array()
			for q in 7:
				var f := q / 6.0
				way.append(foot.lerp(top, f) + Vector2(r.x * d.dive_hit * -0.25, 0) * sin(PI * f))
			out.line(way, d.dive_rise_px * r.z * (1.0 - 0.6 * k) * lay[0], Color(lay[1], (1.0 - k * k) * (lay[1] as Color).a), true)
	out.flush(self, StarThread.LINE)


## 떨어지는 꼬리: 짧게 끊긴 불빛 토막 (머리는 불덩이).
func _draw_light(c: Node2D) -> void:
	var out := StarThread.new()
	var way := PackedVector2Array()
	if _t < drop_at():  # 솟는 별 셋의 꼬리
		for i in STARS:
			way.clear()
			for q in 8:
				way.append(spot(i, maxf(_t - q * 0.014, 0.0)))
			if way[0].distance_squared_to(way[7]) > 4.0:
				out.line(way, d.dive_tail_px * 0.6, Color(StarThread.WHITE, 1.0 - clampf((_t - d.dive_gather) / d.dive_breath, 0.0, 1.0)), true)
		out.flush(c, StarThread.LINE)
		return
	for s in DASH:
		way.clear()
		for q in 6:
			way.append(_fall(_t - d.dive_trail * lerpf(s.x, s.y, q / 5.0)))
		if way[0].distance_squared_to(way[5]) > 4.0:
			out.line(way, d.dive_tail_px * s.z, Color(CORE, clampf(1.0 - (_t - land_at()) / d.dive_trail, 0.0, 1.0)), true)
	out.flush(c, StarThread.LINE)


## 무거운 머리: 떨어지는 동안만, 닿으면 곧 꺼진다.
func _draw_head(c: Node2D) -> void:
	var a := clampf((_t - drop_at() + d.dive_breath * 0.5) / (d.dive_breath * 0.5), 0.0, 1.0) * clampf(1.0 - (_t - land_at()) / d.dive_sink, 0.0, 1.0)
	if a > 0.0:
		var out := StarThread.new()
		out.dot(_fall(_t), d.dive_head_px, a)
		out.flush(c, StarThread.glow())


func _draw_ground() -> void:
	if landed:
		var k := clampf((_t - land_at()) / d.dive_glow, 0.0, 1.0)
		var px := d.dive_splat * (0.75 + 0.25 * (1.0 - pow(1.0 - k, 5.0)))
		InkPaint.stamp(_ground, InkPaint.SPLAT, _aim, _turn, Vector2(px, px), Color(StarThread.INK, StarThread.INK.a * (1.0 - k * k)))
