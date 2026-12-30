class_name ConstellationSkill
extends SkillDef
## 세종 · 성좌진(가칭): 충전할수록 많은 별(min_stars~max_stars)로 앞쪽에 별자리를 그리고, 별을 잇는 선에 닿은 적에게 피해.

@export var min_stars: int = 3
@export var max_stars: int = 7
@export var reach: float = 420.0
@export var spread_degrees: float = 70.0
## 겨눈 적까지 뻗을 때 가운데 별들이 닿는 거리의 하한 (reach 비율). 0이면 예전처럼 겨눈 적 거리까지만 (가까운 적이면 별자리가 몰림).
## 마지막 별(큰 별)은 늘 겨눈 적 자리에. 사용자: 세종 4번 별자리를 화면 넓게 (피해 수치는 그대로).
@export var aim_body_reach: float = 0.0
## 0 이상이면 별들을 화면(카메라에 보이는 곳) 안쪽 이만큼(px) 안으로 당긴다 (넓게 퍼져도 화면 밖으로 나가지 않게). 음수면 안 당김.
@export var aim_view_margin: float = -1.0
## 화면 안으로 당길 때 별자리 모양(별 사이 간격)을 지킨다: 별마다 가장자리에 붙이지 않고, 세종 쪽으로 별자리 전체를 같은 비율로 줄인다.
## false면 예전처럼 별마다 가장자리에 붙임 — 세로 화면에서 별이 우두머리 위로 몰려 부르기 몫이 커지던 것 (사용자 결정 2026-12-02).
@export var view_keep_shape: bool = false
## 모양 지키며 줄일 때 가장 작은 비율: 세종이 화면 가장자리(벽 앞)에 서 있어도 별자리가 한 점으로 오그라들지 않게 (검토). 더 줄여야 하는 별만 가장자리에.
@export_range(0.0, 1.0) var view_min_scale: float = 0.4
## true면 화면 상자 밖 별은 당기지 않고 버린다 (가장자리에 붙인 별이 세로 화면에서 우두머리 위로 몰려 부르기 몫이 커지던 것,
## 메인 결정 2026-12-02). 겨눈 마지막 별(keep_last)은 그대로, 다 버려지면 세종에 가장 가까운 별 하나를 가장자리에 남긴다. 마지막 별이 버려지면 다 모은 큰 별도 없다 (부르기는 겨눈 적이 없어 마지막 별이 화면 밖일 수 있다).
@export var view_drop_outside: bool = false
## 0보다 크면 끌어 겨눌 때 끝점 거리를 끈 세기(ChargeAim.power 0~1)로 고른다: steer_min_reach~steer_max_reach px
## (사용자 14.1 "사정거리가 짧아 — 끌어서 조정하게, 결정권을 길게"). 화면 안쪽(aim_view_margin)에서 자른다. 끌지 않으면 예전 자동.
@export var steer_min_reach: float = 0.0
@export var steer_max_reach: float = 0.0
## 끌어 거리를 고른 조준만 화면 상자 가로를 이 배로 (세로 그대로, ConstellationView — 사용자 12-10 '가로가 답답해'). 1 = 화면 안.
@export var aim_view_wide: float = 1.0
@export var line_width: float = 50.0
@export var damage: int = 30
## 별 사이 맞는 띠 그림: 선 판정 폭 그대로 (line_width + 적 몸 둘) 옅게 깔고, 그 위에 가는 별빛 선.
## 예전엔 가는 선(약 14px)만 그려 맞는 폭(약 78px)이 안 보였다. band_alpha 0이거나 붓 줄(link_light.stroke_life)이면 띠 없음. line_core = 띠 위 별빛 선 굵기 (FxLayer 붓 획 폭, 사용자 2026-12-04 숏폼 "선이 가늘다").
@export var line_core: float = 6.0
@export var core_share: float = 0.0  # 패를 고른 성좌진의 진한 가운데 줄 = 맞는 띠(적 몸까지)의 이 몫 (0 = line_core가 같이 굵어짐, 메인 12-26 "가늘고 길게")
@export var line_ref: float = 0.0  # 맞는 폭(line_width)이 이 값일 때 별빛 선이 line_core 굵기: 넓어지면 보이는 줄도 맞는 띠(적 몸까지)와 같은 배로 굵어진다 (0 = 안 따라감)
@export var link_light: ConstellationLightData  # 별 사이 빛 선·다 이으면 별마다 번쩍 (12-17 '새로', 비면 없음)
@export_group("모은 만큼 (사용자 2026-12-06 ② A+C)")
## 모으기 마디(0 조금·1 반·2 거의·3 다, ChargeScaling.stage_of)마다 부채 각도(도)·별 사이 거리 배율 (비면 spread_degrees·1).
## 끌어 고른 거리(steer)는 그대로 — 거리 배율은 자동으로 뻗을 때만. 별 수·피해는 그대로.
@export var spread_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var spacing_by_stage: PackedFloat32Array = PackedFloat32Array()
## 0보다 크면 '거의' 마디에 마지막 별 위로 이 크기 배율의 작은 큰 별이 떨어진다 (그림·소리만, 피해 없음).
@export var near_core_scale: float = 0.0
@export var line_edge_px: float = 20.0
@export var band_alpha: float = 0.35
## 별 하나가 박히는 간격(초, 연출: 별이 차례로 이어진다).
@export var star_step: float = 0.06
@export_group("박자 (BeatHits, 별빛)")
## 선에 닿은 적마다 타수 (1이면 예전처럼 한 번에): 선이 긋고 별빛이 한 번 더 반짝이며 친다. 타 사이(초), 마지막 타 비중.
@export var twinkle_hits: int = 2
@export var twinkle_interval: float = 0.08
@export var twinkle_last_weight: float = 1.0
@export var twinkle_sfx: StringName = &"mat_glyph"
## 거듭 반짝임 (많이 패, v4): 선에 닿은 적을 이만큼 더 친다. 한 타 피해는 그대로라 타마다 선이 다시 반짝인다.
@export var more_twinkles: int = 0
## 그 사이(초): 줄이 꺼질 무렵 다시 환해지는 것이 보이게 별빛 두 타(twinkle_interval)보다 넉넉히.
@export var more_gap: float = 0.22
## 큰 변형 "거듭 별자리" (v4): 다 그은 뒤 처음부터 이만큼 더 긋는다 (선 피해만 다시, 별비·큰 별은 한 번). redraw_k = 다시 그을 때 별 사이 시간 배.
@export var redraws: int = 0
@export var redraw_k: float = 0.35
@export var redraw_follow := false  ## 합치지 말 것: 다시 그을 때 센 적의 지금 자리로
## 변형 (32, StarForms): 0보다 크면 거듭 긋는 대신 별이 한꺼번에 터짐 / 별빛이 가장 센 적에게 모임. 피해 = damage × 이 비율.
@export var pop_ratio: float = 0.0
@export var gather_ratio: float = 0.0
@export_group("남는 별자리 (사용자 2026-12-07 '성좌진 더 시간 늘려줘, 비루해')")
## 별이 다 박힌 뒤 별자리가 더 남는 시간(초), 모으기 마디(0 조금·1 반·2 거의·3 다)마다 (비면 0 = 예전처럼 바로 끝).
## 그동안 hold_pulse초마다 선에 닿은 적에게 한 타 (damage × hold_hit_ratio = 별빛 한 타 몫), 끝나면 hold_fade초 여운 (ConstellationHold).
@export var hold_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var hold_pulse: float = 0.3
@export var hold_hit_ratio: float = 0.5
@export var hold_fade: float = 0.4
@export_group("큰 변형 · 북두칠성")
## 0보다 크면 다 그은 뒤 별마다 이 반경으로 터진다.
@export var star_burst_radius: float = 0.0
@export var star_burst_wait: float = 0.55  # 다 그은 뒤 이 초에 한꺼번에 (마지막 큰 별이 진 다음이라야 따로 보인다)
@export var star_burst_step: float = 0.04  # 별끼리 이 초씩 늦게, 빛살이 사는 초
@export var star_burst_life: float = 0.7
## 별 터짐 그림 (별마다 star_burst_radius + 적 몸에 맞춤; 비면 그림 없음). 강화 패 점검 #229 "북두칠성 터짐 그림 없음".
@export var star_burst_vfx: SkillVfxData
@export var star_burst_edge_px: float = 20.0
@export_group("별자리 유성우 (StarShower)")
## 켜면 별이 박힐 때마다 그 별 위로 유성이 떨어져 터지고, 다 모았으면 마지막 별에 큰 별 (세종 4번, 사용자 고른 안 A).
@export var shower: bool = false
## 유성 하나가 터지는 반경(px, 성장 배율 받음)과 피해 (damage × 배율, 별자리 하나에서 적마다 한 번).
@export var splash_radius: float = 110.0
@export var shower_damage_mult: float = 1.0
## 비지 않으면 유성 피해 배율을 모으기 마디마다 (사용자 12-08 '주인공은 별 내림': 고동 몫을 줄인 만큼 옮김, 총 피해 그대로).
@export var shower_mult_by_stage: PackedFloat32Array = PackedFloat32Array()
## 모은 만큼 유성 반경: 바로 놓으면 splash_radius × 이 값, 다 모으면 splash_radius 그대로 (다 모음이 확실히 넓게).
@export var shower_min_radius_mult: float = 0.6
## 떨어지는 그림·크기(px, 성장 배율 받음)·떨어지기 시작하는 자리(별 기준)·그림 방향(도)·별이 박힌 뒤 떨어지기까지(초).
@export var fall_art: Texture2D
@export var fall_size: float = 150.0
@export var fall_from: Vector2 = Vector2(220, -420)
@export var fall_angle_deg: float = 135.0
@export var fall_delay: float = 0.16
## 터짐 그림 (반경에 맞춤). 세종은 금빛 별가루·별빛 (먹 연기는 아주 옅게: 사용자 "검은 먹 덩어리가 화면을 덮음").
@export var shower_vfx: SkillVfxData
## 터질 때 반경에 맞춘 빛 고리 (초, 0이면 없음)와 색.
@export var shower_ring_time: float = 0.0
@export var shower_ring_color: Color = Color(1, 0.88, 0.5, 0.9)
## 별 터짐 흔들림·소리 (편종을 별마다 한 음씩 높게).
@export var star_shake: float = 0.12
@export var star_sfx: StringName = &"gugak_pyeon"
@export var star_pitch: float = 0.9
@export var star_pitch_step: float = 0.06
@export_subgroup("큰 별 (다 모았을 때만)")
@export var core_radius_mult: float = 2.6
@export var core_damage_mult: float = 2.0
@export var core_fall_scale: float = 2.0
## 마지막 유성 뒤 큰 별까지 더 기다리는 시간(초), 흔들림, 멈춤(초), 그림 강화 단계 더함, 소리 (징 + 큰 국악 한 타).
@export var core_delay: float = 0.14
@export var core_shake: float = 0.45
@export var core_stop: float = 0.06
@export var core_vfx_gain: int = 2
@export var core_sfx: Array[StringName] = [&"gugak_jing", &"gugak_big"]
@export_group("별비 (사용자 2026-12-03: 유성과 다르게 — 작은 별 여러 개가 위에서 수직으로)")
## 별마다 하나 떨어지던 유성 대신 작은 별 여럿이 그 별의 터짐 반경 안에 나눠 떨어지고 닿은 자리마다 작은 별빛.
## 그림일 뿐: 피해·반경·타수·맞는 때는 그대로 (별 자리에서 fall_delay초에 한 번). rain_counts가 비면 예전 유성.
## 별 수·긴 변(px)은 성장 단계(SkillGrowthData 0~4)마다.
@export var rain_art: Texture2D
@export var rain_counts: PackedInt32Array = PackedInt32Array()
@export var rain_sizes: PackedFloat32Array = PackedFloat32Array()
@export var rain_color: Color = Color(1, 0.86, 0.45, 1)
@export var rain_by_stage: PackedVector2Array = PackedVector2Array()  ## 모으기 칸(0~stages)마다 별비의 [크기, 굵기] 배율 (사용자 12-29, 비면 1)
## 떨어지기 시작하는 높이(px, 바로 위), 흩어지는 반경(터짐 반경 배), 가장 이른 닿음(fall_delay 배, 1 = 다 같이 닿음).
@export var rain_height: float = 460.0
@export var rain_scatter: float = 0.8
@export var rain_early: float = 0.55
## 별 머리가 그림 가운데에서 아래로 떨어진 몫 (긴 변 배): 머리가 닿는 자리에 오게 그림을 이만큼 올려 떨어뜨린다.
@export var rain_head_k: float = 0.37
## 작은 별이 닿을 때 별빛 (크기는 그림 데이터).
@export var rain_land_vfx: SkillVfxData
## 별비일 때 별자리 별 하나(피해 자리)의 터짐: 비면 shower_vfx. 큰 가시 별 그림(유성 터짐과 같은 모양) 대신 작은 별가루 (큰 별은 shower_vfx 그대로).
@export var rain_hit_vfx: SkillVfxData
## 사용자 2026-12-04 "내리는 시간 늘려": 맞는 때(fall_delay)는 그대로, 그 뒤 rain_linger초 동안 꼬리 별비가 더 내린다
## (별마다 rain_tail_k × 별비 수, 그림·닿은 별빛만 — 피해·끝남은 그대로).
@export var rain_linger: float = 0.0
@export var rain_tail_k: float = 1.0


