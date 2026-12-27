class_name BladeStormSkill
extends SkillDef
## 이순신 · 해일검기 '칼바람' (사용자 12-08 승인 "제자리에서 칼질 엄청 많이"): 그 자리에 서서 앞 부채 안을 모은 만큼
## 짧은 시간에 아주 많이 벤다. 잔 칼질 중 맞은 적은 제자리에 묶고 (넉백 없음), 마지막 엇갈린 큰 두 칼에서 크게 날리고
## 화면 안에서 부서지는 짧은 해일로 끝맺는다. 칼질 동안 무적·제자리 (Player.stand_left).
## 적 하나당 총 피해 = 예전 해일 물결 한 줄기와 같은 셈 (charge_scaling.damage_at(min_damage, max_damage)) → 잔 칼 / 마지막 칼로 나눔.
## 반격 부채 벰(CounterSkill)·SkillMultiHit·해일 칼선 붓 그림(HaeilCutData)·해일 부서짐 그림을 다시 쓴다. 그림은 BladeStormFx.

@export var min_damage: int = 14
@export var max_damage: int = 66
## 칼끝 반경 (성장 배율 hit_props "radius"로 커짐)과 부채 각.
@export var radius: float = 250.0
@export var cone_deg: float = 220.0
## 넓게 장 수마다 닿는 끝(px)과 베는 각(도) (32, 사용자 "각도를 좁히면서 앞으로 넓히는 건 어때"): 비면 끔. 성장·한계가 다 정해진 뒤 SkillGrowthData가 덮는다 (칼바람만의 예외).
@export var stage_reach: PackedFloat32Array = PackedFloat32Array()
@export var stage_deg: PackedFloat32Array = PackedFloat32Array()
## 카드(긴·번지는 바람)가 성장표 위에 얹는 몫: 닿는 끝 +reach_add, 각 ×cone_k + cone_add (표로 덮여도 카드는 남는다).
@export var reach_add: float = 0.0
@export var cone_k: float = 1.0
@export var cone_add: float = 0.0
## 각이 좁아진 만큼 칼 한 번의 피해를 채우는 배율 (넓게 장 수마다, 0장 = 1). 완성(둘 다 끝)은 done_dmg_k. 31과 대장 ±5% (32 재기, 12-26).
@export var stage_dmg_k: PackedFloat32Array = PackedFloat32Array()
@export var done_dmg_k: float = 0.0
## 완성에서 졸병(대장·중장 아닌 적)만 더 얹는 배율 (대장 몫 그대로).
@export var done_crowd_k: float = 1.0
## 넓게 장 수마다 졸병만 더 얹는 배율 (좁아진 부채가 붙은 떼를 덜 훑는 몫). 비면 1.
@export var stage_crowd_k: PackedFloat32Array = PackedFloat32Array()
var crowd_k: float = 1.0
## 모은 만큼 (charge_scaling 곡선 k): 칼 수 x~y, 걸리는 시간 x~y초 (첫 칼 ~ 마지막 큰 칼).
@export var cuts: Vector2i = Vector2i(8, 18)
@export var cut_time: Vector2 = Vector2(0.6, 1.1)
## 칼 박자 (12-19 환영검무식): 잔 칼 간격이 평균의 accel.x배에서 accel.y배로 고르게 빨라지고, 막타 앞 한 박은
## 평균의 final_pause배 (총 시간 cut_time은 그대로). accel (1, 1)·final_pause 1이면 예전처럼 고르게.
@export var accel: Vector2 = Vector2(1.0, 1.0)
@export var final_pause: float = 1.0
## 0보다 크면 막타 앞 한 박을 이 초로 고정 (astra 12-19 '100~130ms 고정'), 나머지 잔 칼이 남은 시간을 나눈다.
@export var final_pause_s: float = 0.0
## 칼날 패 '칼바람 · 잔칼' (12-19 사용자 승인): 칼 수 +extra_cuts (모음 0~1 모두), 총 시간은 하나당 extra_cut_time초 더
## (빨라져도 잔 칼 간격 ≥ 약 30ms, astra), 칼줄 길이 배율 cut_len_k (그림만).
@export var extra_cuts: int = 0
@export var extra_cut_time: float = 0.035
@export var cut_len_k: float = 1.0
## 마지막 큰 칼 몫 (나머지는 잔 칼에 고르게). 이름에 ratio/share가 들어 TapCombo.scaled_def가 키우지 않는다.
@export var final_share: float = 0.35
@export var final_knockback: float = 560.0
@export var final_launch: float = 0.0  # 0보다 크면 넉백 대신 날리기 px (ComboSteps.push_out은 둘 중 하나)
## 잔 칼에 맞은 적을 묶는 시간 = 칼 간격 × 이 값 (Enemy.stun: 우두머리는 무력화 게이지, 정예는 거듭 짧게 — EnemyStatus).
@export var hold_gaps: float = 2.5
## 칼질 동안 무적·제자리 (마지막 칼 뒤 이만큼 더). 도중에 떠나면 둘 다 끝난다.
@export var invuln_tail: float = 0.1
## 시전 뒤 새로 이만큼(이동 입력 길이 0~1) 넘게 움직이면 영웅은 떠나고 그림자가 이어 벤다 (YiStormRun, 사용자 12-23). 0이면 끔.
@export var leave_input: float = 0.1
## 큰 변형 · 세 갈래 (12-25 메인): 한쪽에 이 수만큼, 잔 칼과 번갈아 앞쪽 양옆으로 작은 칼질이 더 나간다. 앞으로만 — 뒤로는 안 나간다 (12-08).
## 옆 칼질이 향하는 각도(겨눈 쪽에서 ±도), 그 부채 폭(도), 획 길이·굵기 배율, 한 칼 피해 배율.
@export var side_cuts: int = 0
## 외줄기 패(32)가 1로 켠다: 부채 각과 상관없이 곧은 한 줄 (넓게 줄이 부채를 넓혀도 줄 모습 그대로).
@export var line_k: int = 0
## 대장(우두머리)에게 주는 피해 배율 (32 변형: 번지는 바람은 떼에 강하고 대장에 약하게). 1 = 그대로.
@export var boss_k: float = 1.0
## 외줄기 막타가 맞는 폭 (px) = 마지막 초승달의 보이는 폭 (line_crescent × 1.05의 약 95%). 날아가는 초승달이 지나는 순간 줄 위 적을 꿴다.
@export var line_crescent: float = 140.0  ## 앞 칼 초승달 기본 길이 (px); 막타는 1.05 × 1.5배
@export var line_w: float = 132.0
@export var line_len: float = 340.0  ## 외줄기 막타가 닿는 길이 (px, 보이는 획 길이와 같게; 닿는 끝이 더 길면 그만큼)
@export var grand: bool = false
@export var side_at: float = 50.0
## 옆 칼질(번지는 바람) 닿는 끝 한계 (둥근 것 340)
@export var side_reach_max: float = 340.0
@export var side_deg: float = 40.0
@export var side_len_k: float = 0.42
## 획이 놓이는 자리 배율 (앞 부채 획보다 조금 바깥).
@export var side_out: float = 1.2
@export var side_ratio: float = 0.8
@export var side_look_k: float = 0.75
## 갈래 변형 · 물길 (카드 개편 4a): 0보다 크면 끝 해일이 간 길에 물길이 이 시간(초) 남아 파도격이 따라 친다 (YiWaterPath).
@export var path_time: float = 0.0
@export var path_tex: Texture2D
@export var finish_wave: Texture2D
@export var finish_wave_size: Vector2 = Vector2(154, 56)
@export var finish_scale: float = 2.4
@export var finish_speed: float = 420.0
@export var finish_life: float = 0.4
## 마지막 파도가 피해를 주는 시간 (그 뒤 finish_life까지는 옅어지는 그림만, 사용자 12-10 '마지막 파도는 조금 더 길게' — 메인: 판정은 그대로). 0 = 끝까지.
@export var finish_harm: float = 0.0
## 성장 단계마다 마지막 파도가 보이는 시간 배율 (피해 시간 finish_harm은 그대로, 뒤 꼬리만 길게). 비면 1.
@export var finish_tail_by_stage: PackedFloat32Array = PackedFloat32Array()
## 칼선·끝 그림 (BladeStormFx).
@export var look: BladeStormLook
## 이번 칼질이 사임당 방식 시제품인가 (cast마다 정함, 그림만).
var _swing := false


