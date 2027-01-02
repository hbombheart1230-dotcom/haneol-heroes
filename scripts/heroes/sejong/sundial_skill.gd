class_name SundialSkill
extends SkillDef
## 세종 · 해시계 멈춤(가칭, 앙부일구): 회피 직후 주변 적의 시간을 크게 느리게 하고 피해.
## 느려짐·멈춤은 누르는 순간 모두에게 (지키는 힘 그대로). 해시계 판이 조각으로 펼쳐지는 동안 그림자 바늘이
## 한 바퀴 돌며 눈금마다 번쩍이고, 바늘이 지나는 적부터 차례로 피해 (SweepRun).
## 40 (사용자 01-02 "시간이 너무 길어 … 넓이랑 맞는 타격수로"): 많이 패는 바퀴가 아니라 바늘 수다. 바늘 여럿이 한 바퀴를 함께 돌아
## 패를 아무리 모아도 1초쯤에 끝난다. 완성은 그늘을 남기지 않고 판이 깨지며 모두를 크게 한 번 친다 (SundialBreak).

@export var radius: float = 220.0
@export var radius_base: float = 220.0  ## 패 없을 때의 반경 (wide_k)
## 그림(vfx_impact) 끝 = 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of) — 해룡참·반격과 같음.
@export var ring_edge_px: float = 20.0
@export var damage: int = 30
@export var slow_factor: float = 0.3
@export var slow_time: float = 2.0
## 많이 패 "거듭 쓸기": 바늘이 이 수만큼 더 있어 한 바퀴를 고르게 벌려 함께 돈다. 더 있는 바늘은 damage의 more_frac만큼 작게 치고, 숫자도 more_number배로 작게 뜬다 (3장 = 2.2배).
@export var more_sweeps: int = 0
@export var more_frac: float = 0.4
@export var more_number: float = 0.75
## 졸병·중간 적이 받는 바늘 피해의 배율 (넓게 0~4장): 판이 작은 앞 장에서 줄어든 떼의 피해를 채운다. 대장·중장은 그대로.
@export var crowd_by_wide: PackedFloat32Array = PackedFloat32Array()
@export_group("넓게 · 깨지는 판 (SundialBreak, 32)")
@export var break_share: float = 0.1    ## 판이 깨질 때의 피해 = 해시계 피해 × 이 값 × 넓게 장 수 (0이면 끔)
@export var break_after: float = 0.05   ## 바늘이 다 돌고 나서 초
@export var break_flinch: float = 1.35  ## 깨질 때 졸병이 젖혀지는 크기 (여느 기술 타의 배, 그림만: 자리는 그대로)
@export_group("큰 변형 · 멈춘 시간")
## 0보다 크면 느려진 적이 이 초 동안 완전히 멈춘다 (기절).
@export var freeze_time: float = 0.0
@export_group("큰 변형 · 깨지는 해시계 (완성)")
## 0보다 크면 바늘이 다 돈 뒤 판이 깨지며 판 위의 모두를 크게 한 번 친다: 총 피해 가운데 그 한 방의 몫 (바늘 몫에서 옮김, 합은 그대로).
@export var finale_share: float = 0.0
@export var finale_shake: float = 0.3
@export var finale_sfx: StringName = &"gugak_jing"
@export_group("변형 (32, SundialForms·SundialFormData)")
## 0보다 크면 완성에 더해: 긴 그늘이 바늘과 함께 판 밖까지 한 바퀴 쓺 / 바늘이 가장 센 적에게 꽂힘. 피해 = damage × 이 비율.
@export var turn_ratio: float = 0.0
@export var stab_ratio: float = 0.0
@export_group("")
## 12-23 헛패 고침 (느려짐·멈춤만으로는 피해가 안 늘었다): 느려진 적이 받는 영웅 기술 피해 늘림 (DamageMark).
## 짧은 멈춤 = expose_bonus: 멈춘 동안 (멈추지 않는 큰 적은 느려진 동안) 세게. 긴 그림자 = expose_steady: 느려진 내내 약하게.
@export var expose_bonus: float = 0.0
@export var expose_steady: float = 0.0
@export var expose_time: float = 1.5
@export_group("숏폼 연출 (사용자 2026-12-05 해시계 A+C, 그림·소리만)")
## A: 눈금마다 떠오르는 글자 (차례대로, 비면 끔 — 게임 붓 글꼴에 한자가 없어 한글 읽기로, 검토), 판 반경 대비 자리, 색·크기·남는 시간 배율.
@export var zodiac: String = ""
@export var zodiac_reach: float = 0.78
@export var zodiac_color: Color = Color(1.0, 0.82, 0.35, 1.0)
@export var zodiac_size: int = -1
@export var zodiac_dur: float = 1.0
## C: 느려진 적 머리 위 금빛 시계 바늘 (그림·남는 시간·크기·높이·도는 빠르기·색), 화면 가장자리 먹 번짐, 끝 '째깍'.
@export var mark_art: Texture2D
## 바늘은 그 적의 느려짐이 풀릴 때까지 보이고, 풀리는 순간 꼬리부터 mark_dry초 동안 마른다 (패 글과 맞춤 12-28). mark_time은 느려지지 않는 적(우두머리)의 바늘과 '째깍'의 때.
@export var mark_time: float = 0.0
@export var mark_dry: float = 0.35
@export var mark_size: float = 46.0
@export var mark_lift: float = 70.0
@export var mark_spin: float = 2.5
@export var mark_color: Color = Color(0.1, 0.08, 0.12, 0.85)
@export var edge_time: float = 0.0
@export var edge_color: Color = Color(0.06, 0.05, 0.08, 0.7)
@export var edge_thick: float = 70.0
## 단계(SkillGrowthData.stage_of)마다 가장자리 먹 두께 배율 — 비면 늘 1 (메인 12-17 효과 균형 판: 1단계부터 화면 테가 가득해
## 단계가 자라도 판이 커지는 것이 묻혔다 → 낮은 단계는 얇게, 4단계가 지금 두께).
@export var edge_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var release_sfx: StringName = &""
@export var release_pitch: float = 1.6
## 켜면 해시계가 박히는 박동에 둥근 화면 일렁임 한 번 (반경 = radius, ImpactExtras.ripple, 세종 붓 연출 12-16).
@export var pulse_ripple: bool = false


