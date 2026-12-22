extends GdUnitTestSuite
## 와키 부채 칼바람 (12-22 사용자 승인, 시험판 23): 부채바람 세 자락을 왼손 부채로 휘두르고, 바람 한 획이 부채 끝에서 나와 판정 부채를 쓸고 사라진다.
## 판정·박자·예고 값은 그대로 (test_dodge_band_ch1·test_boss_grade_waki가 지킴).

const FANS := ["l1_fan", "l1_fan2"]


func _combo() -> Array[EnemyAttackData]:
	var e := load("res://data/enemies/waegun_commander.tres") as EnemyData
	for p: EnemyAttackData in e.patterns:
		if p and p.resource_name == "duel_combo1":
			return [p, p.follow_up, p.follow_up.follow_up]
	return []


func _live() -> Live3DHeroData:
	return load("res://data/live3d/waegun_commander.tres") as Live3DHeroData


func _tip_x(skel: Skeleton3D, anim: Animation, t: float) -> float:
	var g := {}
	for i in skel.get_bone_count():
		var l := skel.get_bone_rest(i)
		var r := anim.find_track(NodePath("%s:%s" % [_live().skeleton_path, skel.get_bone_name(i)]), Animation.TYPE_ROTATION_3D)
		if r >= 0:
			l.basis = Basis(anim.rotation_track_interpolate(r, t))
		var par := skel.get_bone_parent(i)
		g[i] = l if par < 0 else (g[par] as Transform3D) * l
	return ((g[skel.find_bone("LeftHand")] as Transform3D) * Vector3(-0.19, 46.96, 1.46)).x


## 세 타 모두 부채 동작, 쓸리는 쪽 = 부채가 실제로 지나가는 쪽 (모델 왼쪽 = +x).
func test_combo_swings_fan_and_stroke_follows_hand() -> void:
	var c := _combo()
	assert_int(c.size()).is_equal(3)
	var model: Node = auto_free((load(_live().model_path) as PackedScene).instantiate())
	var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for d in c:
		assert_bool(FANS.has(String(d.live_anim))).is_true()
		var clip := _live().clip(String(d.live_anim))
		var at := float(clip["times"][int(clip["strike_i"])])
		var anim := load(String(clip["file"])) as Animation
		var moved := _tip_x(skel, anim, at + 0.05) - _tip_x(skel, anim, at - 0.05)
		assert_float(signf(moved)).override_failure_message(d.resource_name).is_equal(-float(d.sweep_side))


## 예고 내내 부채가 움직인다: 버팀 없이 곧게 이어지고 (wind_even), 칸 시각은 늘 앞으로.
func test_windup_never_holds() -> void:
	for k: String in FANS:
		var clip := _live().clip(k)
		assert_bool(bool(clip.get("wind_even", false))).is_true()
		var times: Array = clip["times"]
		var s := int(clip["strike_i"])
		var last := -1.0
		for i in 19:
			var t := LiveAttackMotion.time_at(times, LiveAttackMotion.windup_index(times, s, i / 18.0, 0.9, 0.0))
			assert_float(t).override_failure_message("%s %d" % [k, i]).is_greater(last)
			last = t
		assert_float(last).is_equal_approx(float(times[s]), 0.001)


## 바람 획: 0.35초 안, 바깥 끝 = 판정 끝(0.95~1.0배) 내내, 시작 각에서 끝 각까지, 앞끝이 다 간 뒤 꼬리부터 지워지고, 타마다 굵어진다.
func test_stroke_sweeps_hit_edge() -> void:
	var s := (load("res://data/vfx/element/waki_wind.tres") as BossElementSet).cone
	assert_float(s.life() - s.start_age()).is_less_equal(0.35)
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	var last_w := 0.0
	var last_reach := 0.0
	for d in _combo():
		var fx := ElementStrokeFx.cone(parent, s, Vector2.ZERO, Vector2.DOWN, d.radius, d.angle_degrees, float(d.sweep_side), 3)
		assert_int(fx.size()).is_equal(1)
		assert_float(fx[0].width).is_greater(last_w * 1.15)
		last_w = fx[0].width
		var half := deg_to_rad(d.angle_degrees) * 0.5
		var tip := fx[0].point(1.0)
		if d.angle_degrees <= s.lead_deg:  # 셋째 (좁고 멀리): 몸 앞에서 맞는 끝까지 터져 나감
			assert_float(fx[0].point(0.0).length()).is_less(d.radius * 0.1)
			assert_float(fx[0].width).is_equal_approx(d.radius * s.lead_width, 0.5)
			assert_float(tip.length()).is_equal_approx(d.radius, 0.5)
			assert_float(absf(Vector2.DOWN.angle_to(tip))).is_less(half)
		else:  # 첫째·둘째: 바깥 끝을 따라 시작 각 → 끝 각
			for i in 11:
				var at := fx[0].point(i / 10.0)
				assert_float((at.length() + fx[0].width * s.grow * 0.5) / d.radius).is_between(0.95, 1.001)
				assert_float(Vector2.DOWN.angle_to(at)).is_equal_approx(float(d.sweep_side) * lerpf(-half, half, i / 10.0), 0.01)
		assert_float(d.radius).is_greater(last_reach * 1.15)  # 타마다 굵고 멀리
		last_reach = d.radius
		fx[0]._t = s.start_age()
		assert_float(fx[0].tail()).is_equal(0.0)
		fx[0]._t = s.draw_on
		assert_float(fx[0].tip()).is_equal_approx(1.0, 0.001)
		assert_float(fx[0].tail()).is_less(0.2)  # 부채 끝에서 끝까지 한 번은 다 보임
		fx[0]._t = s.life()
		assert_float(fx[0].tail()).is_equal_approx(1.0, 0.001)


## 모여드는 바람: 예고 끝까지 하나씩, 마지막 줄도 치기 전에 마르고, 예고가 끊기면 남은 줄은 안 나온다.
func test_gather_runs_through_windup() -> void:
	var el := load("res://data/vfx/element/waki_wind.tres") as BossElementSet
	assert_bool(el.gather_through).is_true()
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	var lines := ElementStrokeFx.ring(parent, el.gather, Vector2.ZERO, Vector2.DOWN, 190.0, 45.0, 3)
	var a := EnemyAttack.new(_combo()[0])
	a.state = EnemyAttack.State.WINDUP
	a._windup_total = 0.9
	a._timer = 0.9
	BossElementFx.spread(lines, a)
	assert_float(lines[0].delay).is_equal(0.0)
	assert_float(lines[-1].delay).is_greater(0.4)
	assert_float(lines[-1].delay + el.gather.life()).is_less_equal(0.901)
	assert_bool(lines[-1].called_off()).is_false()
	a.state = EnemyAttack.State.READY
	assert_bool(lines[-1].called_off()).is_true()


## 획은 하나: 부채바람 세 자락엔 칼끝 띠도, 친 뒤 바닥 소용돌이도 없다 (다른 기술은 그대로).
func test_only_one_stroke() -> void:
	var c: Dictionary = (load(BladeTrailFx.PATH) as BladeTrailData).enemies["waegun_commander"]
	var t: EnemyBladeTrail = auto_free(EnemyBladeTrail.new())
	t.skip_anims = c["skip_anims"]
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	for d in _combo():
		assert_bool(t.skips(d)).is_true()
		assert_bool(BossElementFx.no_mark(fx, d)).is_true()
	var other := EnemyAttackData.new()
	other.kind = EnemyAttackData.Kind.SLAM
	assert_bool(t.skips(other)).is_false()
	assert_bool(BossElementFx.no_mark(fx, other)).is_false()
