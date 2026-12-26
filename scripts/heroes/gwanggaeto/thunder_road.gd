class_name ThunderRoad
extends RefCounted
## 짝패 '벼락 길' (벽력돌파 + 낙뢰, 32): 내달린 길의 처음부터 끝까지 하늘 벼락이 한 걸음씩 뒤따라 떨어진다.
## 한 자리에 한 번, 갈수록 굵고 마지막이 가장 크다. 천둥이 길을 태우고 난 뒤에 시작해 따로 읽힌다.
## 맞는 것은 떨어지는 그 순간 그 자리에 있는 적 (맞는 곳 = 보이는 곳), 한 적은 한 줄기만.

const BOLTS := 5
const THIN := 0.4   ## 첫 벼락의 굵기 (끝 큰 벼락에 대한 몫)
const THICK := 0.95  ## 마지막 벼락의 굵기
const STAY := 0.12  ## 꽂힌 뒤 서 있는 시간 (초)
const STAY_LAST := 0.07  ## 마지막은 앞에 선 대장을 덮으므로 0.1초 안에 걷는다 (땅 갈라짐은 남는다)
const PAST := 70.0   ## 마지막 벼락은 길 끝(영웅)을 이만큼 지나 앞의 적에게 (px)
const SFX := &"mat_lightning"


## i번째 벼락이 떨어지는 자리: 길의 처음부터 영웅 바로 앞까지 고르게.
static func spot(a: Vector2, b: Vector2, i: int, n: int) -> Vector2:
	return a.lerp(b + (b - a).normalized() * PAST, float(i) / maxi(n - 1, 1))


## l = 낙뢰 (피해·번짐의 자료), start = 첫 벼락까지 초. 반환: 지금 길 위에 선 적 수.
static func strike(l: LightningSkill, ctx: SkillContext, a: Vector2, b: Vector2, n: int, beat: float, start: float) -> int:
	if n <= 0 or ctx == null or ctx.player == null:
		return 0
	a = b + (a - b).limit_length(maxf(StrongestFoe.PICK - l.splash_radius, 0.0))  # 340 밖에는 그림도 안 떨어진다
	ctx = _bare(ctx)
	var rake := WaveRake.standalone(ctx, a.lerp(b, 0.5), l.crackle_interval)
	rake.sfx = SFX
	if l.has_meta(SynergyThunderRoad.RUN):  # 구역을 넘거나 쓰러지면 함께 그만둔다
		(l.get_meta(SynergyThunderRoad.RUN) as SynergyThunderRoad.RoadRun).rake = rake
	var storm := GwStorm.of(ctx.fx) if is_instance_valid(ctx.fx) else null
	var struck := {}
	var near := {}
	var shown := {}  # 떨어지기로 한 벼락: 그 자리가 화면 밖이면 그림도 피해도 없다
	for i in n:
		var at := spot(a, b, i, n)
		var k := float(i) / maxi(n - 1, 1)
		rake.schedule_fx(maxf(start + beat * i - GwStorm.FALL, 0.0), func() -> void:
			if not _seen(ctx, at):
				return
			shown[i] = true
			if is_instance_valid(storm):
				storm.fall(at, GwStorm.FALL, true, false, 0, lerpf(THIN, THICK, k), STAY if k < 1.0 else STAY_LAST, maxf(beat - GwStorm.FALL, 0.02) if k < 1.0 else 0.0))  # 다음 벼락이 떨어지기 시작하면 앞의 것은 반으로
		rake.schedule_fx(start + beat * i, func() -> void:
			if shown.has(i):
				_land(l, ctx, rake, storm, at, b, k, struck))
		for en in ctx.enemies_in_radius(at, l.splash_radius):
			near[en.get_instance_id()] = true
	return near.size()


## 벽력돌파의 졸병 채움(soldier_fill)은 좁아진 길의 몫이다: 하늘 벼락은 좁아지지 않았으니 채움만 뺀 같은 시전으로 친다.
static func _bare(ctx: SkillContext) -> SkillContext:
	if ctx.skill == null or ctx.skill.soldier_fill.is_empty():
		return ctx
	var c := SkillContext.new()
	for p in ctx.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			c.set(p.name, ctx.get(p.name))
	c.skill = ctx.skill.duplicate() as SkillDef
	c.skill.soldier_fill = PackedFloat32Array()
	c.skill.elite_fill = PackedFloat32Array()
	return c


## 지금 떨어뜨릴 자리인가: 영웅이 살아 있고 그 자리가 화면에 보인다 (340은 strike가 길 끝에서 잰다).
static func _seen(ctx: SkillContext, at: Vector2) -> bool:
	var p := ctx.player
	if not is_instance_valid(p) or not p.is_inside_tree() or p.is_dead():
		return false
	return p.get_viewport().get_camera_2d() == null or CameraView.rect(p.get_viewport()).has_point(at)


static func _land(l: LightningSkill, ctx: SkillContext, rake: WaveRake, storm: GwStorm, at: Vector2, from: Vector2, k: float, struck: Dictionary) -> void:
	if not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return
	var reach := l.splash_radius + l.splash_edge_px
	if is_instance_valid(storm):
		if k >= 1.0:  # 마지막: 땅이 크게 갈라지고 전기가 흩어진다
			storm.path_plant(at)
		else:
			storm.land_again(at, reach)
	ElementEvents.emit(l.element, at, l.splash_radius)
	ctx.shake(lerpf(0.08, 0.25, k))
	if Feedback.instance:
		Feedback.instance.play_db(SFX, 4.0 * k, lerpf(1.2, 0.8, k))
	for en in StrongestFoe.fair(ctx.enemies_in_radius(at, l.splash_radius), from):  # 길 끝(기술을 낸 자리)에서 340 안 (벽력돌파의 끝: 낙뢰의 480이 아니다), 화면 안
		if struck.has(en.get_instance_id()) or not FoeMark.here(en):
			continue
		struck[en.get_instance_id()] = true
		var dmg := l.damage if StrongestFoe.rank(en) == 0 else roundi(l.damage * float(l.get_meta(SynergyThunderRoad.STRONG, 1.0)))
		rake.schedule(en, LightningSkill.NOW, l._crackle(dmg), l._no_push(), Vector2.DOWN)
