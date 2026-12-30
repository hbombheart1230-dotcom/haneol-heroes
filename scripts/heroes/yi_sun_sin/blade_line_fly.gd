class_name BladeLineFly
extends RefCounted
## 순신 칼바람 외줄기 (32, 메인 12-26 마지막 방식): 초승달 넷이 한 줄로 칼끝에서 line_len까지 정말로 날아가 꿰뚫는다.
## 앞 셋 = 큰 초승달 (0.75 → 0.9 → 1.05배), 각각 FLY초에 지나가 사라진다 (0.1초 간격). 숨 BREATH초. 막타 = 1.5배, 같은 그림,
## FINAL_FLY초에 대장을 뚫고 지나가며 먹 튐 한 번, 지나간 줄에 가는 먹 자국 0.15초. 배는 늘 앞. 맞는 때 = 초승달이 지나는 순간 (그때 줄 밖이면 빗나감).
## 그림만 BladeCutFx (한 번 긋고 옮긴다), 판정은 여기서 (거리/속도 뒤).

const FROM := 60.0  ## 칼끝 자리 (영웅에서 px)
const FLY := 0.2
const FINAL_FLY := 0.16
const GAP := 0.1
const BREATH := 0.12
const SIZES := [0.6, 0.75, 0.9]
const FINAL_K := 1.2  ## 막타 크기 (셋째 0.9와 차이를 크게)
const WIDTH_K := 0.9  ## 맞는 폭 = 막타 초승달 보이는 폭(현) × 이 값 + 적 몸 어림 ON_LINE_PAD×2 (보이는 폭의 90~105%)
const ON_LINE_PAD := 8.0

## total초 뒤 막타 판정 순간 (cast 시작 기준). 앞 셋은 막타 날아감이 시작되기 BREATH 전부터 0.1초 간격으로 출발.
static func fire(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, total: float, dmg_hit: Callable, draw := true) -> void:
	if ctx == null:
		return
	var l: YiCrescentData = s.look.crescent if s.look != null else null
	draw = draw and l != null
	if draw and not l.tex_stroke:  # 37: 붓획 판은 앞으로 길게 뻗는 줄(YiStormStrokes._long)이 막타까지 잇는다 (작은 초승달 셋은 덩어리로 보였다)
		for j in 3:
			_later(ctx, maxf(total - BREATH - FLY - (2 - j) * GAP, 0.0), func() -> void:
				_fly(s, ctx, center, dir, SIZES[j], FLY, total))
	if draw and YiFinalWave.on(s):
		YiFinalWave.sweep(ctx, s, center, dir, total)
	_later(ctx, total, func() -> void:
		if draw:
			_fly(s, ctx, center, dir, FINAL_K, FINAL_FLY, total)
			_trace(s, ctx, center, dir)
		_pierce(s, ctx, center, dir, dmg_hit))


## 완성 칼바람과 같은 재료: 넷 다 물결 획(wave_strip), 막타는 29의 훑는 획(YiFinalWave.sweep)이 정면을 지날 때 떠난다. 폭은 그대로 칼끝 FROM에서 line_len까지 가속하며 날아간다.
static func _fly(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, size: float, flight: float, total: float) -> void:
	var l := s.look.crescent
	var k := size / FINAL_K
	var chord := visible_width(s) * k
	var sw := YiFinisherFrame.get_default().swing_final.duplicate() as SwingStripData
	sw.draw = 0.04
	sw.peak_at = 1.0
	sw.hold = flight
	sw.dry = 0.08
	var th := (YiStormStrokes.wave_px(s) if l.long_final_px.is_empty() else GrowthStep.k(l.long_final_px, s.vfx_level)) * k * l.charge_thick[YiCrescentFx.charge_step(s, total)]
	var n := YiStormStrokes.crescent(ctx, s, sw, center, dir, 1.0, th, chord, s.line_len)
	if n == null:
		return
	n.fly_r0 = FROM + 40.0
	n.fly_t = flight
	n.cres_ratio = l.long_fly_ratio
	n.cres_chord0_k = width_at(s, n.fly_r0) / visible_width(s)  # 37의 크기로 떠나 부채 폭까지 벌어진다 (38)
	n.cres_grow = Vector2(minf(GrowthStep.k(l.long_final_h0, s.vfx_level, INF) / maxf(GrowthStep.k(l.long_final_px, s.vfx_level), 1.0), 1.0), (l.long_final_full - n.fly_r0) / maxf(s.line_len - n.fly_r0, 1.0))
	n.z_as_relative = false
	n.z_index = 2  # 적 위, 순신 아래


