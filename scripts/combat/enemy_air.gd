class_name EnemyAir
extends RefCounted
## 띄워서 패기의 공중 몸 하나 (순수 계산, AirJuggle이 적마다 하나 붙인다 — 사용자 12-16 광개토 안 B).
## 높이(px, 그림만 위로 — 위치·맞는 판정은 바닥)와 위 속도를 중력으로 굴린다. 맞으면 다시 띄우기(상한 cap번),
## 마지막으로 띄운 뒤 drop_after초 동안 안 맞으면 중력이 drop_mult배로 빨리 떨어진다. 내리꽂기는 아래로 세게.

## 지금 높이(px), 위 속도(px/s, 위가 +), 중력(px/s²).
var h: float = 0.0
var vy: float = 0.0
var g: float = 1555.6
## 다시 띄운 수, 상한 (난이도가 정한다: 보통 3, 어려움 2, 지옥 1).
var lifts: int = 0
var cap: int = 3
## 참이면 공중 동안 쫓지도 치지도 못한다 (띄워서 패기). 거짓이면 그림만 튀는 '살짝 뜸' (순신 칼바람).
var disabled: bool = false
## 내리꽂혔다 (바닥에 닿을 때 넘어짐·착지 묶임).
var slammed: bool = false
var _since_hit: float = 0.0
var _air_t: float = 0.0


## 위 속도 v로 높이 px만큼 오르게 띄울 때의 중력: 높이 ref_px를 float_time초 동안 (오르고 내림) 뜨게.
static func gravity_for(ref_px: float, float_time: float) -> float:
	return 8.0 * maxf(ref_px, 1.0) / maxf(float_time * float_time, 0.0001)


## 땅에서 px만큼 올라가게 띄운다 (다시 띄운 수 0). 이미 띄워진 몸이면 다시 띄우기 한 번으로 친다 (상한 안에서만).
## 그림만 뜬 몸(disabled 아님)을 띄우면 처음 띄우기. 띄웠으면 true.
func launch(px: float, gravity: float, cap_n: int, disable: bool) -> bool:
	if px <= 0.0:
		return false
	if active() and disabled:  # 이미 띄워진 몸: 다시 띄우기와 같은 상한 (여진·두 번째 뇌진격이 상한 없이 띄우지 않게)
		if slammed or lifts >= cap:
			return false
		vy = maxf(vy, sqrt(2.0 * g * px))
		lifts += 1
		_since_hit = 0.0
		return true
	g = maxf(gravity, 1.0)
	vy = maxf(vy if active() else 0.0, sqrt(2.0 * g * px))
	if not active():
		_air_t = 0.0
		slammed = false
	cap = maxi(cap_n, 0)
	lifts = 0
	disabled = disable or disabled
	_since_hit = 0.0
	h = maxf(h, 0.001)
	return true


## 쫓지도 치지도 못하는 공중 (띄우기, 그림만 뜸은 아님).
func flying_held() -> bool:
	return active() and disabled


## 공중에서 맞음: px만큼 더 오르게 (상한 안에서만). 다시 띄웠으면 true.
func relift(px: float) -> bool:
	if not active() or slammed or lifts >= cap or px <= 0.0:
		return false
	vy = maxf(vy, sqrt(2.0 * g * px))
	lifts += 1
	_since_hit = 0.0
	return true


## 내리꽂기: 아래로 speed px/s. 공중이었으면 true.
func slam(speed: float) -> bool:
	if not active():
		return false
	vy = minf(vy, -absf(speed))
	slammed = true
	return true


## 한 걸음. 이번 걸음에 바닥에 닿았으면 true.
func tick(delta: float, drop_after: float, drop_mult: float) -> bool:
	if not active():
		return false
	_since_hit += delta
	_air_t += delta
	var gg := g * (drop_mult if _since_hit > drop_after else 1.0)
	h += vy * delta - 0.5 * gg * delta * delta  # 걸음 안에서 정확한 포물선 (꼭대기 높이가 걸음 크기에 덜 흔들리게)
	vy -= gg * delta
	if h <= 0.0:
		h = 0.0
		vy = 0.0
		return true
	return false


func active() -> bool:
	return h > 0.0


## 0~1 공중 진행 (지금까지 뜬 시간 / (그 + 지금 속도로 바닥까지 남은 시간)): 나는 동작 칸 고르기.
func progress() -> float:
	if not active():
		return 0.0
	return clampf(_air_t / maxf(_air_t + left(), 0.0001), 0.0, 1.0)


## 0~1 오르내림 (꼭대기 0.5): 여러 번 다시 띄워 진행이 커져도, 떨어지기 시작해야 0.5를 넘는다 (FlyLand 되감기).
func arc() -> float:
	if vy >= 0.0:
		return minf(progress(), 0.5)
	var t := -vy / maxf(g, 1.0)
	return 0.5 + 0.5 * t / maxf(t + left(), 0.0001)


## 지금 속도로 바닥까지 남은 초.
func left() -> float:
	return (vy + sqrt(maxf(vy * vy + 2.0 * g * h, 0.0))) / maxf(g, 1.0) if active() else 0.0


## 바로 내려놓는다 (죽음 등).
func clear() -> void:
	h = 0.0
	vy = 0.0
	disabled = false
	slammed = false
	lifts = 0
