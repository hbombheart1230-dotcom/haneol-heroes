class_name ShotLine
extends RefCounted
## 활·총 탄을 예고 줄 위로 (39, 순수 계산). 예고 줄(RangedTelegraph)은 적의 발밑에서 그어지는데 탄은 무기 끝에서 나란히 날아가,
## 붉은 줄 위에 서도 안 맞고 줄 밖에서 맞았다. 판정은 처음부터 줄 위에서 나고, 그림만 무기 끝에서 줄로 합류한다.
## gap = 적의 자리에서 쏘는 쪽으로 잰 영웅까지 거리 (모르면 INF), reach = 탄 반지름 + 영웅 몸 반지름. 수치는 ShotTrailData.


## 쏘는 쪽으로 잰 영웅까지 거리. 영웅이 없거나 이 줄에 닿지 않는 자리(옆으로 비켰거나 뒤로 지나감)면 INF, 겹쳐 서 있으면 0.
static func gap(from: Vector2, dir: Vector2, target: Node2D, reach: float) -> float:
	if target == null:
		return INF
	var to := target.global_position - from
	var along := to.dot(dir)
	return INF if absf(to.dot(dir.orthogonal())) > reach or along < -reach else maxf(along, 0.0)


## 줄을 따라 탄이 태어나는 거리: 무기 끝을 줄에 내린 자리. 뒤로는 0, 앞으로는 영웅에 닿기 margin 앞까지 (바짝 붙은 영웅을 지나쳐 태어나지 않게).
static func ahead(from: Vector2, dir: Vector2, tip: Vector2, to_hero: float, reach: float, margin: float) -> float:
	return clampf((tip - from).dot(dir), 0.0, maxf(to_hero - reach - margin, 0.0))


## 그림이 줄에 합류하는 거리 (left = 태어난 자리에서 영웅까지): 닿기까지의 절반과 join_px 중 짧은 것. 절반이라 영웅이 마주 달려와도 맞을 때는 줄 위.
static func join(left: float, reach: float, join_px: float) -> float:
	return clampf((left - reach) * 0.5, 0.0, join_px)


## 그림이 줄에서 벗어난 몫 (1 = 무기 끝, 0 = 줄 위): 날아간 거리로, 끝에서 부드럽게 붙는다.
static func off(traveled: float, over: float) -> float:
	if over <= 0.0 or traveled >= over:
		return 0.0
	var u := 1.0 - maxf(traveled, 0.0) / over
	return u * u


## 합류하는 동안 그림이 기우는 각 (라디안): side = 무기 끝이 줄에서 옆으로 벗어난 px (탄 기준 아래가 +). 그림이 가는 쪽을 보되 most까지만, 줄에 붙으며 0.
static func tilt(side: float, traveled: float, over: float, most: float) -> float:
	if over <= 0.0 or traveled >= over:
		return 0.0
	return clampf(atan(-side * 2.0 * (1.0 - maxf(traveled, 0.0) / over) / over), -most, most)
