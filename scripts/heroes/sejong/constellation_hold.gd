class_name ConstellationHold
extends RefCounted
## 세종 성좌진: 별이 다 박힌 뒤 별자리가 더 남아 싸운다 (사용자 2026-12-07 "성좌진 더 시간 늘려줘, 비루해").
## hold초 동안 hold_pulse초마다 별빛이 다시 흐르며 선에 닿은 적을 한 타씩 (한 타 = damage × hold_hit_ratio, 별빛 한 타 몫),
## 선·별은 끝까지 또렷하게 다시 그리고, 끝나면 hold_fade초 동안 옅어지는 여운. 수치는 ConstellationSkill "남는 별자리".
## 물리 틱 (StarChainRun.tick), 피해는 영웅 공격 (ctx.hit, 멈춤 없음 — 큰 멈춤은 별자리 처음 한 번).

var skill: ConstellationSkill
var ctx: SkillContext
## 영웅 자리 → 별들 (선 마디).
var pts: PackedVector2Array
var left: float = 0.0
var _done := false
var pulses := 0
## 이번 별자리의 펄스 수 = floor(hold / hold_pulse) (프레임과 무관, 12-08 고침: 60fps에서 0.9초가 2번이던 것).
var total := 0
var _t := 0.0
## 고동마다 선 따라 흐르는 빛의 예약 (cancel이 지운다).
var _flow_timers: Array[Node] = []
## 사임당식 붓 선으로 그었는지 (그러면 고동마다 FxLayer 선을 다시 띄우지 않는다).
var _painted := false


func _init(p_skill: ConstellationSkill, p_ctx: SkillContext, p_pts: PackedVector2Array, hold: float) -> void:
	skill = p_skill
	ctx = p_ctx
	pts = p_pts
	left = maxf(hold, 0.0)
	total = floori(left / maxf(skill.hold_pulse, 0.05) + 0.001)
	_done = left <= 0.0 or pts.size() < 2
	if not _done:
		if not _paint_lines():
			_draw_lines(skill.hold_pulse + 0.1, 1.0)


func done() -> bool:
	return _done


func cancel() -> void:
	_done = true
	for t in _flow_timers:  # 구역 넘기·쓰러짐: 예약해 둔 흐름 획도 그리지 않는다 (검토 12-08, StarShower._tail_timers와 같게)
		if is_instance_valid(t):
			t.queue_free()
	_flow_timers.clear()


## 한 틱: 맞힌 수.
func tick(delta: float) -> int:
	if _done:
		return 0
	left -= delta
	_t += delta
	var hits := 0
	var step := maxf(skill.hold_pulse, 0.05)
	# 지난 시간으로 와야 할 펄스 수 (누적 오차 없이), 끝나는 틱엔 남은 몫까지 — 늘 total번 (프레임 수와 무관)
	var due := total if left <= 0.0 else mini(floori(_t / step + 0.001), total)
	while pulses < due:
		hits += _pulse()
	if left <= 0.0:
		_done = true
		if not _painted:
			_draw_lines(skill.hold_fade, 0.7)  # 여운: 옅어지며 사라짐 (사임당식이면 붓 선이 꼬리부터 마름)
	return hits


## 별빛 한 번: 선마다 닿은 적에게 한 타 (한 번에 적마다 한 번), 선·별 다시 그림, 별빛 소리.
func _pulse() -> int:
	pulses += 1
	var dmg := maxi(roundi(skill.damage * skill.hold_hit_ratio), 1)
	var seen := {}
	var hits := 0
	for i in range(1, pts.size()):
		for en in ctx.enemies_near_segment(pts[i - 1], pts[i], skill.line_width * 0.5):
			if not is_instance_valid(en) or seen.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			seen[en.get_instance_id()] = true
			if ctx.hit(en, dmg, false):
				hits += 1
	if left > skill.hold_pulse * 0.5:
		if not _painted:
			_draw_lines(skill.hold_pulse + 0.1, 1.0)
		_twinkle()
	if skill.twinkle_sfx != &"" and Feedback.instance:
		Feedback.instance.play(skill.twinkle_sfx, 0.0, 1.0 + 0.05 * pulses)
	return hits


## 사임당식 (12-20): 남는 별자리 선을 붓 선 한 번으로 — 0.24초에 다시 그어지며 정점, 남는 동안 머물고 끝에 꼬리부터 마름
## (고동마다 다시 뜨던 FxLayer 선·별 고리 대신; 고동 흐름 획은 그대로). 반환: 그었는지.
func _paint_lines() -> bool:
	if skill.link_light == null or Feedback.instance == null:
		return false
	for i in range(1, pts.size()):
		SejongBrush.line(skill.link_light.link, pts[i - 1], pts[i], skill.link_light.link_width, skill.vfx_level,
			maxf(left - SejongBrush.SWING.draw, 0.0))
	_painted = true
	return true


## 선(맞는 폭 띠 + 별빛 선)과 별을 duration초 동안 (FxLayer 붓 획·고리), alpha_k = 진하기 배.
func _draw_lines(duration: float, alpha_k: float) -> void:
	if ctx.fx == null or duration <= 0.0:
		return
	for i in range(1, pts.size()):
		var look := skill.hold_look
		if look and look.ink_k > 0.0:  # 먹 테두리 먼저 (금빛 선이 밝은 바닥에 묻히지 않게)
			ctx.fx.add_slash(pts[i - 1], pts[i], skill.line_core * skill.hold_core_k * look.ink_k, duration,
				Color(look.ink_color, look.ink_color.a * alpha_k))
		if skill.band_alpha > 0.0:  # FxLayer 붓 획은 넣은 폭의 2.4배로 그려진다 (ConstellationSkill.link와 같게)
			ctx.fx.add_slash(pts[i - 1], pts[i], (skill.line_width + skill.line_edge_px * 2.0) / 2.4, duration,
				Color(skill.fx_color, minf(skill.band_alpha * skill.hold_band_k, 1.0) * alpha_k))
		ctx.fx.add_slash(pts[i - 1], pts[i], skill.line_core * skill.hold_core_k, duration, Color(skill.fx_color, skill.fx_color.a * alpha_k))
		ctx.fx.add_ring(pts[i], skill.hold_star_px, duration, Color(1, 1, 1, alpha_k))


## 고동 한 번의 반짝임: 박힌 별마다 흰 고리가 잠깐 커지고, 선마다 짧은 흰 획이 앞 별 → 뒤 별로 흐른다 (붓 획·고리, 그림만).
func _twinkle() -> void:
	var look := skill.hold_look
	if look == null or ctx.fx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	if look.twinkle_k > 0.0:
		for i in range(1, pts.size()):
			ctx.fx.add_ring(pts[i], skill.hold_star_px * look.twinkle_k, look.twinkle_time, Color(1, 1, 1, 0.9))
	var n := look.flow_steps
	if n <= 0:
		return
	var fx := ctx.fx
	var line := pts.duplicate()
	var w := skill.line_core * skill.hold_core_k * look.flow_width_k
	for k in n:  # 흐름: k번째 토막을 k × (시간 / n)초 뒤에 (물리 틱, 멈춤·느림과 같이)
		var u0 := float(k) / n
		var u1 := float(k + 1) / n
		var td := TickDelay.after(ctx.player, look.flow_time * u0, func() -> void:
			if not is_instance_valid(fx):
				return
			for i in range(1, line.size()):
				fx.add_slash(line[i - 1].lerp(line[i], u0), line[i - 1].lerp(line[i], u1), w, look.flow_time / n + 0.08, look.flow_color))
		if td:
			_flow_timers.append(td)
