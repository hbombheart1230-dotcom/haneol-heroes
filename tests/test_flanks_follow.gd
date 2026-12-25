extends GdUnitTestSuite
## 따라 도는 줄(AttackTrack)의 양옆 띠는 가운데와 함께 돌고 함께 굳는다 (12-25, 오시와케 긴 창). 치는 자리도 그림 자리와 같다.

const DT := 1.0 / 60.0

var _p: Player
var _e: Enemy
var _marks: Array[BossMark]


func before_test() -> void:
	EnemyAttack.active_windups = 0


func after_test() -> void:
	for m: Variant in _marks:
		if is_instance_valid(m):
			(m as BossMark).free()
	_marks = []
	BossSim.reset_globals()


## 줄 공격 전부 (이어치기·읽는 수·뽑기까지).
func _lines(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var all: Array = [d.attack]
	all.append_array(d.patterns)
	for ph in d.phases:
		all.append_array(ph.patterns)
	if d.boss_feel:
		all.append(d.boss_feel.smarts_follow)
		if d.boss_feel.extra_phase:
			all.append_array(d.boss_feel.extra_phase.patterns)
		if d.boss_feel.draw_pool:
			all.append_array(d.boss_feel.draw_pool.skills)
	for a: EnemyAttackData in all:
		var x := a
		while x and not out.has(x):
			out.append(x)
			x = x.follow_up
	return out


func _lay(d: EnemyData, lane: EnemyAttackData) -> void:
	_p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	_p.add_child(h)
	add_child(_p)
	_p.set_physics_process(false)
	_p.global_position = Vector2(0, 250)
	_e = preload("res://scenes/enemy.tscn").instantiate()
	_e.data = d
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	add_child(sp)
	sp.set_physics_process(false)
	sp.add_child(_e)
	_e.set_physics_process(false)
	_e.target = _p
	_e.global_position = Vector2.ZERO
	_e.attack.data = lane
	assert_bool(_e.attack.begin_windup(Vector2.ZERO, _p)).is_true()
	_marks = BossMark.spawn(_e)
	for m in _marks:
		m.set_physics_process(false)


func _step(walk: Vector2) -> void:
	_p.global_position += walk * DT
	_e.attack.tick(DT, _e.global_position, _p)
	for m in _marks:
		m._physics_process(DT)


## 두 띠가 줄 바로 옆에 붙어 나란한가, 줄 위의 점을 덮지 않나.
func _beside() -> bool:
	var a := _e.attack
	for m in _marks:
		var off := m.global_position - a.aim_origin
		if absf(absf(m.dir.dot(a.aim_dir)) - 1.0) > 0.001 \
				or absf(absf(off.dot(a.aim_dir.orthogonal())) - (a.data.width + m.data.band_width) * 0.5 - m.data.flank_gap) > 0.5:
			return false
		for i in 10:
			if m.contains(a.aim_origin + a.aim_dir * a.data.length * (i + 0.5) / 10.0):
				return false
	return true


## 적 자료를 모두 훑는다: 겨눔이 따라 도는 줄에 양옆 띠가 붙으면 늘 함께 간다.
func test_flanks_stay_beside_every_tracked_lane() -> void:
	var names := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d == null or d.boss_feel == null:
			continue
		for lane in _lines(d):
			if lane.track == null or not DodgeCalc.has_flanks(d, lane):
				continue
			_lay(d, lane)
			assert_int(_marks.size()).is_equal(2)
			var from := _e.attack.aim_dir
			while _e.attack.windup_left() > 0.06:
				_step(Vector2(230, 0))
				assert_bool(_beside()).override_failure_message("%s 남은 %.2f" % [f, _e.attack.windup_left()]).is_true()
			assert_float(absf(from.angle_to(_e.attack.aim_dir))).override_failure_message(f).is_greater(0.1)  # 정말 돌았다
			names.append("%s:%s" % [f.get_basename(), lane.resource_scene_unique_id])
			for m in _marks:
				m.free()
			_marks = []
			_e.attack.cancel()
	print("[따라 도는 양옆 띠] ", ", ".join(names))
	assert_int(names.size()).is_greater_equal(1)


func _spear() -> EnemyAttackData:
	for x in _lines(load("res://data/enemies/silla_relief_chief.tres")):
		if x.track and x.length == 460.0:
			return x
	return null


func _to_lock() -> void:
	while not _e.attack.has_meta(AttackTrack.LOCKED):
		_step(Vector2(230, 0))
	_step(Vector2.ZERO)


## 가운데가 굳으면 양옆도 굳는다: 그 뒤 영웅이 걸어도 그대로.
func test_flanks_freeze_with_the_middle() -> void:
	_lay(load("res://data/enemies/silla_relief_chief.tres"), _spear())
	_to_lock()
	var at := _marks[0].global_position
	var dir := _marks[0].dir
	for i in 12:
		_step(Vector2(230, 0))
	assert_vector(_marks[0].global_position).is_equal_approx(at, Vector2.ONE * 0.01)
	assert_vector(_marks[0].dir).is_equal_approx(dir, Vector2.ONE * 0.001)


## 치는 자리 = 그림 자리: 돈 띠 안은 맞고, 처음 깔렸던 자리(돌기 전 띠 안)는 안 맞는다.
func test_the_hit_is_where_the_turned_band_is_drawn() -> void:
	for inside: bool in [true, false]:
		_lay(load("res://data/enemies/silla_relief_chief.tres"), _spear())
		var old: Array = _marks.map(func(m: BossMark) -> Array: return [m.global_position, m.dir])
		_to_lock()
		while _e.attack.windup_left() > DT * 1.5:
			_step(Vector2.ZERO)
		var at := _marks[0].global_position
		if not inside:  # 옛 띠 안이면서 지금은 줄도 두 띠도 아닌 자리
			at = Vector2.INF
			for o: Array in old:
				for i in 400:
					var c: Vector2 = o[0] + (o[1] as Vector2) * (float(i % 20) / 19.0 - 0.5) * _marks[0].band_len() * 0.98 \
							+ (o[1] as Vector2).orthogonal() * (floorf(i / 20.0) / 19.0 - 0.5) * _marks[0].data.band_width * 0.98
					if at == Vector2.INF and not _e.attack.contains(c) and not _marks.any(func(m: BossMark) -> bool: return m.contains(c)):
						at = c
			assert_bool(at != Vector2.INF).is_true()
		_p.global_position = at
		var hp := _p.health.current
		BossMark.fire(_e)
		_e.attack.cancel()
		for i in 15:
			for m in _marks:
				if is_instance_valid(m) and not m.struck:
					m._physics_process(DT)
		assert_bool(_p.health.current < hp).override_failure_message("돈 띠 안" if inside else "옛 자리").is_equal(inside)
		for m: Variant in _marks:
			if is_instance_valid(m):
				(m as BossMark).free()
		_marks = []


## 굳은 자리에서 빠질 길이 하나도 없으면 띠를 거두고, 가운데는 계속 보인다 (지옥에서도).
func test_bands_are_lifted_when_the_locked_lane_leaves_no_way() -> void:
	_lay(load("res://data/enemies/silla_relief_chief.tres"), _spear())
	(_e.get_parent() as EnemySpawner).arena_rect = Rect2(-400, 200, 800, 100)  # 앞뒤는 전장 밖, 옆은 띠
	while not _e.attack.has_meta(AttackTrack.LOCKED):
		_step(Vector2.ZERO)
	for m in _marks:
		assert_bool(m.struck).is_true()
	assert_bool(TellShowData.get_default().floor_visible(_e.attack, 2)).is_true()


## 띠가 영웅 위로 옮겨 오거나 지나간 것은 회피가 아니다.
func test_a_band_passing_over_a_walking_hero_is_no_evade() -> void:
	_lay(load("res://data/enemies/silla_relief_chief.tres"), _spear())
	_to_lock()
	for m in _marks:
		assert_bool(m._evaded).is_false()
		assert_bool(m._was_inside).is_equal(m.contains(_p.global_position))
