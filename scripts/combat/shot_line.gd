class_name ShotLine
extends RefCounted
## 활·총 탄을 예고 줄 위로 (39, 순수 계산). 예고 줄(RangedTelegraph)은 적의 발밑에서 그어지는데 탄은 무기 끝에서 나란히 날아가,
## 붉은 줄 위에 서도 안 맞고 줄 밖에서 맞았다. 판정은 처음부터 줄 위에서 나고, 그림만 무기 끝에서 줄로 합류한다.
## gap = 적의 자리에서 쏘는 쪽으로 잰 영웅까지 거리 (모르면 INF), reach = 탄 반지름 + 영웅 몸 반지름. 수치는 ShotTrailData.


## 쏘는 쪽으로 잰 영웅까지 거리. 영웅이 없으면 INF.
static func gap(from: Vector2, dir: Vector2, target: Node2D) -> float:
	return (target.global_position - from).dot(dir) if target != null else INF


## 줄을 따라 탄이 태어나는 거리: 무기 끝을 줄에 내린 자리. 뒤로는 0, 앞으로는 영웅에 닿기 margin 앞까지 (바짝 붙은 영웅을 지나쳐 태어나지 않게).
static func ahead(from: Vector2, dir: Vector2, tip: Vector2, to_hero: float, reach: float, margin: float) -> float:
	var most := INF if to_hero <= 0.0 else maxf(to_hero - reach - margin, 0.0)  # 영웅이 뒤에 있으면 막을 까닭이 없다
	return clampf((tip - from).dot(dir), 0.0, most)


## 그림이 줄에 합류하는 거리 (left = 태어난 자리에서 영웅까지): join_px · 남은 거리의 절반 · 닿기까지 가운데 가장 짧은 것.
static func join(left: float, reach: float, join_px: float) -> float:
	return join_px if left <= 0.0 else clampf(minf(left * 0.5, left - reach), 0.0, join_px)


## 그림이 줄에서 벗어난 몫 (1 = 무기 끝, 0 = 줄 위): 날아간 거리로, 끝에서 부드럽게 붙는다.
static func off(traveled: float, over: float) -> float:
	if over <= 0.0 or traveled >= over:
		return 0.0
	var u := 1.0 - maxf(traveled, 0.0) / over
	return u * u
