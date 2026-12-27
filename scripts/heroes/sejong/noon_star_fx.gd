class_name NoonStarFx
extends Node2D
## 짝패 '정오의 별'의 그림과 한 방 (32): 바늘 끝에 붙은 빛이 판의 눈금을 따라 돌다가, '오'에 서는 순간 판을 떠나 휘어 솟고, 그 빛이 별이 되어 가장 센 적의 머리 위로 떨어진다.
## 새 그림 없음: 붓 꼬리(StarTail)와 도는 별의 그림(33: 불덩이 대신), 유성의 터짐 그대로 (MeteorSkill.strike, 크기 eff.size배, 여진 없이 한 번). 닿기 lock_before초 전에 자리를 못박아, 비키면 빗나간다.
## 닿는 순간 적의 발밑에서 흙과 먹이 옆으로 퍼지고 (BossHitFx, 적 아래 층), 맞은 센 적은 크게 휘청이며, 둘레 졸병은 바깥으로 반 걸음 밀린다.
## 닿는 때(정오 + 0.36초)는 바늘이 '자' 쪽 적을 다시 훑기 전의 조용한 틈: 한 바퀴 끝에 두면 바늘 타격 그림에 묻혔다.

var ctx: SkillContext
var star: MeteorSkill
var eff: SynergyNoonStar
var foe: Enemy
var center := Vector2.ZERO
var plate := INF      # 해시계 판의 반지름 (밀린 졸병이 이 밖으로 나가지 않는다)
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
	_sound(eff.rise_sfx, eff.rise_db, eff.rise_pitch)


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
	if not landed and _out == INF and _t >= land_at():
		landed = true
		if is_instance_valid(ctx.player) and not ctx.player.is_dead():
			_land()
	queue_redraw()
	if _t >= land_at() + eff.star_stay or _t >= _out + eff.trail_time:
		queue_free()


func _land() -> void:
	var near := StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(aim, star.radius)), center)  # 판 가운데에서 340 안, 화면 안만 맞고 밀린다
	if is_instance_valid(foe) and foe in near:
		foe.health.damaged.connect(_reel, CONNECT_ONE_SHOT)
	for en in near:
		if en != foe:
			ctx.plain_hit(en)
	BossHitFx.play(eff.land_hit, aim, star.radius)
	var all := ctx.enemy_source
	ctx.enemy_source = func() -> Array: return near  # 유성의 타격도 그 적들에게만
	hits = star.strike(ctx, aim, star.damage, star.radius)
	ctx.enemy_source = all
	_sound(eff.land_sfx, eff.land_db, 1.0)
	for en in near:
		if en != foe and not CritterSwat.is_boss_tier(en) and en.launch and not en.launch.active():
			var out := en.global_position - aim
			out = out.normalized() if out.length_squared() > 0.01 else Vector2.UP
			var px := push_in(en.global_position, out, eff.push_px, center, plate)
			if px > 1.0:
				ComboSteps.launch(en, out, px)


## 순수: at에서 dir로 px만큼 밀 때, 가운데가 판(center, r) 밖으로 나가지 않는 만큼만 (판이 깨지는 피해를 벗어나지 않게).
static func push_in(at: Vector2, dir: Vector2, px: float, mid: Vector2, r: float) -> float:
	if not is_finite(r) or (at + dir * px).distance_to(mid) <= r:
		return px
	var off := at - mid
	var b := off.dot(dir)
	return clampf(-b + sqrt(maxf(b * b - off.length_squared() + r * r, 0.0)), 0.0, px) if off.length() < r else 0.0


## 맞은 센 적: 젖혀지는 크기만 크게 (그림만, 경직·자리는 유성 그대로).
func _reel(_e: Node, _k: int, _a: int, _i: int, _m: float, _p: int) -> void:
	if is_instance_valid(foe) and foe.reaction:
		foe.reaction.swell.call_deferred(eff.reel, foe.global_position - sky())


static func _sound(kind: StringName, db: float, pitch: float) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play_db(kind, db, pitch)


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
		_add(tails, light, 0.0, eff.light_px, minf(_t / 0.1, 1.0) * (1.0 - gone) * (1.0 - 0.45 * up), true, 1.0 - 0.6 * up)
	if _t > drop_at() and not landed:  # 닿은 뒤에는 터짐만: 남은 꼬리는 막대로 보였다
		_add(tails, fall, drop_at(), eff.tail_px, 1.0, false)
	tails.flush(self)
	var born := drop_at() - eff.bud_time  # 솟는 획의 끝에서 별이 맺힌다: 빛이 스러지고 별이 나기까지 비던 틈을 잇는다
	if _t < born or gone >= 1.0:
		return
	var grow := minf((_t - born) / eff.bud_time, 1.0)
	var k := clampf((_t - land_at()) / eff.star_stay, 0.0, 1.0) if landed else 0.0  # 닿으면 그 자리에 박혀 잠깐 남는다
	var at := aim if landed else (fall(_t) if _t >= drop_at() else light(_t))
	StarTail.star(self, star.orbit_art, at, Vector2.ONE * star.orbit_art_px * eff.size * lerpf(0.35, 1.0, grow) * (1.0 - 0.3 * k), Color(1, 1, 1, grow * (1.0 - k * k * k)))


func _add(tails: StarTail, path: Callable, from: float, px: float, fade: float, both: bool, long := 1.0) -> void:
	var line := PackedVector2Array()
	for q in 12:
		line.append(path.call(maxf(_t - eff.trail_time * long * q / 11.0, from)))
	if line[0].distance_squared_to(line[11]) > 4.0:
		tails.add(line, px, fade, both)
