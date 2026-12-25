class_name SundialStabFx
extends Node2D
## 해시계 몰아치기 '멎은 바늘' (32): 판에서 빠져나온 해시계 바늘이 가장 센 적의 머리 위에 떠서 멎었다가 곧게 내리꽂힌다.
## 꽂히는 순간 둘레 졸병은 멎고(피해 없음), 대장·중장은 멎지 않는다. 피해는 그 적만 한 번.
## 닿기 stab_lock초 전에 자리를 정한다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그리기 둘 (해시계 바늘 그림 그대로, 떨어지며 끌리는 붓빛).

const TIP := Vector2(0.799, 0.508)  ## 그림 속 바늘 끝 (칸)
const LAND := preload("res://data/vfx/hit/sejong_star.tres")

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
var _tall := 90.0
var _light: Node2D


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, p_foe: Enemy, p_damage: int) -> SundialStabFx:
	var fx := SundialStabFx.new()
	fx.ctx = p_ctx
	fx.skill = s
	fx.foe = p_foe
	fx.damage = p_damage
	fx.home = at
	fx.d = SundialFormData.get_default()
	fx.z_as_relative = false
	fx.z_index = 5  # 적 예고 테와 그 밑 채움보다 아래
	p_ctx.add_to_world(fx, p_foe.global_position)
	fx._light = StarThread.light(fx, fx._draw_light)
	fx._light.show_behind_parent = true  # 바늘이 앞에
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
	if _t >= land_at() + d.stab_stay:
		queue_free()


## 고른 적의 발밑으로. 쓰러졌으면 다음 센 적, 없으면 그 자리.
func _aim() -> void:
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(home, StrongestFoe.PICK), home))
		if next == null:
			return
		foe = next
	_tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	global_position = home + (foe.global_position - home).limit_length(StrongestFoe.PICK)


func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.stab_hit + foe.body_radius * foe.size_mult


func _land() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	for en in ctx.enemies_in_radius(home, d.stop_reach):
		if en.health.is_alive() and not CritterSwat.is_boss_tier(en):
			en.stun(d.stop_time)
			stopped += 1
	ctx.shake(d.stab_shake)
	if hits > 0:
		ctx.hit_stop(d.stab_stop)
	BossHitFx.play(LAND, global_position, d.stab_land)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_jing", 0.0)


## 바늘 끝의 자리 (노드 기준)와 바늘이 누운 각: 판 가운데 → 머리 위 → 발밑.
func pose(age: float) -> Vector3:
	var over := Vector2(0, -_tall - d.stab_lift)
	var k := clampf(age / d.stab_rise, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	if age < d.stab_rise + d.stab_hold:
		var p := (home - global_position).lerp(over, k)
		return Vector3(p.x, p.y, lerpf(-PI * 0.5, PI * 0.5, k))  # 위를 보다가 뒤집혀 아래를 겨눈다
	var f := clampf((age - d.stab_rise - d.stab_hold) / d.stab_fall, 0.0, 1.0)
	return Vector3(0, lerpf(over.y, -_tall * 0.1, f * f), PI * 0.5)


func _draw() -> void:
	var art := skill.mark_art
	if art == null:
		return
	var p := pose(_t)
	var a := clampf(_t / 0.08, 0.0, 1.0) * clampf(1.0 - (_t - land_at() - d.stab_stay * 0.45) / (d.stab_stay * 0.55), 0.0, 1.0)
	var px := Vector2(d.stab_px, d.stab_px * art.get_height() / maxf(art.get_width(), 1.0))
	draw_set_transform(Vector2(p.x, p.y), p.z)
	draw_texture_rect(art, Rect2(-TIP * px, px), false, Color(1, 1, 1, a))
	draw_set_transform(Vector2.ZERO)


## 떨어지는 바늘 뒤로 금빛 붓 자취가 끌리고 곧 걷힌다.
func _draw_light(c: Node2D) -> void:
	var from := d.stab_rise + d.stab_hold
	if _t < from:
		return
	var gone := clampf((_t - land_at()) / d.stab_stay, 0.0, 1.0)
	var top := pose(from)
	var tip := pose(_t)
	var out := StarThread.new()
	var high := Vector2(0, top.y - d.stab_px * 0.8)
	var foot := Vector2(tip.x, tip.y)
	out.line(PackedVector2Array([foot, foot.lerp(high, 0.5), high]), d.stab_light_px * (1.0 - 0.75 * gone), Color(StarThread.HALO, 1.0 - gone))
	out.flush(c, StarThread.LINE)
