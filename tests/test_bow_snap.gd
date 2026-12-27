extends GdUnitTestSuite
## 활 쏘는 정예·중장의 손: 결정·연기 없이 시위 튕기는 짧은 바람만 (WindPassFx.snap, 33 메인 12-28). 대장·조총·표창·활 아닌 공격은 그대로.

const K := EnemyAttackData.Kind


func _shot(path: String) -> Array:
	var data := load("res://data/enemies/%s.tres" % path) as EnemyData
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	for d: EnemyAttackData in data.patterns + [data.attack]:
		if d and d.kind == K.SHOOT:
			e.attack = EnemyAttack.new(d)
			e.attack.aim_dir = Vector2.DOWN
			return [e, d]
	return []


func test_every_archer_elite_and_mid_only_snaps_the_string() -> void:
	for id: String in ["silla_archer", "yodong_archer", "tsushima_crossbow", "fg_archer", "gu_yan_wall_archer", "gu_jurchen_bow_chief", "jurchen_bow_captain", "khitan_bow_captain"]:
		var x := _shot(id)
		assert_array(x).override_failure_message(id).is_not_empty()
		assert_bool(WindPassFx.snap(x[0], x[1], Vector2.ZERO)).override_failure_message(id).is_true()


func test_guns_commanders_and_other_blows_keep_their_own() -> void:
	for id: String in ["waegun_gunner_captain", "my_gun_leader", "mk_frog", "cc2_frog", "cc2_frog_elite", "fg_clan_chief"]:
		var x := _shot(id)
		assert_array(x).override_failure_message(id).is_not_empty()
		assert_bool(WindPassFx.snap(x[0], x[1], Vector2.ZERO)).override_failure_message(id).is_false()
	assert_bool((load("res://data/enemies/gu_ink_rain_frog.tres") as EnemyData).no_bow).is_true()  # 보통 공격 표에는 쏘기가 없다
	var y := _shot("silla_archer")
	var chief := (y[0] as Enemy).data.duplicate() as EnemyData  # 대장이 쏘면 제 효과 그대로
	chief.is_boss = true
	var boss: Enemy = auto_free(Enemy.new())
	boss.data = chief
	boss.attack = y[0].attack
	assert_bool(WindPassFx.snap(boss, y[1], Vector2.ZERO)).is_false()
	var slam := EnemyAttackData.new()
	slam.kind = K.SLAM
	assert_bool(WindPassFx.snap(y[0], slam, Vector2.ZERO)).is_false()


## 짧고 작다. 필살이 스쳐 가는 바람은 예전 크기 그대로.
func test_the_snap_is_short_and_the_big_wind_is_unchanged() -> void:
	assert_float(WindPassFx.SNAP_LIFE).is_less_equal(0.25)
	assert_float(WindPassFx.SNAP_RUN).is_less_equal(150.0)
	var host := auto_free(Node2D.new()) as Node2D
	add_child(host)
	var v := WindPassFx.add(host, load("res://data/vfx/pass_wind.tres") as BossWindLookData, Vector2.ZERO, Vector2.RIGHT)
	assert_array([v.life, v.run, v.lanes, v.gap]).is_equal([WindPassFx.LIFE, WindPassFx.LENGTH, 3, 24.0])
