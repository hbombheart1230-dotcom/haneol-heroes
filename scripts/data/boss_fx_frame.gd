class_name BossFxFrame
extends Resource
## 대장 기술 효과 공통 틀 (사용자 12-15 "적장 스킬 이펙트는 영웅 3단계 급, 어려움·지옥은 4단계 급"):
## 대장 벌(EnemyFxSet.frame)에 걸면 그 벌의 휘두름·맞닿음 그림을 이 틀로 맞춘 사본을 쓴다 — 대장마다 다른 것은 그림·색(띠·바닥 먹)뿐.
## 등급: 보통 = 영웅 3단계 급, 어려움·지옥 = 4단계 급 (tier_by_mode). 4단계 급은 영웅 성장 값(skill_growth.tres)의 4단계 ÷ 3단계 비율만큼
## 크기·빛을 더: 판정 없는 그림과 잔향·바닥 먹은 크기 비율만큼, 판정에 맞춘 본 그림은 판정 그대로 (피할 자리가 거짓말하지 않게).
## 영웅 입자 배율(count)은 옮기지 않는다 — 적 공격 그림은 입자를 그리지 않음 (붓 그림만, 기본 도형 입자 없음).
## 3단계 급 기준 (영웅 순신 3단계에서 묵직함 원칙으로 옮김, 숫자는 아래 값):
##   본 그림 decal_time ≥ main_time · 빛 glow (영웅 0.15 × 1.9 = 0.285를 묵직함으로 아껴 절반쯤)
##   · 영웅 3단계 겹 +2장 = 같은 순간에 쌓지 않고 시간 순서 두 단계 (잔향 → 바닥 먹, 끝 ≈ ground_at + ground_time)
##   · 판정 없는 그림 지름 ≥ free_size (영웅 해룡참 380 × 3단계 1.3) · 먹 그림자 (벌이 그린 것, 틀 기본 끔 — 그리기 비용) · 이름난 간판 기술 치는 순간 흔들림 = 영웅 발동 흔들림.
## 겉모습만: 판정·시간·피해는 그대로. 빨강(예고)·금(무력화)은 벌의 그림·띠에서 막는다 (시험).

const PATH := "res://data/feel/boss_fx_frame.tres"
## 정예·중장 틀 (메인 12-17 효과 균형 판: 정예 0.36·중장 0.71배로 목표 밑, 보통·어려움 같음): 등급(TierLookData.tier)으로 고른다.
## 정예 = 영웅 1단계(보통)·2단계(어려움), 중장 = 2·3단계. 군대 벌(waegun_fx 등)은 졸병과 같이 쓰므로 벌이 아니라 등급에 건다.
const TIER_PATHS := {1: "res://data/feel/elite_fx_frame.tres", 2: "res://data/feel/mid_fx_frame.tres"}
const BASE_TIER := 3

