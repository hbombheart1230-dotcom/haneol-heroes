extends PilsalWindowRig
## 36: 갈다합 도끼는 맞는 틀에 한 번에 (StrikeSnap.draw), 오시와케 징 둘째 물결은 조금 더 머문다 (rest), 방패 우리는 맞는 틀에 박힌다 (BossCageView).

const GALDA := "res://data/enemies/jurchen_chieftain.tres"
const OSHI := "res://data/enemies/silla_relief_chief.tres"


func _boss_with(path: String, kind: int, r: float) -> Enemy:
	var b := _open(load(path), false, false)
	for ph: Array in [b.data.patterns, b.data.phases.map(func(x: BossPhaseData) -> Array: return x.patterns).reduce(func(a: Array, c: Array) -> Array: return a + c, [])]:
		for d: EnemyAttackData in ph:
			var q := d
			while q:
				if q.kind == kind and q.radius == r:
					b.attack.data = q
					return b
				q = q.follow_up
	return b


func test_the_axe_is_whole_on_the_hit_frame() -> void:
	var b := _boss_with(GALDA, EnemyAttackData.Kind.SLAM, 135.0)
	var d := b.attack.data
	assert_bool(StrikeLeadData.snaps(b, d)).override_failure_message(StrikeLeadData.key(b, d)).is_true()
	assert_bool(StrikeLead.fits(b, d)).is_false()  # 미리 긋지 않는다
	b.attack.state = EnemyAttack.State.WINDUP
	assert_bool(SlamBeat.breathes(b)).is_true()  # 숨은 쉰다
	assert_bool(GroundHitData.get_default().kinds.has(StrikeLeadData.data().snap_floor)).is_true()


func test_full_art_starts_solid_and_keeps_its_time() -> void:
	var v := SkillVfxData.new()
	v.decal_fade_in = 0.02
	var it := {"data": v, "t": 0.0, "life": 0.85}
	StrikeSnap.full(it, 0.05)
	assert_float(StrikeLead.since(it)).is_equal(0.0)
	assert_float(StrikeLead.left(it, 0.0)).is_equal(1.0)
	it["t"] = 0.02 + 0.05
	assert_float(StrikeLead.left(it, 0.0)).is_equal(1.0)  # 머무는 동안은 안 마른다
	it["t"] = 0.02 + 0.05 + 0.85
	assert_float(StrikeLead.left(it, 0.0)).is_equal_approx(0.0, 0.001)


func test_only_the_second_gong_wave_lingers() -> void:
	var b := _boss_with(OSHI, EnemyAttackData.Kind.SHOCKWAVE, 545.0)
	assert_float(StrikeLeadData.linger_of(b, b.attack.data)).is_equal_approx(0.15, 0.001)
	assert_int(StrikeLeadData.data().linger.size()).is_equal(2)


## 방패 우리: 뒤쪽 방패는 치기 전에 떨어지기 시작해 맞는 틀에 박혀 있고, 앞쪽은 5틀 안에. 예고 동안 앞쪽(예고 원 위)은 안 그린다.
func test_shields_are_down_on_the_hit_frame() -> void:
	var v := _cage_view()
	assert_bool(v._led).is_true()
	assert_float(v._t).is_less_equal(BossCageView.DROP + 0.001)
	var b := v.boss.get_ref() as Enemy
	var plan := v.cage
	b.attack.state = EnemyAttack.State.RECOVER
	player.cc_guard = CcGuard.new()
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	assert_float(v.cage.gap).is_equal_approx(plan.gap, 0.001)  # 미리 떨군 자리 = 진짜 자리
	assert_float(v._t).is_equal(BossCageView.DROP)
	for i in v.cage.angles.size():
		var w := v._fall_of(i)
		if sin(v.cage.angles[i]) > 0.0:
			assert_float(w.x).is_greater_equal(BossCageView.DROP - 0.001)
			assert_float(w.x + w.y).is_less(BossCageView.DROP + 8.0 / 60.0)
		else:
			assert_float(w.x + w.y).is_less_equal(BossCageView.DROP + 0.001)


func test_a_miss_topples_what_fell_and_holds_nobody() -> void:
	var v := _cage_view()
	var b := v.boss.get_ref() as Enemy
	b.attack.state = EnemyAttack.State.RECOVER
	BossDebuff.on_result(b, false)
	assert_bool(BossDebuff.held(player)).is_false()
	assert_float(v._gone).is_greater_equal(0.0)
	for i in v.cage.angles.size():
		assert_bool(v._fell[i] != -1.0).is_true()
	for i in 60:
		v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()


func _cage_view() -> BossCageView:
	var b := _open(load(OSHI), false, false)
	b.attack.data = b.data.boss_feel.frenzy_skill.attack
	b.global_position = Vector2.ZERO
	player.global_position = Vector2(0, 300)
	b.attack.target_point = player.global_position
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack._windup_total = b.attack.data.windup
	b.attack._timer = 0.5
	var v := BossCageView.make(b)
	b.set_meta(BossDebuff.VIEW, v)
	v.set_process(false)
	v._process(DT)
	assert_bool(v._led).is_false()  # 아직
	b.attack._timer = BossCageView.DROP - 0.005
	v._process(DT)
	return v


## 화면(Feedback)이 없는 판(시뮬)에서도 도끼가 친다.
func test_the_axe_lands_without_a_screen() -> void:
	var b := _boss_with(GALDA, EnemyAttackData.Kind.SLAM, 135.0)
	var was := Feedback.instance
	Feedback.instance = null
	StrikeSnap.draw(b, b.attack.data)
	Feedback.instance = was
	assert_array(StrikeLead.layers() if was else []).is_not_null()
