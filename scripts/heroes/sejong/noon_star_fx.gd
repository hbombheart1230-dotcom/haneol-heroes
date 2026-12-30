class_name NoonStarFx
extends Node2D
## 짝패 '정오의 별'의 그림과 한 방 (32): 바늘 끝에 붙은 빛이 판의 눈금을 따라 돌다가, '오'에 서는 순간 판을 떠나 휘어 솟고, 하늘에서 별 하나가 작게 맺혀 가장 센 적 위로 곧게 떨어지고 닿는 순간 크게 핀다 (39: 둘레의 작은 별은 어수선해 뺐다, stars로 늘릴 수 있다; 33: 유성의 불덩이 대신, 비스듬히 하나가 박히는 꽂히는 별과 갈리게).
## 센 적에게 가는 첫 별만 굵은 금빛 붓 획으로 내리꽂히고, 닿은 자리에 세로로 긴 붓 별이 꽂혔다가 곧 걷힌다 (여섯이 다 같은 크기라 어느 별이 치는지 금빛 판 위에서 안 읽혔다).
## 새 그림 없음: 붓 꼬리(StarTail)와 도는 별의 그림, 유성의 터짐 그대로 (MeteorSkill.strike, 크기 eff.size배, 여진 없이 한 번). 닿기 lock_before초 전에 자리를 못박아, 비키면 빗나간다.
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
var _brush: MeshInstance2D  # 첫 별의 붓: 내리꽂히는 획 → 닿은 별
var _go := INF       # 판을 떠난 때
var _out := INF      # 떨어질 데가 없어 스러지는 때


func _ready() -> void:
	z_as_relative = false
	z_index = 5
	_brush = MeshInstance2D.new()
	_brush.material = SjBrushMesh.material({"kind": 1, "fly": 1.0, "age": 0.0, "tail": eff.lead_long, "split": true, "thick": eff.lead_px, "ink": Color(StarThread.INK, 1.0)})
	_brush.show_behind_parent = true  # 별 그림이 붓 획 앞에
	_brush.visible = false
	add_child(_brush)


## 정오: 이 적에게로 떠난다.
func launch(p_foe: Enemy) -> void:
	foe = p_foe
	_go = _t
	_brush.mesh = drop()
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
		_brush.mesh = rays()
		if is_instance_valid(ctx.player) and not ctx.player.is_dead():
			_land()
	_paint()
	queue_redraw()
	if _t >= land_at() + eff.star_stay or _t >= _out + eff.trail_time:
		queue_free()


func _land() -> void:
	var near := StrongestFoe.within(BeatHits.alive(ctx.enemies_in_radius(aim, star.radius)), center)  # 판 가운데에서 340 안만 맞고 밀린다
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
		foe.reaction.swell.call_deferred(eff.reel, foe.global_position - (rim(_go) + _leave() * reach))  # 빛이 떠난 쪽의 반대로 젖혀진다


static func _sound(kind: StringName, db: float, pitch: float) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play_db(kind, db, pitch)


## 빛이 도는 자리 (t초).
func rim(t: float) -> Vector2:
	return center + Vector2.from_angle(start + way * TAU * t / sweep) * reach


## 떠날 때 빛이 가던 쪽 (판의 접선).
func _leave() -> Vector2:
	return Vector2.from_angle(start + way * TAU * _go / sweep).orthogonal() * -way


## 별이 떨어지기 시작하는 하늘: 맞을 자리의 바로 위.
func sky() -> Vector2:
	return aim + eff.sky


## 빛의 자리: 눈금을 따라 돌다가 접선으로 떠나 하늘로 휘어 오른다.
func light(t: float) -> Vector2:
	if t <= _go:
		return rim(maxf(t, 0.0))
	var k := clampf((t - _go) / eff.rise_time, 0.0, 1.0)
	var a := rim(_go)
	var top := sky()
	return a.bezier_interpolate(a + _leave() * reach * 0.6, center + _leave() * reach * 0.95, top, k)


## 작은 별 i가 앉을 자리 (맞을 자리에서): 첫 별은 그 적의 발밑, 나머지는 둘레에 고르게 (맞는 넓이 안). 둘이면 양옆: 위아래에 앉으면 첫 별의 획과 겹쳤다.
func seat(i: int) -> Vector2:
	return Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / (eff.stars - 1)) * star.radius * eff.star_spread * Vector2(1.0, 0.7)


## 첫 별의 획: 하늘에서 맞을 자리까지 곧게 (자리는 _brush.position이 따라간다).
func drop() -> ArrayMesh:
	var way := PackedVector2Array()
	for q in 9:
		way.append(eff.sky * (1.0 - q / 8.0))
	var ways: Array[PackedVector2Array] = [way]
	return SjBrushMesh.ribbons(ways)