## 난이도(보통·어려움·지옥 = SkillGrowthData.mode)마다 영웅 성장 몇 단계 급인지. 난이도 모름(-1, 시험·도구)은 보통.
@export var tier_by_mode: PackedInt32Array = PackedInt32Array([3, 4, 4])
## 필살(move_rank PILSAL 또는 큰 박자 사슬 안 공격, EnemyAttackFx.is_pilsal)은 난이도와 상관없이 이 등급 이상 (12-16 '필살 한 단계 위':
## 보통에서도 영웅 4단계 급, 어려움·지옥은 그대로 4).
@export var pilsal_tier: int = 4
@export_group("3단계 급 기준")
@export var main_time: float = 0.7
@export var glow: float = 0.15
## 빛 상한 (4단계 비율을 곱해도 넘지 않음, 묵직함).
@export var glow_cap: float = 0.25
## 틀이 입히는 빛 색 (알파 0 = 그림 색 그대로). 그림 기본 빛 색(SkillVfxData 1,0.9,0.6)은 금빛이라 — 금 = 무력화 전용 (12-17 메인:
## 시마즈·소다·오시와케 금 테) — 틀이 빛을 올릴 때 금빛 빛만 흰·차가운 빛으로 바꾼다. 빛 테 띠(VfxRamp.lit_glow_color)가 있으면 그것이 이긴다.
@export var glow_tint: Color = Color(0, 0, 0, 0)
@export var free_size: float = 500.0
@export var ink_shadow: Color = Color(0.05, 0.03, 0.07, 0.4)
@export var ink_shadow_size: float = 1.1
@export_group("시간 단계 (벌 그림에 제 겹이 없을 때 만든다)")
## 잔향: 같은 그림을 벌 띠(frame_ramp)로, 본 그림이 자리 잡은 뒤 작게 다시 — 먹으로 식어 사라짐.
@export var echo_at: float = 0.4
@export var echo_time: float = 1.0
@export var echo_fade: float = 0.15
@export var echo_k: float = 1.0
@export var echo_twist: float = 0.6
## 바닥 먹 웅덩이 (몸 아래 층, 벌 ground_tint 색), 점점 옅게.
@export var ground_at: float = 0.6
@export var ground_time: float = 1.3
@export var ground_k: float = 1.05
@export_group("치는 순간")
## 단계마다 간판 기술(move_rank SIGNATURE) 치는 순간 흔들림 — 비면 영웅 cast_shake 그대로.
@export var strike_shake: PackedFloat32Array = PackedFloat32Array()
@export_group("새로 (대장 효과 12-17, 빛 허용)")
## 시험 스위치 '대장 효과': false = 지금, true = 새로 (밝은 심 + 바닥 밝기별 빛/먹 + 빛 상한 올림 + 예고 자리 자국).
@export var fresh: bool = false  # 대장 틀(boss_fx_frame.tres)만 켬 — 정예·중장 등급 틀은 그대로
## 빛 상한 (새로): 보통, 어두운 바닥(EnemyFxSet.light ≥ 0.5)의 4단계 급(어려움·지옥).
@export var fresh_glow_cap: float = 0.35
@export var fresh_glow_cap_dark: float = 0.6
## 밝은 심: 치는 순간 본 그림 밑 짧은 더하기 번쩍 (벌 core_color). 세기·크기(그림 대비)는 바닥 밝기 light로 먹(0)~빛(1) 사이.
@export var core_time: float = 0.22
@export var core_glow_ink: float = 0.5
@export var core_glow_light: float = 2.4
@export var core_size_ink: float = 0.55
@export var core_size_light: float = 1.3
## 예고 자리 자국 (벌 mark_art): 빨강 예고가 꺼진 자리에 바로 깔리는 바닥 그림 — 시간, 예고 크기 대비, 진하기.
@export var mark_time: float = 2.2
@export var mark_k: float = 0.85
@export var mark_alpha: float = 1.0
## 몸↔바닥 잇는 겹 (메인 12-17 5점 잣대 ③ 입체: 좋은 칸 = 바닥 자국 + 몸에서 바닥으로 이어지는 겹): 자국 자리에서 붓 조각
## (돌·얼음·진흙·물보라 — 벌 link_art, 비면 공용 물보라 조각)이 몸 높이까지 튀어 올랐다 떨어진다. 자국 하나당 수, 속도, 무게, 수명, 크기.
## 덩치 배율 상한 (새로, 판정에 안 맞추는 그림): 거인(소다·모용희·오이당)은 몸만큼 크게 (지금 1.6).
@export var fresh_body_max: float = 2.4
@export var link_count: int = 7
@export var link_speed: Vector2 = Vector2(260, 520)
@export var link_spread: float = 80.0
@export var link_gravity: float = 1100.0
@export var link_life: Vector2 = Vector2(0.45, 0.75)
@export var link_size: Vector2 = Vector2(22, 40)
@export var link_art: Array[Texture2D] = []

static var _cached: BossFxFrame
static var _tiers := {}
static var _made := {}


static func data() -> BossFxFrame:
	if _cached == null:
		_cached = load(PATH) as BossFxFrame if ResourceLoader.exists(PATH) else BossFxFrame.new()
	return _cached


## 금빛 (무력화 색 띠 안팎, 채도 있는 25~55°): 틀이 빛을 올릴 때 바꿀 색.
static func is_gold(c: Color) -> bool:
	return c.s > 0.12 and c.v > 0.45 and c.h * 360.0 > 25.0 and c.h * 360.0 < 55.0