## 넓게 패로 넓어진 만큼 그림의 화면 상한도 늘린다 (30: 넓게 2장부터 맞는 자리만 커지고 그림은 그대로이던 것).
func wide_k() -> float:
	return wider_than(radius, radius_base)


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := SkillAim.point(ctx, true) if SkillAim.enabled(ctx) else ctx.player.global_position  # 세종: 공격한 적 자리에
	var targets: Array[Enemy] = []
	for en in ctx.enemies_in_radius(center, radius):
		if not en.health.is_alive():
			continue
		en.slow(slow_factor, slow_time)
		if freeze_time > 0.0:
			en.stun(freeze_time)
		DamageMark.put(en, expose_bonus, expose_time)
		DamageMark.put(en, expose_steady, slow_time)
		targets.append(en)
	var mults := SundialBreak.mults_of(targets)
	VfxPieces.hands_n = hands()
	ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	VfxPieces.hands_n = 1
	if pulse_ripple:
		ImpactExtras.ripple(ctx, center, radius)
	if ctx.fx and range_rings:
		ctx.fx.add_ring(center, radius, 0.6, fx_color)
	# 명중 멈춤은 SkillHitStop 공통 규칙 (피해 비례, D3)
	var v := vfx_impact
	var sweep := v.piece_sweep if v else 0.0
	var all: Array[Enemy] = []
	var delays := PackedFloat32Array()
	for en in targets:
		var at := SweepRun.delay_of(center, en.global_position, SundialForms.angle_of(ctx), v.piece_dir if v else 1.0, sweep)
		for k in hands():
			all.append(en)
			delays.append(hand_time(at, k, hands(), sweep))
	var hits := hit_list()
	var struck := {}  # 바늘에 정말 맞은 적
	var run := ctx.sweep(center, all, _striker(ctx, hits, mults, struck), delays)
	run.announce_hits = targets.size()
	SundialFx.start(ctx, self, center, targets, run)
	SundialBreak.start(ctx, self, center, mults, SkillRows.wide_of(vfx_level) if SkillRows.packed(vfx_level) else 0, hits[-1], struck)
	if SundialForms.picked(self):  # 변형은 완성에 더해진다 (메인 12-27)
		SundialForms.start(ctx, self, center)
	return run


