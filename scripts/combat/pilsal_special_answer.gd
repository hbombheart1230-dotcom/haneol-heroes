class_name PilsalSpecialAnswer
extends RefCounted
## 물체를 세우지 않는 필살 답 (LASSO 올가미 감기 · STILL 숨죽이기)을 BossPilsalAnswer에 잇는 한 곳.


static func is_special(d: PilsalAnswerData) -> bool:
	return d != null and (d.kind == PilsalAnswerData.Kind.LASSO or d.kind == PilsalAnswerData.Kind.STILL or d.kind == PilsalAnswerData.Kind.BEACON)


static func on(e: Enemy) -> bool:
	return e.has_meta(PilsalLassoAnswer.META) or e.has_meta(PilsalStillAnswer.META) or e.has_meta(PilsalBeaconAnswer.META)


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	if d.kind == PilsalAnswerData.Kind.STILL:
		PilsalStillAnswer.start(e, d)
	elif d.kind == PilsalAnswerData.Kind.BEACON:
		PilsalBeaconAnswer.start(e, d)
	else:
		PilsalLassoAnswer.start(e, d)


static func tick(e: Enemy) -> void:
	var a := PilsalLassoAnswer.of(e)
	if a:
		a.tick(e)
	var s := PilsalStillAnswer.of(e)
	if s:
		s.tick(e)
	var b := PilsalBeaconAnswer.of(e)
	if b:
		b.tick(e)


## 남은 답 (0 = 풀림). 봉화는 여기 없다: 쏘는 답이라 BossPilsalAnswer.left가 SHOTS_LEFT·REFLECTED로 먼저 답한다.
static func left(e: Enemy) -> int:
	var a := PilsalLassoAnswer.of(e)
	var s := PilsalStillAnswer.of(e)
	return 0 if (a and a.done()) or (s and s.done()) else 1


static func clear(e: Enemy) -> void:
	if e.has_meta(PilsalLassoAnswer.META):
		PilsalLassoAnswer.clear(e)
	if e.has_meta(PilsalStillAnswer.META):
		PilsalStillAnswer.clear(e)
	if e.has_meta(PilsalBeaconAnswer.META):
		PilsalBeaconAnswer.clear(e)