## 등급 틀 (정예·중장, 12-17): 등급 번호 → 틀 (없으면 null). 벌 틀이 먼저인 고르기는 EnemyAttackFx.frame_of.
## 전역 클래스 순환 막기 (12-18, 20.2·20.11 폰 내보내기 깨짐): 이 파일은 EnemyFxSet·EnemyData·TierLookData를 형으로 부르지 않는다 — fx는 형 없이 받아 필드만 읽는다.
static func tier_frame(t: int) -> BossFxFrame:
	if not TIER_PATHS.has(t):
		return null
	if not _tiers.has(t):
		var path: String = TIER_PATHS[t]
		_tiers[t] = load(path) as BossFxFrame if ResourceLoader.exists(path) else null
	return _tiers[t]


## 이번 난이도의 등급 (영웅 성장 단계 번호). pilsal = 필살 공격이면 pilsal_tier 이상.
func tier(mode: int = SkillGrowthData.mode, pilsal: bool = false) -> int:
	var t := tier_by_mode[mode] if mode >= 0 and mode < tier_by_mode.size() else BASE_TIER
	return maxi(t, pilsal_tier) if pilsal else t


## 3단계 급 대비 배율 (영웅 성장 값 그대로): {size, glow, shake}.
func ratio(t: int) -> Dictionary:
	var g := SkillGrowthData.get_default()
	return {"size": _r(g.size, t), "glow": _r(g.glow, t),
		"shake": strike_shake[t] if t < strike_shake.size() else (g.cast_shake[t] if t < g.cast_shake.size() else 0.0)}


static func _r(a: PackedFloat32Array, t: int) -> float:
	if t >= a.size() or BASE_TIER >= a.size() or a[BASE_TIER] <= 0.0:
		return 1.0
	return a[t] / a[BASE_TIER]


## 판정 없는 그림의 최소 칠해진 반지름 (등급 크기 배율 포함).
func free_radius(v: SkillVfxData, t: int) -> float:
	return free_size * float(ratio(t)["size"]) * (v.art_fill if v else 0.88) * 0.5


## 벌 하나에 맞춘 사본: 새로면 벌의 바닥 밝기(light)로 띠·빛·밝은 심을 고르고, 지금이면 staged 그대로.
func staged_for(v: SkillVfxData, t: int, fx) -> SkillVfxData:
	if not fresh or fx == null:
		return staged(v, t, fx.frame_ramp if fx else null, fx.ground_tint if fx else Color(0, 0, 0, 0))
	var ramp: VfxRamp = fx.frame_ramp if fx.light < 0.5 else fx.lit_ramp  # 어두운 바닥: 그림 제 색(빈 lit_ramp) 또는 밝은 띠
	return staged(v, t, ramp, fx.ground_tint, fx)


## 이번 바닥의 빛 상한 (새로): 어두운 바닥 4단계 급이면 더 높게.
func cap_for(t: int, fx) -> float:
	if not fresh or fx == null:
		return glow_cap
	return fresh_glow_cap_dark if fx.light >= 0.5 and t > BASE_TIER else fresh_glow_cap


