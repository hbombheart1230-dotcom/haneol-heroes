class_name PlumBlossomSkill
extends SkillDef
## 사임당 · 매화 만개(가칭): 회피 직후 매화 꽃잎이 사방으로 터지며 피해, 체력을 조금 회복.
## 꽃잎은 흩날리듯 가볍게 여러 번 (beats번, BeatHits): 바깥 적일수록 조금 늦게 닿고, 총 피해는 그대로 나눔.

@export var radius: float = 260.0
@export var damage: int = 45
@export var heal: int = 10
## 회복 조건 (보통 난이도 6번, 사용자 2026-12-02 — 큰 한 방과 짝: "아픈 걸 피하면 산다"):
## heal_big_only면 큰 한 방 대상 공격(BigHit.is_big)을 피해 열린 반격의 매화만 채운다 (작은 공격 회피로는 안 채움, Player.last_evade_big).
## heal_cooldown초에 한 번만 (0 = 매번). 숙련 봇이 회피마다 채워 초충도가 판당 최대 체력의 2배를 채우던 것 (miss50 51% → 30%).
@export var heal_big_only: bool = false
@export var heal_cooldown: float = 0.0
## 매화 고리 그림(vfx_impact) 끝 = 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of) — 해룡참·반격과 같음.
## 패 없을 때의 반경 (wide_k).
@export var radius_base: float = 260.0
@export var ring_edge_px: float = 20.0
@export_group("박자 (BeatHits, 꽃잎)")
## 적마다 타수 (1이면 예전처럼 한 번에), 타 사이(초), 마지막 타 비중, 가장자리 적까지 꽃잎이 닿는 시간(초).
@export var beats: int = 5
@export var beat_interval: float = 0.05
@export var beat_last_weight: float = 1.5
@export var petal_travel: float = 0.12
@export var beat_sfx: StringName = &"mat_brush"
@export_group("범위 고리 바퀴살 (range_rings, 사용자: 없으면 허전 — 붓 획으로)")
## 가운데서 뻗는 붓 획 수·굵기(px, 꽃잎 붓 획 그림이 보이게)·길이(반경 배, 최소~1)·방향 흔들림(도) — 곧은 바퀴살이 아니라 손으로 친 획.
@export var spoke_count: int = 10
@export var spoke_width: float = 10.0
@export var spoke_len_min: float = 1.0
@export var spoke_jitter_deg: float = 0.0

@export_group("꽃자리 (사용자 2026-12-07 ⑤ 사임당 시간·영역 축)")
## 0보다 크면 터진 자리에 이 시간(초) 꽃잎 자리가 남아 그 안 적을 field_slow 배율로 느리게 (피해 없음). 반경 = radius × field_k.
@export var field_time: float = 0.0
@export var field_slow: float = 0.8
@export var field_k: float = 0.8
@export var field_art: Texture2D

@export_group("넓게 · 크게 피는 매화 (PlumTree, 32)")
@export var tree_over: PackedFloat32Array = PackedFloat32Array([1.0, 1.05])  ## 넓게 1장, 2장부터 보이는 매화의 반지름 (맞는 반경의 배)
@export var tree_reach_max: float = 340.0 ## 맞는 반경의 끝 (화면 옆)
@export var tree_draw: float = 0.24       ## 줄기에서 바깥으로 다 그어지는 초 (누른 순간 이미 4분의 1은 나아가 있다: 첫 타에 가운데가 비지 않게)
@export var tree_bloom: PackedFloat32Array = PackedFloat32Array([0.64, 0.82, 0.92, 1.3])  ## 넓게 1~4장에 꽃이 피는 끝 (밑동에서 가장 먼 꽃잎까지의 몫)
@export var tree_tint: Color = Color(1.3, 1.08, 1.16, 0.95)
@export var tree_rest: float = 0.6        ## 꽃자리로 가라앉은 뒤의 진하기
@export var wind_share: float = 0.1       ## 꽃잎 바람의 피해 = 매화 피해 × 이 값 × 넓게 장 수 (0이면 넓게도 예전 그림)
@export var wind_at: float = 0.3          ## 꽃잎이 떠나는 때
@export var wind_secs: float = 0.26
@export var wind_launch: float = 110.0    ## 졸병이 바깥으로 튀는 px
@export var wind_petals: int = 16
@export var wind_petals_per_card: int = 8

@export_group("큰 변형 · 꽃잎 튐 (패 v4)")
## 0보다 크면 맞은 적마다 꽃잎 이 수만큼이 옆 적에게 튀어 한 번 더 친다 (PetalHop, 꽃잎 한 장 몫 피해 그대로).
@export var petal_hops: int = 0
@export_group("변형 (32, PlumForms)")
## 튀는 꽃잎: 가지가 적에서 적으로 뻗으며 치는 피해 (매화 피해의 몫). 꽃비: 가장 센 적에게 쏟아지는 피해 모두. 둘 다 0이면 완성 그대로.
@export var branch_ratio: float = 0.0
@export var rain_ratio: float = 0.0
@export_group("큰 변형 · 꽃비")
## 0보다 크면 이 시간(초) 동안 꽃잎이 남아 계속 피해.
@export var petal_time: float = 0.0

## 영웅 메타: 매화가 마지막으로 채운 시각 (쉬는 시간, 영웅마다).
const HEALED_AT := &"plum_healed_at"


