class_name CounterSlashSkill
extends SkillDef
## 이순신 · 강화 반격: 회피 성공 직후 주변을 크게 베는 물결 참격.
## 넓은 범위, 큰 피해, 강한 넉백, 짧은 히트스톱.

@export var radius: float = 230.0
@export var damage: int = 60
@export var knockback: float = 520.0
## 0보다 크면 넉백 대신 이만큼(px) 바깥으로 크게 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 고리 그림(vfx_impact)·X자 칼자국의 끝 = 칼이 닿는 끝: 반경 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of) — 해룡참과 같음.
@export var ring_edge_px: float = 20.0
## 칼자국 붓 획 (부채 = 벰마다 비스듬한 한 줄; 원의 X자 넷은 없음). 12-18 껐다가 12-20 되살림 (사용자 '내닫기 칼궤적 순신반격 줄은 다시 되돌려':
## 회색 X는 이 줄이 아니라 칼자국 갈래 터짐의 엇갈린 두 획이었다 — BranchCutLayer).
@export var cut_lines: bool = true
## 칼자국 붓 획 굵기(px, 그림만)와 남는 시간. 12-21 사용자 '고리·발사체 빼고 칼날 붓효과만 두배 정도 두껍게': 18 → 36.
## 사임당식이면 YiSwingStroke 띠 (꼬리 → 머리 그어짐, 머리 부풂, 꼬리부터 마름), 아니면 예전 FxLayer 붓 획.
@export var cut_w: float = 18.0
@export var cut_time: float = 0.22
@export_group("좁고 빠르게 여러 번 (사용자 2026-12-07 ⑤ 순신 속도 축)")
## 0보다 크면 원 대신 막 공격한 적 쪽(없으면 가장 가까운 적, 그것도 없으면 바라보는 쪽, cone_dir) 이 각도(도) 부채를 cuts번 cut_gap초 간격으로 벤다 (피해 합 그대로 나눔, 날림은 마지막 벰에).
@export var cone_deg: float = 0.0
@export var cuts: int = 1
## 부채가 이 각보다 벌어지면 칼 획이 앞으로 휜다 (YiBowStroke, 넓게 장마다). 이 각이면 예전 곧은 줄 그대로. 0 = 늘 곧은 줄.
@export var straight_deg: float = 0.0
## 휜 획 안쪽 물빛 (넓게를 고를수록 짙어진다, 앞날은 흰 물빛).
@export var bow_ink: Color = Color.WHITE
## 휜 획 바깥 가장자리 = 맞는 반경 × (x: 곧은 획에 가까울 때 → y: 180도). 0장 곧은 획의 1.3배에서 이어진다.
@export var bow_edge_k: Vector2 = Vector2(1.3, 1.05)
@export var cut_gap: float = 0.08
## 이 벰 수까지는 cut_gap, 그 위 (한 번 더 패)는 more_gap초씩 벌려 more_tilt(도)씩 번갈아 기울인다: 하나씩 세어지게 (30).
@export var base_cuts: int = 3
@export var more_gap: float = 0.0
@export var more_tilt: float = 9.0
## 완성의 모습: 끔 = 29에 가깝게, 켬 = 발전시킨 것 (YiGrandFinish).
@export var grand: bool = false
## 완성의 마지막 벰 획을 이만큼 굵게 (따로 긋던 완성 줄 셋을 없애고 마지막 한 획을 같은 붓으로 더 크게).
## 넓게 장 수마다 닿는 끝(px) (32, 사용자 24판 크기): 비면 끔. 성장·한계가 다 정해진 뒤 SkillGrowthData가 덮는다.
@export var stage_reach: PackedFloat32Array = PackedFloat32Array()
@export var impact_draw: bool = false
@export var grand_last_k: float = 1.35
## 넓게 장 수마다 칼줄 굵기 배율 (GrowthStep.k). 비면 1.
@export var cut_w_by_stage: PackedFloat32Array = PackedFloat32Array()
## 벨 동안 무적 (12-22 사용자 '가'): 몸 번쩍(BodyMotion.blink)은 그림만이라 보이는 자리와 맞는 자리가 달라 억울했음.
## 첫 벰 ~ 마지막 벰(cuts × cut_gap) + 이 꼬리초. 칼바람 invuln_tail과 같은 방식, 제자리 고정은 없음. 음수면 무적 없음.
@export var invuln_tail: float = 0.1
## 0보다 크면 반격에 성공했을 때(첫 벰이 적을 맞힘) 이어서 세 번 더 벤다 (울돌목 · 이어 베기, 12-23 사용자 승인: 해룡참에서 옮김).
## 피해는 반격 피해 × 이 비율. 이름에 ratio라 성장 배율이 다시 키우지 않는다.
@export var follow_after_ratio: float = 0.0
## 이어 베기 칼줄이 대장에게 주는 몫 배 (고른 쪽이 대장에게 세게, 졸병 떼에는 follow_after_ratio를 낮춰 서로 다르게).
@export var follow_boss_k: float = 1.0
## 부채 터짐 그림(vfx_impact) 자리·크기 = 반경 × 이 비율 (앞으로 얼마나, 판정 반경 얼마에 맞춤).
## 0.5·0.5면 그림 뒤 끝이 몸 한가운데라 첫 0.4초 몸을 덮었다 (사용자 2026-12-08 '튀는 효과를 몸에서 떼고') → 앞으로 밀고 줄여 몸 밖에서 시작.
@export var impact_ahead: float = 0.5
@export var impact_fit: float = 0.5
## 그림만 앞으로 (−1 = impact_ahead·impact_fit 그대로). 무대 장치(화약통 등)는 impact_* 자리를 친다 (검토 12-09: 그림 옮겨도 판정 그대로).
@export var vfx_ahead: float = -1.0
@export var vfx_fit: float = -1.0
## 물줄기 (사용자 12-09 '반격도 금빛을 물총처럼'): 있으면 첫 벰에 막은 자리에서 칼끝까지 쏘아 나가는 물줄기 그림 (붓 그림 띠, 오른쪽 = 앞).
## 판정 그대로 (그림만). 울돌목 소용돌이는 vfx_impact(물결 고리 회전).
@export var jet_tex: Texture2D
## 물줄기를 그리나 (12-21 사용자 '울돌목 발사체 빼고 칼날 붓만': 끔). jet_tex는 남겨 둔다 — 있으면 공통 금빛 반격 획(ParryFx.own_jet)이 꺼져
## 칼자국 붓 획만 남는다 (jet_tex를 비우면 공통 금빛 획이 다시 그려짐, 12-21 촬영).
@export var jet_draw: bool = true
@export var jet_width: float = 70.0
@export var jet_time: float = 0.45
## 물줄기 밝은 심 (나가는 쪽 좁고 밝게, 12-09 Codex '쏘는 순간 심을 밝게'): 폭 배율, 0 = 끔. 소용돌이 앞까지만.
@export var jet_core: float = 0.0
## 성장 단계(0~4)마다 물줄기 폭 배율, 양옆 갈래 물줄기 수 (짝수, jet_fork_deg씩 벌림). 그림만 (12-10).
@export var jet_by_stage: PackedFloat32Array = PackedFloat32Array()
@export var jet_forks_by_stage: PackedInt32Array = PackedInt32Array()
@export var jet_fork_deg: float = 12.0
## 휘감아 도는 물살 (12-18 사용자 '울돌목 이름에 맞게'): 있으면 곧은 띠 대신 jet_strands 가닥이 판정 길을 따라 비틀려 감긴다
## (BrushArcFx.spawn_twist, 기존 물 띠 질감). 가닥 폭 = 물줄기 폭 × jet_strand_k, 감김 폭 = × jet_twist_k (겉 끝 ≈ 예전 띠 폭), jet_turns번.
@export var jet_current: BrushStrokeData
@export var jet_strands: int = 3
@export var jet_strand_k: float = 0.45
@export var jet_twist_k: float = 0.28
@export var jet_turns: float = 1.25
@export var jet_depth: float = 0.5
## 성장 단계마다 끝 소용돌이(맞춤 반경 vfx_fit) 배율. 무대 장치 반응 반경은 그대로. 비면 1.
@export var ring_by_stage: PackedFloat32Array = PackedFloat32Array()
## 단계마다 새로 얹는 모양 (StageLookFx.play_growth, 첫 벰에 몸 자리 기준 · 반경 배수). 물보라와 겹치지 않는 자리로. 비면 없음.
@export var accents: Array[StageAccent] = []
## 이 단계부터 소용돌이 뒤에 해룡참 먹물 용이 부채를 휘감으며 솟는다 (dragon_delay초 뒤, 그림만, 12-10 Codex '용 머리·목'). -1 = 끔.
@export var dragon: InkDragonData
@export var dragon_from_stage: int = -1
@export var dragon_delay: float = 0.2
@export_group("큰 변형 · 사방 검기")
## 반격과 함께 날리는 관통 검기 수 (0이면 없음). 12-18 사용자 '완전한 원은 순신 안 씀': 사방 바퀴 대신
## 겨눈 쪽 부채(blade_fan_deg) 안에 곧게 뻗는 칼빛 줄로 고르게 (이름 '사방 검기'는 패 이름 그대로).
@export var radial_blades: int = 0
## 검기 줄이 퍼지는 부채 (도). 360이면 예전 사방 바퀴.
@export var blade_fan_deg: float = 120.0
## 검기 한 줄이 날아가는 시간 (초) × 760px/s = 길이 (12-18: 0.6 → 0.75, 길이 ×1.25). 칼물결이 겹마다 ×1.1.
@export var blade_life: float = 0.75
## 검기 뒤 곧은 칼빛 자취 (px, 0이면 없음). 12-19 판: 여덟 줄 자취가 발밑에서 겹쳐 먹 반원 덩어리가 돼 끔.
@export var blade_trail_px: float = 0.0
## 검기 그림이 이만큼(px) 날아간 뒤에 나타난다 (Projectile.emerge_px, 판정 그대로) — 발밑에서 여덟 장이 겹쳐 부채 꼬리처럼 뭉치지 않게.
@export var blade_emerge_px: float = 90.0
@export var blade_trail_color: Color = Color(0.239, 0.302, 0.42, 0.7)
@export var blade_damage: int = 25
## 검기 긁기 (WaveRake, 해일검기와 같은 방식): 검기가 닿은 적을 blade_rake_interval초마다 blade_rake_hits번 잘게,
## 총 피해 blade_damage·총 밀기 blade_push는 나눠 마지막 타가 크게. 1이면 예전처럼 한 번에.
@export var blade_rake_hits: int = 3
@export var blade_rake_interval: float = 0.05
@export var blade_push: float = 90.0
## 사방 검기 그림 (오른쪽 = 진행 방향; 비면 먹 획). 판정 원(12px × 1.3 + 적 몸) 안에 들게 작은 물결 날 (#229 "기본 획").
@export var blade_art: Texture2D
@export var cut_span_k: float = 1.35
@export var blade_art_size: Vector2 = Vector2(72, 40)
@export var blade_flicker: float = 0.9


