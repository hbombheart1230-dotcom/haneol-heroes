class_name InkBleedSkill
extends SkillDef
## 사임당 · 발묵(가칭): 방금 대시한 길에 먹이 번져 적을 느리게 하고 계속 피해.

@export var duration: float = 3.0
@export var width: float = 120.0
@export var width_base: float = 120.0  ## 패 없을 때의 폭: 웅덩이 수를 정한다 (_lay_width)
@export var damage: int = 5
@export var interval: float = 0.4
@export var slow_factor: float = 0.5
@export var min_length: float = 200.0
@export_group("넓게 번짐 (사용자 2026-12-05 안 '나')")
## 웅덩이 반경이 duration 동안 width × grow_from → width × grow_to로 넓어지고, 느려짐이 slow_start → slow_factor로 강해진다.
## 끝에 꽃이 '팍' 지며 그때 웅덩이 안 적에게 finale_damage 한 번 (틱 피해 + 마무리 = 예전 합과 같게, 사용자 '딜 숫자 그대로').
@export var grow_from: float = 0.6
@export var grow_to: float = 0.6
@export var slow_start: float = -1.0
@export var finale_damage: int = 0
@export var finale_vfx: SkillVfxData
@export var finale_stop: float = 0.0
@export var finale_shake: float = 0.0
@export var finale_sfx: StringName = &""
@export_group("거듭 번짐 (메인 12-25 30: 옛 '먹 길게'가 앉았던 '많이' 자리, 패 한 장 = +1번)")
## 처음 번짐 뒤 rebloom_delay초마다 같은 길에 먹이 한 번 더 번져 한 번 더 친다 (피해 = 처음의 rebloom_share, 뒤 번짐일수록 rebloom_fade배씩 옅게).
## 마무리 꽃·먹구름·먹 튀김·꽃 그림은 처음 한 번만 (번짐마다 새로 생기지 않는다). 숨은 피해 %가 아니라 눈에 보이는 번짐 횟수.
@export var rebloom: int = 0
@export var rebloom_delay: float = 0.6
@export var rebloom_share: float = 0.6
@export var rebloom_fade: float = 0.85
## 거듭 번질 때 앞 번짐의 먹은 걷힌다 (31: 겹쳐서 까만 덩어리로 오래 남았다): 새 먹이 짙게 번졌다 빨리 마르는 것이 번짐 수만큼 보인다.
## 진하기와 마르는 빠르기 (DamageZone.art_alpha·art_dry). 거듭 번짐이 없으면 쓰지 않는다.
@export var rebloom_ink: float = 0.7
@export var rebloom_dry: float = 2.2
@export_group("넓은 먹의 그림 (31: 웅덩이 수를 지키니 넓게 4장이 평평한 남색 덩어리가 됐다)")
## 폭이 넓어 크게 겹치는 길에서는 양 끝 사이 웅덩이의 그림만 이만큼 옅게 (붓 결의 밝은 틈이 보이게). 판정은 그대로.
@export var wide_mid_ink: float = 0.35
## 넓어질수록 이 남보라로 물든다 (0장 = fx_color 그대로).
@export var wide_color: Color = Color(0.33, 0.22, 0.46)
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
@export_group("갈래 간판 · 먹 튀김 (먹 갈래 6장, 메인 12-16)")
## 0보다 크면 길 끝에서 먹 방울 이 수만큼이 사방 splash_px 거리로 튀어, 떨어진 자리마다 작은 번짐 (웅덩이 반경 × splash_scale,
## 피해·느려짐(오름 포함)·시간은 발묵 그대로, 넓어지기는 없음). 방울 그림은 InkSplat (속이 찬 보랏빛 얼룩).
@export var splash_drops: int = 0
@export var splash_px: float = 200.0
@export var splash_scale: float = 1.0
@export var splash_delay: float = 0.15
@export_group("변형 (32, InkForms)")
## 흩뿌린 먹 · 터지는 먹의 한 타 = 피해의 이만큼 배 (0 = 끔). 켜지면 완성의 먹 방울(splash)은 안 나온다.
@export var spatter_ratio: float = 0.0
@export var burst_ratio: float = 0.0


