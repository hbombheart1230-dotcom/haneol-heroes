class_name PlantHit
extends RefCounted
## 세운 것(오시와케 방패벽)이 땅에서 솟는 순간 발치에 흙이 튄다 (30, 맞는 순간 부품 BossHitFx, 자료 = BossElementSet.plant).
## 방패가 솟는 그림은 BossShieldArt. 그림만 — 막는 것과 판정은 세운 순간부터 그대로.

const WIDE := 2.4  ## 튀는 넓이 = 세운 것의 몸 반지름 × 이 값


## 하나 세웠다 (EnemyActions.plant).
static func on_plant(e: Enemy, w: Enemy) -> void:
	var s := e.data.attack_fx.element if e.data and e.data.attack_fx else null  # 제 원소만: 무대 원소를 빌려 쓰는 중장(나무 방패를 세우는 궁수 장)에게는 안 번지게
	if s == null or s.plant == null or not w.is_inside_tree():
		return
	BossHitFx.play(s.plant, w.global_position + Vector2(0, w.body_radius * 0.55), w.body_radius * WIDE)
