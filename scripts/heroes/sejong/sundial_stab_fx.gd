class_name SundialStabFx
extends Node2D
## 해시계 몰아치기 '멎은 바늘' (32, 메인 12-26 세 번째): 돌던 해시계 바늘(SundialNeedle, 완성의 그 그림)이 가장 센 적을 가리키며 뚝 멎고,
## 그 머리 위로 번쩍 들렸다가 끝이 발밑에 한 번 내려꽂혀 선다 (금빛은 꽂히는 순간만). 도는 그늘은 같은 바늘이 한 바퀴 쓰는 것: 둘은 움직임으로 갈린다.
## 꽂히는 순간 둘레 졸병은 멎고(피해 없음), 대장·중장은 멎지 않는다. 피해는 그 적만 한 번.
## 닿기 stab_lock초 전에 자리를 정한다: 그 뒤에 뛰어 피하면 빗나간다. 고른 자리에서 PICK 안에서만 따라간다. 그리기 둘 (바닥의 그림자·바늘, 몸 위 바늘).

const LAND := preload("res://data/vfx/hit/sejong_star.tres")

var ctx: SkillContext
var skill: SundialSkill
var foe: Enemy
var damage := 0
var gen := 0  ## 떠난 구역: 넘어가면 꽂지 않고 사라진다
var d: SundialFormData
var home := Vector2.ZERO
var start_ang := 0.0  ## 판의 바늘이 다 돌고 선 각: 여기서 이어 돈다
var landed := false
var hits := 0
var stopped := 0
var _t := 0.0
var _over: Node2D
var _dir_sign := 1.0
var _way := Vector2.UP  ## 판 가운데 → 적 (방향)
var _swing := 0.0  ## 판의 바늘이 선 각에서 적까지 도는 각 (라디안, 적어도 stab_swing): 고른 뒤에는 적이 걸은 만큼만 이어서 바뀐다
var _bend := 0.0  ## 멎은 각에서 내려꽂히는 쪽까지 돌아서는 각 (가까운 쪽, 들리기 시작하면 쪽을 바꾸지 않는다)


static func spawn(p_ctx: SkillContext, s: SundialSkill, at: Vector2, ang: float, p_foe: Enemy, p_damage: int) -> SundialStabFx:
	var fx := SundialStabFx.new()
	fx.ctx = p_ctx
	fx.skill = s
	fx.foe = p_foe
	fx.damage = p_damage
	fx.gen = CastLife.zone_of(p_ctx)
	fx.home = at
	fx.start_ang = ang
	fx.d = SundialFormData.get_default()
	fx._dir_sign = s.vfx_impact.piece_dir if s.vfx_impact else 1.0
	p_ctx.add_to_world(fx, p_foe.global_position)
	SjBrushMesh.under(fx)
	fx._over = Node2D.new()
	fx._over.draw.connect(fx._draw_over)
	fx.add_child(fx._over)
	fx._over.z_as_relative = false
	fx._over.z_index = 5  # 적 예고 테와 그 밑 채움보다 아래
	fx._aim()
	return fx


func land_at() -> float:
	return d.stab_rise + d.stab_hold + d.stab_fall


func _physics_process(delta: float) -> void:
	_t += delta
	if CastLife.over(ctx, gen):
		queue_free()
		return
	if not landed:
		if _t < land_at() - d.stab_lock:
			_aim()
		if _t >= land_at():
			landed = true
			_land()
	queue_redraw()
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
		var moved := _way.angle_to(off)
		_way = off.normalized()
		_swing += moved * _dir_sign
		_bend -= moved
	if _t <= 0.0:
		_swing = fposmod((_way.angle() - start_ang) * _dir_sign, TAU)
		_swing += TAU if _swing < d.stab_swing else 0.0
	if _t <= d.stab_rise:
		_bend = _way.angle_to(plunge())


func lands() -> bool:
	return is_instance_valid(foe) and foe.health.is_alive() and foe.global_position.distance_to(global_position) <= d.stab_hit + foe.body_radius * foe.size_mult


func _land() -> void:
	if lands() and JeongForms.strike(ctx, foe, damage, true):
		hits += 1
	for en in StrongestFoe.within(ctx.enemies_in_radius(home, d.stop_reach), home):
		if en.health.is_alive() and not CritterSwat.is_boss_tier(en):
			en.stun(d.stop_time)
			stopped += 1
	ctx.shake(d.stab_shake)
	if hits > 0:
		ctx.hit_stop(d.stab_stop)
	BossHitFx.play(LAND, global_position, d.stab_land)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_jing", 0.0)


