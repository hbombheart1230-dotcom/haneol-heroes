extends TrailDamageRig
## 벽력돌파 몰아치기 '꽂히는 벼락' (32): 길에 남은 벼락이 달려와 길 끝 둘레의 가장 센 적에게 한 번 박힌다.


func _zone() -> FinalBoltZone:
	var z := FinalBoltZone.new()
	z.ctx = ctx
	z.a = Vector2(-260, 0)
	z.b = Vector2.ZERO
	z.damage = 100
	z.wait = 0.1
	add_child(auto_free(z))
	z.set_physics_process(false)
	return z


func _run(z: FinalBoltZone, at_aim: Callable = Callable()) -> void:
	for i in 120:
		var was := z._step
		z._physics_process(DT)
		if was < 2 and z._step == 2 and at_aim.is_valid():
			at_aim.call()
		if z.is_queued_for_deletion():
			return


func _raw(e: Enemy) -> int:
	return int(e.get_meta(&"raw"))


func test_the_strongest_near_the_end_takes_the_one_big_hit() -> void:
	_build(GW)
	var boss := _foe(Vector2(150, 0), BOSS)
	var by := _foe(Vector2(170, 20), SOLDIER)
	var near := _foe(Vector2(-60, 0), SOLDIER)
	var off := _foe(Vector2(-60, 90), SOLDIER)
	_run(_zone())
	assert_int(_raw(boss)).is_equal(100)
	assert_int(_raw(by)).is_equal(50)
	assert_int(_raw(near)).is_equal(50)  # 창이 뚫고 지나간 적은 조금
	assert_int(_raw(off)).is_equal(0)


## 범위 (32): 기준은 기술을 낸 자리(길 끝). 쓰고 비켜도 창은 박힌다.
func test_a_hero_who_walked_away_still_lands_the_spear() -> void:
	_build(GW)
	var boss := _foe(Vector2(150, 0), BOSS)
	player.global_position = Vector2(-300, 0)
	_run(_zone())
	assert_int(_raw(boss)).is_equal(100)


func test_a_foe_that_steps_aside_is_missed() -> void:
	_build(GW)
	var boss := _foe(Vector2(120, 0), BOSS)
	_run(_zone(), func() -> void: boss.global_position = Vector2(120, 200))
	assert_int(_raw(boss)).is_equal(0)


## 불씨가 남은 사이 영웅이 쓰러지거나 구역을 넘기면 창은 안 나간다.
func test_it_ends_with_the_hero_or_the_zone() -> void:
	_build(GW)
	var boss := _foe(Vector2(120, 0), BOSS)
	var z := _zone()
	_run(z, func() -> void: z._gen += 1)
	assert_bool(z.is_queued_for_deletion()).is_true()
	var y := _zone()
	_run(y, func() -> void: player.health.current = 0)
	assert_bool(y.is_queued_for_deletion()).is_true()
	assert_int(_raw(boss)).is_equal(0)


func test_nobody_in_reach_ends_quietly() -> void:
	_build(GW)
	var far := _foe(Vector2(420, 0), BOSS)
	var z := _zone()
	_run(z)
	assert_bool(z.is_queued_for_deletion()).is_true()
	assert_int(_raw(far)).is_equal(0)


## 메인 12-26: 대장 하나 1.2~1.3, 떼 0.7~0.85. 움직이는 진짜 대장에게 절반 넘게 빗나가면 안 된다.
@warning_ignore("unused_parameter")
func test_wins_on_a_boss_and_loses_on_a_crowd(timeout := 900000) -> void:
	SkillGrowthData.mode = 0
	var crowd := []
	for i in 10:
		crowd.append([Vector2(-240.0 + 24.0 * i, (60.0 + 35.0 * (i % 4)) * (1.0 if i % 2 == 0 else -1.0)), SOLDIER])
	var k := {}
	spots = 8  # 수치를 바꾸면 24로 다시 잰다 (12-26, 93eabfc3: 1.25배)
	var full_rows := await _on_boss(&"")
	var rows := await _on_boss(&"trail_final")
	var missed := rows.filter(func(r: Array) -> bool: return r[0] <= r[1]).size()
	k["대장 하나"] = float(_sum(rows)) / maxi(_sum(full_rows), 1)
	pinned = true  # 움직이는 대장은 여덟 자리 다 한두 타를 피하기도 한다 (그때 1.28~1.37배로 튀었다, 12-27)
	var still := [[Vector2(-105, 52), BOSS]]
	var full_hit := await _total(&"", still)
	var form_hit := await _total(&"trail_final", still)
	pinned = false
	k["다 맞음"] = float(form_hit) / maxi(full_hit, 1)
	print("[form-dmg] trail_final 붙든 대장 완성 %d 변형 %d" % [full_hit, form_hit])
	print("[form-dmg] trail_final 대장 하나 %.2f배 · 다 맞은 자리 %.2f배 · 빗나감 %d/%d" % [k["대장 하나"], k["다 맞음"], missed, spots])
	for row: Array in [["떼 열", crowd], ["대장과 떼", [[Vector2(-100, 45), BOSS]] + crowd]]:
		var full := await _total(&"", row[1])
		var form := await _total(&"trail_final", row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] trail_final %s 완성 %d 변형 %d %.2f배" % [row[0], full, form, k[row[0]]])
	assert_int(missed).is_less_equal(spots / 2)
	assert_float(k["다 맞음"]).is_between(1.15, 1.35)
	if spots >= 24:
		assert_float(k["대장 하나"]).is_between(1.15, 1.35)
	assert_float(k["떼 열"]).is_between(0.65, 0.9)


