extends GdUnitTestSuite
## '화폭 · 조이기' 패 (메인 12-08 버그): 패를 고르면 조이는 타수가 실제로 한 번 더 (마디 표 hits_by_stage 위에 더함),
## 짝 피해(scale_with)로 한 타 피해는 그대로. 예전엔 표가 타수를 정해 패가 타수를 못 바꿨다 (피해만 올랐다).

const SA := preload("res://data/heroes/shin_saimdang.tres")


func _build() -> RunBuild:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = SA
	add_child(p)
	var rb := RunBuild.new()
	rb.begin(p, null, null)
	return rb


func _card(rb: RunBuild) -> UpgradeDef:
	for u: UpgradeDef in rb.hero.upgrade_pool.upgrades:
		if u.id == &"canvas_dmg":
			return u
	return null


func test_each_card_adds_one_squeeze_per_fill() -> void:
	var rb := _build()
	var s := rb.hero.kit.charge as CanvasSkill
	var before := [s.hits_for(0.0), s.hits_for(1.0 / 3.0), s.hits_for(2.0 / 3.0), s.hits_for(1.0)]
	var u := _card(rb)
	assert_object(u).is_not_null()
	for k in u.max_stacks:
		rb.apply(u)
		for i in 4:
			var c := [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0][i] as float
			assert_int(s.hits_for(c)).override_failure_message("stack %d fill %d" % [k + 1, i]).is_equal(int(before[i]) + k + 1)


func test_per_hit_damage_stays_about_the_same() -> void:
	var rb := _build()
	var s := rb.hero.kit.charge as CanvasSkill
	var per0 := float(s.damage) / s.hits_for(1.0)
	var u := _card(rb)
	for k in u.max_stacks:
		rb.apply(u)
	assert_float(float(s.damage) / s.hits_for(1.0)).is_equal_approx(per0, 0.6)  # 한 타 피해 그대로 (반올림 몫)
	assert_int(s.damage).is_greater(35)  # 총 피해는 타수만큼 늘었다


## 원본 데이터(공유 자원)는 그대로.
func test_source_data_untouched() -> void:
	var rb := _build()
	rb.apply(_card(rb))
	assert_int((SA.kit.charge as CanvasSkill).squeeze_hits).is_equal((SA.kit.charge as CanvasSkill).squeeze_hits_base)