## 이어 베기(칼 갈래 변형)로 붙을 때: 큰 터짐 그림(vfx_impact) 없이 칼자국·몸 순간이동만 (그리기 호출 줄임, 메인 12-08). 판 안 사본에만 켠다.
var light_follow := false


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var center := ctx.player.global_position
	var hits := 0
	if cone_deg > 0.0 and cuts > 0:  # 12-18 사용자 '순신은 원형 스킬 쓰지 말자': 예전 원 갈래(반경 원·고리·X 칼자국)는 지움
		hits = _cone_cuts(ctx, center)
	else:
		push_warning("CounterSlashSkill: 부채 없음 (원 갈래는 12-18에 지움)")
	blades(ctx)
	if follow_after_ratio > 0.0 and hits > 0:
		_follow_after(ctx)
	return SkillRun.instant(hits)  # 명중 멈춤은 SkillHitStop 공통 규칙 (피해 비례, D3)


## 앞 부채 여러 번 벰: 첫 벰은 누르는 순간, 나머지는 물리 틱 지연. 피해는 cuts로 나누고 남는 몫은 마지막에. 반환: 첫 벰 맞힌 수.
func _cone_cuts(ctx: SkillContext, center: Vector2) -> int:
	var dir := cone_dir(ctx, center)
	BodyMotion.blink(ctx.player, self, body_dirs(dir, cuts), ctx.hit_stop_enabled, Callable(), body_px())  # 몸이 벰마다 그 쪽으로 번쩍 (그림만)
	if invuln_tail >= 0.0:  # 이어 베기(follow_cuts)도 같은 번쩍이라 같이 무적
		ctx.player.grant_invulnerability(invuln_time())
	var each := damage / cuts
	var first := 0
	var mults := {}  # 누른 순간 배율 (반격·처벌 배율이 첫 벰에 끊겨도 나머지 벰이 그대로 받게 — BeatHits keep_cast_mult와 같음)
	for en in ctx.enemies_in_radius(center, radius):
		mults[en.get_instance_id()] = en._damage_mult
	for k in cuts:
		var last := k == cuts - 1
		var dmg := damage - each * (cuts - 1) if last else each
		var cut := func() -> int: return _cut(ctx, center, dir, dmg, last, k, mults)
		if k == 0:
			first = cut.call()
		elif ctx.player.is_inside_tree():
			TickDelay.after(ctx.player.get_parent(), cut_at(k), func() -> void:
				if is_instance_valid(ctx.player):
					cut.call())
	return first


