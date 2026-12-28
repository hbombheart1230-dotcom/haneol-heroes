extends GdUnitTestSuite
## 신라 고구려 원군 (33 → 36): 자료가 앞뒤 맞음, 세 무리가 다른 때에 뛰어들어 제 적 앞에 멈춰 딛고, 획이 닿는 때에 내지른다.

const EVENT := preload("res://data/stages/setpieces/silla_relief_host.tres")
const Plan := preload("res://scripts/world/hazards/infantry_wall_plan.gd")
const VIEWS: Array[Rect2] = [Rect2(100, 50, 660, 1468), Rect2(0, 0, 1057, 1170)]  # S20 · 폴드 안쪽


func _scene() -> InfantryWallSceneData:
	return EVENT.show.scene as InfantryWallSceneData


func test_data_is_consistent() -> void:
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)  # 옛 바닥 번짐(옅은 원) 없음
	assert_object(EVENT.strike_vfx).is_null()  # 옛 흰 불똥 없음
	assert_bool(EVENT.show.body_under).override_failure_message("군사는 적 몸 아래 층").is_true()
	var d := _scene()
	assert_int(d.kinds.size()).is_equal(d.crowd.count)
	assert_int(d.kinds.size() % d.rests.size()).is_equal(0)
	assert_int(d.start_u.size()).is_equal(d.rests.size())
	var kinds := {}
	for k in d.kinds:
		kinds[k] = true
	assert_int(kinds.size()).override_failure_message("군사 셋을 섞는다").is_equal(3)
	assert_int(d.fight_first + 12).is_less_equal(d.crowd.cells.x * d.crowd.cells.y)
	assert_int(d.tips.size()).is_equal(2)
	for t in d.tips:
		assert_float(t.y).override_failure_message("내지른 창끝은 머리보다 위").is_less(0.4)
	assert_int(EVENT.sweep.strokes.size()).is_equal(1)
	assert_vector(EVENT.sweep.fell_dir).is_equal(Vector2(0, -1))
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_int(d.warm_textures().size()).is_equal(5)


## 앞 무리가 아래 적, 다음 무리가 그 너머를 맡고, 한 적에 한 사람. 적이 없으면 아무도 안 맡는다.
func test_groups_take_the_nearer_enemies_first() -> void:
	var d := _scene()
	var men := Plan.men(d, Vector2.ZERO, VIEWS[0].size)
	for n: int in [1, 2, 5, 9, 15, 40]:
		var who := Plan.share(d, men, n)
		var last := 0
		var held := {}
		for g in d.rests.size():
			var top := last
			for i in men.size():
				if men[i].group == g:
					assert_int(who[i]).is_between(-1, n - 1)
					top = maxi(top, who[i] + 1)
					assert_bool(who[i] >= 0 and (who[i] < last or held.has(who[i]))).is_false()
					held[who[i]] = true
			last = top
		held.erase(-1)
		assert_int(held.size()).override_failure_message("적 %d" % n).is_equal(mini(n, 15))
	assert_int(Plan.share(d, men, 0).count(-1)).is_equal(men.size())


## 세 무리는 다른 때에 뛰어들어, 사람이 뛸 만한 빠르기로 달려, 창을 내지르기 전에 멈춰 딛는다. 멈춘 뒤 창끝은 겨눈 자리에 있다.
func test_they_arrive_plant_and_then_thrust() -> void:
	var d := _scene()
	var s := EVENT.sweep.strokes[0]
	for v in VIEWS:
		var firsts := PackedFloat32Array()
		firsts.resize(d.rests.size())
		firsts.fill(INF)
		for m in Plan.men(d, v.position, v.size):
			if m.kind == 2:
				continue
			m.hit = s.land_u(m.aim - v.position, v.size)
			var goal := Plan.stand(d, m)
			assert_float(goal.y).override_failure_message("적보다 아래에 선다: 적이 창끝 쪽에 보인다").is_greater(m.aim.y + 60.0)
			m.at = Plan.gate(d, m, goal, v)
			assert_float(m.at.y).is_greater(v.end.y)
			var u := Plan.leaves(d, m, m.at.y - goal.y)
			firsts[m.group] = minf(firsts[m.group], u)
			assert_float(u).override_failure_message("예고 안에 뛰어든다").is_greater(-EVENT.warn_time - 0.05)
			var was := m.at
			while not Plan.run(d, m, goal, u, Plan.DT, Vector2(-9999, 0)):
				assert_float((was - m.at).length()).is_less(d.speed.y * 1.1 * Plan.DT + 5.0)
				was = m.at
				u += Plan.DT
				if u > 0.0:
					break
			assert_float(u).override_failure_message("무리 %d: 내지르기(%.2f) 전에 멈춘다" % [m.group, m.hit]).is_less(m.hit - d.back * 0.5)
			m.stood = true
			assert_vector(m.at + Plan.tip(d, m)).is_equal_approx(m.aim, Vector2(8, 2))
			assert_int(Plan.pose(d, m, m.hit - d.back * 0.5)).is_equal(Plan.Pose.BACK)
			assert_int(Plan.pose(d, m, m.hit)).is_equal(Plan.Pose.THRUST)
			assert_int(Plan.pose(d, m, m.hit + 1.0)).is_equal(Plan.Pose.GUARD)
		for g in range(1, firsts.size()):
			assert_float(firsts[g] - firsts[g - 1]).override_failure_message("무리마다 다른 때에").is_greater(0.08)


## 한 적에 둘이 붙거나 영웅이 곁에 있어도 서로 포개 서지 않는다.
func test_men_do_not_stand_in_each_other() -> void:
	var d := _scene()
	var men := Plan.men(d, Vector2.ZERO, VIEWS[0].size)
	var aim := Vector2(330, 500)
	var taken := PackedVector2Array()
	for i in 2:
		Plan.place(d, men[i], aim, taken, Vector2(-999, 0))
		var at := Plan.stand(d, men[i])
		for t in taken:
			assert_float(absf(t.x - at.x)).is_greater(45.0)
		taken.append(at)


## 물보라는 강가 바닥의 물 자리에서만: 들어오는 아래쪽 여울은 젖고, 가운데 땅과 다른 구역은 마른다.
func test_water_only_where_the_riverside_picture_has_it() -> void:
	var d := _scene()
	assert_int(d.water_floors.size()).is_equal(d.water_areas.size())
	var river := d.water_floors[0]
	assert_bool(ResourceLoader.exists(river)).is_true()
	assert_bool(Plan.wet(d, river, Vector2(200, 1400))).is_true()
	assert_bool(Plan.wet(d, river, Vector2(0, 600))).is_false()
	assert_bool(Plan.wet(d, river, Vector2(-300, 1450))).override_failure_message("바위를 디디면 땅").is_false()
	assert_bool(Plan.wet(d, "res://assets/backgrounds/silla_relief_field_camp.png", Vector2(200, 1400))).is_false()