## 닿은 붓 별: 빛살 넷 (끝 → 가운데), 위가 길고 옆과 아래가 짧다: 땅에 꽂힌 별. 가운데가 가장 굵다 (hairs).
func rays() -> ArrayMesh:
	var ways: Array[PackedVector2Array] = []
	for out: Vector2 in [Vector2(eff.lead_ray.x, 0), Vector2(0, -eff.lead_ray.y), Vector2(-eff.lead_ray.x, 0), Vector2(0, eff.lead_ray.z)]:
		var way := PackedVector2Array()
		for q in 5:
			way.append(out * (1.0 - q / 4.0))
		ways.append(way)
	return SjBrushMesh.ribbons(ways)


func _paint() -> void:
	_brush.visible = _t > drop_at() and _out == INF
	if not _brush.visible:
		return
	var m := _brush.material as ShaderMaterial
	if not landed:
		var gone := clampf((_t - drop_at()) / eff.fall_time, 0.0, 1.0)
		_brush.position = aim
		m.set_shader_parameter("age", 1.0 - sqrt(1.0 - gone * gone))  # 획의 머리 = 떨어지는 별 (fall의 k²)
		return
	var k := clampf((_t - land_at()) / eff.lead_time, 0.0, 1.0)  # 크게 꽂혔다가 가늘어지며 걷힌다
	_brush.visible = k < 1.0
	_brush.position = aim - Vector2(0, eff.lead_lift)
	_brush.scale = Vector2.ONE * lerpf(eff.lead_pop, 1.0, 1.0 - pow(1.0 - k, 2.0))
	for row: Array in [["split", false], ["hairs", eff.lead_hairs], ["age", 1.0], ["tail", 1.0], ["thick", eff.lead_ray_px * (1.0 - 0.7 * k)], ["heat", 1.5 * (1.0 - minf(k * 2.0, 1.0))], ["faint", 1.0 - k * k * k]]:
		m.set_shader_parameter(row[0], row[1])


## 별 i가 떨어지기 시작하는 때와 닿는 때: 둘레의 작은 별이 하나씩 먼저 내리고, 첫 별이 한 방의 순간에 마지막으로 박힌다 (그림의 끝 = 맞는 때).
func span(i: int) -> Vector2:
	return Vector2(drop_at(), land_at()) if i == 0 else Vector2(drop_at() + eff.star_late * (i - 1), land_at() - eff.star_late * (eff.stars - i))


func fall(i: int, t: float) -> Vector2:
	var s := span(i)
	var k := clampf((t - s.x) / maxf(s.y - s.x, 0.01), 0.0, 1.0)
	return seat(i) + aim + eff.sky * (1.0 - k * k)


func _draw() -> void:
	var tails := StarTail.new()
	var up := clampf((_t - _go) / eff.rise_time, 0.0, 1.0)  # 오를수록 짧고 옅게: 길게 두면 곧은 막대로 보였다
	var gone := clampf((_t - _out) / eff.trail_time, 0.0, 1.0)
	if _t < drop_at() + eff.trail_time and gone < 1.0 and not landed:
		_add(tails, light, 0.0, eff.light_px, minf(_t / 0.1, 1.0) * (1.0 - gone) * (1.0 - 0.45 * up), true, 1.0 - 0.6 * up)
	var born := drop_at() - eff.bud_time  # 솟는 획의 끝에서 별들이 맺힌다: 빛이 스러지고 별이 나기까지 비던 틈을 잇는다
	var on := _t >= born and gone < 1.0
	if on:
		for i in range(1, eff.stars):  # 첫 별의 꼬리는 _brush. 닿은 별의 꼬리는 바로 걷힌다: 남으면 막대로 보였다
			if _t > span(i).x and _t < span(i).y:
				_add(tails, func(t: float) -> Vector2: return fall(i, t), span(i).x, eff.light_px, 1.0, false)
	tails.flush(self)
	if not on:
		return
	var grow := minf((_t - born) / eff.bud_time, 1.0)
	for i in eff.stars:
		var k := clampf((_t - span(i).y) / eff.star_stay, 0.0, 1.0)  # 닿으면 그 자리에 박혀 잠깐 남는다
		var at := fall(i, _t) - (Vector2(0, eff.lead_lift) if i == 0 and landed else Vector2.ZERO)
		StarTail.star(self, star.orbit_art, at, Vector2.ONE * star.orbit_art_px * (lead_size(k) if i == 0 else eff.star_small) * lerpf(0.35, 1.0, grow) * (1.0 - 0.3 * k), Color(1, 1, 1, grow * (1.0 - k * k * k)))


## 첫 별의 크기: 떨어질 때는 lead_fall 몫, 닿는 틀에 lead_pop배로 피었다가 곧 제 크기로 (k = 박혀 있는 몫).
func lead_size(k: float) -> float:
	return eff.lead_big * (lerpf(eff.lead_pop, 1.0, minf(k * 5.0, 1.0)) if landed else eff.lead_fall)


func _add(tails: StarTail, path: Callable, from: float, px: float, fade: float, both: bool, long := 1.0) -> void:
	var line := PackedVector2Array()
	for q in 12:
		line.append(path.call(maxf(_t - eff.trail_time * long * q / 11.0, from)))
	if line[0].distance_squared_to(line[11]) > 4.0:
		tails.add(line, px, fade, both, StarTail.GOLD)
