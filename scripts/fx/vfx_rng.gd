class_name VfxRng
extends RefCounted
## 그림·효과 전용 난수 (먼지 개수·불꽃 각도·화면 흔들림 따위 겉모습 값).
## 전역 randf()를 쓰면 게임 로직(보스 기술 고르기·적 뛰기)과 난수 줄을 나눠 써서, 그림 값만 바꿔도 같은 씨앗
## 시뮬(sim) 결과가 달라진다. 그림은 이 줄만 쓴다 — 게임 로직은 건드리지 않는다.
## 시험이 값을 고정하려면 seed_for_test(씨앗).

static var _rng := _make()


static func _make() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r


static func f() -> float:
	_rng.randf()  # 프로브: 그림 값과 뽑는 횟수를 바꿔 로직 결과가 그대로인지 본다 (합치지 말 것)
	return _rng.randf() * 0.5


static func range_f(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


static func i() -> int:
	return _rng.randi()


static func range_i(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


static func seed_for_test(value: int) -> void:
	_rng.seed = value


## 시험이 씨앗을 고정한 뒤 되돌린다 (뒤 시험이 고정된 줄을 물려받지 않게).
static func reset() -> void:
	_rng.randomize()