func cast(ctx: SkillContext, charge: float) -> SkillRun:
	var c := clampf(charge, 0.0, 1.0)
	var n := cut_count(c)
	var total := cut_total(c)
	var gap := total / float(n - 1)
	var center := ctx.player.global_position
	var dir := aim(ctx)
	var dmg := charge_scaling.damage_at(min_damage, max_damage, c) if charge_scaling else roundi(lerpf(min_damage, max_damage, c))
	var small := maxi(roundi(dmg * (1.0 - final_share) / float(maxi(n - 1 - maxi(extra_cuts, 0), 1))), 1)  # 칼 수가 늘면 한 칼 피해는 그대로 (총 피해가 칼 수만큼 늘어난다, 패 v4 '잔칼'이 정말 한 번 더 맞게)
	var last := maxi(dmg - small * (n - 1 - maxi(extra_cuts, 0)), 1)  # 큰 칼은 원래 몫 그대로 (잔칼이 늘어도 줄지 않는다, 12-25 검토)
	_row_seen = {}
	_row_n = n
	_row_small = small
	var run := YiStormRun.begin(ctx, self, center, dir, total)  # 무적·제자리, 도중에 떠나면 그림자
	ctx.player.facing = dir
	_swing = YiSwingStroke.on()  # 사임당 방식 시제품 (12-18): 정리판 그림 그대로, 칼질 박자대로 그어지며 자람
	var flurry := look != null and look.flurry
	var at := cut_times(n, total)
	BladeStormFx.body(ctx, self, dir, total, func() -> bool: return not run.left)
	if is_line():  # 외줄기 (32): 초승달 넷이 한 줄로 날아간다 (BladeLineFly). 피해는 붓 그림이 꺼져 있어도 늘 들어가고, 그림만 _swing일 때 띄운다
		BladeLineFly.fire(self, ctx, center, dir, total, func(en: Enemy) -> void:
			ComboSteps.push_out(en, center, final_launch, final_knockback)
			ctx.hit(en, _vs(en, last), true), _swing)
	if _swing:  # 12-20 사임당식 전부: 칼줄마다 판정 순간이 정점이 되게 미리 그어지기 시작 (0.24초, 여러 칼이 겹쳐 그어짐)
		for k in n - 1:  # 외줄기도 잔 칼의 칼줄을 그린다 (피해가 그림 없이 들어가지 않게, 검토 12-26)
			BladeStormFx.cut(ctx, self, center, dir, k, n, at[k], at[k + 1] - at[k], false, at[n - 1] - at[k])
		if side_cuts > 0:
			var sl := _side_look()
			for k in range(1, mini(n - 1, side_cuts * 2 + 1)):
				BladeStormFx.cut(ctx, sl, center, side_dir(dir, k), k, n, at[k], at[k + 1] - at[k], true)
	if is_line():
		pass  # 외줄기: 막타 초승달은 BladeLineFly가 날려 보낸다 (서 있는 큰 초승달은 안 그린다)
	elif _swing and _stroke_final() and grand and side_cuts > 0 and look.final_sweep:
		YiGrandFinish.storm(self, ctx, center, dir, total)
	elif _swing and _stroke_final():
		BladeStormFx.flurry_final(ctx, self, center, dir, total)  # 막타 검기 한 획: 막타 판정 순간이 정점
	elif _swing:
		YiSwingStroke.waves_ahead(ctx, self, center, dir, total + (look.flurry_wave_after if flurry else 0.0))  # 큰 칼 먼저, 해일은 뒤 (astra)
	if BigMomentData.get_default().flag(&"kalbaram_release"):
		ChargeRelease.play(ctx, self, c, center, dir)  # 큰 순간 시험판: 다른 충전 기술처럼 놓는 순간 (예전엔 안 불림)
	if fx_beats:  # 짜인 연출: 칼끝 길 (영웅 → 부채 끝), 부채 안 적은 첫 칼에 몸 위 호 (마지막 큰 칼은 끝 해일 혼자 — Codex 12-15)
		var cone := StrongestFoe.in_sight(ctx.enemies_in_radius(center, radius)).filter(func(en: Node2D) -> bool: return in_cone(center, dir, en.global_position))
		play_beats(center, dir, radius, func(p: float) -> Vector2: return center + dir * lerpf(30.0, radius, p),
			FxBeatPlay.hits_of(cone, 0.0))
	var pre := {}  # 완성: 먼저 스치는 획에 맞은 적 → 그때 준 피해 (막타에서 뺀다)
	if grand and side_cuts > 0 and look and look.crescent:
		TickDelay.after(ctx.player, maxf(total - look.crescent.pre_lead, 0.0), func() -> void:
			if not run.finished and is_instance_valid(ctx.player) and not ctx.player.is_dead():
				run.hits += _pre_cut(ctx, center, dir, last, pre))
	run.hits = _cut(ctx, center, dir, 0, n, gap, small)
	run.announce_hits = run.hits  # 누르는 순간 알림 (예전 instant와 같이), 끝날 때 다시 알리지 않는다
	for i in range(1, n):
		var kk := i
		TickDelay.after(ctx.player, at[i], func() -> void:
			if run.finished or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			if kk == n - 1:
				_final(ctx, center, dir, last, c, pre)
				run.done()
			else:
				run.hits += _cut(ctx, center, dir, kk, n, gap, small)
				if kk <= side_cuts * 2:
					run.hits += _side_cut(ctx, center, dir, kk, n, gap, maxi(roundi(small * side_ratio), 1)))
	return run


