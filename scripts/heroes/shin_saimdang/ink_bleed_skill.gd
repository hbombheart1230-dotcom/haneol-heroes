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
## 마무리 꽃·먹구름·꽃 그림은 처음 한 번만 (번짐마다 새로 생기지 않는다). 숨은 피해 %가 아니라 눈에 보이는 번짐 횟수.
@export var rebloom: int = 0
@export var rebloom_delay: float = 0.6
@export var rebloom_share: float = 0.6
@export var rebloom_fade: float = 0.85
## 거듭 번질 때 앞 번짐의 먹은 걷힌다 (31: 겹쳐서 까만 덩어리로 오래 남았다): 새 먹이 짙게 번졌다 빨리 마르는 것이 번짐 수만큼 보인다.
## 진하기와 마르는 빠르기 (DamageZone.art_alpha·art_dry). 거듭 번짐이 없으면 쓰지 않는다.
@export var rebloom_ink: float = 0.7
@export var rebloom_dry: float = 2.2
@export_group("넓은 먹의 붓길 (32, SaInkPathFx: 사용자 12-26 \"너무 두꺼워지면 멋이 없더라\")")
## 넓게 1장부터 진한 먹은 붓길 한 줄이고, 웅덩이의 그림은 이만큼만 옅게 깔린다 (양옆의 번짐 = 맞는 자리). 판정은 그대로.
@export var wide_side_ink: float = 0.2
## 길을 따라 번지는 먹 꽃 크기 (넓게 0~4장, 0장 꽃에 견줌. 완성은 끝 값): 획의 가장자리로 튀는 먹이 이것이다. 모두 0.62면 1장이 0장보다 좁아 보이고, 모두 1이면 4장이 획이 아니라 덩어리로 보인다 (메인 12-27): 획이 넓어질수록 덜 튀되, 덮는 넓이는 앞 장보다 넓게.
@export var wide_bloom: PackedFloat32Array = PackedFloat32Array([1.0, 0.85, 0.8, 0.77, 0.62])
## 폭이 31(106 → 301)보다 좁아져 모자란 피해를 채우는 배율: 타마다와 마무리에 같이 (넓게 0~4장, 비면 1).
@export var wide_fill: PackedFloat32Array = PackedFloat32Array()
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
@export_group("완성 · 붓끝에 핀 꽃 (32: 따로 튀던 보라 얼룩 넷 대신, 같은 붓길의 끝이 더 갈라지고 길 끝의 먹 꽃이 오래 핀다)")
## 0보다 크면 완성. 얼룩이 치던 피해는 이 먹의 타(wash_hit배)와 마무리(wash_finale배)에 들어 있다. 폭은 넓게 4장 그대로.
@export var wash_hit: float = 0.0
@export var wash_finale: float = 1.0
@export var wash_stay: float = 1.6 ## 길 끝 먹 꽃이 남는 시간 배율
## 완성의 마지막 타: 치켜 올라간 붓끝 자리에서 먹이 한 번 진하게 번지며 반경 폭 × wash_reach의 적을 친다 (마무리 피해 × wash_burst).
@export var wash_burst: float = 0.0
@export var wash_reach: float = 1.3
@export var wash_crowd: float = 0.78 ## 졸병·정예가 그 타에서 받는 몫 (대장·중장은 온전히)
@export_group("변형 (32, InkForms)")
## 흩뿌린 먹 · 터지는 먹의 한 타 = 피해의 이만큼 배 (0 = 끔). 켜지면 완성(wash)은 안 나온다.
@export var spatter_ratio: float = 0.0
@export var burst_ratio: float = 0.0


## 웅덩이를 놓는 간격 = 패 0장의 폭. 폭이 넓어져도 웅덩이 수가 줄지 않게
## (31: 넓게를 받을수록 웅덩이가 셋에서 둘로 줄어, 두 장이 한 장보다 약하던 것).
func _lay_width() -> float:
	var k := growth_size[0] if SkillGrowthData.applies(self) and not growth_size.is_empty() else 1.0
	return maxf(minf(width, width_base * k), 1.0)


