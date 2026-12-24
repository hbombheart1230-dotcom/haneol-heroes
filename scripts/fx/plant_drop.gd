class_name PlantDrop
extends RefCounted
## 세운 것(오시와케 방패벽)이 위에서 떨어져 땅에 박힌다 (30): 짧은 내려옴 + 발치의 맞는 순간 (BossHitFx, 자료 = BossElementSet.plant).
## 그림만 — 막는 것과 판정은 세운 순간부터 그대로.

const UP := &"plant_up"  ## 아직 떠 있는 높이 (px, EnemyArt가 읽음)
const HEIGHT := 64.0
const TIME := 0.06
const WIDE := 2.4  ## 튀는 넓이 = 세운 것의 몸 반지름 × 이 값


## 하나 세웠다 (EnemyActions.plant).
static func on_plant(e: Enemy, w: Enemy) -> void:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	if s == null or s.plant == null or not w.is_inside_tree():
		return
	BossHitFx.play(s.plant, w.global_position + Vector2(0, w.body_radius * 0.55), w.body_radius * WIDE)
	var put := func(y: float) -> void:
		w.set_meta(UP, y)
		w.queue_redraw()
	put.call(HEIGHT)
	w.create_tween().tween_method(put, HEIGHT, 0.0, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