## 틀에 맞춘 사본 (한 번 만들어 둠). ramp = 벌 띠 (비면 그림 색 그대로), tint = 바닥 먹 색. fx = 새로 (밝은 심·빛 상한).
func staged(v: SkillVfxData, t: int, ramp: VfxRamp, tint: Color, fx = null) -> SkillVfxData:
	if v == null:
		return null
	var key := "%d:%d:%d:%d:%s:%d" % [get_instance_id(), v.get_instance_id(), t, ramp.get_instance_id() if ramp else 0,
		tint.to_html(), fx.get_instance_id() if fx else 0]
	var kept: SkillVfxData = _made.get(key)
	if kept:
		return kept
	var r := ratio(t)
	var d := v.duplicate() as SkillVfxData
	d.glow = minf(glow * float(r["glow"]), cap_for(t, fx)) if v.has_decal() or v.strip else v.glow
	if glow_tint.a > 0.0 and is_gold(v.glow_color):  # 금빛 빛만 (보라·불 주황 등 그림 제 빛 색은 그대로)
		d.glow_color = glow_tint
	if fx:  # 새로: 빛 색 = 벌 밝은 심 색 (먹 바닥은 그림 값 그대로)
		d.glow = maxf(d.glow, v.glow) if fx.light >= 0.5 else d.glow
		d.glow_color = fx.core_color
	if d.ramp == null and ramp and not v.has_meta(BossElementSet.OWN_COLOUR):  # 새로 어두운 바닥: ramp = lit_ramp (비면 그림 제 색). 원소 새 그림은 제 색
		d.ramp = ramp
	if not d.has_ink_shadow() and ink_shadow.a > 0.0:  # 틀 기본은 끔 (그리기 +1/그림): 벌이 그린 먹 그림자만
		d.ink_shadow = ink_shadow
		d.ink_shadow_size = ink_shadow_size
	if v.has_decal():
		d.decal_time = maxf(v.decal_time, main_time)
		d.decal_size = v.decal_size * float(r["size"])  # 판정 맞춤 그림은 판정이 정한다 (EnemyAttackFx.play의 fit)
		d.decal_layers = 1  # 영웅 3단계 겹 +2는 시간 단계로 (같은 순간에 쌓지 않음)
		if v.stack == null:  # 겹 크기는 본 그림 반지름에 대한 비율 — 등급 배율은 본 반지름(free_radius)에 한 번만
			d.stack = _stack(d, tint, fx)
	_made[key] = d
	return d


## 잔향 → 바닥 먹 웅덩이 (본 그림의 사본에서). 새로(fx): 밝은 심 → 잔향 (바닥은 예고 자리 자국이 대신, EnemyAttackFx.mark_telegraph).
func _stack(main: SkillVfxData, tint: Color, fx = null) -> VfxStackData:
	var e := SkillVfxData.new()
	e.count = 0
	e.decal = main.decal
	e.sheet = main.sheet
	e.decal_size = main.decal_size
	e.decal_grow = 1.0  # 판정 맞춤(부채꼴 keep_size) 초승달 밖으로 번지지 않게 (검토 12-15)
	e.decal_time = echo_time
	e.decal_fade_in = echo_fade
	e.decal_align = main.decal_align
	e.decal_angle_deg = main.decal_angle_deg
	e.decal_upright = main.decal_upright
	e.decal_spin = main.decal_spin * 0.4
	e.flicker = 0.8
	e.twist = echo_twist
	e.art_fill = main.art_fill
	e.band_inner_uv = main.band_inner_uv
	e.fit_to_hit = main.fit_to_hit
	e.fit_exact = main.fit_exact
	e.fit_uncapped = main.fit_uncapped
	e.ramp = main.ramp
	e.gold_ring = false
	_grain(e, main)
	var g := SkillVfxData.new()
	g.count = 0
	g.gold_ring = false
	g.ground_time = ground_time
	g.ground_size = main.decal_size
	g.ground_color = tint
	var s := VfxStackData.new()
	if fx:
		s.layers = [core(main, fx), e] as Array[SkillVfxData]
		s.delays = PackedFloat32Array([0.0, echo_at])
		s.sizes = PackedFloat32Array([1.0, minf(echo_k, 1.0)])
		return s
	s.layers = [e, g] as Array[SkillVfxData]
	s.delays = PackedFloat32Array([echo_at, ground_at])
	s.sizes = PackedFloat32Array([minf(echo_k, 1.0), ground_k])
	return s