## 완성인가 (고른 변형이 있으면 그쪽이 대신한다).
func washed() -> bool:
	return wash_hit > 0.0 and not InkForms.on(self)


## 넓게를 고른 장 수 (두 줄 셈일 때만).
func wide_cards() -> int:
	return SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0


## 좁아진 폭의 채움 (wide_fill).
func fill_k() -> float:
	return wide_fill[mini(wide_cards(), wide_fill.size() - 1)] if not wide_fill.is_empty() else 1.0


## 마무리 한 번의 배율: 채움 × 완성의 몫.
func finale_k() -> float:
	return fill_k() * (wash_finale if washed() else 1.0)


## 채운 타가 정수로 깎이거나 올라간 몫 (한 웅덩이의 타 수만큼): 마무리에서 맞춘다. 채움이 없으면 0.
func carry() -> float:
	var each := damage * fill_k()
	return (each - roundf(each)) * duration / maxf(interval, 0.05) if fill_k() != 1.0 else 0.0


## 길의 먹: 29의 그 띠, 넓게 1장부터는 그 위에 붓길 한 줄. 앞 번짐의 붓길(line[0])은 걷힌다.
func _strip(ctx: SkillContext, a: Vector2, b: Vector2, line: Array) -> void:
	ctx.strip(a, b, vfx_impact.strip_width * vfx_impact.size_mult(0) * art_k() if vfx_impact and wide_cards() > 0 else -1.0)
	for old: Variant in line:
		if is_instance_valid(old):
			(old as SaInkPathFx).leave()
	line.clear()
	var path := SaInkPathFx.start(ctx, a, b, width, wide_cards(), washed(), duration)
	if path:
		line.append(path)


## 길 위 웅덩이 하나 (그림만: 붓길이 있으면 옅게).
func _pool(ctx: SkillContext, dmg: float) -> DamageZone:
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = width * grow_from
	if not is_equal_approx(grow_to, grow_from):
		z.radius_end = width * grow_to
	z.duration = duration
	z.interval = interval
	z.damage = maxi(roundi(dmg * fill_k() * (wash_hit if washed() else 1.0)), 1)
	z.slow_factor = slow_start if slow_start >= 0.0 else slow_factor
	if slow_start >= 0.0:
		z.slow_end = slow_factor
	z.color = fx_color
	if wide_cards() > 0:
		z.art_share = wide_side_ink
	return z


## 0장보다 몇 배 넓은 먹인가 (띠와 꽃 그림도 맞는 폭만큼만 커진다).
func art_k() -> float:
	return width / _lay_width() if wide_cards() > 0 else 1.0


## 넓게를 고른 먹 꽃: 공통 성장 배율 대신 0장 크기 × wide_bloom. stay = 완성의 길 끝 꽃 (오래 핀다). 장 수마다 한 벌만 만들어 둔다.
func _bloom_of(v: SkillVfxData, stay: bool = false) -> SkillVfxData:
	var long := stay and washed()
	if v == null or (wide_cards() == 0 and not long):
		return v
	var key := [v, vfx_level, long]
	if not _grown.has(key):
		var g := v.duplicate() as SkillVfxData
		if wide_cards() > 0:
			g.decal_size *= wide_bloom[-1 if washed() else mini(wide_cards(), wide_bloom.size() - 1)] * v.size_mult(0) / maxf(v.size_mult(SkillRows.calm(vfx_level)), 0.01)
		if long:
			g.decal_time *= wash_stay
			g.decal_size = 2.0 * wash_reach * width / maxf(g.decal_grow * g.art_fill * g.size_mult(SkillRows.calm(vfx_level)), 0.01)  # 다 번진 끝 = 맞는 반경
		_grown[key] = g
	if StrokeReveal.hero_of(v) != "":
		StrokeReveal.adopt(_grown[key], StrokeReveal.hero_of(v))  # 베낀 그림도 원래 그림처럼 붓으로 그어지며 나타난다 (판마다 다시 들인다)
	return _grown[key]


