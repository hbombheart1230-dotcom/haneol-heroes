class_name NoonStarFx
extends Node2D
## 짝패 '정오의 별'의 그림과 한 방 (32): 빛 한 줄기가 해시계 바늘을 타고 '오' 글자까지 달려가 하늘로 솟고, 그 빛이 유성이 되어 가장 센 적의 머리 위로 떨어진다.
## 새 그림 없음: 붓 꼬리(StarTail)와 0장 유성의 그림·터짐·타수 그대로 (MeteorSkill.strike). 닿기 lock_before초 전에 자리를 못박아, 비키면 빗나간다.

var ctx: SkillContext
var star: MeteorSkill
var eff: SynergyNoonStar
var foe: Enemy
var center := Vector2.ZERO
var tip := Vector2.ZERO
var aim := Vector2.ZERO
var hits := 0
var landed := false
var _t := 0.0


static func spawn(p_ctx: SkillContext, s: MeteorSkill, e: SynergyNoonStar, p_foe: Enemy, p_center: Vector2, p_tip: Vector2) -> NoonStarFx:
	var n := NoonStarFx.new()
	n.ctx = p_ctx
	n.star = s
	n.eff = e
	n.foe = p_foe
	n.center = p_center
	n.tip = p_tip
	n._track()
	n.z_as_relative = false
	n.z_index = 5
	p_ctx.add_to_world(n, Vector2.ZERO)
	return n


func drop_at() -> float:
	return eff.run_time + eff.rise_time


func land_at() -> float:
	return drop_at() + eff.fall_time


## 맞을 자리: 그 적의 발밑 (판 가운데에서 340 안). 쓰러졌으면 마지막 자리 그대로.
func _track() -> void:
	if is_instance_valid(foe) and foe.health.is_alive():
		aim = center + (foe.global_position - center).limit_length(StrongestFoe.PICK)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < land_at() - eff.lock_before:
		_track()
	if not landed and _t >= land_at():
		landed = true
		if is_instance_valid(ctx.player) and not ctx.player.is_dead():
			hits = star.strike(ctx, aim, star.damage, star.radius)
	queue_redraw()
	if _t >= land_at() + eff.trail_time:
		queue_free()


## 솟는 빛의 자리: 판 가운데 → 바늘 끝 '오' → 하늘.
func light(t: float) -> Vector2:
	if t < eff.run_time:
		return center.lerp(tip, clampf(t / eff.run_time, 0.0, 1.0))
	var k := clampf((t - eff.run_time) / eff.rise_time, 0.0, 1.0)
	var top := aim + eff.sky
	return tip.bezier_interpolate(tip + (tip - center) * 0.5, Vector2(lerpf(tip.x, top.x, 0.4), top.y), top, k)


func fall(t: float) -> Vector2:
	var k := clampf((t - drop_at()) / eff.fall_time, 0.0, 1.0)
	return (aim + eff.sky).lerp(aim, k * k)


func _draw() -> void:
	var tails := StarTail.new()
	if _t < drop_at() + eff.trail_time:
		_add(tails, light, 0.0, eff.light_px, 1.0, true)
	if _t > drop_at():
		_add(tails, fall, drop_at(), eff.tail_px, clampf(1.0 - (_t - land_at()) / eff.trail_time, 0.0, 1.0), false)
	tails.flush(self)
	if _t >= drop_at() and not landed:
		var grow := minf((_t - drop_at()) / 0.06, 1.0)
		StarRainFx.ball(self, star.fall_art, fall(_t), (-eff.sky).angle() - deg_to_rad(star.fall_angle_deg), star.fall_size * lerpf(0.5, 1.0, grow), grow)
		draw_set_transform(Vector2.ZERO)


func _add(tails: StarTail, path: Callable, from: float, px: float, fade: float, both: bool) -> void:
	var way := PackedVector2Array()
	for q in 10:
		way.append(path.call(maxf(_t - eff.trail_time * q / 9.0, from)))
	if way[0].distance_squared_to(way[9]) > 4.0:
		tails.add(way, px, fade, both, MeteorFormData.get_default().tail_color)
