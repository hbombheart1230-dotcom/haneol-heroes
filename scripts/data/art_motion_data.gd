class_name ArtMotionData
extends Resource
## 손질한 그림의 움직임 (12-23, ArtTrim): 층 전체를 공격 자리를 가운데로 키워, 그림도 흩어지는 가루도 바깥으로 나간다. 새 그림·층·셰이더 없음.
## 밀어내기(몸에서 밀려 나감)와 내려찍기(확 벌어지며 튐)가 값만 달리 쓴다.

## 처음 배율 → open_time초에 open배 → 멈추지 않고 fly초 동안 out배까지.
@export var from: float = 0.3
@export var open: float = 1.0
@export var open_time: float = 0.3
@export var out: float = 1.6
@export var fly: float = 0.5
## 바깥으로 나가는 동안 위로 떴다 떨어지는 높이 (px).
@export var lift: float = 0.0
## 흩어지기 시작하는 남은 수명 몫 (클수록 일찍). 0 = 그림의 보통 값 (절반).
@export var scatter_from: float = 0.0
## 판정 밖에서 옅어지는 거리와 진하기 (0 = 손질 자료의 값): 바깥으로 나가는 그림은 더 빨리 옅어져야 맞는 범위가 안 헷갈린다.
@export var soft_px: float = 0.0
@export var outside: float = 0.35


func scale_at(t: float) -> float:
	if t < open_time:
		return lerpf(from, open, sin(clampf(t / maxf(open_time, 0.001), 0.0, 1.0) * PI * 0.5))
	return lerpf(open, out, clampf((t - open_time) / maxf(fly, 0.001), 0.0, 1.0))


func lift_at(t: float) -> float:
	var u := clampf((t - open_time) / maxf(fly, 0.001), 0.0, 1.0)
	return lift * 4.0 * u * (1.0 - u)
