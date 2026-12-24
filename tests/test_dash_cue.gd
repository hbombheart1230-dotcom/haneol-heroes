extends PilsalWindowRig
## 내달아라 화살촉 (DashCue)과 와키 사슬의 던지는 거리 (29, 읽힘 판 12-24).

const WAKI := "res://data/enemies/waegun_commander.tres"
const FROG := "res://data/enemies/cc_frog.tres"
const GAL := "res://data/enemies/jurchen_chieftain.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func _chain(b: Enemy) -> EnemyAttackData:
	for d in b.attack.patterns:
		if d.debuff and d.debuff.kind == BossDebuffData.Kind.TETHER:
			return d
	return null


## 화살촉 수: 내닫기로 푸는 넷만, 소다는 남은 겹만큼. 두드리기·제 화살촉이 있는 것은 없다.
func test_only_dash_escapes_get_the_arrow() -> void:
	assert_int(DashCue.count(BossTether.new())).is_equal(1)
	assert_int(DashCue.count(BossFling.new())).is_equal(1)
	assert_int(DashCue.count(BossGrab.new())).is_equal(1)
	var f := BossFuse.new()
	assert_int(DashCue.count(f)).is_equal(2)
	f.loops = 1
	assert_int(DashCue.count(f)).is_equal(1)
	assert_int(DashCue.count(BossSwallow.new())).is_equal(0)
	assert_int(DashCue.count(BossDragRun.new())).is_equal(0)
	assert_int(DashCue.count(BossCage.new())).is_equal(0)


func test_it_points_away_or_where_the_thumb_pushes() -> void:
	var r := BossTether.new()
	assert_vector(DashCue.way(r, Vector2.ZERO, Vector2(0, 200), Vector2.ZERO)).is_equal(Vector2.DOWN)
	assert_vector(DashCue.way(r, Vector2.ZERO, Vector2(0, 200), Vector2.LEFT)).is_equal(Vector2.LEFT)
	var f := BossFling.new()
	f.way = Vector2.RIGHT
	assert_vector(DashCue.way(f, Vector2.ZERO, Vector2(0, 200), Vector2.ZERO)).is_equal(Vector2.LEFT)
	var g := BossGrab.new()
	g.way = Vector2.RIGHT
	assert_vector(DashCue.way(g, Vector2.ZERO, Vector2(0, 200), Vector2.ZERO)).is_equal(Vector2.DOWN)  # 들려 있을 땐 대장 반대
	g.thrown = true
	assert_vector(DashCue.way(g, Vector2.ZERO, Vector2(0, 200), Vector2.ZERO)).is_equal(Vector2.LEFT)


## 가리키는 뜻이 참인지: 이 넷은 정말 어느 쪽으로 내달아도 풀린다 (심지는 두 번).
func test_any_direction_really_frees() -> void:
	for path: String in [WAKI, FROG, GAL, SODA]:
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var b := _open(load(path), false, false)
			var d: EnemyAttackData = _chain(b)
			var s := b.data.boss_feel.frenzy_skill
			if d == null:
				d = BossDebuff.fit_chain(s.trade_in if s.trade_in else s.attack, 0)
			player.cc_guard = CcGuard.new()
			player.global_position = b.global_position + Vector2(0, 260)
			b.attack.data = d
			b.attack.state = EnemyAttack.State.RECOVER
			assert_bool(BossDebuff.land(b, d, player)).override_failure_message(path).is_true()
			for n in DashCue.count(BossDebuff.of(b)):
				now += 0.3
				BossDebuff.tick(b)
				PlayerDash.cut(player)
				assert_bool(player.request_dash(dir)).is_true()
				now += DT
				BossDebuff.tick(b)
			assert_object(BossDebuff.of(b)).override_failure_message("%s %s" % [path, dir]).is_null()
			assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
			PlayerDash.cut(player)
			player._skill_invuln = 0.0
			player.dash.charges = player.dash.max_charges
			_drop()


## 사슬은 멀 때만: 가까우면 다른 수로 바꾸고, 제 거리면 그대로, 어떤 경우에도 멈춰 서지 않는다.
func test_no_chain_in_the_face() -> void:
	for last in [-1, 0, 5, 6]:
		var b := _open(load(WAKI), false, false)
		var chain := _chain(b)
		b.attack.last_kind = last
		b.attack.data = chain
		player.global_position = b.global_position + Vector2(0, chain.min_range + 40.0)
		assert_bool(BossDebuff.too_near(b, chain)).is_false()
		assert_bool(BossDebuff.defers(b)).is_false()
		assert_object(b.attack.data).is_same(chain)
		player.global_position = b.global_position + Vector2(0, 110)
		assert_bool(BossDebuff.defers(b)).is_true()
		assert_object(b.attack.data.debuff).is_null()
		assert_bool(BossDebuff.defers(b)).is_false()  # 다음 틱엔 바뀐 수가 나간다
		_drop()


func test_a_locked_chain_is_left_alone() -> void:
	var b := _open(load(WAKI), false, false)
	var chain := _chain(b)
	b.attack.data = chain
	b.attack.set_meta(BossBigBeat.LOCK, chain)
	player.global_position = b.global_position + Vector2(0, 110)
	BossDebuff.defers(b)
	assert_object(b.attack.data).is_same(chain)
	b.attack.remove_meta(BossBigBeat.LOCK)