## 밝은 심 (새로): 본 그림 모양 그대로 아주 짧게 + 큰 더하기 번쩍 (벌 core_color). 바닥 밝기 light로 먹(작게)~빛(크게).
func core(main: SkillVfxData, fx) -> SkillVfxData:
	var c := SkillVfxData.new()
	c.count = 0
	c.gold_ring = false
	c.decal = main.decal
	c.sheet = main.sheet
	c.decal_size = main.decal_size
	c.decal_grow = 1.0
	c.decal_time = core_time
	c.decal_fade_in = 0.02
	c.decal_align = main.decal_align
	c.decal_angle_deg = main.decal_angle_deg
	c.decal_upright = main.decal_upright
	c.art_fill = main.art_fill
	c.band_inner_uv = main.band_inner_uv
	c.fit_to_hit = main.fit_to_hit
	c.fit_exact = main.fit_exact  # 판정 원 그대로인 그림은 심도 같은 크기 (징 울림 고리)
	c.fit_uncapped = main.fit_uncapped
	c.ramp = main.ramp
	_grain(c, main)
	c.glow = lerpf(core_glow_ink, core_glow_light, fx.light)
	c.glow_size = lerpf(core_size_ink, core_size_light, fx.light)
	c.glow_color = fx.core_color
	return c


## 예고 자리 자국 그림 (벌 mark_art, 새로만): 바닥 층 VfxGround에 깔 바닥 자국 자료 (벌마다 한 번).
var _marks := {}


func mark_vfx(fx) -> SkillVfxData:
	if not fresh or fx == null or fx.mark_art == null:
		return null
	var m: SkillVfxData = _marks.get(fx)
	if m == null:
		m = SkillVfxData.new()
		m.count = 0
		m.gold_ring = false
		m.ground_art = fx.mark_art
		m.ground_time = mark_time
		m.ground_size = 100.0
		m.ground_color = Color(1, 1, 1, mark_alpha)
		_marks[fx] = m
	return m


## 몸↔바닥 잇는 겹 자료 (새로만, 벌마다 한 번): 자국 자리에서 위로 튀었다 떨어지는 붓 조각, 벌 link_color로 물들임.
var _links := {}


func link_vfx(fx) -> SkillVfxData:
	if not fresh or fx == null or fx.mark_art == null or link_count <= 0:
		return null
	var l: SkillVfxData = _links.get(fx)
	if l == null:
		l = SkillVfxData.new()
		l.shape = SkillVfxData.Shape.SPLAT
		l.count = link_count
		l.aim = SkillVfxData.Aim.UP
		l.spread_deg = link_spread
		l.speed = link_speed
		l.damping = 0.6
		l.gravity = link_gravity
		l.spawn_radius = 30.0
		l.life = link_life
		l.size = link_size
		l.size_end = 0.7
		l.spin = 6.0
		l.color = fx.link_color
		l.color_end = Color(fx.link_color, 0.0)
		l.part_art = fx.link_art if not fx.link_art.is_empty() else link_art
		l.part_tint = true
		l.gold_ring = false
		_links[fx] = l
	return l


## 끝나는 때 (시험용): 본 그림·겹 중 가장 늦게 사라지는 때.
static func end_time(v: SkillVfxData) -> float:
	var end := v.decal_time if v.has_decal() else v.strip_time
	if v.stack:
		for i in v.stack.layers.size():
			var g := v.stack.layers[i]
			var at := v.stack.delays[i] if i < v.stack.delays.size() else 0.0
			end = maxf(end, at + maxf(g.decal_time if g.has_decal() else 0.0, g.ground_time))
	return end


## 본 그림의 붓 결 (paint_sweep·from·out, 12-20 대장 원소 붓)을 심·잔향 겹에도 — 겹이 통째 모양으로 먼저 뜨지 않게.
## 겹이 붓으로 그려질지는 BossBrush.adopt가 정한다 (스위치 지금이면 결이 있어도 예전처럼).
static func _grain(to: SkillVfxData, main: SkillVfxData) -> void:
	to.paint_sweep = main.paint_sweep
	to.paint_from = main.paint_from
	to.paint_ends = main.paint_ends
	to.paint_out = main.paint_out
	to.paint_spiral = main.paint_spiral
	to.whole_fade = main.whole_fade  # 통째 사라짐 (12-22): 겹도 같이
	if main.has_meta(BossElementSet.KEEP_SIZE):  # 그림 그대로 둔 것: 겹도 원래 크기
		to.set_meta(BossElementSet.KEEP_SIZE, true)
	if main.has_meta(BossElementSet.OWN_COLOUR):  # 원소 새 그림: 겹도 제 색
		to.set_meta(BossElementSet.OWN_COLOUR, true)
