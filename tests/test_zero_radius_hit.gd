extends GdUnitTestSuite
## 반지름 0인 내려치기(SLAM) = 본 공격은 아무도 안 치고 바닥 표시(BossMark)만 친다 (37, '왜 맞는지 모르게 맞는다').
## 자료를 훑는다: 새 기술이 들어와도 가만히 선 영웅이 표시 밖이면 안 맞고, 안이면 같은 피해로 맞는지 본다.

const K := EnemyAttackData.Kind
const BOSS := "res://data/enemies/waegun_commander.tres"
const ANY := "res://data/enemies/draw/hansan/powder_jars.tres"

static var _all: Array[EnemyAttackData] = []


func after_test() -> void:
	BossSim.reset_globals()


func test_no_attack_has_an_empty_shape_that_hurts() -> void:
	var bad := PackedStringArray()
	for d in _attacks():
		if d.marks and (d.marks.radius <= 0.0 if d.marks.shape == BossMarkData.Shape.CIRCLE else d.marks.band_width <= 0.0):  # 표시도 0이면 한가운데만 맞는다
			bad.append(_name(d) + " 표시")
		match d.kind:
			K.SHOCKWAVE:
				if d.radius <= 0.0 or d.ring_inner >= d.radius:
					bad.append(_name(d))
			K.CONE:
				if d.radius <= 0.0 or d.angle_degrees <= 0.0:
					bad.append(_name(d))
			K.CHARGE, K.PULL, K.THRUST:
				if d.length <= 0.0 or d.width <= 0.0:
					bad.append(_name(d))
			K.SLAM:
				if d.radius <= 0.0 and d.damage > 0 and d.marks == null:  # 아무도 못 치는 기술
					bad.append(_name(d))
	assert_array(Array(bad)).is_empty()


## 가만히 선 영웅: 본 공격은 (필살 사슬처럼 피해가 몫으로 바뀌어도) 안 맞고, 표시 안일 때만 맞는다.
func test_still_hero_is_hit_only_inside_a_mark() -> void:
	var list := _attacks().filter(func(d: EnemyAttackData) -> bool: return d.kind == K.SLAM and d.radius <= 0.0)
	assert_int(list.size()).is_greater(30)
	var outside := 0
	for d: EnemyAttackData in list:
		var r := _begin(d)
		var p: Player = r[1]
		var marks: Array[BossMark] = r[3]
		var inside := marks.any(func(m: BossMark) -> bool: return m.contains(p.global_position))
		outside += int(not inside)
		_check_main(r, d)
		_fire(r)
		assert_bool(p.health.current < p.health.max).override_failure_message("%s: 표시 안 %s" % [_name(d), inside]).is_equal(inside)
		_end(r)
	assert_int(outside).is_greater(10)


func test_hero_standing_in_a_mark_is_hit_for_the_same_damage() -> void:
	var tried := 0
	for d in _attacks():
		if d.kind != K.SLAM or d.radius > 0.0 or d.marks == null or d.damage <= 0:
			continue
		var r := _begin(d)
		var p: Player = r[1]
		var marks: Array[BossMark] = r[3]
		assert_int(marks.size()).override_failure_message("%s: 표시가 안 깔림" % _name(d)).is_greater(0)
		if not marks.is_empty():
			p.global_position = marks[0].global_position
			_check_main(r, d)
			_fire(r)
			assert_int(p.health.max - p.health.current).override_failure_message(_name(d)).is_equal(20)
			tried += 1
		_end(r)
	assert_int(tried).is_greater(10)


## 아무것도 없는 자리에서 내달아도 회피 보상이 없다.
func test_dashing_from_nothing_is_no_evade() -> void:
	var r := _begin(load("res://data/enemies/draw/gwanggaeto_mid/one_stone.tres"))
	var a: EnemyAttack = (r[0] as Enemy).attack
	var p: Player = r[1]
	assert_bool(a._was_inside).is_false()
	p._dash_time_left = 0.2
	assert_bool(p.is_dashing()).is_true()
	a._check_escape(p)
	assert_int(a.strike(p)).is_equal(EnemyAttack.Result.MISSED)
	assert_bool(a._evaded).is_false()
	_end(r)


## 반지름이 있으면 예전 그대로 (테 위까지 맞음).
func test_a_real_circle_still_hits() -> void:
	var d := EnemyAttackData.new()
	d.kind = K.SLAM
	d.radius = 80.0
	var a := EnemyAttack.new(d)
	a.target_point = Vector2(100, 0)
	assert_bool(a.contains(Vector2(100, 0))).is_true()
	assert_bool(a.contains(Vector2(180, 0))).is_true()
	assert_bool(a.contains(Vector2(181, 0))).is_false()


func _begin(d: EnemyAttackData) -> Array:
	var r := DrawRig.make(self, BOSS, ANY, 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.data = d
	e.attack.hit_damage = func(_d: EnemyAttackData, _p: Player) -> int: return 20  # 필살 사슬처럼 적힌 피해 0도 몫으로
	if d.marks and d.marks.place == BossMarkData.Place.STUCK:
		StuckBlade.plant(e, p.global_position + Vector2(150, 0), Vector2.RIGHT, r[2])
	elif d.marks and d.marks.place == BossMarkData.Place.PATH:
		e.set_meta(MidAnswers.LINE, [p.global_position + Vector2(300, -100), p.global_position + Vector2(300, 100)])
	assert_bool(e.attack.begin_windup(e.global_position, p)).is_true()
	r.append(BossMark.spawn(e))
	return r


func _check_main(r: Array, d: EnemyAttackData) -> void:
	var p: Player = r[1]
	assert_int((r[0] as Enemy).attack.strike(p)).override_failure_message("%s: 본 공격이 맞음" % _name(d)).is_equal(EnemyAttack.Result.MISSED)
	assert_int(p.health.current).is_equal(p.health.max)


## 표시를 터뜨린다. 한 박자 늦게 터지는 것(strike_delay, 도토리 벼락)도 지금 터뜨려 본다.
func _fire(r: Array) -> void:
	BossMark.fire(r[0])
	for m: BossMark in r[3]:
		if not m.struck:
			m._strike()
		for i in 120:  # 통나무 띠는 굴러서 몸을 지날 때 맞는다 (LogRollMark)
			if not m.struck:
				m._physics_process(1.0 / 60.0)


func _end(r: Array) -> void:
	(r[0] as Enemy).attack.cancel()
	(r[2] as Node).free()
	(r[1] as Node).free()


static func _name(d: EnemyAttackData) -> String:
	return "%s %s" % [d.resource_path.trim_prefix("res://data/enemies/"), d.draw_name]


static func _attacks() -> Array[EnemyAttackData]:
	if _all.is_empty():
		var seen := {}
		_scan("res://data/enemies", seen)
	return _all


static func _scan(dir: String, seen: Dictionary) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres"):
			_walk(load(dir + "/" + f), seen)
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir + "/" + sub, seen)


static func _walk(v: Variant, seen: Dictionary) -> void:
	if v is Array:
		for x: Variant in v:
			_walk(x, seen)
	if not (v is Resource) or seen.has(v) or v is Texture or v is Script or v is AudioStream or v is Material:
		return
	seen[v] = true
	if v is EnemyAttackData:
		_all.append(v)
	for q in (v as Resource).get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and q["type"] in [TYPE_OBJECT, TYPE_ARRAY]:
			_walk((v as Resource).get(q["name"]), seen)
