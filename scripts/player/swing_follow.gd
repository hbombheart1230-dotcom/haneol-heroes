class_name SwingFollow
extends RefCounted
## 평타 재생 곡선 (BladeBiteData.follow_speed, 12-10 사용자 '광개토 연타 부자연스럽다' 안 가): 칼이 닿는 칸까지는 swing_speed로 빠르게,
## 닿은 뒤 남은 칸은 follow_speed로 느리게 이어 다음 탭까지 몸이 흐른다 (빠르게 휘두르고 끝 자세로 0.1~0.17초 얼어 있던 것).
## 그림만: 칼 닿는 시각(AttackTiming)·피해·탭 간격은 그대로. follow_speed ≤ 0이면 예전처럼 한 빠르기.


## 한 번 휘두르는 그림 길이(초): 닿는 칸까지 frames 중 strike칸을 speed로, 나머지를 follow로.
static func seconds(frames: int, fps: float, strike: int, speed: float, follow: float) -> float:
	var f := maxf(fps, 1.0)
	if follow <= 0.0 or strike < 0 or strike >= frames:
		return float(frames) / f / maxf(speed, 0.05)
	return float(strike) / f / maxf(speed, 0.05) + float(frames - strike) / f / follow


## 지금 칸의 재생 빠르기: 닿는 칸(from)에 이르면 follow, 그 전은 base.
static func speed_at(frame: int, from: int, base: float, follow: float) -> float:
	return follow if from >= 0 and frame >= from else base


## 다음 탭까지(gap초) 남은 칸이 흐르게 하는 뒤쪽 빠르기: 닿는 시각 뒤 남은 시간에 남은 칸을 맞춘다.
## floor보다 느리게는 안 함 (너무 늘어지지 않게), speed보다 빠르게도 안 함. gap을 모르면(≤0) floor.
static func fit(frames: int, fps: float, strike: int, speed: float, gap: float, floor_speed: float) -> float:
	if strike < 0 or strike >= frames or floor_speed <= 0.0:
		return -1.0
	if gap <= 0.0:
		return floor_speed
	var f := maxf(fps, 1.0)
	var left := gap - float(strike) / f / maxf(speed, 0.05)
	var need := float(frames - strike) / f / maxf(left, 0.05)
	return clampf(need, floor_speed, maxf(speed, floor_speed))
