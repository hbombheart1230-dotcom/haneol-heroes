extends RefCounted
## 만든 손짓 (내닫기·기 모으기 재생 시험대, test_touch_replay). 단위: mm·초.
## 진짜 엄지가 아니다: 거리·빠르기·마찰 값은 짐작이고, 고치기 앞뒤와 화면·프레임 사이를 견주는 데만 쓴다.
## 손짓 = 닿음 목록, 닿음 = [[시각, mm 자리], ...] (첫 줄 = 누름, 끝 줄 = 뗌).

const HW_DT := 1.0 / 240.0
## 화면 알갱이·떨림 (mm).
const NOISE := 0.04
## 마찰: size 튕김 거리(mm)·걸린 시간(초), lag = 살이 먼저 늘어나 화면엔 안 잡히는 거리(mm), shake = 누르고 있을 때 떨림(mm).
const FRICTION := [
	{"name": "미끄럼", "size": 13.0, "size_sd": 3.5, "time": 0.085, "time_sd": 0.015, "lag": 0.2, "shake": 0.35},
	{"name": "보통", "size": 10.5, "size_sd": 3.0, "time": 0.095, "time_sd": 0.020, "lag": 0.5, "shake": 0.25},
	{"name": "뻑뻑", "size": 8.0, "size_sd": 2.5, "time": 0.115, "time_sd": 0.025, "lag": 1.0, "shake": 0.20},
]
## 손짓 이름 → 바라는 결과. dash = 내닫기 수, tap = 탭 수, charge = 끝까지 끊기지 않고 모음, extra = 첫 내닫기 뒤 덤 내닫기 없음.
const KINDS := {
	"튕김": {"dash": 1}, "쉬었다 튕김": {"dash": 1}, "떼고 다시 튕김": {"dash": 2}, "걷다 튕김": {"dash": 1}, "튕김 중 끊김": {"dash": 1},
	"끌다 튕김": {"dash": 1}, "모으다 멀리 튕김": {"dash": 0},
	"걷다 뒤집기": {"dash": 0}, "느긋이 뒤집기": {"dash": 0}, "얕게 걷다 뒤집기": {"dash": 0}, "가만히 밀다 뒤집기": {"dash": 0}, "천천히 끌기": {"dash": 0}, "내닫고 다시 잡아 걷기": {"extra": 0},
	"톡": {"dash": 0, "tap": 1}, "톡톡": {"dash": 0, "tap": 2}, "꾹": {"charge": 1}, "걷다 뒤집고 바로 뗌": {"dash": 0}, "밀다 바로 뗌": {"dash": 0}, "꾹 중 끊김": {"charge": 1},
}


## 마지막 make가 만든 튕김들 [[시작 시각, 방향], ...] (채점: 내닫기가 튕김이 시작된 뒤, 그 방향으로, 한 번 나갔나).
static var flicks: Array = []