static func _trace(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if s.look.streak_tex != null:
		YiSwingStroke.strip(ctx, s.look.streak_tex, center + dir * FROM, center + dir * s.line_len, 9.0, 0.15, 0.0, 0.55)


## 줄 위 적: 초승달이 지나는 순간(거리/속도 뒤) 아직 줄 안이면 맞는다. 처음 맞은 적 자리에 먹 튐 한 번.
static func _pierce(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> void:
	var r0 := FROM + 40.0
	var splashed := [false]
	var struck := YiFinalWave.sweep_hits(s, ctx, center, dir, dmg_hit) if YiFinalWave.on(s) else {}  # 훑는 획이 닿는 가까운 적은 그 순간
	for en in ctx.enemies_in_radius(center, s.line_len + 40.0):
		var rel := en.global_position - center
		var along := rel.dot(dir)
		if along < 0.0 or along > s.line_len or struck.has(en.get_instance_id()):
			continue
		var id := en.get_instance_id()  # 번호로 쥔다: 나는 동안 지워진 적을 쥔 람다는 오류 줄을 낸다
		var kk := clampf((front_at(s, along, absf(rel.dot(dir.orthogonal()))) - r0) / maxf(s.line_len - r0, 1.0), 0.0, 1.0)  # 초승달 호는 옆으로 갈수록 앞날보다 뒤: 그림이 그 자리를 지날 때 맞는다. 앞날 = r0 + (끝-r0)·k^1.6 (YiBowStroke 가속)
		TickDelay.after(ctx.player, pow(kk, 1.0 / 1.6) * FINAL_FLY, func() -> void:
			var who: Enemy = instance_from_id(id) if is_instance_id_valid(id) else null
			if ctx.stopped or who == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			if not s.on_line(center, dir, who.global_position, SkillContext.edge_of(who)):
				return  # 비켜섰다
			dmg_hit.call(who)
			if not splashed[0] and s.vfx_hit != null and not (who.reaction != null and who.reaction.is_down()):  # 누운 몸이 첫 먹 튐을 가져가지 않는다
				splashed[0] = true
				Feedback.vfx_burst(s.vfx_hit, who.global_position, dir, s.vfx_level))


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	YiSwingStroke.later(ctx, delay, fn)


## 날아가는 초승달의 휜 각 (도): 완성의 막타와 같은 각. 줄로 좁힌 부채각(cone_k)이 아니라 좁히기 전 부채에서 구한다 — 각을 따라 크기가 줄어 작은 조각이 되던 것 (메인 12-27).
static func arc_deg(s: BladeStormSkill) -> float:
	var l := s.look.crescent
	return minf(s.cone_deg / maxf(s.cone_k, 0.01) * l.last_arc_k, l.last_max_deg)


## 막타 초승달의 그린 반경 (_fly와 _pierce가 같이 쓴다).
static func final_radius(s: BladeStormSkill) -> float:
	return visible_width(s) / (2.0 * sin(deg_to_rad(arc_deg(s)) * 0.5))


## 앞날이 front를 지날 때 막타 초승달의 현 (_fly의 그림과 inside의 판정이 같이 쓴다): 37의 폭에서 떠나 끝에서 부채 폭.
static func width_at(s: BladeStormSkill, front: float) -> float:
	var most := visible_width(s)
	var r0 := FROM + 40.0
	return lerpf(minf(GrowthStep.k(s.look.crescent.long_final_w0, s.vfx_level, most), most), most, clampf((front - r0) / maxf(s.line_len - r0, 1.0), 0.0, 1.0))


## 초승달이 (앞으로 along, 옆으로 y) 자리를 지날 때 앞날의 거리. 갈수록 커지는 같은 모양이라 반씩 좁혀 찾는다 (끝에서도 못 닿으면 line_len).
static func front_at(s: BladeStormSkill, along: float, y: float) -> float:
	var lo := along
	var hi := s.line_len
	for i in 10:
		var r := (lo + hi) * 0.5
		var c := width_at(s, r) * s.look.crescent.long_fly_ratio
		if r - c + sqrt(maxf(c * c - y * y, 0.0)) < along:
			lo = r
		else:
			hi = r
	return hi


## 막타가 맞는 자리 (38: 37과 같은 폭의 띠에서 떠나 그림처럼 벌어진다, 어디서도 37보다 좁지 않다). body = 적 몸.
static func inside(s: BladeStormSkill, center: Vector2, dir: Vector2, p: Vector2, body: float) -> bool:
	var along := (p - center).dot(dir)
	var y := absf((p - center).dot(dir.orthogonal()))
	if along < 0.0 or along > s.line_len:
		return false
	if s.look == null or s.look.crescent == null:
		return y <= s.line_w * 0.5 + body
	return y <= width_at(s, front_at(s, along, y)) * WIDTH_K * 0.5 + maxf(body, ON_LINE_PAD)


## 막타 초승달의 보이는 폭 (px, 날아가는 방향에 수직인 현) — 맞는 폭은 이것의 WIDTH_K배.
static func visible_width(s: BladeStormSkill) -> float:
	return 2.0 * s.radius * FINAL_K * sin(deg_to_rad(YiCrescentFx.last_deg(s)) * 0.5)
