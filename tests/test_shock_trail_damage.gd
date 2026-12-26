extends TrailDamageRig
## '남은 벼락'의 자리 (메인 12-26 '가': 남은 길의 폭 안만, 많아야 190). 적이 영웅을 쫓아 움직이는 판, 씨앗 열여섯: 떼는 완성의 1.2~1.3배, 대장은 0.7~0.85배.
## 영웅은 내달린 뒤 씨앗마다 다른 쪽으로 걷고, 졸병 열은 길 둘레 아무 데서나 쫓아온다. [form-dmg] 줄에 수를 남긴다.

const ELITE := preload("res://data/enemies/waegun_captain.tres")
const CHIEF := preload("res://data/enemies/elite_warrior.tres")  # 중장
const SEEDS := 16


## 졸병 열: 내달린 길 둘레 (옆으로 170까지) 흩어져 선다.
static func _crowd(rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in 10:
		out.append([Vector2(rng.randf_range(-320.0, 60.0), rng.randf_range(-170.0, 170.0)), SOLDIER])
	return out


## 그 판의 [완성, 변형] 합과 변형/완성 배율, 씨앗마다의 배율.
func _pair(what: String, lone: Array) -> float:
	var sums := [0, 0]
	var each := []
	for s in SEEDS:
		run_seed = 101 + s
		var rng := RandomNumberGenerator.new()
		rng.seed = run_seed
		var foes := _crowd(rng) if lone.is_empty() or lone[-1] == null else []
		for d: Variant in lone:
			if d != null:
				foes.append([Vector2(rng.randf_range(-240.0, -20.0), rng.randf_range(-60.0, 60.0)), d])
		var walk := Vector2.from_angle(rng.randf() * TAU) * 190.0
		var full := await _total(&"", foes, walk)
		var form := await _total(&"trail_spread", foes, walk)
		sums[0] += full
		sums[1] += form
		each.append(snappedf(float(form) / maxi(full, 1), 0.01))
	var k := float(sums[1]) / maxi(sums[0], 1)
	print("[form-dmg] 움직이는 %s 완성 %d 변형 %d %.2f배 씨앗마다 %s" % [what, sums[0], sums[1], k, each])
	return k


func test_sweeps_a_moving_crowd_and_is_weaker_on_a_lone_boss() -> void:
	SkillGrowthData.mode = 0
	chase = true
	var crowd := await _pair("떼 열", [])
	await _pair("대장과 떼", [BOSS, null])
	await _pair("정예 하나", [ELITE])
	await _pair("중장 하나", [CHIEF])
	var boss := await _pair("대장 하나", [BOSS])
	assert_float(crowd).is_between(1.2, 1.3)
	assert_float(boss).is_between(0.7, 0.85)