## 충전 c의 칼 수 (첫 칼 + 잔 칼 + 마지막 큰 칼).
func cut_count(c: float) -> int:
	var k := charge_scaling.k(c) if charge_scaling else clampf(c, 0.0, 1.0)
	return maxi(roundi(lerpf(cuts.x, cuts.y, k)), 2) + maxi(extra_cuts, 0)


## 충전 c에서 첫 칼 ~ 마지막 큰 칼까지 걸리는 시간(초).
func cut_total(c: float) -> float:
	var k := charge_scaling.k(c) if charge_scaling else clampf(c, 0.0, 1.0)
	return lerpf(cut_time.x, cut_time.y, k) + maxi(extra_cuts, 0) * extra_cut_time


## 외줄기는 한 놈을 겨누는 칼: 손으로 겨누지 않았으면 닿는 끝 안 가장 센 적 쪽 (대장이 있으면 대장). 겨눈 방향이면 그대로.
func aim(ctx: SkillContext) -> Vector2:
	var dir := super.aim(ctx)
	if not is_line() or ctx.aim_steered:
		return dir
	var from := ctx.player.global_position
	var best: Node2D = null
	for en in StrongestFoe.in_sight(ctx.enemies_in_radius(from, radius)):
		if en is Enemy and (en as Enemy).health != null and (best == null or _rank(en as Enemy) > _rank(best as Enemy)):
			best = en
	return (best.global_position - from).normalized() if best != null and best.global_position.distance_squared_to(from) > 1.0 else dir


