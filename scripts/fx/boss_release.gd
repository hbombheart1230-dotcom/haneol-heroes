class_name BossRelease
extends RefCounted
## 물러나는 장수('적장 퇴각')를 싸서 데려가는 원소 (BossFall, 12-24): 광폭 기운 그대로 (사용자 '가', FrenzyAuraFx.release) — 새 그림도 조각도 없다.
## 그리기 +4 (뿌리 지도, 몸 뒤, 몸 앞, 먹 그늘).


static func play(e: Enemy, wide: float = 1.0) -> void:
	var el := BossFrenzyAura.element_of(e)
	if GameTime.clock.is_valid() or e == null or not e.is_inside_tree() or el == null or el.aura == null:
		return
	var d := BossFallData.get_default()
	FrenzyAuraFx.release(e, el.aura, d.element_time, d.tall, wide)
	if Feedback.instance:
		Feedback.instance.play(&"gugak_jing", 0.0, 0.7)
