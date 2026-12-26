class_name TrailMovingRig
extends TrailDamageRig
## 도우미 (시험 없음). '남은 벼락'의 자리 (메인 12-26 '가': 남은 길의 폭 안만, 많아야 190). 적이 영웅을 쫓아 움직이는 판, 씨앗 열여섯: 떼는 완성의 1.2~1.3배, 대장은 0.7~0.85배.
## 영웅은 내달린 뒤 씨앗마다 다른 쪽으로 걷고, 졸병 열은 길 둘레 아무 데서나 쫓아온다. [form-dmg] 줄에 수를 남긴다.

const ELITE := preload("res://data/enemies/waegun_captain.tres")
const CHIEF := preload("res://data/enemies/elite_warrior.tres")  # 중장
const SEEDS := 4  ## 수치를 바꾸면 16으로 다시 잰다 (12-27, 끌기를 완성과 같게 하고 졸병 몫 5.7: 떼 1.23 · 붙은 떼 1.27 · 대장 0.77 · 대장과 떼 1.21배). 평소에는 넷, 자는 조금 넓게


## 졸병 열: 내달린 길 둘레 (옆으로 170까지) 흩어져 선다.
static func _crowd(rng: RandomNumberGenerator) -> Array:
	var out := []
	for i in 10:
		out.append([Vector2(rng.randf_range(-320.0, 60.0), rng.randf_range(-170.0, 170.0)), SOLDIER])
	return out


## 그 판의 변형/완성 배율: 떼는 합끼리, 적 하나는 씨앗마다 잰 배율의 가운데 값.
func _pair(what: String, lone: Array) -> float:
	var sums := [0, 0]
	var first := 0  # 변형의 천둥 몫: 나머지가 남은 길의 몫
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
		first += _thunder
		sums[0] += full
		sums[1] += form
		each.append(snappedf(float(form) / maxi(full, 1), 0.01))
	var k := float(sums[1]) / maxi(sums[0], 1)
	if not lone.is_empty() and lone[-1] != null:  # 적 하나: 한 판만 피해도 합이 0.78 → 0.65로 흔들려, 씨앗들의 가운데 값으로 (12-27)
		var by := each.duplicate()
		by.sort()
		k = (float(by[(by.size() - 1) / 2]) + float(by[by.size() / 2])) * 0.5
	print("[form-dmg] 움직이는 %s 완성 %d 변형 %d (천둥 %d) %.2f배 씨앗마다 %s" % [what, sums[0], sums[1], first, k, each])
	return k


func before_test() -> void:
	super.before_test()
	SkillGrowthData.mode = 0
	chase = true