## 반격 성공 뒤 이어 베기: 첫 벰들이 끝난 다음(cuts × cut_gap + 0.2초) 가볍게 세 번 (그림은 칼자국·순간이동만, 한산 해룡참 이어 베기와 같은 꼴).
func _follow_after(ctx: SkillContext) -> void:
	if not (ctx.player and ctx.player.is_inside_tree()):
		return
	var d := duplicate() as CounterSlashSkill
	# 컨텍스트: HaeryongSkill.counter_follow와 같은 복사 (blow_side·aim은 벰마다 _cut이 새로 정하고, 막은 자리 aim은 쓰지 않는다)
	d.follow_after_ratio = 0.0  # 이어 벰이 다시 이어 베지 않게
	d.vfx_hit = null
	d.light_follow = true
	var fc := SkillContext.new()
	fc.player = ctx.player
	fc.world = ctx.world
	fc.fx = ctx.fx
	fc.projectile_scene = ctx.projectile_scene
	fc.enemy_source = ctx.enemy_source
	fc.hit_stop_enabled = ctx.hit_stop_enabled
	fc.skill = d
	var ratio := follow_after_ratio
	if grand:
		TickDelay.after(ctx.player, cut_at(cuts - 1) + cut_gap, func() -> void:
			if is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead():
				YiGrandFinish.lines(d, fc, maxi(roundi(damage * ratio), 3), 0.2))
		return
	TickDelay.after(ctx.player, cut_at(cuts - 1) + cut_gap + 0.2, func() -> void:
		if is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead():
			d.follow_cuts(fc, ratio))


