class_name LowHpCue
extends RefCounted
## 낮은 체력 알림의 순수 상태 (그리지 않는다, 12-21 사용자 안 ①): 왼쪽 위 체력 띠가 빨개지는 정도와 한 번 떨림 판정.
## 경계·색·쿨은 HeroHpViewData (low_below, low_fill*, low_buzz_*). 시간은 실제 초 (타격 멈춤·느려짐에 늘어지지 않게).

var data: HeroHpViewData
## 띠가 빨강으로 바뀐 정도 (0 = 옥빛, 1 = 빨강). low_fill_fade 동안 부드럽게 옮겨 간다.
var red: float = 0.0
var _was_low: bool = false
## 앞 떨림에서 지난 실제 초 (처음엔 바로 떨 수 있게 크게).
var _since_buzz: float = 1.0e9


func _init(d: HeroHpViewData = null) -> void:
	data = d if d else HeroHpViewData.get_default()


func is_low(ratio: float) -> bool:
	return ratio > 0.0 and ratio < data.low_below


## 한 걸음. 이번에 경계 아래로 막 떨어졌고 앞 떨림에서 low_buzz_rearm이 지났으면 true (부르는 쪽이 떤다).
func tick(real_delta: float, ratio: float) -> bool:
	var low := is_low(ratio)
	_since_buzz += real_delta
	red = move_toward(red, 1.0 if low else 0.0, real_delta / maxf(data.low_fill_fade, 0.01))
	var buzz := low and not _was_low and data.low_buzz_ms > 0 and _since_buzz >= data.low_buzz_rearm
	_was_low = low
	if buzz:
		_since_buzz = 0.0
	return buzz


## 아직 색이 옮겨 가는 중 (HUD가 그 층을 다시 그려야 함).
func fading(ratio: float) -> bool:
	return red != (1.0 if is_low(ratio) else 0.0)


## 띠 채움 색: 원래 색(옥빛·맞은 직후 밝은 옥빛)에서 빨강으로. 맞은 직후면 빨강도 밝게.
func fill_color(base: Color, hurt: bool) -> Color:
	if red <= 0.0:
		return base
	var r := data.low_fill.lightened(0.35) if hurt else data.low_fill
	return base.lerp(r, red)