## 맞는 적에 따른 피해 (대장이면 boss_k배).
func _vs(en: Node, dmg: int) -> int:
	if crowd_k != 1.0 and en is Enemy and StrongestFoe.rank(en as Enemy) < 2:
		dmg = maxi(roundi(dmg * crowd_k), 1)
	return maxi(roundi(dmg * boss_k), 1) if boss_k != 1.0 and en is Enemy and (en as Enemy).data != null and (en as Enemy).data.is_boss else dmg


static func _rank(e: Enemy) -> float:
	return float(e.health.max) + (1.0e12 if e.data != null and e.data.is_boss else 0.0)


## 곧게 뻗는 한 줄(외줄기)인가: 칼줄을 가로 대신 줄을 따라 긋는다 (보이는 획 = 맞는 줄). 줄 가득이 부채를 넓혀도 패가 line_k로 켠다.
func is_line() -> bool:
	return line_k > 0 or cone_deg < 60.0


## 외줄기 막타의 줄 안인가: 영웅 앞 닿는 끝까지, 폭 line_w (+몸 반쪽).
func on_line(center: Vector2, dir: Vector2, p: Vector2) -> bool:
	var off := p - center
	return off.dot(dir) >= 0.0 and off.dot(dir) <= line_len and absf(off.dot(dir.orthogonal())) <= (BladeLineFly.visible_width(self) * BladeLineFly.WIDTH_K if look != null and look.crescent != null else line_w) * 0.5 + BladeLineFly.ON_LINE_PAD