## k번째 벰의 시각 (첫 벰 0).
func cut_at(k: int) -> float:
	if more_gap <= 0.0 or k < base_cuts:
		return cut_gap * k
	return cut_gap * (base_cuts - 1) + more_gap * (k - base_cuts + 1)


## 벨 동안 무적 시간: 첫 벰 ~ 마지막 벰 + 꼬리. 순수 계산.
func invuln_time() -> float:
	return cut_at(maxi(cuts, 1) - 1) + cut_gap + invuln_tail


## 다른 기술 끝에 붙는 순간이동 벰 (칼 갈래 변형: 4타 마무리 뒤, HaeryongSkill.counter_follow): 반격 부채 그대로, 피해만 ratio배.
## 반환: 첫 벰 맞힌 수 (부채 벰이 아니면 0).
func follow_cuts(ctx: SkillContext, ratio: float) -> int:
	if cone_deg <= 0.0 or cuts <= 0 or ctx == null or ctx.player == null:
		return 0
	var keep := damage
	damage = maxi(roundi(damage * ratio), cuts)  # 벰마다 나눠 줄 몫을 누르는 순간 정하므로 바로 되돌려도 된다
	var n := _cone_cuts(ctx, ctx.player.global_position)
	damage = keep
	return n


## 순간이동 벰(BodyMotion.blink)마다 몸이 나타날 쪽: 부채 왼 끝 → 오른 끝 → 가운데 (넷째부터 되풀이, 견본 12-07).
const BODY_IN := 0.6  ## 몸이 번쩍이는 각 = 부채 반각의 60% 안 (몸이 부채 안, 획 안쪽에 붙는다)