static func make(kind: String, friction: int, rng: RandomNumberGenerator) -> Array:
	flicks = []
	var f: Dictionary = FRICTION[friction]
	var a := rng.randf_range(0.0, TAU)
	var dir := Vector2.from_angle(a)
	match kind:
		"튕김":
			return [_lift(_flick([[0.0, Vector2.ZERO]], rng.randf_range(0.0, 0.05), dir, 1.0, f, rng))]
		"쉬었다 튕김":
			return [_lift(_flick([[0.0, Vector2.ZERO]], rng.randf_range(0.11, 0.17), dir, 1.0, f, rng))]
		"떼고 다시 튕김":
			var one := _lift(_flick([[0.0, Vector2.ZERO]], 0.01, dir, 1.0, f, rng))
			var t0: float = one[-1][0] + rng.randf_range(0.09, 0.16)
			return [one, _lift(_flick([[t0, Vector2.ZERO]], 0.01, dir.rotated(rng.randf_range(-PI, PI)), 0.8, f, rng))]
		"걷다 튕김":  # 9mm 밀어 걷다가 옆이나 뒤로 크게 튕긴다
			var w := _slide([[0.0, Vector2.ZERO]], dir * 9.0, 0.35, 0.0)
			w = _slide(w, dir * 2.0, 0.2, 0.0)
			return [_lift(_flick(w, 0.0, dir.rotated(rng.randf_range(PI / 2, PI * 1.5)), 1.6, f, rng))]
		"튕김 중 끊김":
			var s := _flick([[0.0, Vector2.ZERO]], rng.randf_range(0.0, 0.05), dir, 1.0, f, rng)
			var len_t: float = f["time"]
			var cut: float = s[-1][0] - len_t * rng.randf_range(0.35, 0.65)
			return _cut(s, cut, rng.randf_range(0.008, 0.04))
		"걷다 뒤집기":
			return _turn(dir, rng.randf_range(6.0, 10.0), rng.randf_range(0.2, 0.28), true, f, rng)
		"느긋이 뒤집기":
			return _turn(dir, rng.randf_range(6.0, 9.0), rng.randf_range(0.3, 0.42), true, f, rng)
		"걷다 뒤집고 바로 뗌":  # 꺾은 끝에서 멈추지 않고 바로 뗀다 (뗄 때 판정이 걷기를 튕김으로 읽나)
			var q: Array = _turn(dir, rng.randf_range(6.0, 10.0), rng.randf_range(0.2, 0.28), true, f, rng)[0]
			return [q.slice(0, q.size() - 24 - rng.randi_range(4, 16))]
		"밀다 바로 뗌":  # 고른 빠르기(약 400~500px/s)로 7~10mm 밀고 바로 뗀다
			var far := rng.randf_range(7.0, 10.0)
			var speed := rng.randf_range(36.0, 45.0)
			var e := [[0.0, Vector2.ZERO]]
			for i in range(1, int(far / speed / HW_DT) + 1):
				e.append([i * HW_DT, dir * speed * i * HW_DT])
			return [e]
		"얕게 걷다 뒤집기":  # 최고 속도 거리(50px = 4.5mm) 안쪽에서 걷다가
			return _turn(dir, rng.randf_range(3.3, 4.4), rng.randf_range(0.2, 0.28), true, f, rng)
		"가만히 밀다 뒤집기":  # 멈춘 손가락은 이벤트가 없다 (Godot은 같은 자리 끌기를 안 보낸다)
			return _turn(dir, rng.randf_range(6.0, 10.0), rng.randf_range(0.2, 0.28), false, f, rng)
		"끌다 튕김":  # 뻑뻑한 필름: 천천히 끌리다가 (약 200px/s) 짧고 빠르게 13~15mm
			var c := _slide([[0.0, Vector2.ZERO]], dir * 4.0, 0.3, 0.0)
			var to := dir.rotated(rng.randf_range(-0.6, 0.6))
			flicks.append([c[-1][0], to])
			return [_slide(c, to * rng.randf_range(13.0, 15.0) * (1.0 + 0.04 * friction), rng.randf_range(0.06, 0.085), 0.0)]
		"모으다 멀리 튕김":  # 모으기가 시작된 뒤 (첫 마디 전) 겨누느라 휙 8~11mm
			return [_slide(_wait([[0.0, Vector2.ZERO]], 0.45, f, rng), dir * rng.randf_range(8.0, 11.0), rng.randf_range(0.09, 0.14), f["lag"])]
		"천천히 끌기":
			return [_slide([[0.0, Vector2.ZERO]], dir * rng.randf_range(10.0, 24.0), rng.randf_range(0.5, 0.8), f["lag"])]
		"내닫고 다시 잡아 걷기":
			var d := _lift(_flick([[0.0, Vector2.ZERO]], 0.01, dir, 1.3, f, rng))
			var t1: float = d[-1][0] + rng.randf_range(0.12, 0.3)
			var g := _slide([[t1, Vector2.ZERO]], dir.rotated(rng.randf_range(-PI, PI)) * rng.randf_range(5.0, 8.0), rng.randf_range(0.2, 0.3), f["lag"])
			return [d, _wait(g, 0.2, f, rng)]
		"톡":
			return [_wait([[0.0, Vector2.ZERO]], rng.randf_range(0.04, 0.11), f, rng)]
		"톡톡":
			var p := _wait([[0.0, Vector2.ZERO]], rng.randf_range(0.04, 0.09), f, rng)
			var t2: float = p[-1][0] + rng.randf_range(0.06, 0.12)
			var at := Vector2(rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.8))
			return [p, _wait([[t2, at]], rng.randf_range(0.04, 0.09), f, rng)]
		"꾹":
			return [_wait([[0.0, Vector2.ZERO]], 0.8, f, rng)]
		"꾹 중 끊김":
			return _cut(_wait([[0.0, Vector2.ZERO]], 0.8, f, rng), rng.randf_range(0.08, 0.7), rng.randf_range(0.008, 0.04))
	return []


## 밀어서 걷다가 (0.1~0.4초 쥠) 반대쪽으로 꺾어 걷기: 앞쪽에서 반대쪽 5~7mm까지.
static func _turn(dir: Vector2, out: float, seconds: float, shaky: bool, f: Dictionary, rng: RandomNumberGenerator) -> Array:
	var r := _slide([[0.0, Vector2.ZERO]], dir * out, rng.randf_range(0.3, 0.4), 0.0)
	var hold := rng.randf_range(0.1, 0.4)
	r = _wait(r, hold, f, rng) if shaky else r + [[r[-1][0] + hold, r[-1][1]]]
	r = _slide(r, dir.rotated(rng.randf_range(PI * 0.75, PI * 1.25)) * (minf(out, 6.3) + rng.randf_range(5.0, 7.0)), seconds, f["lag"])
	return [_wait(r, 0.1, f, rng)]


