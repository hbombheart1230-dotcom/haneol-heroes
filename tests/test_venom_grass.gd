extends PilsalWindowRig
## 독풀 (VenomGrass, 죽림공 광폭 "독풀 돋우기" 27): 싹은 안 다치고, 다 자라면 닳고, 베면 사라지고, 대장 쪽 길은 비어 있고, 필살이 시작되면 걷힌다.

const MANTIS := "res://data/enemies/chochungdo2_mantis.tres"


func _lay(b: Enemy, mode: int = 0) -> VenomGrass:
	b.difficulty_mode = mode
	b.global_position = Vector2(0, -160)
	var a := BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	var f := SlipField.lay(b, a.debuff, Vector2.ZERO, Vector2.DOWN, a.radius, a.radius) as VenomGrass
	f.set_physics_process(false)
	return f


func _spot(f: VenomGrass) -> Vector2:
	return f.global_position + Vector2(f.tufts[0].x, f.tufts[0].y)


func test_sprouts_are_safe_then_the_grass_hurts() -> void:
	var b := _open(load(MANTIS), false, false)
	var f := _lay(b)
	player.global_position = _spot(f)
	var hp := player.health.current
	while f._t < f.tufts[0].z + f.data.sprout - 0.05:
		f._physics_process(DT)
	assert_int(player.health.current).is_equal(hp)
	for i in 12:
		f._physics_process(DT)
	assert_int(player.health.current).is_less(hp)
	assert_bool(player.hinder.slipping()).is_false()
	hp = player.health.current
	for i in 20:
		f._physics_process(DT)
	assert_int(player.health.current).is_equal(hp)  # 0.5초마다 한 번만
	f.free()
	_drop()


func test_a_swing_mows_the_front_and_a_skill_mows_around() -> void:
	var b := _open(load(MANTIS), false, false)
	var f := _lay(b)
	for i in 60:
		f._physics_process(DT)
	player.global_position = _spot(f)
	var all := f.standing()
	assert_int(f.mow(Vector2.DOWN)).is_greater(1)
	assert_bool(f.covers(player.global_position)).is_false()
	var after := f.standing()
	assert_int(after).is_less(all)
	assert_int(f.mow(Vector2.ZERO)).is_greater(0)
	assert_int(f.standing()).is_less(after)
	assert_int(f.standing()).is_greater(0)
	f.free()
	_drop()


## 대장 쪽 길은 늘 비어 있고, 포기 수는 셰이더 칸을 안 넘는다.
func test_the_way_to_the_boss_is_open() -> void:
	var b := _open(load(MANTIS), false, false)
	for mode in 3:
		var f := _lay(b, mode)
		for i in 70:
			f._physics_process(DT)
		assert_int(f.tufts.size()).is_less_equal(VenomGrass.MAX)
		assert_int(f.tufts.size()).is_greater(25)
		for y in range(0, 280, 20):
			assert_bool(f.covers(Vector2(0, -y))).override_failure_message("난이도 %d y %d" % [mode, y]).is_false()
		assert_bool(f.covers(f.nearest_safe(_spot(f)))).is_false()
		f.free()
	_drop()


func test_clears_for_the_pilsal() -> void:
	var b := _open(load(MANTIS), false, false)
	BossBigBeat.of(b).state = BossBigBeat.State.WAIT
	var f := _lay(b)
	f._physics_process(DT)
	assert_float(f.left).is_greater(1.5)
	BossBigBeat.of(b).state = BossBigBeat.State.FIGHT
	f._physics_process(DT)
	assert_float(f.left).is_less_equal(SlipField.DRY * 0.5)
	assert_bool(f.covers(_spot(f))).is_false()
	f.free()
	_drop()


func test_difficulty_and_the_hell_overlap() -> void:
	var s := (load(MANTIS) as EnemyData).boss_feel.frenzy_skill
	for mode in 3:
		var a := BossDebuff.fit_chain(s.attack_for(mode), mode)
		assert_float(a.windup).is_greater_equal(0.9)
		assert_object(a.follow_up).is_equal(a.debuff.hell_follow if mode == 2 else null)
	var d := s.attack.debuff
	assert_float(BossDebuffData.at(d.seconds, 0)).is_less_equal(2.5)
	assert_float(BossDebuffData.at(d.hurt_frac, 0)).is_less(BossDebuffData.at(d.hurt_frac, 1))
	assert_str(d.word).is_equal("풀을 베어라!")


