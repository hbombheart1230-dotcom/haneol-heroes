class_name StarDiveFx
extends Node2D
## 유성 몰아치기 '꽂히는 별' (32, 메인 12-26 다시): 영웅 둘레를 돌던 별 셋이 하늘로 솟아 하나로 뭉치고, 큰 유성 하나가 가장 센 적에게 내리꽂힌다.
## 박자: 모임 0.25 → 짧은 숨 0.1 → 떨어짐 0.15 → 쾅. 쾅은 땅에서 (MeteorSkill.burst_at: 금·먹 터짐, 갈라짐, 돌), 몸을 덮는 그림은 없다.
## 떨어지기 dive_lock초 전에 자리를 정한다 (뛰어 피하면 빗나간다). 피해는 그 적에게만 한 번. 그리기 셋 (꼬리, 별, 유성).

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
	return fx


## 유성이 떨어지기 시작하는 때, 닿는 때.
func drop_at() -> float:
	return d.dive_gather + d.dive_breath


func land_at() -> float:
	return drop_at() + d.dive_fall


func reach() -> float:
	return skill.radius * d.dive_reach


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
	if _t >= land_at() + d.dive_trail:
		queue_free()


func _land() -> void:
	if not is_instance_valid(ctx.player):
		return
	skill.burst_at(ctx, _aim, reach())
	ctx.shake(d.dive_shake)
	if is_instance_valid(foe) and foe.global_position.distance_to(_aim) <= reach() + foe.body_radius * foe.size_mult and JeongForms.strike(ctx, foe, damage, true):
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
	return sky().lerp(_aim, k * k)


func _draw() -> void:
	var tails := StarTail.new()
	if _t < drop_at():
		var out := clampf((_t - d.dive_gather) / d.dive_breath, 0.0, 1.0)
		for i in STARS:
			var way := PackedVector2Array()
			for q in 8:
				way.append(spot(i, maxf(_t - q * 0.014, 0.0)))
			if way[0].distance_squared_to(way[7]) > 4.0:
				tails.add(way, d.dive_tail_px * 0.4, 1.0 - out, true)
		tails.flush(self)
		if out < 1.0:
			for i in STARS:
				StarTail.star(self, skill.orbit_art, spot(i, _t), Vector2.ONE * d.dive_star_px, Color(1, 1, 1, 1.0 - out))
	else:
		var way := PackedVector2Array()
		for q in 8:
			way.append(_fall(_t - d.dive_trail * q / 7.0))
		if way[0].distance_squared_to(way[7]) > 4.0:
			tails.add(way, d.dive_tail_px, clampf(1.0 - (_t - land_at()) / d.dive_trail, 0.0, 1.0), false, d.tail_color)
		tails.flush(self)
	if _t >= d.dive_gather and not landed:  # 별빛 속에서 유성이 부풀었다가 떨어진다
		var grow := smoothstep(0.0, 1.0, (_t - d.dive_gather) / d.dive_breath)
		var tilt := (-d.dive_from).angle() - deg_to_rad(skill.fall_angle_deg)
		StarRainFx.ball(self, skill.fall_art, _fall(_t), tilt, d.dive_px * lerpf(0.35, 1.0, grow), minf(grow * 2.0, 1.0))
		draw_set_transform(Vector2.ZERO)