## 웅덩이를 놓는 간격 = 패 0장의 폭. 폭이 넓어져도 웅덩이 수가 줄지 않게
## (31: 넓게를 받을수록 웅덩이가 셋에서 둘로 줄어, 두 장이 한 장보다 약하던 것).
func _lay_width() -> float:
	var k := growth_size[0] if SkillGrowthData.applies(self) and not growth_size.is_empty() else 1.0
	return maxf(minf(width, width_base * k), 1.0)


## 웅덩이 그림만: 넓을수록 남보라로, 크게 겹치면 양 끝 사이는 옅게 (i = 길에서 몇 번째, steps = 마지막 번호).
func _wide_look(z: DamageZone, i: int, steps: int, path: float) -> void:
	z.color = fx_color.lerp(wide_color, clampf(width / _lay_width() - 1.0, 0.0, 1.0))
	if i > 0 and i < steps and maxi(roundi(path / maxf(width, 1.0)), 1) < steps:
		z.art_share = wide_mid_ink


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	var to: Vector2 = ctx.get_meta(&"dash_aim", Vector2.ZERO)
	if to != Vector2.ZERO:  # 피하는 내닫기 뒤 (DashAutoSkill.fallback): 영웅에서 그 적 쪽으로 펼친다 (적 너머 반 폭까지)
		a = b
		b = a + to.normalized() * maxf(to.length() + width * 0.5, min_length)
	elif a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	ctx.strip(a, b)  # 길을 따라 먹 번짐 띠
	var steps := maxi(roundi(a.distance_to(b) / _lay_width()), 1)
	var fin := {"stopped": false, "shook": false, "hit": {}}  # 웅덩이 여럿이 같은 순간 지면: 멈춤·흔들림 한 번, 적마다 마무리 한 번
	var wet: Array[DamageZone] = []  # 지금 짙은 번짐 (거듭 번지면 걷는다)
	for i in steps + 1:  # 길을 따라 먹 웅덩이 여러 개
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = width * grow_from
		if not is_equal_approx(grow_to, grow_from):
			z.radius_end = width * grow_to
		z.duration = duration
		z.interval = interval
		z.damage = damage
		z.slow_factor = slow_start if slow_start >= 0.0 else slow_factor
		if slow_start >= 0.0:
			z.slow_end = slow_factor
		_wide_look(z, i, steps, a.distance_to(b))
		if finale_damage > 0 or finale_vfx:
			z.on_end = _finale.bind(ctx, fin)
		if rebloom > 0:
			z.art_dry = rebloom_dry
			wet.append(z)
		ctx.add_to_world(z, a.lerp(b, float(i) / steps))
	blooms(ctx, a, b)
	if InkForms.on(self):
		InkForms.cast(self, ctx, a, b)
	else:
		splash(ctx, a, b)
	rebloom_waves(ctx, a, b, steps, wet)
	if burst_damage > 0:
		return BurstRun.new(self, ctx, a, b)
	return SkillRun.instant(0)


## 웅덩이 끝: 꽃이 '팍' 지며 그 순간 웅덩이 안 적에게 한 번 (먹 튐·소리, 멈춤·흔들림은 발동마다 한 번). 반환: 맞힌 수 (시험).
func _finale(z: DamageZone, ctx: SkillContext, fin: Dictionary) -> int:
	var n := 0
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player):
		return 0
	var at := z.global_position
	if finale_damage > 0:
		var done: Dictionary = fin["hit"]
		for en in ctx.enemies_in_radius(at, z.cur_radius()):
			var id := en.get_instance_id()
			if done.has(id) or not en.health.is_alive():
				continue  # 넓어진 웅덩이가 겹쳐도 마무리는 적마다 한 번 (검토: 끝 반경에서 길 90%가 두 웅덩이 안)
			done[id] = true
			if ctx.hit(en, finale_damage, false):
				n += 1
	if finale_vfx:
		Feedback.vfx_burst(finale_vfx, at, Vector2.ZERO, vfx_level, z.cur_radius())
	if n > 0 and not bool(fin["stopped"]) and finale_stop > 0.0:  # 실제로 맞힌 웅덩이에서 한 번 (검토: 빈 꼬리 웅덩이가 먼저 써 버리던 것)
		fin["stopped"] = true
		ctx.hit_stop(finale_stop)
	if not bool(fin["shook"]):
		fin["shook"] = true
		if finale_shake > 0.0:
			ctx.shake(finale_shake)
		if finale_sfx != &"" and Feedback.instance:
			Feedback.instance.play(finale_sfx, 0.0)
	return n