func test_the_frenzy_skill_lays_the_grass() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()
	var b := _open(load(MANTIS), false, false)
	BossBigBeat.of(b).clock.pending = false
	_hurt_to(b, 0.5)
	for i in 1200:
		_step(b)
		BossBigBeat.of(b).clock.pending = false
		if BossDebuff.floor_of(b):
			break
	assert_object(BossDebuff.floor_of(b) as VenomGrass).is_not_null()
	_drop()
	FrenzyRoll.override = null
	BossSim.reset_globals()


## 그림 (33): 잎은 포기 수만큼의 MultiMesh 하나, 뒤 포기부터, 그물은 나눠 쓴다. 시뮬에는 없다.
func test_the_leaves_are_one_draw_and_share_a_mesh() -> void:
	var b := _open(load(MANTIS), false, false)
	var pal := b.data.boss_feel.frenzy_skill.attack.debuff.palette
	var tufts: Array[Vector4] = [Vector4(0, 40, 0, -1), Vector4(10, -60, 0, -1), Vector4(-30, 5, 0, -1)]
	var n: MultiMeshInstance2D = auto_free(VenomTuftArt.blades(tufts, pal.material(VenomGrass.SHADER), 300.0))
	assert_int(n.multimesh.instance_count).is_equal(3)
	assert_object(n.multimesh.mesh).is_same(VenomTuftArt.mesh())
	assert_array(VenomTuftArt.back_to_front(tufts)).is_equal([1, 2, 0])  # 화면 없는 시험에서는 MultiMesh 자리를 되읽을 수 없다
	var host: Node2D = auto_free(Node2D.new())
	assert_bool(VenomTuftArt.warm(host, VenomGrass.SHADER)).is_true()
	assert_bool(VenomTuftArt.warm(host, SoilWake.SHADER)).is_false()
	_drop()


## 대장이 예고하는 동안만 풀이 가라앉는다 (붉은 테가 묻히지 않게).
func test_the_grass_hushes_while_the_boss_warns() -> void:
	var b := _open(load(MANTIS), false, false)
	var g: VenomGrass = auto_free(VenomGrass.new())
	g.boss = b
	var was := b.attack.state
	b.attack.state = EnemyAttack.State.WINDUP
	assert_float(g.hushed(0.0, VenomGrass.HUSH)).is_equal(1.0)
	b.attack.state = EnemyAttack.State.READY
	assert_float(g.hushed(1.0, VenomGrass.HUSH)).is_equal(0.0)
	b.attack.state = was
	_drop()


## 신호를 이름 있는 함수로 잇고, 사라질 때 다 끊는다: 거듭 깔아도 안 쌓인다 (검토 12-24).
func test_signals_are_let_go_when_the_grass_is_gone() -> void:
	var b := _open(load(MANTIS), false, false)
	var aa := AutoAttack.new()
	aa.name = "AutoAttack"
	aa.player = player
	player.add_child(aa)
	aa.set_physics_process(false)
	var c := SkillCaster.new()
	c.name = "SkillCaster"
	c.player = player
	player.add_child(c)
	c.set_physics_process(false)
	var all := [aa.melee_swung, aa.ranged_windup, c.skill_cast]
	var before := all.map(func(s: Signal) -> int: return s.get_connections().size())
	for n in 3:
		var f := _lay(b)
		for i in all.size():
			assert_int((all[i] as Signal).get_connections().size()).is_equal(int(before[i]) + 1)
		for i in 60:
			f._physics_process(DT)
		player.global_position = _spot(f)
		var was := f.standing()
		aa.melee_swung.emit(Vector2.DOWN, 0)
		assert_int(f.standing()).is_less(was)
		was = f.standing()
		c.skill_cast.emit(SkillCaster.Slot.CHARGE, 0)
		assert_int(f.standing()).is_less(was)
		f.free()
		for i in all.size():
			assert_int((all[i] as Signal).get_connections().size()).is_equal(int(before[i]))
	aa.melee_swung.emit(Vector2.DOWN, 0)
	_drop()
	aa.free()
	c.free()
