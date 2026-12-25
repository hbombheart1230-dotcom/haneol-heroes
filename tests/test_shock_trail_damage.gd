extends TrailDamageRig
## '벼락 밴 길'의 자리 (메인 12-26): 흩어진 떼에서는 완성보다 낫고, 뭉친 떼에서는 조금 약해도 되고, 대장 하나에게는 약하다.

const ELITE := preload("res://data/enemies/waegun_captain.tres")
const CHIEF := preload("res://data/enemies/elite_warrior.tres")  # 중장


func test_sweeps_scattered_foes_and_is_weaker_on_a_lone_boss() -> void:
	SkillGrowthData.mode = 0
	var tight := []  # 길 가까이 뭉친 떼
	var broad := []  # 길 양옆으로 흩어진 떼
	for i in 10:
		var x := -240.0 + 24.0 * i
		tight.append([Vector2(x, (30.0 + 12.0 * (i % 3)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
		broad.append([Vector2(x, (110.0 + 40.0 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
	var k := {}
	for row: Array in [["흩어진 떼 열", broad], ["뭉친 떼 열", tight], ["대장과 흩어진 떼", [[Vector2(-100, 45), BOSS]] + broad], ["정예 하나", [[Vector2(-100, 45), ELITE]]], ["중장 하나", [[Vector2(-100, 45), CHIEF]]], ["먼 정예 하나", [[Vector2(-100, 170), ELITE]]], ["먼 중장 하나", [[Vector2(-100, 170), CHIEF]]]]:
		var full := await _total(&"", row[1])
		var downs := _down_at.duplicate()
		var form := await _total(&"trail_spread", row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] trail_spread %s 완성 %d 변형 %d %.2f배 · 체력 %d이면 쓰러진 수/마지막 때 완성 %d/%.2f초 변형 %d/%.2f초" % [row[0], full, form, k[row[0]], BODY,
			downs.size(), downs[-1] if downs.size() > 0 else 0.0, _down_at.size(), _down_at[-1] if _down_at.size() > 0 else 0.0])
	k["대장 하나"] = float(_sum(await _on_boss(&"trail_spread"))) / maxi(_sum(await _on_boss(&"")), 1)
	print("[form-dmg] trail_spread 대장 하나 %.2f배" % k["대장 하나"])
	assert_float(k["흩어진 떼 열"]).is_between(1.2, 1.3)
	assert_float(k["뭉친 떼 열"]).is_between(0.8, 1.3)
	assert_float(k["대장 하나"]).is_between(0.7, 0.85)
