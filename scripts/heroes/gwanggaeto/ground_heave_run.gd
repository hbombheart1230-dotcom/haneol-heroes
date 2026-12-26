class_name GroundHeaveRun
extends SkillRun
## 이어 솟는 땅 (광개토 완성, 12-25 사용자 "두번씩 나와"): 같은 자리를 또 내리찍지 않고, 갈라진 땅이 가운데서 맞는 끝까지 이어 솟는다.
## 솟음이 지나가는 적에게 피해 한 번. 띄우거나 끌거나 기절시키지 않는다. 소리는 돌 구르는 여음 하나.
## 뇌진격(QuakeSkill.AftershockRun)과 정복자(ConquerorSkill.HeaveRun)가 함께 쓴다: 그림은 _begin · _passed · _calm에서.

var ctx: SkillContext
var center: Vector2
var left: float  ## 솟기 시작까지 남은 시간 (초)
var time: float  ## 가운데에서 맞는 끝까지 가는 시간 (초)
var amount: int
var stun: float  ## 묶임이 안 먹는 적에게 기절 대신 깎는 무력화 몫 (초), 우두머리는 × boss_mult
var boss_mult: float
var sfx: StringName
var _done := {}
var _begun := false


func _setup(p_ctx: SkillContext, p_center: Vector2, delay: float, p_time: float, p_amount: int, p_stun: float, p_boss_mult: float, p_sfx: StringName) -> void:
	ctx = p_ctx
	center = p_center
	left = delay
	time = p_time
	amount = p_amount
	stun = p_stun
	boss_mult = p_boss_mult
	sfx = p_sfx


## 지금 닿는 적 · 닿는 끝 (px).
func _targets() -> Array[Enemy]:
	return []


func _reach() -> float:
	return 0.0


## 솟기 시작 · 솟는 앞이 k(0~1)까지 감 · 다 솟음 · 그만둠.
func _begin() -> void:
	pass


func _passed(_k: float) -> void:
	pass


## 솟음에 맞은 적 (피해를 준 바로 뒤).
func _struck(_en: Enemy) -> void:
	pass


## 이 적이 받을 피해.
func _amount(_en: Enemy) -> int:
	return amount


func _end() -> void:
	pass


func _calm() -> void:
	pass


## 구역 넘기: 옛 자리에서 솟지 않는다.
func cancel() -> bool:
	if finished:
		return false
	_calm()
	finished = true
	cancelled = true
	return true


func tick(delta: float) -> bool:
	if not finished and (not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead()):
		cancel()
		return true
	left -= delta
	if left > 0.0 or finished:
		return finished
	if not _begun:
		_begun = true
		if sfx != &"" and Feedback.instance:
			Feedback.instance.play(sfx, 0.0)
		_begin()
	var k := clampf(-left / maxf(time, 0.001), 0.0, 1.0)
	for en in BeatHits.alive(_targets()):
		if _done.has(en.get_instance_id()) or en.global_position.distance_to(center) - SkillContext.edge_of(en) > _reach() * k:
			continue
		_done[en.get_instance_id()] = true
		FxLayer.stack_key = en.get_instance_id()  # 첫 내리찍기 숫자에 쌓는다
		if ctx.hit(en, _amount(en), false):
			hits += 1
			if BossBreak.immune(en) and not en.health.is_dead():  # 우두머리는 기절 대신 무력화가 깎인다: 또 치던 몫은 그대로 (몸은 안 묶인다. 이 타에 죽었으면 없음, 검토 12-25)
				en.stun(stun * (boss_mult if en.data and en.data.is_boss else 1.0))
		FxLayer.stack_key = 0
		_struck(en)
	_passed(k)
	if k >= 1.0:
		_end()
		finished = true
	return finished
