extends TrailDamageRig
## 낙뢰 몰아치기 '벼락 기둥' (32): 기둥 하나가 가장 센 적 위에 서서 점점 굵어지며 거듭 치고, 둘레 적은 덜 맞는다.


## 메인 12-26: 대장 하나 1.2~1.3, 떼 0.7~0.85.
func test_wins_on_a_boss_and_is_weaker_on_a_crowd() -> void:
	SkillGrowthData.mode = 0
	slot = &"charge"
	cards = {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1}
	var tight := []
	var broad := []
	for i in 10:
		tight.append([Vector2.from_angle(TAU * i / 10.0) * (60.0 + 20.0 * (i % 3)), SOLDIER])
		broad.append([Vector2.from_angle(TAU * i / 10.0) * (120.0 + 50.0 * (i % 4)), SOLDIER])
	var k := {}
	for row: Array in [["흩어진 떼 열", broad], ["뭉친 떼 열", tight], ["대장과 떼", [[Vector2(90, 30), BOSS]] + broad]]:
		var full := await _total(&"", row[1])
		var form := await _total(&"bolt_pillar", row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] bolt_pillar %s 완성 %d 변형 %d %.2f배" % [row[0], full, form, k[row[0]]])
	k["대장 하나"] = float(_sum(await _on_boss(&"bolt_pillar"))) / maxi(_sum(await _on_boss(&"")), 1)
	print("[form-dmg] bolt_pillar 대장 하나 %.2f배" % k["대장 하나"])
	assert_float(k["대장 하나"]).is_between(1.2, 1.3)
	assert_float(k["흩어진 떼 열"]).is_between(0.7, 0.85)
	assert_float(k["뭉친 떼 열"]).is_between(0.7, 0.85)


func test_the_pillar_swells_and_the_ground_with_it() -> void:
	var p: StandBoltFx = auto_free(StandBoltFx.new())
	p.wait = 0.2
	p.stand = 1.0
	p.grow = 2.0
	assert_float(p.swell()).is_equal(1.0)
	p._t = 0.7
	assert_float(p.swell()).is_equal_approx(1.5, 0.001)
	p._t = 5.0
	assert_float(p.swell()).is_equal(2.0)
