class_name SynergyInkButterfly
extends SynergyCall
## 사임당 짝패 '먹에서 난 나비' (32, 메인 12-26): 발묵(dash)의 먹이 걷히는 순간 남은 먹이 반으로 접혔다 펴지며 큰 나비 한 마리가 되고, 떼 위를 한 번 쓸고 지나가 먹으로 흩어진다 (InkButterflyFx).
## 나비가 지나간 길에 닿은 적은 한 번만 맞는다. 풀벌레(tap)가 아니다: 붙지 않고, 털리지 않고, 쌓임·매화의 큰 나비와 따로인 발묵의 한 번 피해다.
## 가까이에 칠 적이 없으면 안 난다. delay = 먹이 걷히는 때에서 늦는 초. call_mult = 졸병에게 주는 몫 (발묵 한 번 번짐의 피해에서).

const LEFT := 0.35  ## 나비가 된 뒤 땅에 남는 먹의 진하기
const STEPS := 10  ## 나는 길을 나눠 치는 수

## 대장급에게 주는 몫.
@export var boss_mult: float = 0.5
## 나는 길이와 닿는 옆 폭 (px). 내달리고 멈춘 자리에서 340 안에서 끝난다.
@export var reach: float = 250.0
@export var half: float = 95.0


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var ink := (ctx.skill if ctx and call_def(ctx) else null) as InkBleedSkill
	if ink == null or not ctx.player.is_inside_tree():
		return null
	var now := SynergyMark.now()
	if float(ctx.player.get_meta(_key(), -INF)) > now:
		return null
	ctx.player.set_meta(_key(), now + lock)
	var line := path_of(ctx, ink)
	var home := ctx.player.global_position  # 내달리고 멈춘 자리: 340은 여기서 잰다
	var mine := SynergyEcho.fresh(ctx, bare(ink))
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player.get_parent(), ink.duration + delay, func() -> void:
		if not CastLife.over(ctx, gen) and rise(mine, line, home):
			lift_ink(ctx)
			VfxClear.hurry(inks(ink), (line[0] + line[1]) * 0.5, line[0].distance_to(line[1]) * 0.5 + ink.width, InkButterflyFx.SHUT))  # 끝에 터진 먹이 접히는 먹으로 이어진다
	return null


## 걷을 먹: 끝에 터진 꽃 (완성은 베낀 그림으로 터진다).
static func inks(s: InkBleedSkill) -> Array:
	return [s._bloom_of(s.finale_vfx)]


## 적마다 붙는 맞음 그림이 없는 발묵 (나비의 한 번은 나비가 긋는 획 몇만 보인다).
static func bare(s: InkBleedSkill) -> InkBleedSkill:
	var c := s.duplicate() as InkBleedSkill
	c.vfx_hit = null
	c.soldier_fill = PackedFloat32Array()  # 졸병 채움은 좁아진 먹길의 몫이다: 나비의 크기는 좁아지지 않았다
	return c


## 발묵이 번지는 길 [a, b] (InkBleedSkill.cast와 같은 셈).
static func path_of(ctx: SkillContext, s: InkBleedSkill) -> PackedVector2Array:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	var to: Vector2 = ctx.get_meta(&"dash_aim", Vector2.ZERO)
	if to != Vector2.ZERO:
		a = b
		b = a + to.normalized() * maxf(to.length() + s.width * 0.5, s.min_length)
	elif a.distance_to(b) < s.min_length:
		a = b - ctx.player.facing * s.min_length
	return PackedVector2Array([a, b])


## 한 번 맞는 피해: 발묵이 한 번 번져 다 치는 피해의 몫.
func damage_to(s: InkBleedSkill, en: Enemy) -> int:
	var once := s.finale_damage + s.damage * ceili(s.duration / maxf(s.interval, 0.01))
	return maxi(roundi(once * (boss_mult if StrongestFoe.rank(en) >= 2 else call_mult)), 1)


