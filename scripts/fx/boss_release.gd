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


## 쓰러진 대장이 지워질 때: 제 원소색 작은 먹 방울 몇 (예전엔 모든 적 공용 연기라 대장 크기에서 흐린 푸른 공으로 떴다, 12-24).
static func specks(e: Enemy) -> void:
	var fb := Feedback.instance
	if GameTime.clock.is_valid() or fb == null or fb.kill_fx == null or e == null or e.sprite == null:
		return
	fb.kill_fx.drops(e.global_position + Vector2(0, e.sprite.position.y * 0.4), Vector2.UP, 14, PilsalResult.palette(e).body, 1.2, 1.2, PI * 0.6)