static var _grown := {}


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var b := ctx.player.global_position
	var a := ctx.player.dash_start_position()
	var to: Vector2 = ctx.get_meta(&"dash_aim", Vector2.ZERO)
	if to != Vector2.ZERO:  # 피하는 내닫기 뒤 (DashAutoSkill.fallback): 영웅에서 그 적 쪽으로 펼친다 (적 너머 반 폭까지)
		a = b
		b = a + to.normalized() * maxf(to.length() + width * 0.5, min_length)
	elif a.distance_to(b) < min_length:
		a = b - ctx.player.facing * min_length
	var line := []
	_strip(ctx, a, b, line)  # 길을 따라 먹 번짐 띠
	var steps := maxi(roundi(a.distance_to(b) / _lay_width()), 1)
	var fin := {"stopped": false, "shook": false, "hit": {}}  # 웅덩이 여럿이 같은 순간 지면: 멈춤·흔들림 한 번, 적마다 마무리 한 번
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
	if washed() and wash_burst > 0.0 and ctx.player.is_inside_tree():
		TickDelay.after(ctx.player.get_parent(), SaInkPathFx.FLICK, _last_stroke.bind(ctx, SaInkPathFx.flick_at(a, b, width), b))
	if InkForms.on(self):
		InkForms.cast(self, ctx, a, b)
	rebloom_waves(ctx, a, b, steps, wet, line)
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
			if ctx.hit(en, roundi(finale_damage * finale_k() + carry()), false):
				n += 1
	if finale_vfx:
		Feedback.vfx_burst(_bloom_of(finale_vfx), at, Vector2.ZERO, SkillRows.calm(vfx_level), z.cur_radius() / art_k())  # 폭이 넓어져도 0장 꽃 크기 (웅덩이마다 터져 뭉치지 않게)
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


## 완성의 마지막 타: 붓끝이 치켜 올라간 자리의 적을 한 번 (home = 길 끝에서 340 안, 화면 안의 적만: 피하는 내닫기 뒤에는 길이 영웅에서 적 쪽으로 뻗는다). 반환: 맞힌 수 (시험).
func _last_stroke(ctx: SkillContext, at: Vector2, home: Vector2) -> int:
	if not is_instance_valid(ctx.player) or ctx.player.is_dead():
		return 0
	var n := 0
	for en in StrongestFoe.fair(ctx.enemies_in_radius(at, width * wash_reach), home):
		if en.health.is_alive() and ctx.hit(en, maxi(roundi(finale_damage * fill_k() * wash_burst * (1.0 if StrongestFoe.rank(en) >= 2 else wash_crowd)), 1), false):
			n += 1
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


## 길 a→b를 따라 먹 꽃이 차례로 번진다 (꼬리에서 머리로), 끝에서 크게. 반환: 예약한 그림 수 (시험).
func blooms(ctx: SkillContext, a: Vector2, b: Vector2) -> int:
	if bloom_vfx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0
	var host: Node = ctx.player.get_parent()  # 판 동안 남는 무대 (틱 시계: 멈춤·느려짐과 같이)
	var n := maxi(bloom_count, 1)
	var lv := SkillRows.calm(vfx_level)
	var small := _bloom_of(bloom_vfx)
	var big := _bloom_of(end_bloom_vfx, true)
	for i in n:
		var at := a.lerp(b, (i + 0.5) / n)
		var k := i
		TickDelay.after(host, bloom_gap * i, func() -> void:
			Feedback.vfx_burst(small, at, b - a, lv)
			if bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(bloom_sfx, 0.0, 1.0 + 0.06 * k))
	if end_bloom_vfx:
		var t_end := SaInkPathFx.FLICK if washed() else bloom_gap * n
		var end := SaInkPathFx.flick_at(a, b, width) if washed() else b
		TickDelay.after(host, t_end, func() -> void:
			Feedback.vfx_burst(big, end, b - a, lv)
			Feedback.shake(end_bloom_shake)
			if end_bloom_sfx != &"" and Feedback.instance:
				Feedback.instance.play(end_bloom_sfx, 0.0))
	return n + (1 if end_bloom_vfx else 0)
