class_name ConstellationHold
extends RefCounted
## 세종 성좌진: 별이 다 박힌 뒤 별자리가 더 남아 싸운다 (사용자 2026-12-07 "성좌진 더 시간 늘려줘, 비루해").
## hold초 동안 hold_pulse초마다 별빛이 다시 흐르며 선에 닿은 적을 한 타씩 (한 타 = damage × hold_hit_ratio, 별빛 한 타 몫),
## 그림은 갈라진 땅 틈으로 새는 별빛 (ConstellationSeam, 사용자 12-25): 고동마다 맞는 폭까지 번지고 끝나면 hold_fade초 안에 아문다. 수치는 ConstellationSkill "남는 별자리".
## 물리 틱 (StarChainRun.tick), 피해는 영웅 공격 (ctx.hit, 멈춤 없음 — 큰 멈춤은 별자리 처음 한 번).

const FADE := 0.4   ## 변형: 검은 금이 옅어지며 걷히는 초
const AFTER := 0.6  ## 변형: 한 방이 터진 뒤 땅이 적어도 남는 초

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
## 그림 (화면이 없으면 null).
var _art: ConstellationSeam = null
## 그림만 (변형: 이 몫의 피해는 변형의 한 타가 가져갔다): 맞히지 않고 소리도 고동도 없다. 금빛은 갈라지는 순간과 한 방(form)이 터지는 순간 둘뿐 (메인 12-27: 오가며 깜박였다).
var quiet := false
var form: Node2D = null
var flashed := false
var calmed := Vector2.ZERO  ## 먹금이 가늘어진 정도, 걷힌 정도 (calm, 0 = 성좌진 그대로)


func _init(p_skill: ConstellationSkill, p_ctx: SkillContext, p_pts: PackedVector2Array, hold: float, p_quiet := false, p_form: Node2D = null) -> void:
	quiet = p_quiet
	form = p_form
	skill = p_skill
	ctx = p_ctx
	pts = p_pts
	left = maxf(hold, 0.0)
	total = floori(left / maxf(skill.hold_pulse, 0.05) + 0.001)
	_done = left <= 0.0 or pts.size() < 2
	if not _done:
		_art = ConstellationSeam.open(ctx.fx, pts, StarForms.seam_width(skill) + skill.line_edge_px * 2.0, 6.0 if quiet else left, StarForms.finished(skill))
		if _art:
			_art.position = pts[0]
			_art.snap()


## 먹금을 가늘게, 다음에 걷기 (짝패 별이 된 글자): 그림만, 고동과 피해는 그대로.
func calm(k: float, gone := 0.0) -> void:
	calmed = Vector2(k, gone)
	if is_instance_valid(_art):
		_art.calm(k, gone)


func done() -> bool:
	return _done


func cancel() -> void:
	_done = true
	if is_instance_valid(_art):  # 구역 넘기·쓰러짐: 옛 자리에 남지 않게
		_art.queue_free()


## 한 틱: 맞힌 수.
func tick(delta: float) -> int:
	if _done:
		return 0
	if quiet:
		_tick_quiet(delta)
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
		if is_instance_valid(_art):
			_art.close(skill.hold_fade)
	return hits


## 변형의 땅: 한 방이 터질 때까지는 검은 금으로 기다리고, 터지면 한 번 빛난 뒤 옅어지며 걷힌다.
func _tick_quiet(delta: float) -> void:
	left -= delta
	if not flashed and is_instance_valid(form) and not form.is_queued_for_deletion():
		flashed = StarForms.landed(form)
		left = maxf(left, AFTER if flashed else FADE)
		if flashed and is_instance_valid(_art):
			_art.pulse(1.0)
	_done = left <= 0.0
	if is_instance_valid(_art):
		_art.modulate = Color.WHITE * clampf(left / FADE, 0.0, 1.0)  # 곱해 둔 투명도라 색도 함께 준다
		if _done:
			_art.queue_free()


## 별빛 한 번: 선마다 닿은 적에게 한 타 (한 번에 적마다 한 번), 빛이 맞는 폭까지 번짐, 별빛 소리.
func _pulse() -> int:
	pulses += 1
	var dmg := maxi(roundi(skill.damage * skill.hold_hit_ratio), 1)
	var wide := StarForms.seam_width(skill) * 0.5
	var seen := {}
	var hits := 0
	for i in range(1, pts.size()):
		for en in ctx.enemies_near_segment(pts[i - 1], pts[i], wide):
			if not is_instance_valid(en) or seen.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			seen[en.get_instance_id()] = true
			if ctx.hit(en, roundi(dmg * StarForms.boss_k(skill, en)), false):
				hits += 1
	if is_instance_valid(_art):
		_art.pulse(1.0 - float(pulses - 1) / maxf(total - 1, 1.0))
	if skill.twinkle_sfx != &"" and Feedback.instance:
		Feedback.instance.play(skill.twinkle_sfx, 0.0, 1.0 + 0.05 * pulses)
	return hits
