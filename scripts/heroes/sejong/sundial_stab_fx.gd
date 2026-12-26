class_name SundialStabFx
extends Node2D
## 해시계 몰아치기 '멎은 바늘' (32, 메인 12-26 다시): 돌던 바늘 그림자가 가장 센 적을 가리키며 뚝 멎고, 그 그림자 줄을 따라
## 가는 금빛 붓 획 하나가 바깥에서 발밑으로 꽂혀 바닥이 짧게 갈라진다. 바늘 그림은 없다: 그늘과 빛만. 몸 뒤 바닥 층, 몸 위로는 닿는 순간만.
## 꽂히는 순간 둘레 졸병은 멎고(피해 없음), 대장·중장은 멎지 않는다. 피해는 그 적만 한 번.
## 닿기 stab_lock초 전에 자리를 정한다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그리기 셋 (그늘, 빛, 몸 위 빛).

const LAND := preload("res://data/vfx/hit/sejong_star.tres")
const SEG := 9

var ctx: SkillContext
var skill: SundialSkill
var foe: Enemy
var damage := 0
var d: SundialFormData
var home := Vector2.ZERO
var landed := false
var hits := 0
var stopped := 0
var _t := 0.0
var _light: Node2D
var _over: Node2D
var _dir_sign := 1.0
var _way := Vector2.UP  ## 판 가운데 → 적 (방향)
var _long := 140.0      ## 그늘의 길이 (가까운 적이면 발밑을 지나 바깥까지)


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, p_foe: Enemy, p_damage: int) -> SundialStabFx:
	var fx := SundialStabFx.new()
	fx.ctx = p_ctx
	fx.skill = s
	fx.foe = p_foe
	fx.damage = p_damage
	fx.home = at
	fx.d = SundialFormData.get_default()
	fx._dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
	p_ctx.add_to_world(fx, p_foe.global_position)
	SjBrushMesh.under(fx)
	fx._light = StarThread.light(fx, fx._draw_light)
	fx._over = StarThread.light(fx, fx._draw_over)
	fx._over.z_as_relative = false
	fx._over.z_index = 5  # 적 예고 테와 그 밑 채움보다 아래
	fx._aim()
	return fx


func land_at() -> float:
	return d.stab_rise + d.stab_hold + d.stab_fall


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		queue_free()
		return
	if not landed:
		if _t < land_at() - d.stab_lock:
			_aim()
		if _t >= land_at():
			landed = true
			_land()
	queue_redraw()
	_light.queue_redraw()
	_over.queue_redraw()
	if _t >= land_at() + d.stab_stay:
		queue_free()


## 고른 적의 발밑으로. 쓰러졌으면 다음 센 적, 없으면 그 자리.
func _aim() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(home, StrongestFoe.PICK), home))
		if next == null:
			return
		foe = next
	var off := (foe.global_position - home).limit_length(StrongestFoe.PICK)
	global_position = home + off
	if off.length() > 20.0:
		_way = off.normalized()
	_long = maxf(off.length(), d.stab_least)


func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.stab_hit + foe.body_radius * foe.size_mult


func _land() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	for en in StrongestFoe.fair(ctx.enemies_in_radius(home, d.stop_reach), home):
		if en.health.is_alive() and not CritterSwat.is_boss_tier(en):
			en.stun(d.stop_time)
			stopped += 1
	ctx.shake(d.stab_shake)
	if hits > 0:
		ctx.hit_stop(d.stab_stop)
	BossHitFx.play(LAND, global_position, d.stab_land)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_jing", 0.0)


## 순수: 그늘이 적을 가리키는 쪽에서 아직 남은 각 (라디안): 고르게 돌다가 뚝 멎고 살짝 되튄다.
func left(age: float) -> float:
	if age < d.stab_rise:
		return d.stab_swing * (1.0 - age / d.stab_rise)
	return -d.stab_kick * exp(-(age - d.stab_rise) * 26.0) * sin((age - d.stab_rise) * 60.0)


## 금빛 획의 머리 (노드 기준): 바깥에서 발밑 (0, 0)으로.
func tip(age: float) -> Vector2:
	var f := clampf((age - d.stab_rise - d.stab_hold) / d.stab_fall, 0.0, 1.0)
	return _way * d.stab_from * (1.0 - f * f)


## 돌다 멎는 그늘 한 획 (도는 그늘과 같은 모습): 판 가운데서 적의 발밑을 지나 바깥까지. 멎는 순간 앞날의 금빛이 굵어진다.
func _draw() -> void:
	var gone := clampf((_t - land_at()) / d.stab_stay, 0.0, 1.0)
	var grow := 1.0 - pow(1.0 - clampf(_t / (d.stab_rise * 0.5), 0.0, 1.0), 3.0)
	var root := home - global_position
	var brush := SundialTurnFx.ShadeStroke.new()
	for i in range(2, -1, -1):  # 도는 동안만 뒤에 마른 붓결이 끌린다
		var back := left(_t - 0.035 * i)
		if i > 0 and absf(back - left(_t)) < 0.02:
			continue
		var side := _way.rotated(-_dir_sign * back)
		var way := PackedVector2Array()
		for q in SEG:
			way.append(root + side * lerpf(14.0, _long * grow, float(q) / (SEG - 1)))
		brush.add(way, d.stab_shade_px * (1.0 - 0.2 * i), Color(d.shade_color, d.shade_color.a * (1.0 - gone * gone) * pow(0.45, i)))
	var side2 := _way.rotated(-_dir_sign * left(_t))
	var rim := PackedVector2Array()
	for q in SEG:
		var f := float(q) / (SEG - 1)
		rim.append(root + side2 * lerpf(14.0, _long * grow * 0.99, f) + side2.orthogonal() * -_dir_sign * d.stab_shade_px * 0.3 * minf(f * 2.0, 1.0))
	var pop := exp(-maxf(_t - d.stab_rise, 0.0) * 14.0) if _t >= d.stab_rise else 0.0
	brush.add(rim, d.stab_shade_px * (0.11 + 0.12 * pop), Color(d.edge_color, d.edge_color.a * (1.0 - gone * gone)))
	brush.flush(self)


## 그림자 줄을 따라 바깥에서 꽂히는 가는 금빛 한 획: 뒤가 뾰족하게 스러지고, 닿은 뒤 발밑으로 빨려 들며 걷힌다.
func _gold(c: Node2D) -> void:
	var from := d.stab_rise + d.stab_hold
	if _t < from:
		return
	var gone := clampf((_t - land_at()) / (d.stab_stay * 0.6), 0.0, 1.0)
	var head := tip(_t)
	var tail := (_way * d.stab_from).lerp(head, gone)
	if gone >= 1.0 or head.distance_squared_to(tail) < 16.0:
		return
	var out := StarThread.new()
	for lay: Array in [[1.0, StarThread.HALO], [0.45, StarThread.WHITE]]:
		var way := PackedVector2Array()
		for q in SEG:
			way.append(head.lerp(tail, float(q) / (SEG - 1)))
		out.line(way, d.stab_light_px * lay[0], Color(lay[1], 1.0 - gone * gone), true)
	out.flush(c, StarThread.LINE)


func _draw_light(c: Node2D) -> void:
	_gold(c)


## 몸 위로는 닿는 순간만.
func _draw_over(c: Node2D) -> void:
	if landed and _t < land_at() + d.stab_over:
		_gold(c)