## 먹이 걷힌다: 나는 길을 정하고 그림과 피해를 함께 낸다. 반환: 났나.
func rise(ctx: SkillContext, line: PackedVector2Array, home: Vector2) -> bool:
	if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
		return false
	var from := (line[0] + line[1]) * 0.5
	var foes := StrongestFoe.in_sight(hittable(ctx.enemies_in_radius(home, StrongestFoe.PICK), home))  # 겨눌 때만 화면 안
	if foes.is_empty():
		return false
	var dir := aim(from, foes, home)
	var way := SaBrushBatch.arc(from, from + dir * room(from, home, dir), 0.14, 12)
	var fx := InkButterflyFx.start(ctx, line, way)
	if ctx.fx and label != "":
		ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), label, color)
	if Feedback.instance:
		Feedback.instance.play(&"mat_brush", 0.0)
	var done := {}
	var gen := CastLife.zone_of(ctx)
	for i in STEPS:
		TickDelay.after(ctx.player.get_parent(), InkButterflyFx.LIFT + InkButterflyFx.FLY * (i + 0.5) / STEPS, func() -> void:
			if CastLife.over(ctx, gen):
				return
			var a := SaBrushBatch.along(way, float(i) / STEPS)
			var b := SaBrushBatch.along(way, float(i + 1) / STEPS)
			for en in hittable(ctx.enemies_near_segment(a, b, half), home):
				if not done.has(en.get_instance_id()):
					if done.is_empty() and Feedback.instance:
						Feedback.instance.play(HitImpact.data().thud_sfx, 0.0)
					done[en.get_instance_id()] = true
					if ctx.hit(en, damage_to(ctx.skill as InkBleedSkill, en), false) and is_instance_valid(fx):  # 틱 타격(tick_hit)이 아니다: 적마다 검은 획이 붙지 않게, 획은 나비가 몇만 긋는다
						fx.mark(en))
	return true


## 접혀 올라간 먹: 거듭 번짐이 아직 남았으면 그 그림만 옅게 (자리는 보이게, 판정·느려짐은 그대로). 반환: 옅어진 수.
static func lift_ink(ctx: SkillContext) -> int:
	var n := 0
	if is_instance_valid(ctx.world):
		for z in ctx.world.get_children():
			if z is DamageZone and (z as DamageZone).ctx == ctx and (z as DamageZone)._age > 0.5:
				(z as DamageZone).art_share *= LEFT
				n += 1
			elif z is SaInkPathFx and (z as SaInkPathFx).ctx == ctx and (z as SaInkPathFx)._t > 0.5:  # 주된 먹은 붓길이다: 거듭 번짐이 아직 치는 자리만큼 옅게 남는다
				(z as SaInkPathFx).thin(LEFT)
	return n


## 지금 칠 수 있는 적만 (home에서 340 안, 화면 밖이라도, 숨거나 무적이 아닌).
static func hittable(foes: Array[Enemy], home: Vector2) -> Array[Enemy]:
	return StrongestFoe.within(BeatHits.alive(foes), home).filter(func(e: Enemy) -> bool: return e.health.damageable and e.damage_mult() > 0.0)


## from에서 dir로 나는 길이: 그림도 home에서 340 안에서 끝난다. 순수 계산.
func room(from: Vector2, home: Vector2, dir: Vector2) -> float:
	return maxf(reach * CanvasForms.room(from, home, dir, reach), 40.0)


## 가장 많이 쓸고 가는 쪽 (열여섯 갈래와 적마다의 쪽: 멀리 혼자 선 적도 놓치지 않게). 대장급은 졸병 셋으로 센다. 순수 계산.
func aim(from: Vector2, foes: Array[Enemy], home: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var top := -1.0
	var ways: Array[Vector2] = []
	for i in 16:
		ways.append(Vector2.from_angle(TAU * i / 16.0))
	for e in foes:
		if e.global_position.distance_squared_to(from) > 1.0:
			ways.append(from.direction_to(e.global_position))
	for dir in ways:
		var n := 0.0
		var far := from + dir * room(from, home, dir)
		for e in foes:
			var off := e.global_position.distance_to(Geometry2D.get_closest_point_to_segment(e.global_position, from, far))
			if off <= half:
				n += (3.0 if StrongestFoe.rank(e) >= 2 else 1.0) * (1.1 - 0.2 * off / half)
		if n > top:
			top = n
			best = dir
	return best