func in_cone(center: Vector2, dir: Vector2, p: Vector2) -> bool:
	var off := p - center
	return off.length_squared() < 1.0 or absf(dir.angle_to(off)) <= deg_to_rad(cone_deg) * 0.5 + 0.15


## 잔 칼 한 번: 부채 안 적을 묶고 (넉백 없음) 작은 몫, 멈춤은 첫 칼만 (가운데는 흘려 다다닥).
var _row_seen: Dictionary = {}  ## 이번 시전에서 적마다 맞은 잔 칼 수
var _row_n: int = 0
var _row_small: int = 1


func _cut(ctx: SkillContext, center: Vector2, dir: Vector2, k: int, n: int, gap: float, dmg: int) -> int:
	var hits := 0
	ctx.blow_side = -1  # 보이는 획이 모두 오른쪽 → 왼쪽 (BladeStormFx._flurry_cut): 몸도 그쪽으로 거듭
	var rows_mode := look != null and look.crescent != null and not is_line() and n > 2
	var total := gap * (n - 1)
	var t_now := cut_times(n, total)[k] if rows_mode else 0.0
	for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, radius * (1.25 if rows_mode else 1.0))):
		var ep := en.global_position
		if rows_mode:  # 12-27: 맞는 자리 = 그려진 줄 (보이는 줄 셋에 닿은 적, 또는 부채 안 그려진 줄까지)
			var inside := in_cone(center, dir, ep) and ep.distance_to(center) <= YiCrescentFx.row_reach(self, t_now, n, total)
			if not inside and not YiCrescentFx.touches_rows(self, center, dir, n, total, t_now, ep, SkillContext.edge_of(en)):
				if in_cone(center, dir, ep):
					_hold(en, k, gap, n)  # 줄이 아직 닿지 않은 먼 적도 전처럼 묶는다 (걸어 나가 부채 밖으로 빠지지 않게)
				continue  # 못 맞은 만큼은 끝의 큰 파도가 지나가며 이어 맞는다 (_final)
		elif not in_cone(center, dir, ep):
			continue
		_hold(en, k, gap, n)
		var share := dmg
		if ctx.hit(en, _vs(en, share), k == 0, HitReaction.Power.LIGHT):
			_row_seen[en.get_instance_id()] = int(_row_seen.get(en.get_instance_id(), 0)) + 1  # 잔 칼은 가벼운 반응 (넘어짐·먼지 없이 묶인 채 다다닥)
			BladeStormFx.tick(ctx, en, k, hits)
			BladeStormFx.flash(self, en, k + hits)
			hits += 1
	if not _swing:
		BladeStormFx.cut(ctx, self, center, dir, k, n)
	return hits


## 사임당식 막타 = 검기 한 획인가 (끝 해일 띠·한 장 파도 그림 대신, 판정 그대로).
func _stroke_final() -> bool:
	return _swing and look != null and look.final_stroke and look.final_stroke_tex != null


