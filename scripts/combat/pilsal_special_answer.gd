class_name PilsalSpecialAnswer
extends RefCounted
## 물체를 세우지 않는 필살 답 (LASSO 올가미 감기 · STILL 숨죽이기)을 BossPilsalAnswer에 잇는 한 곳.


static func is_special(d: PilsalAnswerData) -> bool:
	return d != null and d.kind == PilsalAnswerData.Kind.LASSO


static func on(e: Enemy) -> bool:
	return e.has_meta(PilsalLassoAnswer.META)


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	PilsalLassoAnswer.start(e, d)


static func tick(e: Enemy) -> void:
	var a := PilsalLassoAnswer.of(e)
	if a:
		a.tick(e)


## 남은 답 (0 = 풀림).
static func left(e: Enemy) -> int:
	var a := PilsalLassoAnswer.of(e)
	return 0 if a and a.done() else 1


static func clear(e: Enemy) -> void:
	if e.has_meta(PilsalLassoAnswer.META):
		PilsalLassoAnswer.clear(e)