## 몸이 번쩍여 나가는 거리 (px, 그림만): 닿는 끝에 맞춰 늘린다 (칼끝이 획의 시작·끝에 닿게).
func body_px() -> float:
	return clampf(radius * 0.6, 120.0, 220.0)


func body_dirs(dir: Vector2, n: int) -> Array[Vector2]:
	var half := deg_to_rad(cone_deg) * 0.5
	var out: Array[Vector2] = []
	for k in n:
		out.append(dir.rotated([-half, half, 0.0][k % 3] * BODY_IN))
	return out


## 부채 방향: 막 공격한 적 → 가장 가까운 적 → 바라보는 쪽 (회피는 공격한 적에게서 멀어지는 내닫기라 내닫은 쪽은 등이 된다).
func cone_dir(ctx: SkillContext, center: Vector2) -> Vector2:
	return SkillAim.cone_dir(ctx, center)


## 부채 한 번: 칼끝 반경 안·부채 안 적을 베고 붓 칼자국 (번갈아 좌우로 비스듬히).
func _cut(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int, last: bool, k: int, mults: Dictionary) -> int:
	var n := 0
	var hit_en: Array = []
	var half := deg_to_rad(cone_deg) * 0.5
	ctx.blow_side = 1 if k % 2 == 0 else -1  # 칼자국과 같은 쪽 (번갈아 좌우)
	for en in ctx.enemies_in_radius(center, radius):
		if absf(dir.angle_to(en.global_position - center)) > half + 0.15:
			continue
		if last:
			ComboSteps.push_out(en, center, launch_px, knockback)
		var amount := dmg
		var m0: float = mults.get(en.get_instance_id(), 0.0)
		if k > 0 and m0 > 0.0 and en._damage_mult > 0.0:
			amount = roundi(dmg * m0 / en._damage_mult)
		if ctx.hit(en, amount, k == 0 or last):  # 멈춤은 첫 벰·마지막 벰만 (가운데는 흘려 다다닥)
			n += 1
			hit_en.append(en)
	if cut_lines and is_instance_valid(ctx.fx):
		draw_stroke(ctx, center, dir, k, last)
	if k == 0 and not light_follow:
		var va := vfx_ahead if vfx_ahead >= 0.0 else impact_ahead
		var vf := (vfx_fit if vfx_fit >= 0.0 else impact_fit) * GrowthStep.k(ring_by_stage, vfx_level)
		if impact_draw:  # 획에 안 붙은 외따로 흰 물보라는 뺀다 (32 한 붓, 12-26)
			ctx.impact(center + dir * radius * va, dir, radius * vf, -1.0, center + dir * radius * impact_ahead, radius * impact_fit)
		if jet_tex and jet_draw:
			_jet(ctx, center, dir)
		StageLookFx.play_growth(accents, vfx_level, center, dir, radius)
		if fx_beats:
			var reach := radius + ring_edge_px
			FxBeatPlay.play(fx_beats, vfx_level, center, dir, reach, func(p: float) -> Vector2:
				return center + dir * lerpf(24.0, reach, p), FxBeatPlay.hits_of(hit_en))
		if dragon and GrowthStep.on(dragon_from_stage, vfx_level):
			var lv := vfx_level
			TickDelay.after(ctx.player, dragon_delay, func() -> void:
				InkDragonFx.spawn(ctx, dragon, center, dir, radius + ring_edge_px, cone_deg, lv))
	return n