## 지금 매화가 채울 수 있나 (큰 한 방 회피 조건·쉬는 시간).
func _may_heal(p: Player) -> bool:
	if p == null:
		return false
	if heal_big_only and not p.last_evade_big:
		return false
	if heal_cooldown > 0.0 and p.has_meta(HEALED_AT):
		var now := EnemyAttack.now_sec()
		var at: float = p.get_meta(HEALED_AT)
		if now >= at and now - at < heal_cooldown:
			return false
	return true

@export_group("갈래 간판 · 꽃벌 (벌레 갈래 6장, 메인 12-16)")
## 0보다 크면 매화가 필 때마다 벌 이 수만큼이 꽃에서 날아올라 가까운 적을 문다 (풀벌레 기술 CritterSkill의 물기·피해 그대로,
## 그림 bee_art, 수명 bee_life초, 물기 bee_bites번). 풀벌레 무리 수에는 넣지 않는다 (풀벌레를 밀어내지 않게).
@export var flower_bees: int = 0
@export var bee_bites: int = 3
@export var bee_life: float = 4.0
@export var bee_art: Texture2D


func wide_k() -> float:
	return wider_than(radius, radius_base)


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	CritterPile.slam(ctx, beats)  # 늘 있는 능력: 쌓인 벌레가 문턱을 넘었으면 큰 나비 한 방 (아니면 지금 그대로)
	var hits := 0
	if beats <= 1:
		for en in ctx.enemies_in_radius(center, radius):
			if ctx.hit(en, damage):
				hits += 1
	else:
		var targets := BeatHits.alive(ctx.enemies_in_radius(center, radius))
		var r := maxf(radius, 1.0)
		var travel := petal_travel
		BeatHits.start(ctx, center, targets, damage, beats, beat_interval, beat_last_weight, false, beat_sfx,
			Callable(), func(en: Enemy) -> float: return travel * clampf(en.global_position.distance_to(center) / r, 0.0, 1.0))
		hits = targets.size()
		if PlumForms.on(self):  # 고른 변형이 완성의 튀는 꽃잎을 대신한다
			PlumForms.after(self, ctx, center, beat_interval * beats + petal_travel)
		else:
			PetalHop.after(ctx, targets, petal_hops, maxi(roundi(float(damage) / beats), 1), beat_interval * beats + petal_travel)
	if heal > 0 and _may_heal(ctx.player):  # Health.heal을 거쳐 (회복 신호·숫자 연출·셈이 함께 — 예전엔 current를 직접 올려 빠졌다)
		RunLevels.heal_by(ctx.player, heal)
		ctx.player.set_meta(HEALED_AT, EnemyAttack.now_sec())
		ctx.player.last_evade_big = false  # 큰 회피 한 번에 한 번만
	if petal_time > 0.0:
		var z := DamageZone.new()
		z.ctx = ctx
		z.radius = radius * 0.8
		z.duration = petal_time
		z.interval = 0.4
		z.damage = 6
		z.color = fx_color
		ctx.add_to_world(z, center)
	var wide := SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0
	var field := _field(ctx, center)
	bees(ctx, center)
	var tree := PlumTree.start(ctx, self, center, wide)
	impact_art = tree == null  # 크게 핀 매화 한 장이 터짐 그림과 꽃자리 그림을 대신한다
	if field:
		field.no_art = tree != null
	ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	if ctx.fx and range_rings and tree == null:  # 크게 핀 매화는 그림이 곧 맞는 자리 (고리·바퀴살을 얹지 않는다)
		ctx.fx.add_ring(center, radius, 0.5, fx_color)
		for i in spoke_count:
			var d := Vector2.from_angle(TAU * i / spoke_count + deg_to_rad(VfxRng.range_f(-spoke_jitter_deg, spoke_jitter_deg)))
			var len := radius * VfxRng.range_f(minf(spoke_len_min, 1.0), 1.0)
			ctx.fx.add_slash(center + d * 30.0, center + d * len, spoke_width, 0.35, fx_color)
	return SkillRun.instant(hits)  # 멈춤은 꽃잎이 다 닿은 뒤 한 번 (SkillMultiHit.finale)


## 꽃자리: 피해 없이 느려짐만 남는 꽃잎 자리 (DamageZone damage 0). 반환: 만든 자리 (시험).
func _field(ctx: SkillContext, center: Vector2) -> DamageZone:
	if field_time <= 0.0 or field_slow >= 1.0:
		return null
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = radius * field_k
	z.duration = field_time
	z.interval = 0.25
	z.damage = 0
	z.slow_factor = field_slow
	z.color = fx_color
	z.art = field_art
	ctx.add_to_world(z, center)
	return z


## 벌레 갈래 간판: 꽃 둘레에서 벌 flower_bees마리 (풀벌레가 다른 기술이면 없음). 반환: 날린 수 (시험).
func bees(ctx: SkillContext, center: Vector2) -> int:
	if flower_bees <= 0 or ctx == null or ctx.player == null or ctx.player.hero == null or ctx.player.hero.kit == null:
		return 0
	var c := ctx.player.hero.kit.tap as CritterSkill
	if c == null:
		return 0
	for i in flower_bees:
		var b := c.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, bee_art if bee_art else c.butterfly_art, bee_life, bee_bites)
		b.trail_points = 0  # 먹 꼬리·물 때 먹 꽃 없음: 벌 넷이 그리기 호출을 덜 쓰게 (그림이 달라 묶이지 않는다, 12-16 잼)
		b.bite_vfx = null
		ctx.add_to_world(b, center + Vector2.from_angle(TAU * i / float(flower_bees)) * 50.0)
	return flower_bees