## 함께 도는 바늘 수.
func hands() -> int:
	return 1 + more_sweeps


## 순수: 첫 바늘이 at초에 지나는 자리를 k번째 바늘(0부터, n자루가 고르게 벌어져 앞서 돈다)이 지나는 시각.
static func hand_time(at: float, k: int, n: int, sweep: float) -> float:
	return fposmod(at - sweep * k / n, sweep) if sweep > 0.0 else 0.0


## 순수: 적 하나가 차례로 받는 피해 [바늘마다…, 판이 깨지는 한 방 (완성이 아니면 0)].
func hit_list() -> PackedInt32Array:
	var n := hands()
	var more := maxi(roundi(damage * more_frac), 1)
	var out := PackedInt32Array()
	if finale_share <= 0.0:
		out.append(damage)
		for k in n - 1:
			out.append(more)
		out.append(0)
		return out
	var total := damage + more * (n - 1)
	var each := maxi(roundi(total * (1.0 - finale_share) / n), 1)
	for k in n:
		out.append(each)
	out.append(total - each * n)
	return out


## 이 적이 받는 바늘 피해의 배율 (crowd_by_wide).
func crowd_share(en: Enemy) -> float:
	if crowd_by_wide.is_empty() or CritterSwat.is_boss_tier(en):
		return 1.0
	return crowd_by_wide[mini(SkillGrowthData.get_default().wide_cards(vfx_level), crowd_by_wide.size() - 1)]


## 적마다 몇 번째 바늘인지 세어 hits의 그 몫으로 친다. 뒤 바늘은 발동 순간의 피해 배율을 지킨다.
func _striker(ctx: SkillContext, hits: PackedInt32Array, mults: Dictionary, struck: Dictionary) -> Callable:
	var seen := {}
	return func(en: Enemy) -> bool:
		var id := en.get_instance_id()
		var k := int(seen.get(id, 0))
		seen[id] = k + 1
		var dmg := roundi(hits[k] * crowd_share(en))
		var before := en.health.current
		if k > 0 and ctx.fx:
			ctx.fx.number_scale = more_number
		var ok := ctx.hit(en, dmg if k == 0 else SundialBreak.kept(en, dmg, mults))
		if k > 0 and ctx.fx:
			ctx.fx.number_scale = 1.0
		if en.health.current < before:  # 무적으로 넘긴 바늘은 세지 않는다
			struck[id] = true
		return ok


## 판 시작 예열(TextWarm)이 미리 그릴 글자 [글꼴, 글, px, 테두리 px]: 눈금 글자(FxLayer.add_label → 숫자와 같은 그리기, 크기 없으면 label_size).
## 첫 해시계 때 이 크기의 글자판을 새로 만들어 올리지 않게 (폰 멈칫, 끊김 12-06).
func warm_texts(im: ImpactFeelData) -> Array:
	if zodiac == "":
		return []
	return [[UiStyle.TITLE_FONT, zodiac, zodiac_size if zodiac_size > 0 else im.label_size, im.number_outline]]


## 이번 단계의 가장자리 먹 두께 (화면 px).
func edge_px() -> float:
	var st := SkillGrowthData.get_default().stage_of(vfx_level)
	return edge_thick * (edge_by_stage[st] if st < edge_by_stage.size() else 1.0)