## 칼 n개의 시각(초, 첫 칼 0 ~ 막타 total): 잔 칼 간격은 accel.x → accel.y배로 고르게 변하고 막타 앞은 final_pause배,
## 전체를 total에 맞춘다.
func cut_times(n: int, total: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	if n < 2:
		return out
	var w := PackedFloat32Array()
	var fixed := final_pause_s > 0.0 and n > 2 and final_pause_s < total * 0.5
	for i in n - 1:
		var last := i == n - 2
		w.append(final_pause if last else lerpf(accel.x, accel.y, float(i) / maxf(n - 3, 1)))
	var sum := 0.0
	for i in w.size():
		if not (fixed and i == w.size() - 1):
			sum += w[i]
	var span := total - final_pause_s if fixed else total
	var t := 0.0
	for i in w.size():
		if fixed and i == w.size() - 1:
			t = total
		else:
			t += span * w[i] / (sum if fixed else sum)
		out.append(t)
	if not fixed:
		out[out.size() - 1] = total
	return out


## 묶기 (멈춤(freeze)으로 묶으면 그림이 멈춘 채 번쩍임이 남아 크림색 실루엣이 된다, 시안 12-08 → 기절 규칙):
## 잡몹은 칼마다 짧게 이어 묶는다. 거듭 걸면 짧아지는 적(CcResist: 정예·중간 우두머리)은 첫 칼에 한 번 칼질 내내,
## 우두머리는 묶지 않는다 — 칼마다 걸면 CC 저항이 바닥나 4초 동안 다른 기절이 안 걸리고, 우두머리 무력화 게이지가
## 한 번에 9~16% 차 버린다 (검토 12-08).
func _hold(en: Enemy, k: int, gap: float, n: int) -> void:
	if en.data and en.data.is_boss:
		return
	if CcResist.applies(en):
		if k == 0:
			en.stun(gap * (n - 1) + gap * hold_gaps)
		return
	en.stun(gap * hold_gaps)


## 마지막 큰 칼: 엇갈린 두 칼 + 크게 날림 + 큰 멈춤 한 번, 화면 안에서 부서지는 짧은 해일.
func _final(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int, c: float, pre := {}) -> void:
	ctx.blow_side = 0  # 엇갈린 두 칼: 곧게 뒤로
	if is_line():  # 막타는 날아가는 초승달 (BladeLineFly.fire가 cast에서 미리 걸어 둠)
		SkillMultiHit.finale(ctx)
		return
	var caught := {}
	for id: int in _row_seen.keys():  # 줄에 닿았던 적은 부채 밖이어도 못 맞은 잔 칼을 이어 맞는다 (날리기 전에: 날아간 적은 화면 밖이라 안 맞는다)
		var seen_en := instance_from_id(id) as Enemy
		if seen_en != null and is_instance_valid(seen_en):
			caught[id] = true
			_wave_catch_up(ctx, seen_en)
	for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, radius)):  # 막타도 그려진 끝(radius)까지, 화면 안만
		if not in_cone(center, dir, en.global_position):
			continue
		if not caught.has(en.get_instance_id()):
			_wave_catch_up(ctx, en)
		ComboSteps.push_out(en, center, final_launch, final_knockback)
		ctx.hit(en, _vs(en, maxi(dmg - int(pre.get(en.get_instance_id(), 0)), 1)), true)
	SkillMultiHit.finale(ctx)
	ctx.impact(center + dir * radius * 0.55, dir, radius * 0.6)
	BladeStormFx.final(ctx, self, center, dir, not _swing)
	if not _swing:
		BladeStormFx.flurry_final(ctx, self, center, dir)  # 사임당식은 시전 때 미리 그어 둠
	if YiSwingStroke.wave_on() and not _swing:  # 정리판 끝 해일 띠: 판정 순간부터 (사임당식은 YiSwingStroke.waves_ahead가 미리)
		for d in wave_dirs(dir):
			YiSwingStroke.wave(self, center, d)
	_finish_wave(ctx, center, dir, 0)
	if path_time > 0.0:  # 물길: 끝 해일이 간 길 (시작·끝·폭만 넘긴다)
		YiWaterPath.leave(ctx, center, center + dir * (radius + finish_reach()), radius * 0.5, path_time, path_tex)


