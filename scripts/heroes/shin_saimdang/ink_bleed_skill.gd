class_name InkBleedSkill
extends SkillDef
## 사임당 · 발묵(가칭): 방금 대시한 길에 먹이 번져 적을 느리게 하고 계속 피해.

@export var duration: float = 3.0
@export var width: float = 120.0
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
## 마무리 꽃·먹구름·꽃 그림은 처음 한 번만 (번짐마다 새로 생기지 않는다). 숨은 피해 %가 아니라 눈에 보이는 번짐 횟수.
@export var rebloom: int = 0
@export var rebloom_delay: float = 0.6
@export var rebloom_share: float = 0.6
@export var rebloom_fade: float = 0.85
## 거듭 번질 때 앞 번짐의 먹은 걷힌다 (31: 겹쳐서 까만 덩어리로 오래 남았다): 새 먹이 짙게 번졌다 빨리 마르는 것이 번짐 수만큼 보인다.
## 진하기와 마르는 빠르기 (DamageZone.art_alpha·art_dry). 거듭 번짐이 없으면 쓰지 않는다.
@export var rebloom_ink: float = 0.7
@export var rebloom_dry: float = 2.2
@export_group("더 길게 뻗는 붓길 (32: 사용자 12-26 \"너무 두꺼워지면 멋이 없더라\", 12-27 \"길게는 해도\")")
## 넓게 패는 두께를 키우지 않는다 (0장 그대로). 붓끝이 내닫고 멈춘 영웅에게서 앞으로 이만큼까지 뻗는다 (px): 0장은 29 그대로 90쯤, 1~4장 160 / 220 / 280 / 340 (메인 12-27).
@export var ink_reach: float = 100.0
## 넓게 1장부터 진한 먹은 붓길 한 줄이고 (SaInkPathFx), 웅덩이의 그림은 이만큼만 옅게 깔린다. 판정은 그대로.
@export var wide_side_ink: float = 0.2
## 붓길 곁에 튀는 먹 꽃의 반경 (두께의 몫): 길보다 크게 피어 덩어리로 보이지 않게.
@export var path_bloom: float = 0.6
## 치는 잦기의 배수 (넓게 0~4장, 비면 1). 길어진 획은 겨눈 대장 위에 거의 늘 놓여 대장이 더 맞는다: 31의 1.5배 안 (4장은 1.75배 안)으로 맞춘 값이고, 가늘어진 획에 덜 걸리는 떼는 soldier_fill이 채운다 (31은 어려움·지옥의 4장에서 웅덩이가 240px까지 커져 맞는 수가 두 배였다: 4장만 3배, 12-28).
@export var wide_ticks: PackedFloat32Array = PackedFloat32Array()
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
@export_group("완성 (변형의 바탕): 같은 획을 한 번 더 비껴 긋는다")
## 둘째 획의 타 = 피해의 이만큼 (0 = 끔). 변형이 있으면 그 변형이 대신해, 판에서는 안 보이고 변형의 세기를 재는 바탕으로만 쓴다.
@export var finish_ratio: float = 0.0
@export var second_delay: float = 0.12
## 같은 꼬리에서 이만큼(도) 비껴, 가장 센 적이 있는 쪽으로.
@export var second_deg: float = 14.0
@export_group("변형 (32, InkForms)")
## 흩뿌린 먹 · 터지는 먹의 한 타 = 피해의 이만큼 배 (0 = 끔). 켜지면 완성의 덤은 안 나온다.
@export var spatter_ratio: float = 0.0
@export var burst_ratio: float = 0.0


## 이번 붓길 [꼬리, 머리]: 내달린 길, 넓게를 골랐으면 붓끝이 ink_reach까지 뻗는다. 피하는 내닫기 뒤(dash_aim)에는 영웅에서 그 적 쪽으로 (적 너머 반 폭까지).
func path(ctx: SkillContext) -> PackedVector2Array:
	var home := ctx.player.global_position
	var b := home
	var a := ctx.player.dash_start_position()
	var to: Vector2 = ctx.get_meta(&"dash_aim", Vector2.ZERO)
	if to != Vector2.ZERO:
		a = b
		b = a + to.normalized() * maxf(to.length() + width * 0.5, min_length)
	elif a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	var n := wide_cards()
	if n > 0:
		var tip := width * SaInkPathFx.lead(n)  # 붓끝은 길보다 이만큼 앞에서 스친다
		var share := clampf((ink_reach - tip) / (StrongestFoe.PICK - tip), 0.0, 1.0)
		b += a.direction_to(b) * maxf(StrongestFoe.PICK - tip - home.distance_to(b), 0.0) * share  # 겨눈 적 너머에서는 남은 자리의 같은 몫만큼
	return PackedVector2Array([a, b])