## 가만히 (떨림 + 조금 밀림).
static func _wait(s: Array, seconds: float, f: Dictionary, rng: RandomNumberGenerator) -> Array:
	var t: float = s[-1][0]
	var p: Vector2 = s[-1][1]
	var drift := Vector2.from_angle(rng.randf_range(0.0, TAU)) * absf(rng.randfn(0.0, f["shake"])) * 2.0
	var wob := Vector2.ZERO
	var n := maxi(int(seconds / HW_DT), 1)
	for i in range(1, n + 1):
		wob = wob * 0.95 + Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0)) * float(f["shake"]) * 0.12
		s.append([t + i * HW_DT, p + drift * (float(i) / n) * minf(seconds / 0.3, 1.0) + wob])
	return s


## 부드럽게 밀기 (천천히 출발 → 빨라짐 → 멈춤). lag = 살이 늘어나 안 잡히는 거리.
static func _slide(s: Array, delta: Vector2, seconds: float, lag: float) -> Array:
	var t: float = s[-1][0]
	var p: Vector2 = s[-1][1]
	var n := maxi(int(seconds / HW_DT), 1)
	var full := delta.length()
	for i in range(1, n + 1):
		var u := float(i) / n
		var k := u * u * u * (10.0 - 15.0 * u + 6.0 * u * u)
		s.append([t + i * HW_DT, p + delta / full * maxf(full * k - lag, 0.0)])
	return s


static func _flick(s: Array, wait: float, dir: Vector2, mult: float, f: Dictionary, rng: RandomNumberGenerator) -> Array:
	if wait > 0.0:
		s = _wait(s, wait, f, rng)
	var size := maxf(rng.randfn(f["size"], f["size_sd"]), 5.0) * mult
	var time := maxf(rng.randfn(f["time"], f["time_sd"]), 0.045) * sqrt(mult)
	flicks.append([s[-1][0], dir])
	return _slide(s, dir * size, time, f["lag"])


## 튕기며 떼기: 다 멈추기 전에 손이 뜬다 (끝 약 12ms 잘림).
static func _lift(s: Array) -> Array:
	return s.slice(0, maxi(s.size() - 3, 2))


## 닿음 하나를 at초에서 gap초 동안 끊는다 (필름 밑 들뜸 등: 손은 계속 움직인다).
static func _cut(s: Array, at: float, gap: float) -> Array:
	var a := s.filter(func(q: Array) -> bool: return q[0] <= at)
	var b := s.filter(func(q: Array) -> bool: return q[0] >= at + gap)
	return [a, b] if a.size() >= 2 and b.size() >= 2 else [s]


## 손짓 → 게임에 오는 이벤트. Godot 4.7.2 안드로이드: 끌기는 한 프레임에 하나로 합쳐지고 (use_accumulated_input),
## 시각은 손이 움직인 때가 아니라 프레임이 이벤트를 꺼낸 때, 뗌 자리 = 마지막 끌기 자리.
## 반환: 프레임 목록 [시각, [[종류 0 누름 1 끌기 2 뗌, px 자리], ...]].
static func deliver(stroke: Array, fps: float, hitch: bool, px_per_mm: float, rng: RandomNumberGenerator) -> Array:
	var hw: Array = []
	for c: Array in stroke:
		for i in c.size():
			var still: bool = i > 0 and c[i][1] == c[i - 1][1]
			if still:
				continue  # 자리가 그대로면 이벤트가 없다
			var p: Vector2 = c[i][1] + Vector2(rng.randfn(0.0, NOISE), rng.randfn(0.0, NOISE))
			hw.append([c[i][0], 0 if i == 0 else 1, p])
		hw.append([c[-1][0] + 0.001, 2, hw[-1][2]])
	var end: float = hw[-1][0]
	var hitch_at := rng.randf_range(-0.03, end) if hitch else INF
	var hitch_len := rng.randf_range(0.05, 0.12)
	var t := -rng.randf_range(1.0, 2.0) / fps
	var frames: Array = []
	var k := 0
	while k < hw.size():
		t += 1.0 / fps
		if t >= hitch_at:
			t += hitch_len
			hitch_at = INF
		var evs: Array = []
		while k < hw.size() and float(hw[k][0]) <= t:
			var at: Vector2 = Vector2(360, 800) + (hw[k][2] as Vector2) * px_per_mm
			if hw[k][1] == 1 and not evs.is_empty() and evs[-1][0] == 1:
				evs[-1][1] = at
			else:
				evs.append([hw[k][1], at])
			k += 1
		frames.append([t, evs])
	return frames