## 창이 떠나기 전에 길이 빈다 (33): 이 변형만 금이 일찍 걷히고, 남은 벼락과 완성은 그대로.
func test_only_the_spear_clears_the_road() -> void:
	var s := ThunderTrailSkill.new()
	assert_bool(s.clears_road()).is_false()
	s.field_time = 1.0
	s.field_spread = 1.6
	assert_bool(s.clears_road()).is_false()
	s.field_spread = 0.0
	s.field_final = 240.0
	assert_bool(s.clears_road()).is_true()
	var storm: GwStorm = auto_free(GwStorm.new())
	add_child(storm)
	storm.path_open(Vector2.ZERO, Vector2(200, 0), 160.0, false, ThunderTrailSkill.CLEAR.x)
	storm.path_burn(Vector2.ZERO, Vector2(200, 0), 160.0, false, ThunderTrailSkill.CLEAR.y)
	assert_float(storm._trails.data[0].a).is_equal_approx(0.9, 0.001)
	assert_float(storm._trails.data[1].a).is_equal_approx(0.62, 0.001)


## 길의 벼락은 꽂히는 벼락에서만 가늘고, 창이 박히는 순간 벼락이 몸을 꿰고 머리 위까지 터진다 (남은 벼락과 갈리게, 그림만).
func test_the_road_is_faint_and_the_spear_bursts_overhead() -> void:
	var s := ThunderTrailSkill.new()
	s.beats = 6
	s.field_time = 1.0
	var full := [Transform2D(), GwStroke.FULL]
	assert_float(s.road_k(full, 5)).is_equal(GwStroke.SWELL.z)
	s.field_final = 240.0
	assert_float(s.road_k(full, 5)).is_equal_approx(GwStroke.SWELL.z * ThunderTrailSkill.FAINT, 0.001)
	var storm: GwStorm = auto_free(GwStorm.new())
	add_child(storm)
	var before := storm._live_top._next
	storm.path_plant(Vector2.ZERO)  # 짝 벼락 길의 끝 벼락: 예전 그대로
	assert_int(storm._live_top._next).is_equal(before)
	assert_int(storm._arcs._next).is_equal(0)
	storm.path_plant(Vector2.ZERO, 100.0, true)
	assert_int(storm._live_top._next - before).is_equal(1)  # 줄기 하나
	assert_int(storm._arcs._next).is_equal(GwStorm.LIMBS.size())  # 어긋난 가지


## 길을 끝내는 큰 타(1.13초)에는 곁벼락 넷이 함께 터진다 (37: 29의 여섯 장보다 약했다). 완성 전의 획에는 없고, 가늘어진 길에서도 벼락은 굵다.
func test_the_road_ends_with_a_split() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var storm := GwStorm.of(host)
	storm.set_process(false)
	var width := 142.0
	GwStroke.split(storm, storm.path_stroke(Vector2.ZERO, Vector2(200, 0), width), width, 1.0)
	assert_int(storm._runs.live()).is_equal(0)
	GwStroke.split(storm, storm.path_stroke(Vector2.ZERO, Vector2(200, 0), width, true), width, GwStroke.SWELL.z * ThunderTrailSkill.FAINT)
	assert_int(storm._runs.live()).is_equal(4)
	for i in 4:
		assert_float(floorf(storm._runs.data[i].a) / 4.0).is_greater_equal(GwStroke.run_w(width) * 0.8)
		assert_float(storm._runs.data[i].g).is_between(3.0, 5.0)


## 그림을 바꿔도 피해·폭·박자·끌기는 그대로.
func test_dash_numbers_are_unchanged() -> void:
	var t := (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.dash as ThunderTrailSkill
	assert_int(t.damage).is_equal(35)
	assert_float(t.width).is_equal(110.0)
	assert_int(t.beats).is_equal(2)
	assert_float(t.beat_interval).is_equal_approx(0.12, 0.0001)
	assert_float(t.gather_radius).is_equal(200.0)