## 순수: 바늘이 적을 가리키는 쪽에서 아직 남은 각 (라디안): 고르게 돌다가 뚝 멎고 살짝 되튄다.
func left(age: float) -> float:
	if age < d.stab_rise:
		return _swing * (1.0 - age / d.stab_rise)
	return -d.stab_kick * exp(-(age - d.stab_rise) * 26.0) * sin((age - d.stab_rise) * 60.0)


## 바늘이 들린 몫 (0 = 바닥, 1 = 다 들림): 멎어 있는 동안 들리고, 꽂힐 때 갈수록 빠르게 떨어진다.
func lifted(age: float) -> float:
	var f := clampf((age - d.stab_rise - d.stab_hold) / d.stab_fall, 0.0, 1.0)
	return raised(age) * (1.0 - f * f)


## 판에 누운 바늘이 일어서서 적 위로 옮겨 온 몫 (0~1).
func raised(age: float) -> float:
	return smoothstep(0.0, 1.0, (age - d.stab_rise) / d.stab_hold)


## 내려꽂히는 쪽: 늘 왼쪽 어깨 위에서 비스듬히 아래로 (바늘의 두꺼운 배가 몸 바깥을 보고, 몸은 가는 끝만 가린다).
func plunge() -> Vector2:
	return Vector2(d.stab_lean, 1.0).normalized()


## 바늘이 가리키는 쪽: 도는 동안은 판을 돌고, 들리며 아래로 돌아선다.
func way(age: float) -> Vector2:
	return _way.rotated(-_dir_sign * left(age) * (1.0 - raised(age)) + _bend * raised(age))


## 바늘 끝의 자리 (노드 기준, 노드 = 적의 발밑). 도는 동안은 판 가운데에 박힌 채, 들리며 적 머리 위로 옮겨 와, 발밑 (0, 0)에 꽂힌다.
func tip(age: float) -> Vector2:
	var spun := home - global_position + way(age) * d.needle_reach
	var high := d.stab_lift + (foe.body_radius * foe.size_mult * d.stab_lift_body if is_instance_valid(foe) else 0.0)
	return spun.lerp(plunge() * -high * lifted(age), raised(age)) + plunge() * d.stab_dig * dug(age)


## 닿고 나서 더 박힌 몫 (0~1): 닿는 순간의 멈칫(stab_stop)이 풀리며 한 번에 쑥.
func dug(age: float) -> float:
	var k := clampf((age - land_at()) / d.stab_dig_time, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


func _fade() -> float:
	var gone := clampf((_t - land_at()) / d.stab_stay, 0.0, 1.0)
	return 1.0 - gone * gone * gone


func _needle(c: Node2D) -> void:
	var needle := SundialNeedle.new()
	var long := d.needle_reach + d.needle_back
	var gold := 1.0 - clampf((_t - land_at()) / d.stab_gold_time, 0.0, 1.0) if landed else 0.0
	var color := Color(Color.WHITE.lerp(d.stab_gold, gold), _fade())
	for i in range(2, -1, -1):  # 도는 동안만 뒤에 옅은 잔상
		var at := _t - 0.035 * i
		if i > 0 and (at < 0.0 or _t > d.stab_rise):
			continue
		needle.add(tip(at) - way(at) * long, tip(at), Color(color, color.a * (1.0 if i == 0 else 0.4 - 0.12 * i)))
	needle.flush(c)


## 바닥: 선 바늘이 발밑에서 뒤로 눕히는 그림자, 들리지 않은 동안은 바늘도 (몸 뒤).
func _draw() -> void:
	var up := raised(_t)
	if up > 0.0:
		var shade := SundialNeedle.new()
		shade.add(_way * d.needle_reach * d.stab_shadow, Vector2.ZERO, Color(SundialNeedle.SHADOW, SundialNeedle.SHADOW.a * up * _fade()), SundialNeedle.THICK * d.stab_shadow)
		shade.flush(self)
	if not _in_air():
		_needle(self)


## 몸 위로는 들렸다 꽂히는 순간만.
func _draw_over() -> void:
	if _in_air():
		_needle(_over)


func _in_air() -> bool:
	return _t > d.stab_rise and _t < land_at() + d.stab_over
