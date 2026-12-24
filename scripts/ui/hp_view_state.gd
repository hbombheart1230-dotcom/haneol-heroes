class_name HpViewState
extends RefCounted
## 영웅 체력 표시의 순수 상태 (그리지 않는다): 띠가 보이는 정도, 차오르는/깎이는 자국, 낮은 체력 가장자리 세기.

var data: HeroHpViewData
## 지금 그려 보이는 비율 (실제 비율을 천천히 따라간다).
var shown: float = 1.0
var ratio: float = 1.0
var _since: float = 99.0
var _seen: bool = false
var _edge: float = 0.0
var _clock: float = 0.0


func _init(d: HeroHpViewData = null) -> void:
	data = d if d else HeroHpViewData.get_default()


static var _hold_until := -1000000


## 필살에 맞음: seconds(실제 초) 동안 깎인 몫을 그대로 보여 준 뒤 줄인다 (뭉텅 깎인 것이 보이게).
static func hold_chunk(seconds: float) -> void:
	_hold_until = GameTime.now_ms() + int(seconds * 1000.0)


## 실제 체력과 지난 실제 시간(초)으로 한 걸음.
func tick(delta: float, current: int, maximum: int) -> void:
	var r := clampf(float(current) / maxf(float(maximum), 1.0), 0.0, 1.0)
	if not _seen:
		_seen = true
		shown = r
		ratio = r
	elif not is_equal_approx(r, ratio):
		_since = 0.0
	ratio = r
	_since += delta
	_clock += delta
	if shown < ratio:
		shown = minf(shown + data.rise_speed * delta, ratio)
	elif shown > ratio and GameTime.now_ms() >= _hold_until:
		shown = maxf(shown - data.fall_speed * delta, ratio)
	if not is_equal_approx(shown, ratio):
		_since = 0.0  # 따라가는 동안은 계속 보인다
	var target := 1.0 if is_low() else 0.0
	_edge = move_toward(_edge, target, delta / maxf(data.edge_ease, 0.01))


## 시험용: 마지막 바뀐 뒤 지난 시간을 정한다.
func since_for_test(t: float) -> void:
	_since = t


func is_low() -> bool:
	return ratio > 0.0 and ratio < data.low_below


## 띠 투명도 (0~1): 낮으면 늘 1, 아니면 바뀐 직후만.
func bar_alpha() -> float:
	if ratio < data.always_below:
		return 1.0
	if _since <= data.hold_time:
		return 1.0
	return clampf(1.0 - (_since - data.hold_time) / maxf(data.fade_time, 0.01), 0.0, 1.0)


## 낮은 체력 가장자리 투명도: 숨 쉬듯 오르내리고, 체력이 낮을수록 조금 더 짙다.
func edge_alpha() -> float:
	if _edge <= 0.0:
		return 0.0
	var breath := 0.5 + 0.5 * sin(TAU * _clock / maxf(data.breath_period, 0.1))
	var depth := clampf(1.0 - ratio / maxf(data.low_below, 0.01), 0.0, 1.0)  # 30%에서 0 → 0%에서 1
	var peak := lerpf(data.edge_alpha_max * 0.75, data.edge_alpha_max, depth)
	return lerpf(data.edge_alpha_min, peak, breath) * _edge