## 벰 k의 칼자국 한 획 (그림만): 칼이 앞 자리에서 이번 자리로 지나는 길 (BodyMotion과 같은 순서). 완성의 이어 베기도 같은 붓으로 부른다.
func draw_stroke(ctx: SkillContext, center: Vector2, dir: Vector2, k: int, last: bool, cur_a := NAN, prev_a := NAN) -> void:
	if not (cut_lines and is_instance_valid(ctx.fx)):
		return
	var half := deg_to_rad(cone_deg) * 0.5
	var side: float = 0.5 * [-1.0, 1.0, -1.0][k % 3]
	var cur: float = [-half, half, 0.0][k % 3]  # 이번 칼이 나타나는 쪽 (body_dirs)
	var prev: float = [half, -half, half][k % 3] if k % 3 != 0 or k == 0 else 0.0  # 앞 칼이 있던 쪽 (첫 칼은 반대쪽에서)
	if not is_nan(cur_a):  # 이어 베기: 그 벰이 실제로 때리는 쪽 (cur_a) ← 앞 벰 쪽 (prev_a)
		cur = cur_a
		prev = prev_a if not is_nan(prev_a) else -cur_a
	var a := center + dir.rotated(prev) * (radius + ring_edge_px)  # 획 = 칼이 앞 자리에서 이번 자리로 지나는 길 (벰마다 새로, 앞 획은 곧 사라진다)
	var b := center + dir.rotated(cur) * (radius + ring_edge_px)
	var mid := (a + b) * 0.5  # 베는 줄 길이만 키운다 (끝점 각은 그대로, 판정 부채 안; 12-25 '울돌목 넓게가 작다')
	a = mid + (a - mid) * cut_span_k
	b = mid + (b - mid) * cut_span_k
	var w := cut_w * GrowthStep.k(cut_w_by_stage, vfx_level) * (grand_last_k if grand and last else 1.0)
	var tilt := 0.0
	if more_gap > 0.0 and k >= base_cuts:
		tilt = deg_to_rad(more_tilt) * (1.0 if (k - base_cuts) % 2 == 0 else -1.0)
		a = mid + (a - mid).rotated(tilt)
		b = mid + (b - mid).rotated(tilt)
	if not (straight_deg > 0.0 and cone_deg > straight_deg + 0.5 and _bow_cut(ctx, center, dir, side, w, tilt + cur * 0.55)):
		draw_cut(ctx, a, b, w)


## 칼자국 붓 획 하나 a → b (그림만). 사임당식이면 같은 붓 그림(CombatFeelData.stroke_art)을 FxLayer 붓 획 굵기(× 2.4)로 사임당 띠에.
func draw_cut(ctx: SkillContext, a: Vector2, b: Vector2, w: float) -> void:
	var art := YiCrescentFx.wave()
	if YiSwingStroke.on() and art:
		YiSwingStroke.strip(ctx, art, a, b, w * 2.4, cut_time, 0.05)
	else:
		ctx.fx.add_slash(a, b, w, cut_time, fx_color)


