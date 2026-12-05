class_name InkBleedSkill
extends SkillDef
## 사임당 · 발묵(가칭): 방금 대시한 길에 먹이 번져 적을 느리게 하고 계속 피해.

@export var duration: float = 3.0
@export var width: float = 120.0
@export var damage: int = 5
@export var interval: float = 0.4
@export var slow_factor: float = 0.5
@export var min_length: float = 200.0
@export_group("큰 변형 · 먹구름")
## 0보다 크면 번진 먹이 끝날 때 한 번 터진다 (피해).
@export var burst_damage: int = 0
@export_group("먹 꽃 번짐 (사용자 2026-12-04 숏폼 A)")
## 있으면 지나간 길을 따라 먹 꽃 그림이 bloom_count개 차례로(bloom_gap초씩) 번지고, 길 끝에서 end_bloom_vfx가 크게 터진다.
## 그림·소리만 (판정·피해는 그대로 웅덩이).
@export var bloom_vfx: SkillVfxData
@export var bloom_count: int = 4
@export var bloom_gap: float = 0.06
@export var bloom_sfx: StringName = &""
@export var end_bloom_vfx: SkillVfxData
@export var end_bloom_shake: float = 0.0
@export var end_bloom_sfx: StringName = &""


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	if a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	ctx.strip(a, b)  # 길을 따라 먹 번짐 띠
	var steps := maxi(roundi(a.distance_to(b) / width), 1)
	for i in steps + 1:  # 길을 따라 먹 웅덩이 여러 개
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = width * 0.6
		z.duration = duration
		z.interval = interval
		z.damage = damage
		z.slow_factor = slow_factor
		z.color = fx_color
		ctx.add_to_world(z, a.lerp(b, float(i) / steps))
	blooms(ctx, a, b)
	if burst_damage > 0:
		return BurstRun.new(self, ctx, a, b)
	return SkillRun.instant(0)


## 길 a→b를 따라 먹 꽃이 차례로 번진다 (꼬리에서 머리로), 끝에서 크게. 반환: 예약한 그림 수 (시험).
func blooms(ctx: SkillContext, a: Vector2, b: Vector2) -> int:
	if bloom_vfx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()  # 판 동안 남는 무대 (틱 시계: 멈춤·느려짐과 같이)
	var n := maxi(bloom_count, 1)
	var lv := vfx_level
	for i in n:
		var at := a.lerp(b, (i + 0.5) / n)
		var k := i
		TickDelay.after(host, bloom_gap * i, func() -> void:
			Feedback.vfx_burst(bloom_vfx, at, b - a, lv)
			if bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(bloom_sfx, 0.0, 1.0 + 0.06 * k))
	if end_bloom_vfx:
		var t_end := bloom_gap * n
		TickDelay.after(host, t_end, func() -> void:
			Feedback.vfx_burst(end_bloom_vfx, b, b - a, lv)
			Feedback.shake(end_bloom_shake)
			if end_bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(end_bloom_sfx, 0.0))
	return n + (1 if end_bloom_vfx else 0)


class BurstRun extends SkillRun:
	var skill: InkBleedSkill
	var ctx: SkillContext
	var a: Vector2
	var b: Vector2
	var left: float

	func _init(p_skill: InkBleedSkill, p_ctx: SkillContext, p_a: Vector2, p_b: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		a = p_a
		b = p_b
		left = p_skill.duration

	func tick(delta: float) -> bool:
		left -= delta
		if left <= 0.0 and not finished:
			for en in ctx.enemies_near_segment(a, b, skill.width * 0.6):
				if ctx.hit(en, skill.burst_damage):
					hits += 1
			ctx.strip(a, b)
			ctx.impact(b, b - a)
			finished = true
		return finished
