class_name FightRng
extends RefCounted
## 싸움 로직 전용 난수 (보스 기술 고르기·적 뛰기 비틂·정예 성질·풀벌레 자리, 시뮬 봇 판단). VfxRng의 짝.
## 전역 randf()는 엔진도 쓴다: 입자 노드(GPUParticles2D 등)는 만들 때 Math::rand로 제 씨앗을 뽑는다.
## 그래서 실제 시각으로 거르는 그림(ImpactExtras 등)이 입자를 더 만들거나 덜 만들면 전역 줄이 밀려, 같은 씨앗 시뮬이
## 기계 속도에 따라 다른 판이 됐다 (12-20: CPU 부하로 한산 씨앗 11이 297초 이김 ↔ 285초 짐, 정예 첫 기술 고르기부터 갈림).
## 게임은 판마다 섞이고(randomize), 시뮬·시험은 seed_run(씨앗)으로 이 줄과 전역 줄을 함께 고정한다.

static var _rng := _make()
## 이 앱에서 몇째 판인가 (fork에만 섞는다). 보통의 앞 물결은 싸움 난수를 한 번도 안 뽑아, 일찍 지고 다시 하면 줄의 자리가 그대로다 (독립 검토 12-25).
static var _run := 0


static func _make() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.randomize()
	return r


static func f() -> float:
	return _rng.randf()


static func range_f(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


static func i() -> int:
	return _rng.randi()


## 이 판의 다른 난수 줄에 줄 씨앗 (12-24): 줄을 뽑지 않고 지금 자리에서 갈라 낸다 — 싸움 난수의 차례는 그대로다.
## 게임은 판마다 다르고, seed_run으로 고정한 시뮬·시험·촬영은 늘 같다. salt = 쓰는 곳마다 다른 수.
static func fork(salt: int) -> int:
	return hash([_rng.seed, _rng.state, _run, salt])


## 새 판 (Main이 장면을 열 때마다). 싸움 난수는 뽑지 않는다.
static func new_run() -> void:
	_run += 1


## 시뮬·시험: 싸움 줄과 전역 줄을 같은 씨앗으로 (전역 줄을 쓰는 남은 곳도 예전처럼 고정).
static func seed_run(value: int) -> void:
	seed(value)
	_run = 0
	_rng.seed = value