## 벌어진 부채의 휜 칼 획. 못 그리면 (붓 띠 값이 없는 판) false → 곧은 줄.
func _bow_cut(ctx: SkillContext, center: Vector2, dir: Vector2, side: float, w: float, tilt: float) -> bool:
	var art := YiCrescentFx.wave()
	var hit := YiFinisherFrame.get_default().swing_hit
	if not YiSwingStroke.on() or art == null or hit == null:
		return false
	var bow := YiBowStroke.bow_of(cone_deg, straight_deg)
	return YiBowStroke.spawn(ctx, art, YiArcStroke.timed(hit, cut_time * 0.5, cut_time * 0.5), center, dir, side, radius + ring_edge_px,
		bow, w * 2.4, tilt, bow_ink, radius * lerpf(bow_edge_k.x, bow_edge_k.y, bow)) != null


## 울돌목 물줄기: 단계마다 굵게, jet_fork_from_stage부터 양옆 갈래 둘 (그림만).
## 첫 벰은 누르는 순간 맞으므로 사임당식에서도 그 순간 가득 → 꼬리부터 갉아짐 (YiSwingStroke.strip).
func _jet(ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	var w := jet_width * GrowthStep.k(jet_by_stage, vfx_level)
	var end := radius + ring_edge_px
	if jet_current:
		_current(ctx, center + dir * 24.0, center + dir * end, w)
		for i in GrowthStep.n(jet_forks_by_stage, vfx_level, 0):
			var fd := dir.rotated(deg_to_rad(jet_fork_deg) * (i / 2 + 1) * (1.0 if i % 2 == 0 else -1.0))
			_current(ctx, center + fd * 30.0, center + fd * end * (0.92 - 0.08 * (i / 2)), w * 0.55)
		return
	YiSwingStroke.strip(ctx, jet_tex, center + dir * 24.0, center + dir * end, w, jet_time, 0.06, 1.3)
	if jet_core > 0.0:
		YiSwingStroke.strip(ctx, jet_tex, center + dir * 16.0, center + dir * end, w * jet_core, jet_time * 0.85, 0.03, 2.1)
	for i in GrowthStep.n(jet_forks_by_stage, vfx_level, 0):
		var d := dir.rotated(deg_to_rad(jet_fork_deg) * (i / 2 + 1) * (1.0 if i % 2 == 0 else -1.0))
		YiSwingStroke.strip(ctx, jet_tex, center + d * 30.0, center + d * end * (0.92 - 0.08 * (i / 2)), w * 0.55, jet_time * 0.9, 0.06, 1.5)


## 휘감아 도는 물살 a → b (폭 w): jet_strands 가닥이 같은 길을 엇갈린 위상으로 감긴다. 판정은 그대로 (그림만).
func _current(ctx: SkillContext, a: Vector2, b: Vector2, w: float) -> void:
	var draw := YiFinisherFrame.get_default().brush_draw if YiSwingStroke.on() else 0.06  # 사임당식: 사임당 칠함 시간에 그어짐
	var hold := maxf(jet_time - draw - jet_current.dry, 0.0)
	var wk := w * jet_strand_k / maxf(jet_current.width_px, 1.0)
	for k in jet_strands:
		YiSwingStroke.brush_node(BrushArcFx.spawn_twist(ctx, jet_current, a, b, draw, vfx_level, hold, wk, w * jet_twist_k, jet_turns,
			TAU * k / float(maxi(jet_strands, 1)), jet_depth))


## 사방 검기 n개 (빈 값 = radial_blades, 큰 변형). 해룡참 칼 갈래 간판도 부른다 (HaeryongSkill.storm_blades). 반환: 쏜 수.
## art: 있으면 곧은 획 대신 이 그림 (해룡참 완성의 초승달 검기). look_k: 굵기·밝기 배율 (해룡참 검기 폭풍은 용보다 한 단계 약하게, astra 12-19).
func blades(ctx: SkillContext, n: int = -1, look_k: float = 1.0, trail_px: float = -1.0,
		art: Texture2D = null, art_size: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE) -> int:
	var count := radial_blades if n < 0 else n
	var from := ctx.player.global_position if ctx.player else Vector2.ZERO
	var aim := SkillAim.cone_dir(ctx, from) if count > 0 else Vector2.RIGHT
	for i in count:
		var dir := blade_dir(aim, i, count)
		var p := ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
			pr.direction = dir
			pr.speed = 760.0
			pr.lifetime = blade_life
			pr.trail_len = blade_trail_px if trail_px < 0.0 else trail_px
			pr.trail_color = blade_trail_color
			pr.emerge_px = blade_emerge_px + [0.0, 0.1, 0.05][i % 3] * radius  # 나오는 자리를 앞뒤로 엇갈려 부채살처럼 붙지 않게 (astra)
			if look_k < 1.0:
				pr.modulate = Color(look_k, look_k, lerpf(look_k, 1.0, 0.3))
			pr.pierce = true
			pr.view_only = n < 0  # 뻗는 검(큰 변형): 화면 안의 적만
			pr.damage = blade_damage
			pr.knockback = blade_push
			pr.size_scale = 1.3
			if blade_art:  # 가늘고 짧은 먹 검기 한 획 + 흰 붓결 심 (사용자 12-22 "물방울 덩어리 별로": 물마루 그림 뺌)
				pr.art = blade_art
				pr.art_size = blade_art_size * Vector2(1.0, look_k * (0.85 if count > 2 and (i == 0 or i == count - 1) else 1.0))  # 양 끝은 가늘게 (가운데 전진 강조)
				pr.wave_style = true
				pr.flicker = blade_flicker
			if art:
				pr.art = art
				pr.art_size = art_size
				pr.modulate = tint
				pr.ghosts = 2
			elif tint != Color.WHITE:  # 곧은 획 머리에만 물빛 (순백 쐐기로 안 보이게). 자취는 modulate에 곱해지니 나눠 두어 29 색 그대로
				pr.modulate = tint
				pr.trail_color = Color(blade_trail_color.r / maxf(tint.r, 0.01), blade_trail_color.g / maxf(tint.g, 0.01), blade_trail_color.b / maxf(tint.b, 0.01), blade_trail_color.a))
		if p and blade_rake_hits > 1:  # 사방 검기도 지나가며 잘게 긁는다 (다다닥)
			var rake := WaveRake.attach(ctx, p, WaveRake.plan(blade_damage, blade_rake_hits, 2.0, blade_push, 0.35),
				blade_rake_interval, 24)
			rake.finale = false  # 멈춤은 반격 자신의 한 번만 (검기가 사라질 때 또 멈추지 않는다)
	return count


## 검기 i번째 방향: 겨눈 쪽 부채 blade_fan_deg를 count칸으로 나눈 칸 가운데. 360 이상이면 예전 사방 고르게.
func blade_dir(aim: Vector2, i: int, count: int) -> Vector2:
	if blade_fan_deg >= 360.0:
		return Vector2.from_angle(aim.angle() + TAU * i / float(count))
	var half := deg_to_rad(blade_fan_deg) * 0.5
	var t := (float(i) + 0.5) / float(count)  # 칸 가운데 (8줄 ±52.5°, 2줄 ±30°)
	return Vector2.from_angle(aim.angle() + lerpf(-half, half, t))


static func staged(d: CounterSlashSkill) -> CounterSlashSkill:
	if d == null or d.stage_reach.is_empty():
		return d
	var c := d.duplicate() as CounterSlashSkill
	c.radius = GrowthStep.k(d.stage_reach, d.vfx_level, d.radius)
	return c