## 줄 하나가 그어질 때, 아직 또렷한 줄(마지막 셋) 위에 선 적도 함께 한 번 맞는다 (뒤에서 앞으로 물결이 이어 밀려가는 그림과 맞게, 12-27 메인).
func _row_hits_plan(ctx: SkillContext, center: Vector2, dir: Vector2, n: int, total: float, small: int) -> void:
	if look == null or look.crescent == null or is_line() or n < 3:
		return
	var l := look.crescent
	var r := YiCrescentFx.rows(self, n)
	for j in r:
		var jj := j
		TickDelay.after(ctx.player, YiCrescentFx.row_time(l, jj, r, total), func() -> void:
			if not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, radius * 1.25)):
				if not YiCrescentFx.touches_rows(self, center, dir, n, total, YiCrescentFx.row_time(l, jj, r, total) + 0.002, en.global_position, SkillContext.edge_of(en)):
					continue
				if ctx.hit(en, _vs(en, small), false, HitReaction.Power.LIGHT):
					_row_seen[en.get_instance_id()] = int(_row_seen.get(en.get_instance_id(), 0)) + 1)


## 줄이 늦게 닿아 못 맞은 잔 칼 수만큼, 끝의 큰 파도가 지나가는 동안 이어 맞는다 (타 수·총 피해를 전과 같게, 12-27).
func _wave_catch_up(ctx: SkillContext, en: Enemy) -> void:
	if look == null or look.crescent == null or is_line() or _row_n < 3:
		return
	var missing := (_row_n - 1) - int(_row_seen.get(en.get_instance_id(), 0))
	for i in maxi(missing, 0):
		ctx.hit(en, _vs(en, _row_small), false, HitReaction.Power.LIGHT)


## 완성의 먼저 스치는 획: 보이는 자리(반경 × pre_k, 막타가 훑는 각) 안 적을 막타 몫의 pre_share만큼 벤다.
func _pre_cut(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int, pre: Dictionary) -> int:
	var l := look.crescent
	var part := maxi(roundi(dmg * l.pre_share), 1)
	var half := deg_to_rad(YiCrescentFx.last_deg(self)) * 0.5
	var hits := 0
	ctx.blow_side = 1  # 막타와 반대쪽에서
	for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, radius * l.pre_k)):
		if absf(dir.angle_to(en.global_position - center)) > half + 0.15:
			continue
		var was: int = en.health.current
		var power := HitReaction.Power.BIG if BossBreak.applies(en) else HitReaction.Power.LIGHT  # 대장: 막타에서 옮긴 몫이라 무력화도 막타와 같은 세기로
		if ctx.hit(en, part, false, power):
			hits += 1
			if is_instance_valid(en) and en.health.current < was:  # 무적·막힘으로 안 들어갔으면 막타가 온전히 친다
				pre[en.get_instance_id()] = part
	return hits


## 세 갈래의 옆 칼질이 향하는 쪽: 앞쪽 왼·오른 번갈아.
func side_dir(dir: Vector2, k: int) -> Vector2:
	var at := minf(side_at, maxf(cone_deg * 0.5 - side_deg * 0.5 - 2.0, 0.0))  # 새 각 안에 들어오게 (부채가 좁아지면 옆 칼질도 모인다)
	return dir.rotated(deg_to_rad(at) * (1.0 if k % 2 == 0 else -1.0))


## 옆 칼질 k번째: 옆 부채 안 적을 묶고 작게 벤다.
func _side_cut(ctx: SkillContext, center: Vector2, dir: Vector2, k: int, n: int, gap: float, dmg: int) -> int:
	var hits := 0
	var a := side_dir(dir, k)
	for en in StrongestFoe.in_sight(ctx.enemies_in_radius(center, minf(radius, side_reach_max))):
		var off := en.global_position - center
		if off.length_squared() < 1.0 or absf(a.angle_to(off)) > deg_to_rad(side_deg) * 0.5 + 0.1:
			continue
		_hold(en, k, gap, n)
		if ctx.hit(en, _vs(en, dmg), false, HitReaction.Power.LIGHT):
			hits += 1
	return hits


