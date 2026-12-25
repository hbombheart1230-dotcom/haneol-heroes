class_name NoonStarFx
extends Node2D
## 짝패 '정오의 별'의 그림과 한 방 (32): 바늘 끝에 붙은 빛이 판의 눈금을 따라 돌다가, '오'에 서는 순간 판을 떠나 휘어 솟고, 그 빛이 유성이 되어 가장 센 적의 머리 위로 떨어진다.
## 새 그림 없음: 붓 꼬리(StarTail)와 0장 유성의 그림·터짐·타수 그대로 (MeteorSkill.strike). 닿기 lock_before초 전에 자리를 못박아, 비키면 빗나간다.
## 닿는 때(정오 + 0.32초)는 바늘이 '자' 쪽 적을 다시 훑기 전의 조용한 틈: 한 바퀴 끝에 두면 바늘 타격 그림에 묻혔다.

var ctx: SkillContext
var star: MeteorSkill
var eff: SynergyNoonStar
var foe: Enemy
var center := Vector2.ZERO
var reach := 280.0   # 빛이 도는 반지름 (십이지 글자 자리)
var start := 0.0     # 바늘이 떠나는 각
var way := 1.0       # 도는 쪽
var sweep := 0.9
var aim := Vector2.ZERO
var hits := 0
var landed := false
var _t := 0.0
var _go := INF       # 판을 떠난 때
var _out := INF      # 떨어질 데가 없어 스러지는 때


func _ready() -> void:
	z_as_relative = false
	z_index = 5


## 정오: 이 적에게로 떠난다.
func launch(p_foe: Enemy) -> void:
	foe = p_foe
	_go = _t
	_track()


func fade_out() -> void:
	_out = minf(_out, _t)


func drop_at() -> float:
	return _go + eff.rise_time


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
	if _t >= land_at() + eff.trail_time or _t >= _out + eff.trail_time:
		queue_free()


## 빛이 도는 자리 (t초).
func rim(t: float) -> Vector2:
	return center + Vector2.from_angle(start + way * TAU * t / sweep) * reach


## 떠날 때 빛이 가던 쪽 (판의 접선).
func _leave() -> Vector2:
	return Vector2.from_angle(start + way * TAU * _go / sweep).orthogonal() * -way


## 유성이 떨어지기 시작하는 하늘: 빛이 돌아 올라온 쪽.
func sky() -> Vector2:
	var side := signf((rim(_go) + _leave() * reach - aim).x)
	return aim + Vector2(eff.sky.x * (side if side != 0.0 else 1.0), eff.sky.y)


## 빛의 자리: 눈금을 따라 돌다가 접선으로 떠나 하늘로 휘어 오른다.
func light(t: float) -> Vector2:
	if t <= _go:
		return rim(maxf(t, 0.0))
	var k := clampf((t - _go) / eff.rise_time, 0.0, 1.0)
	var a := rim(_go)
	var top := sky()
	return a.bezier_interpolate(a + _leave() * reach * 0.6, center + _leave() * reach * 0.95, top, k)


func fall(t: float) -> Vector2:
	var k := clampf((t - drop_at()) / eff.fall_time, 0.0, 1.0)
	return sky().lerp(aim, k * k)


func _draw() -> void:
	var tails := StarTail.new()
	var up := clampf((_t - _go) / eff.rise_time, 0.0, 1.0)  # 오를수록 짧고 옅게: 길게 두면 곧은 막대로 보였다
	var gone := clampf((_t - _out) / eff.trail_time, 0.0, 1.0)
	if _t < drop_at() + eff.trail_time and gone < 1.0 and not landed:
		_add(tails, light, 0.0, eff.light_px, minf(_t / 0.1, 1.0) * (1.0 - gone) * (1.0 - 0.7 * up), true, 1.0 - 0.65 * up)
	if _t > drop_at() and not landed:  # 닿은 뒤에는 터짐만: 남은 꼬리는 막대로 보였다
		_add(tails, fall, drop_at(), eff.tail_px, 1.0, false)
	tails.flush(self)
	if _t >= drop_at() and not landed:
		var grow := minf((_t - drop_at()) / 0.05, 1.0)
		StarRainFx.ball(self, star.fall_art, fall(_t), (aim - sky()).angle() - deg_to_rad(star.fall_angle_deg), star.fall_size * lerpf(0.6, 1.0, grow), grow)
		draw_set_transform(Vector2.ZERO)


func _add(tails: StarTail, path: Callable, from: float, px: float, fade: float, both: bool, long := 1.0) -> void:
	var line := PackedVector2Array()
	for q in 12:
		line.append(path.call(maxf(_t - eff.trail_time * long * q / 11.0, from)))
	if line[0].distance_squared_to(line[11]) > 4.0:
		tails.add(line, px, fade, both)