## 넓게를 고른 장 수 (두 줄 셈일 때만).
func wide_cards() -> int:
	return SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0


## 그림의 모습 값: 장이 늘어도 크기는 0장 그대로 (먹 꽃이 커지며 두꺼워 보이지 않게).
func look() -> int:
	return SkillRows.pack(mini(SkillRows.flair_of(vfx_level), 2), 0, SkillRows.many_of(vfx_level)) if SkillRows.packed(vfx_level) else vfx_level


## 길의 먹: 29의 그 띠, 넓게 1장부터는 그 위에 붓길 한 줄. 앞 번짐의 붓길(line[0])은 걷힌다.
func _strip(ctx: SkillContext, a: Vector2, b: Vector2, line: Array) -> void:
	ctx.strip(a, b, vfx_impact.strip_width * vfx_impact.size_mult(0) if vfx_impact and wide_cards() > 0 else -1.0)
	for old: Variant in line:
		if is_instance_valid(old):
			(old as SaInkPathFx).leave()
	line.clear()
	var stroke := SaInkPathFx.start(ctx, a, b, width, wide_cards(), duration)
	if stroke:
		line.append(stroke)


## 길 위 웅덩이 하나 (그림만: 붓길이 있으면 옅게).
func _pool(ctx: SkillContext, dmg: float) -> DamageZone:
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = width * grow_from
	if not is_equal_approx(grow_to, grow_from):
		z.radius_end = width * grow_to
	z.duration = duration
	z.interval = interval / (wide_ticks[mini(wide_cards(), wide_ticks.size() - 1)] if not wide_ticks.is_empty() else 1.0)
	z.damage = maxi(roundi(dmg), 1)
	z.slow_factor = slow_start if slow_start >= 0.0 else slow_factor
	if slow_start >= 0.0:
		z.slow_end = slow_factor
	z.color = Color(SaInkPathFx.WET, fx_color.a) if SaInkPathFx.dark() else fx_color  # 0장의 먹빛은 노량 갑판과 같은 밝기라 묻혔다: 어두운 바닥에서는 젖은 먹으로 짙게 (39)
	if wide_cards() > 0:
		z.art_share = wide_side_ink
	return z


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var way := path(ctx)
	var a := way[0]
	var b := way[1]
	var line := []
	_strip(ctx, a, b, line)  # 길을 따라 먹 번짐 띠
	var steps := maxi(roundi(a.distance_to(b) / width), 1)
	var fin := {"stopped": false, "shook": false, "hit": {}, "tip": b}  # 웅덩이 여럿이 같은 순간 지면: 멈춤·흔들림 한 번, 적마다 마무리 한 번
	var wet: Array[DamageZone] = []  # 지금 짙은 번짐 (거듭 번지면 걷는다)
	for i in steps + 1:  # 길을 따라 먹 웅덩이 여러 개
		var z := _pool(ctx, damage)
		if finale_damage > 0 or finale_vfx:
			z.on_end = _finale.bind(ctx, fin)
		if rebloom > 0:
			z.art_dry = rebloom_dry
			wet.append(z)
		ctx.add_to_world(z, a.lerp(b, float(i) / steps))
	blooms(ctx, a, b)
	if InkForms.on(self):
		InkForms.cast(self, ctx, a, b)
	elif finish_ratio > 0.0:
		_second(ctx, a, b, steps)
	rebloom_waves(ctx, a, b, steps, wet, line)
	return SkillRun.instant(0)