## 거듭 번짐: 같은 길에 웅덩이를 rebloom_delay초 간격으로 rebloom번 더 (그림은 처음의 먹 띠를 다시). 반환: 예약한 번짐 수 (시험).
func rebloom_waves(ctx: SkillContext, a: Vector2, b: Vector2, steps: int, wet: Array[DamageZone] = []) -> int:
	if rebloom <= 0 or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()
	for k in range(1, rebloom + 1):
		var dmg := maxi(roundi(damage * rebloom_share * pow(rebloom_fade, k - 1)), 1)
		TickDelay.after(host, rebloom_delay * k, func() -> void:
			if not is_instance_valid(ctx.player):
				return
			for w: Variant in wet:  # 앞 번짐의 먹을 걷는다 (판정은 그대로)
				if is_instance_valid(w):
					(w as DamageZone).no_art = true
			wet.clear()
			ctx.strip(a, b)
			for i in steps + 1:
				var z := DamageZone.new()
				z.ctx = ctx
				z.radius = width * grow_from
				if not is_equal_approx(grow_to, grow_from):
					z.radius_end = width * grow_to
				z.duration = duration
				z.interval = interval
				z.damage = dmg
				z.slow_factor = slow_start if slow_start >= 0.0 else slow_factor
				if slow_start >= 0.0:
					z.slow_end = slow_factor
				_wide_look(z, i, steps, a.distance_to(b))
				z.art_alpha = rebloom_ink
				z.art_dry = rebloom_dry
				wet.append(z)
				ctx.add_to_world(z, a.lerp(b, float(i) / steps)))
	return rebloom


## 먹 갈래 간판: 길 끝 b에서 방울 splash_drops개가 사방으로 튀어 splash_delay초 뒤 작은 번짐 (길 방향부터 고르게). 반환: 예약한 수 (시험).
func splash(ctx: SkillContext, a: Vector2, b: Vector2) -> int:
	if splash_drops <= 0 or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()
	var face := (b - a).normalized() if a.distance_squared_to(b) > 1.0 else Vector2.RIGHT
	for i in splash_drops:
		var at := b + face.rotated(TAU * i / float(splash_drops)) * splash_px
		if ctx.fx:
			ctx.fx.add_slash(b, at, 10.0, splash_delay, Color(fx_color, 0.6))  # 튀어 나가는 먹 줄기
		TickDelay.after(host, splash_delay, func() -> void:
			if not is_instance_valid(ctx.player):
				return
			var z := DamageZone.new()
			z.ctx = ctx
			z.radius = width * grow_from * splash_scale
			z.duration = duration
			z.interval = interval
			z.damage = damage
			z.slow_factor = slow_start if slow_start >= 0.0 else slow_factor  # 큰 웅덩이와 같은 느려짐 오름 (독립 검토 12-16)
			if slow_start >= 0.0:
				z.slow_end = slow_factor
			z.color = fx_color
			ctx.add_to_world(z, at)
			InkSplat.spawn(ctx, at, z.radius + 20.0))  # 맞는 끝 (적 몸까지)
	return splash_drops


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
		ctx.blow_flight = b - a  # 붓이 그어진 쪽
		left = p_skill.duration

	func tick(delta: float) -> bool:
		left -= delta
		if left <= 0.0 and not finished:
			for en in ctx.enemies_near_segment(a, b, skill.width * 0.6):
				if ctx.hit(en, skill.burst_damage):
					hits += 1
			for k in 3:  # 길을 따라 속이 찬 먹 얼룩 셋이 한꺼번에 크게 터진다 (맞는 폭 끝까지). 흰 조각 하나만 튀던 것 (12-25)
				InkSplat.spawn(ctx, a.lerp(b, k * 0.5), skill.width * 0.6 + 20.0)
			ctx.impact(b, b - a)
			finished = true
		return finished