## 지금 성장 단계의 별비 별 수·크기 (없으면 0).
func rain_count() -> int:
	return GrowthStep.n(rain_counts, vfx_level, 0)  # 두 줄 셈: 많이 = 별 수


func rain_size() -> float:
	return GrowthStep.k(rain_sizes, vfx_level, 0.0)  # 넓게 = 별 크기


## 모은 만큼 별 수 (charge_scaling이 있으면 그 마디대로 계단, 다 모으면 max_stars).
func star_count(charge: float) -> int:
	if charge_scaling:
		return roundi(charge_scaling.between(min_stars, max_stars, charge))
	return roundi(lerpf(min_stars, max_stars, clampf(charge, 0.0, 1.0)))


## 별 위치: 플레이어 앞 부채꼴에 지그재그로 (같은 충전이면 같은 모양). far > 0이면 마지막 별까지의 거리 (기본 reach).
## body > 0이면 가운데 별들이 닿는 거리의 하한 (마지막 별은 늘 far).
## exact: 가운데 별들도 far까지만 (끌어 고른 거리 그대로, 하한 없음).
func star_points(origin: Vector2, facing: Vector2, n: int, far: float = -1.0, body: float = -1.0, exact := false,
		c: float = -1.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var r := far if exact and far > 0.0 else (maxf(maxf(far, body), reach * aim_body_reach) if far > 0.0 else reach)  # 가운데 별들은 넓게
	if not exact:
		r *= _by_stage(spacing_by_stage, c, 1.0)  # 모은 만큼 별 사이가 벌어진다
	var spread := _by_stage(spread_by_stage, c, spread_degrees)
	for i in n:
		var t := float(i + 1) / float(n)
		var side := (1.0 if i % 2 == 0 else -1.0) * deg_to_rad(spread) * 0.5 * (0.4 + 0.6 * t)
		if far > 0.0 and i == n - 1:
			pts.append(origin + facing * far)  # 마지막 별은 겨눈 자리에 정확히
			continue
		pts.append(origin + facing.rotated(side) * r * (0.25 + 0.75 * t))
	return pts


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var from := ctx.player.global_position
	var dir := aim(ctx)
	ChargeRelease.play(ctx, self, charge, from, dir)  # 모은 만큼 흔들림, 다 모았으면 번쩍임
	var far := -1.0
	if SkillAim.enabled(ctx) and not (charge_aim and ctx.aim_steered):  # 세종 (끌지 않았을 때): 별자리가 겨눈 적까지 뻗어 마지막 별이 그 적에게 박힌다
		var to := SkillAim.point(ctx) - from
		if to.length() > 1.0:
			dir = to.normalized()
			far = to.length()  # 마지막 별(큰 별)은 겨눈 적에게 정확히
	var exact := steers_reach() and charge_aim and ctx.aim_steered and ctx.aim_reach_chosen  # 부르기는 거리를 고르지 않음
	if exact:  # 끌어 고른 거리 (화면 끝에서 자름)
		far = minf(steer_far(ctx.aim_power), view_reach(ctx.player, from, dir, aim_view_wide))
	var pts := star_points(from, dir, star_count(charge), far, reach * 0.45, exact, charge)  # 가운데 별은 가까워도 reach의 0.45 이상
	var last := pts[pts.size() - 1]
	var shown := in_view(ctx, pts, far > 0.0, aim_view_wide if exact else 1.0)
	# 버림: 큰 별(다 모은 마지막 별)이 화면 밖이라 버려졌으면 큰 별도 없다 (남은 별에 옮겨 박지 않음 — 부르기에서 우두머리 위로 몰림)
	var core := not view_drop_outside or shown[shown.size() - 1] == last
	var run := StarChainRun.new(self, ctx, shown, _is_full(charge) and core, charge)
	run.near = core and near_core_scale > 0.0 and charge_scaling != null and charge_scaling.stage_of(charge) == charge_scaling.stages - 1
	run.tick(0.0)  # 첫 별은 누르는 순간
	return run


## 별들을 보이는 화면 안 (aim_view_margin만큼 안쪽)으로. 카메라가 없으면 그대로.
## keep_last: 마지막 별이 겨눈 적 자리면(far > 0) 그대로 (가장자리 적도 맞게). 끌어 겨눔·대상 없음이면 마지막 별도 당긴다.
func in_view(ctx: SkillContext, pts: PackedVector2Array, keep_last := false, wide := 1.0) -> PackedVector2Array:
	var b := ConstellationView.box(ctx.player, aim_view_margin, wide)  # 흔들림 뺀 화면 (겨눔), 끌어 고른 조준만 가로 wide배
	if not b.has_area():
		return pts
	var half := b.size * 0.5
	var c := b.get_center()
	var n := pts.size() - (1 if keep_last else 0)
	if view_drop_outside:
		return drop_outside(pts, n, c - half, c + half)
	if view_keep_shape:
		var o := ctx.player.global_position.clamp(c - half, c + half)  # 세종이 상자 밖(벽 앞·카메라 늦음)이어도 상자 안 점을 중심으로
		var k := maxf(fit_scale(o, pts.slice(0, n), c - half, c + half), view_min_scale)
		for i in n:
			pts[i] = o + (pts[i] - o) * k
	for i in n:  # 남은 것(세종이 화면 가장자리에 있을 때 등)만 가장자리에
		pts[i] = pts[i].clamp(c - half, c + half)
	return pts


static func drop_outside(pts: PackedVector2Array, n: int, lo: Vector2, hi: Vector2) -> PackedVector2Array:
	return ConstellationView.drop_outside(pts, n, lo, hi)


static func fit_scale(origin: Vector2, pts: PackedVector2Array, lo: Vector2, hi: Vector2) -> float:
	return ConstellationView.fit_scale(origin, pts, lo, hi)


## 모으기 마디 값 (표가 비거나 마디 정보가 없으면 dflt).
func _by_stage(table: PackedFloat32Array, c: float, dflt: float) -> float:
	return ChargeScaling.pick(table, charge_scaling, c, dflt)


func shower_mult_for(charge: float) -> float:
	return _by_stage(shower_mult_by_stage, charge, shower_damage_mult)


func hold_for(charge: float) -> float:
	return _by_stage(hold_by_stage, charge, hold_by_stage[hold_by_stage.size() - 1] if not hold_by_stage.is_empty() else 0.0)


func thick() -> float: return (line_width + line_edge_px * 2.0) / (line_ref + line_edge_px * 2.0) if line_ref > 0.0 else 1.0


func _is_full(charge: float) -> bool:
	return charge_scaling.is_full(charge) if charge_scaling else charge >= 0.999


## 별 하나를 찍고 앞 별과 잇는다: 그 선에 닿은 적 (별마다 처음 맞는 적만) + 별 터짐. 맞은 수.
## rake가 있으면 선에 닿은 적은 twinkle_hits타로 (피해 나눔, 멈춤은 별자리가 다 끝난 뒤 한 번).
func link(ctx: SkillContext, prev: Vector2, p: Vector2, struck: Dictionary, rake: WaveRake = null) -> int:
	var hits := 0; var done := StarForms.finished(self); var from := ctx.player.global_position
	var pl := WaveRake.plan(damage, twinkle_hits, twinkle_last_weight, 0.0, 0.0) if rake else []
	var each := PackedInt32Array([maxi(roundi(damage / float(maxi(twinkle_hits, 1))), 1)])  # 거듭 반짝임 한 타 = 별빛 한 타 몫
	for i in more_twinkles if rake and link_light else 0:
		rake.schedule_fx(more_gap * (i + 1), func() -> void: link_light.on_link(prev, p, vfx_level, StarForms.link_k(self), from, done))
	ctx.blow_flight = p - prev  # 별 줄이 그어지는 쪽 (끝나면 지움)
	for en in ctx.enemies_near_segment(prev, p, line_width * 0.5):
		if struck.has(en.get_instance_id()) or not en.health.is_alive():
			continue
		if rake:
			struck[en.get_instance_id()] = true
			rake.schedule(en, 0.0, StarForms.line_share(self, en, pl[0]), pl[1], (p - prev).normalized())
			for i in more_twinkles:
				rake.schedule(en, more_gap * (i + 1), StarForms.line_share(self, en, each), PackedFloat32Array([0.0]), (p - prev).normalized())
			hits += 1
		elif ctx.hit(en, roundi(damage * StarForms.line_k(self, en))):
			struck[en.get_instance_id()] = true
			hits += 1
	ctx.blow_flight = Vector2.ZERO
	StarRayFx.impact(ctx, p, p - prev, not done)  # 맞음 연출 + 별마다 코드 붓 빛살 (그림 별 대신)
	if ctx.fx and not (link_light and link_light.stroke_life > 0.0):
		if band_alpha > 0.0:  # FxLayer 붓 획은 넣은 폭의 2.4배로 그려진다 (fx_layer.gd "slash")
			ctx.fx.add_slash(prev, p, (line_width + line_edge_px * 2.0) / 2.4, 0.5, Color(fx_color, band_alpha))
		ctx.fx.add_slash(prev, p, StarForms.core_px(self), 0.5, fx_color)
		ctx.fx.add_ring(p, 18.0, 0.5, Color(1, 1, 1))
	if link_light: link_light.on_link(prev, p, vfx_level, StarForms.link_k(self), from, done)
	return hits


## 별자리를 한 별씩 star_step초 간격으로 이어 그린다 (한꺼번에 뜨지 않고 별이 차례로 박힌다).
## 대상·피해는 그대로, 맞는 순간만 별 순서대로 나뉜다.
class StarChainRun extends SkillRun:
	var skill: ConstellationSkill
	var ctx: SkillContext
	var pts: PackedVector2Array
	var prev: Vector2
	var next: int = 0
	var wait: float = 0.0
	var struck := {}
	var rake: WaveRake = null
	var shower: StarShower = null
	var full := false
	## '거의' 마디: 마지막 별에 작은 큰 별 (그림·소리만).
	var near := false
	## 별이 다 박힌 뒤 남는 별자리 (ConstellationHold), 영웅 자리(첫 선 시작), 모은 정도.
	var hold: ConstellationHold = null
	var form: Node2D = null  # 변형의 끝마무리
	var again := 0  # 지금 몇 번째 다시 긋는 중인가 (0 = 처음)
	var boom := INF  # 북두칠성: 다음 별이 터지기까지 남은 초, 터진 별 수
	var boomed := 0
	var origin: Vector2
	var charge := 1.0
	var turned := PackedVector2Array()

	## 같은 별자리를 그대로 돌리고 늘여 마지막 별이 가장 센 적의 지금 자리에 오게.
	func _turn() -> void:
		turned = PackedVector2Array()
		var home := ctx.player.global_position
		var foe := StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(home, 420.0), home, 420.0))
		if foe == null or StrongestFoe.might(foe) <= 0:
			return
		var a := pts[pts.size() - 1] - origin
		var b := foe.global_position - origin
		print("[별] 옮김 %.0fpx" % a.distance_to(b))
		if a.length() < 1.0:
			return
		var k := clampf(b.length() / a.length(), 0.5, 1.5)
		for p in pts:
			turned.append(origin + (p - origin).rotated(a.angle_to(b)) * k)
		turned[turned.size() - 1] = foe.global_position

	func _init(p_skill: ConstellationSkill, p_ctx: SkillContext, p_pts: PackedVector2Array, p_full: bool = false,
			p_charge: float = 1.0) -> void:
		skill = p_skill
		ctx = p_ctx
		pts = p_pts
		full = p_full
		prev = p_ctx.player.global_position
		origin = prev
		charge = p_charge
		if p_skill.twinkle_hits > 1:
			rake = BeatHits.open(p_ctx, prev, p_skill.twinkle_interval, false, p_skill.twinkle_sfx); rake.along = true  # 별 줄이 가는 쪽으로
			rake.schedule_fx(p_skill.star_step * p_pts.size() * (1.0 + (0 if StarForms.picked(p_skill) else p_skill.redraws) * p_skill.redraw_k) + 0.02 + p_skill.more_gap * p_skill.more_twinkles, Callable())  # 별이 다 박힐 때까지 열어 둔다
		if p_skill.shower:
			shower = StarShower.new(p_skill, p_ctx, p_charge)
			if full and rake:
				rake.finale = false  # 멈춤은 큰 별 한 번만 (선 별빛 끝 멈춤과 겹치지 않게)

	func cancel() -> bool:  # 구역 넘기 전: 남은 유성·선 별빛 타를 모두 버린다 (넘은 뒤 치거나 멈추지 않게)
		if hold:
			hold.cancel()
		if shower:
			shower.cancel()
		if is_instance_valid(form): form.queue_free()
		if rake and is_instance_valid(rake):
			rake.cancel()
		rake = null
		finished = true
		cancelled = true
		return true

	func tick(delta: float) -> bool:
		if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
			return cancel()  # 영웅이 쓰러지면 남은 별·유성·선 별빛을 모두 버린다 (cancelled라 skill_cast 없음)
		wait -= delta
		boom -= delta
		while boomed < pts.size() and boom < 0.0:
			hits += ConstellationView.burst_star(skill, ctx, pts[boomed])
			boomed += 1
			boom += skill.star_burst_step
		if shower:
			hits += shower.tick(delta)
		while not finished and wait <= 0.0:
			if next >= pts.size() and again < skill.redraws and not StarForms.picked(skill):  # 거듭 별자리: 처음 별부터 다시
				again += 1
				next = 0
				prev = origin
				struck.clear()
				if skill.redraw_follow:
					_turn()
			if next >= pts.size():
				if hold == null and (shower == null or shower.done()):
					var chain := PackedVector2Array([origin])
					chain.append_array(pts)
					hold = ConstellationHold.new(skill, ctx, chain, skill.hold_for(charge), StarForms.picked(skill), form)  # 변형: 갈라진 땅은 그림만 남는다 (고른 것은 완성에 더해진다)
					announce_early = true  # 발동 소리·점수는 예전 끝 때 (남는 동안 쓰러지거나 구역을 넘어도 빠지지 않게, 검토)
				elif hold:
					hits += hold.tick(delta)
				finished = hold != null and hold.done() and (boom == INF or boomed >= pts.size())
				break
			if not is_instance_valid(rake):  # 타 나눔 노드가 먼저 풀렸다 (구역 넘기·적 정리): 남은 별은 바로 친다
				rake = null
			hits += skill.link(ctx, prev, pts[next] if turned.is_empty() or again == 0 else turned[next], struck, rake)
			if shower and again == 0:
				shower.add_star(pts[next], next)
				if full and next == pts.size() - 1:
					shower.add_core(pts[next])  # 다 모았으면 겨눈 별에 큰 별
				elif near and next == pts.size() - 1:
					shower.add_core_visual(pts[next], skill.near_core_scale)  # 거의: 작은 큰 별 (피해 없음)
			if skill.link_light and again == 0 and next == pts.size() - 1:  # 번쩍은 처음 다 그었을 때 한 번 (거듭 별자리: 선이 겹친 위에 또 번쩍이면 화면이 하얘진다)
				skill.link_light.on_done(origin, pts, skill.vfx_level, StarForms.finished(skill))
			prev = pts[next] if turned.is_empty() or again == 0 else turned[next]
			next += 1
			if next == pts.size() and again == 0: form = StarForms.finish(skill, ctx, pts)
			if next == pts.size() and again == 0 and skill.star_burst_radius > 0.0:
				boom = skill.star_burst_wait
			wait += skill.star_step * (skill.redraw_k if again > 0 else 1.0)
		return finished


## 조준 표시: 끈 방향으로 지금 충전의 별자리 (영웅 → 별들, 선 폭 = 맞는 폭).
## 거리를 고르면(steer_*) 끈 세기만큼의 길이로 (놓으면 그대로 박히는 자리, 화면 끝에서 자름).
func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, power: float = 1.0) -> bool:
	return ConstellationView.draw_aim(self, canvas, c, dir, d, power)


func steers_reach() -> bool: return steer_max_reach > 0.0
func effective_hit_style() -> int: return 6 if StarForms.finished(self) else hit_style  # 완성: 맞은 적의 금빛 살 없음


## 끈 세기(0~1) → 끝점 거리.
func steer_far(power: float) -> float:
	return lerpf(steer_min_reach, steer_max_reach, clampf(power, 0.0, 1.0))


## origin에서 dir로 화면 안쪽(aim_view_margin) 상자 끝까지의 거리 (카메라가 없거나 당기지 않으면 끝 없음).
func view_reach(node: Node, origin: Vector2, dir: Vector2, wide := 1.0) -> float:
	return ConstellationView.reach(node, origin, dir, aim_view_margin, wide)
