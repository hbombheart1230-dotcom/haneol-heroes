extends GdUnitTestSuite
## 광개토 금 갈래 자리 (FanWaveFx.crack_layout): 가운데 푸른 덧색 금은 언제나 실제 갈래 위 (cracks[n/2], 검토 12-09),
## 1번 둘레 금은 들쭉날쭉 굵은 금 몇 줄 (사용자 12-15 A+B: 고리처럼 빽빽하지 않게, 가장 긴 금은 판정 원 끝까지).

const RING := preload("res://data/heroes/fan/gwanggaeto_quake_ring_art.tres")
const FAN := preload("res://data/heroes/fan/gwanggaeto_quake_fan.tres")


func after_test() -> void:
	VfxRng.reset()  # 고정한 그림 난수를 다음 스위트에 남기지 않는다


## 흔들기 없는 부채 금은 예전 그대로: 고른 칸, 가운데가 가장 길고 바깥 0.85배, 뒤집기 없음.
func test_fan_layout_unchanged() -> void:
	assert_float(FAN.crack_jitter).is_equal(0.0)
	for n: int in [1, 3, 4, 5, 6]:
		var cs := FanWaveFx.crack_layout(FAN, n)
		assert_int(cs.size()).is_equal(n)
		var half := deg_to_rad(FAN.deg) * 0.5
		for i in n:
			var f := (i + 0.5) / float(n)
			assert_float(cs[i].x).is_equal_approx(lerpf(-half, half, f), 0.0001)
			assert_float(cs[i].y).is_equal_approx(1.0 - 0.15 * absf(f * 2.0 - 1.0), 0.0001)
			assert_float(cs[i].w).is_equal(1.0)


func test_ring_is_few_jagged_cracks() -> void:
	VfxRng.seed_for_test(3)
	for level: int in [0, 1, 4]:
		var n := mini(RING.crests + level, RING.crack_max)
		assert_int(n).is_between(5, 6)
		for _k in 8:
			var cs := FanWaveFx.crack_layout(RING, n)
			assert_float(cs[n / 2].y).is_equal(1.0)  # 덧색 금 자리 = 끝까지 닿는 금
			var angles: Array[float] = []
			for c in cs:
				assert_float(c.y).is_between(RING.crack_len_min, 1.0)
				assert_float(c.z).is_between(1.0 - RING.crack_width_spread, 1.0 + RING.crack_width_spread)
				angles.append(wrapf(c.x, 0.0, TAU))
			angles.sort()
			for i in n:  # 이웃 금 사이가 너무 붙거나(덩어리) 너무 벌지(빈 반쪽) 않게
				var gap := wrapf(angles[(i + 1) % n] - angles[i], 0.0, TAU)
				assert_float(gap).is_between(TAU / n * 0.25, TAU / n * 1.75)


func test_ring_is_quick() -> void:
	assert_float(RING.wave_time).is_less_equal(0.16)  # 12-16 가 (사용자 승인): 발에서 바깥으로 갈라지는 게 보이게 0.1 → 0.16, 끝까지 합은 그대로
	assert_float(RING.wave_time + RING.fade_time).is_less_equal(0.45)
