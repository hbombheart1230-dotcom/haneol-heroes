class_name FoeHuntCourse
extends RefCounted
## 적장 사냥의 차례 (순수 로직, 사용자 12-26 "보통 쭉 나오고 어려움 지옥으로 계속 이어지게"):
## 몸풀기 (중장 하나 → 중장 둘) → 보통 (대장 하나씩) → 어려움 (대장 하나 + 중장 하나) → 지옥 (대장 둘씩) → 끝없이 (지옥, 대장 둘 + 중장).
## 끝없는 구간은 싸움마다 추가 기술이 하나씩 늘어 top_draws까지, 그 뒤에만 체력·공격·속도가 곱으로 오른다. 수치는 FoeHuntData.

enum Leg { WARM, NORMAL, HARD, HELL, ENDLESS }


## step번째 싸움 (0부터): {"leg", "level" 난이도 0~2, "bosses" 대장 수, "mids" 중장 수, "draws" 대장마다 추가 기술 수, "over" 곱하는 횟수, "opens" 이 난이도의 첫 싸움}
static func fight(step: int, d: FoeHuntData) -> Dictionary:
	var i := maxi(step, 0)
	if i < d.warm.size():
		return _row(Leg.WARM, 0, d.warm[i], d, 0, false)
	i -= d.warm.size()
	for level in d.leg_fights.size():
		if i < d.leg_fights[level]:
			return _row(Leg.NORMAL + level, level, d.leg_shape[level], d, 0, i == 0 and level > 0)
		i -= d.leg_fights[level]
	var out := _row(Leg.ENDLESS, 2, d.endless_shape, d, i + 1, false)
	return out


static func _row(leg: int, level: int, shape: Vector2i, d: FoeHuntData, deep: int, opens: bool) -> Dictionary:
	var base: int = d.leg_draws[mini(level, d.leg_draws.size() - 1)]
	var draws := mini(base + deep, maxi(d.top_draws, base))
	return {"leg": leg, "level": level, "bosses": shape.x, "mids": shape.y, "draws": draws, "over": deep - (draws - base), "opens": opens}


## 끝없는 구간 앞까지의 싸움 수.
static func length(d: FoeHuntData) -> int:
	var n := d.warm.size()
	for k in d.leg_fights:
		n += k
	return n
