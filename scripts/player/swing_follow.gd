class_name SwingFollow
extends RefCounted
## 평타 재생 곡선 (BladeBiteData.follow_speed, 12-10 사용자 '광개토 연타 부자연스럽다' 안 가): 칼이 닿는 때까지는 swing_speed로 빠르게,
## 닿은 뒤 남은 동작은 느리게 이어 다음 탭까지 몸이 흐른다 (빠르게 휘두르고 끝 자세로 0.1~0.17초 얼어 있던 것).
## 그림만: 칼 닿는 시각(AttackTiming)·피해·탭 간격은 그대로. 바꾸는 때는 칸 번호가 아니라 지난 시간으로 정한다
## (실시간 3D 영웅은 그림 칸이 늘 0이라 칸으로는 못 잰다 — 독립 검토 12-10).


## 닿기까지(hit_s초, 이미 빨라진 값) + 남은 동작(rest초, 1배 기준)을 follow 배율로: 한 번 휘두르는 그림 길이.
static func seconds(hit_s: float, rest: float, follow: float) -> float:
	return hit_s + maxf(rest, 0.0) / maxf(follow, 0.05)


## 다음 탭까지(gap초) 남은 동작이 흐르게 하는 뒤쪽 배율. floor보다 느리게는 안 함, speed보다 빠르게도 안 함. gap을 모르면(≤0) floor.
static func fit(hit_s: float, rest: float, speed: float, gap: float, floor_speed: float) -> float:
	if floor_speed <= 0.0:
		return -1.0
	if gap <= 0.0 or rest <= 0.0:
		return floor_speed
	var need := rest / maxf(gap - hit_s, 0.05)
	return clampf(need, floor_speed, maxf(speed, floor_speed))


## 지금 재생 배율: 휘두른 지 elapsed초가 닿는 때(at)를 넘으면 follow, 그 전은 base. at < 0이면 늘 base.
static func speed_at(elapsed: float, at: float, base: float, follow: float) -> float:
	return follow if at >= 0.0 and follow > 0.0 and elapsed >= at else base