## 완성의 둘째 획: 같은 꼬리에서 비껴 긋는 같은 붓 (고리·갈래·꽃 없음). 그림과 같은 길의 웅덩이가 따로 친다. 한 번만 긋는다: 거듭 번짐은 첫 획만 다시 긋고 이 획은 제 때까지 마른다.
func _second(ctx: SkillContext, a: Vector2, b: Vector2, steps: int) -> void:
	if ctx.player == null or not ctx.player.is_inside_tree():
		return
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player.get_parent(), second_delay, func() -> void:
		if CastLife.over(ctx, gen):
			return
		var c := a + (b - a).rotated(deg_to_rad(second_deg) * _side(ctx, a, b))
		_strip(ctx, a, c, [])
		for i in steps + 1:
			var z := _pool(ctx, damage * finish_ratio)
			z.quiet_end = true
			if rebloom > 0:
				z.art_dry = rebloom_dry
			ctx.add_to_world(z, a.lerp(c, float(i) / steps)))


## 비끼는 쪽 (1 또는 -1): 가장 센 적이 있는 쪽 (졸병뿐이면 빽빽한 쪽).
func _side(ctx: SkillContext, a: Vector2, b: Vector2) -> float:
	var home := ctx.player.global_position
	var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(home, StrongestFoe.PICK), home))
	return -1.0 if foe and (b - a).cross(foe.global_position - a) < 0.0 else 1.0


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
		_ring(finale_vfx, at, fin.get("tip", Vector2.INF), Vector2.ZERO, z.cur_radius())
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
func rebloom_waves(ctx: SkillContext, a: Vector2, b: Vector2, steps: int, wet: Array[DamageZone] = [], line: Array = []) -> int:
	if rebloom <= 0 or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()
	var gen := CastLife.zone_of(ctx)
	for k in range(1, rebloom + 1):
		var dmg := damage * rebloom_share * pow(rebloom_fade, k - 1)
		TickDelay.after(host, rebloom_delay * k, func() -> void:
			if CastLife.over(ctx, gen):
				return
			for w: Variant in wet:  # 앞 번짐의 먹을 걷는다 (판정은 그대로)
				if is_instance_valid(w):
					(w as DamageZone).no_art = true
			wet.clear()
			_strip(ctx, a, b, line)
			for i in steps + 1:
				var z := _pool(ctx, dmg)
				z.quiet_end = true  # 끝의 큰 한 번(검은 맞은 자국)은 29처럼 첫 번짐의 마무리에만
				z.art_alpha = rebloom_ink
				z.art_dry = rebloom_dry
				wet.append(z)
				ctx.add_to_world(z, a.lerp(b, float(i) / steps)))
	return rebloom


## 먹 꽃 그림 하나. 붓길이 있으면 길 끝 tip을 넘어가는 꽃은 방울만 튄다: 29에서는 영웅 발밑의 짙은 먹 위에 피던 꽃이, 뻗은 붓끝에서는 빈 고리로 남아 톱니바퀴 같았다 (38). 끝은 붓길이 갈라지며 마른다.
func _ring(d: SkillVfxData, at: Vector2, tip: Vector2, dir: Vector2, r: float) -> void:
	if shows_ring(at, tip, r):
		Feedback.vfx_burst(d, at, dir, look(), r)
	elif Feedback.instance and Feedback.instance.skill_vfx:
		Feedback.instance.skill_vfx.burst(d, at, dir, look())


func shows_ring(at: Vector2, tip: Vector2, r: float) -> bool:
	return wide_cards() == 0 or at.distance_to(tip) >= r


## 길 a→b를 따라 먹 꽃이 차례로 번진다 (꼬리에서 머리로), 끝에서 크게. 반환: 예약한 그림 수 (시험).
func blooms(ctx: SkillContext, a: Vector2, b: Vector2) -> int:
	if bloom_vfx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()  # 판 동안 남는 무대 (틱 시계: 멈춤·느려짐과 같이)
	var n := maxi(bloom_count, 1)
	var fit := width * path_bloom if wide_cards() > 0 else 0.0  # 붓길 위에서는 길만 하게
	for i in n:
		var at := a.lerp(b, (i + 0.5) / n)
		var k := i
		TickDelay.after(host, bloom_gap * i, func() -> void:
			_ring(bloom_vfx, at, b, b - a, fit)
			if bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(bloom_sfx, 0.0, 1.0 + 0.06 * k))
	if end_bloom_vfx:
		TickDelay.after(host, bloom_gap * n, func() -> void:
			_ring(end_bloom_vfx, b, b, b - a, fit)
			Feedback.shake(end_bloom_shake)
			if end_bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(end_bloom_sfx, 0.0))
	return n + (1 if end_bloom_vfx else 0)