## 옆 칼질 그림: 같은 칼줄을 좁은 부채·가는 굵기로.
func _side_look() -> BladeStormSkill:
	var d := duplicate() as BladeStormSkill
	d.cone_deg = side_deg
	d.radius = minf(radius, side_reach_max)
	if look == null or look.crescent == null:  # 초승달은 맞는 끝에 그대로 놓인다
		d.radius *= side_out
	if look:
		d.look = look.duplicate() as BladeStormLook
		d.look.streak_w *= side_look_k
		d.look.streak_len_k *= side_len_k  # 짧게: 획 끝이 영웅 뒤로 넘어가지 않게
	return d


## 끝 해일 방향 (가운데 하나).
func wave_dirs(dir: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = [dir]
	return out


## 끝 해일이 피해를 주며 가는 거리(px). 옅어지는 꼬리(finish_harm 뒤)는 넣지 않는다 (물길 피해도 같은 길이).
func finish_reach() -> float:
	return finish_speed * (minf(finish_life, finish_harm) if finish_harm > 0.0 else finish_life)


## 끝 해일 하나: dmg 0이면 그림만 (부딪힘 없음, 총 피해는 칼에 다 들어 있다).
func _finish_wave(ctx: SkillContext, center: Vector2, dir: Vector2, dmg: int) -> void:
	if finish_wave == null:
		return
	var band := YiSwingStroke.wave_on()
	var s := finish_scale * radius / 250.0
	ctx.spawn_projectile_configured(func(pr: Projectile) -> void:
		pr.direction = dir
		pr.speed = finish_speed
		pr.lifetime = finish_life * (GrowthStep.k(finish_tail_by_stage, vfx_level) if finish_harm > 0.0 else 1.0)  # 꼬리는 판정 끈 뒤만
		pr.harm_time = finish_harm
		pr.pierce = true
		pr.damage = dmg
		pr.knockback = 0.0
		pr.size_scale = s
		pr.art = finish_wave
		pr.art_size = finish_wave_size
		pr.wave_style = true
		pr.visible = not band and not _stroke_final()  # 한 장 파도 대신 물 띠·검기 한 획 (판정은 그대로)
		if dmg <= 0:
			pr.ignore_collisions = true
			pr.monitoring = false)


## 조준: 칼끝 반경까지의 부채 (영웅 발밑 기준 먹 꺾은선).
func aim_length(_c: float) -> float:
	return radius


func aim_width(_c: float) -> float:
	return 10.0


func draw_aim(canvas: CanvasItem, c: float, dir: Vector2, d: ChargeMarkerData, _power: float = 1.0) -> bool:
	var half := deg_to_rad(cone_deg) * 0.5
	var arc := PackedVector2Array()
	for i in 25:  # 촘촘한 점: 꺾이지 않는 매끈한 붓 호 (마디 점 없음, 12-27 '도형')
		arc.append(dir.rotated(lerpf(-half, half, i / 24.0)) * radius)
	var a := lerpf(d.aim_alpha_min, d.aim_alpha_max, c)
	var ink := Color(d.aim_ink, d.aim_ink.a * a)
	ChargeAim.brush_stroke(canvas, arc, d.aim_line_width * 5.6, ink)  # 앞 호: 한 획으로 끝까지 닿는다
	for sgn in [-1.0, 1.0]:  # 양옆: 영웅 쪽에서 나가는 한 획씩 (더 가늘게)
		var edge := dir.rotated(half * sgn) * radius
		ChargeAim.brush_stroke(canvas, PackedVector2Array([Vector2.ZERO, edge * 0.5, edge]), d.aim_line_width * 3.4, Color(ink, ink.a * 0.8))
	return true

