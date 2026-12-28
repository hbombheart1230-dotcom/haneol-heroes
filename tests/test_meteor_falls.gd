extends CardsV4Rig
## 유성의 작은 별 (32, 사용자 12-26 "천천히 떨어지는 것"): 거듭 별·유성우가 본 별과 같은 빠르기로, 닿는 때는 그대로.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const CARDS := {&"meteor_dmg": 4, &"major_shower": 1}

var _fx: FxLayer


func _cast() -> MeteorSkill:
	var s := _build(SJ, CARDS).hero.kit.dash as MeteorSkill
	_fx = auto_free(FxLayer.new())
	add_child(_fx)
	ctx.fx = _fx
	ctx.skill = s
	s.cast(ctx, 0.0)
	return s


func _falls() -> MeteorFalls:
	for n in _fx.get_children():
		if n is MeteorFalls and not n.is_queued_for_deletion():
			n.set_physics_process(false)
			return n
	return null


func _drops() -> Array:
	return _fx._fx.filter(func(f: Dictionary) -> bool: return f["kind"] == "fall")


static func _speed(r: Dictionary) -> float:
	return (r["a"] as Vector2).distance_to(r["b"]) / float(r["dur"])


## 옛 판과 같은 닿는 때: 거듭 별 = delay + 타 간격 × 타, 유성우 = delay + 시차 × 차례.
func _old_lands(s: MeteorSkill) -> Array:
	var out := []
	for b in range(s.tremor_beats, s.beats):
		out.append(s.delay + s.beat_interval * b)
	for i in s.extra_stars:
		out.append(s.delay + s.extra_stagger * (i + 1))
	out.sort()
	return out


func test_small_stars_fall_as_fast_and_land_when_they_did() -> void:
	var s := _cast()
	var want := _old_lands(s)
	assert_int(s.extra_stars).is_greater(0)
	assert_int(want.size()).is_greater(s.extra_stars)  # 거듭 별도 있다
	var seen := _drops()
	assert_int(seen.size()).is_equal(1)  # 누른 순간에는 본 별만: 하늘에 멈춰 선 별 없음
	var main_speed := _speed(seen[0])
	var falls := _falls()
	var lands := []
	for i in ceili(2.0 / DT):
		falls._physics_process(DT)
		for r: Dictionary in _drops():
			if r in seen:
				continue
			seen.append(r)
			assert_float(_speed(r)).is_greater_equal(main_speed * 0.9)
			assert_float(float(r["dur"])).is_between(0.2, 0.3)  # 하늘에서 보일 만큼, 떠내려오지는 않게 (36)
			assert_float((r["color"] as Color).get_luminance()).is_less((r["base_color"] as Color).get_luminance())  # 스며 나오기도 출발 때부터
			lands.append(falls._t + float(r["dur"]))
		if falls.is_queued_for_deletion():
			break
	lands.sort()
	assert_int(lands.size()).is_equal(want.size())
	for i in want.size():
		assert_float(lands[i]).is_equal_approx(want[i], 0.001)
	assert_bool(falls.is_queued_for_deletion()).is_true()


func test_leaving_the_zone_drops_the_stars_not_yet_falling() -> void:
	_cast()
	var falls := _falls()
	falls._physics_process(DT)
	var caster: SkillCaster = auto_free(SkillCaster.new())
	caster.player = player
	add_child(caster)
	caster.set_physics_process(false)
	caster.cancel_runs()
	assert_bool(falls.is_queued_for_deletion()).is_true()
	assert_array(falls.waiting).is_empty()
	assert_int(_drops().size()).is_equal(1)


func test_a_fallen_hero_drops_the_stars_not_yet_falling() -> void:
	_cast()
	var falls := _falls()
	player.health = player.get_node("Health")
	player.health.current = 0
	assert_bool(player.is_dead()).is_true()
	falls._physics_process(DT)
	assert_array(falls.waiting).is_empty()
	assert_int(_drops().size()).is_equal(1)


## 36: 복사처럼 안 보이게 크기와 떨어지는 초가 저마다 다르고, 닿은 자리의 작은 터짐이 떨어진 별과 같은 크기 몫이다. 본 별의 터짐보다 작다.
func test_small_stars_differ_and_match_their_burst() -> void:
	var s := _cast()
	var sizes := {}
	var falls := _falls()
	for w: Vector4 in falls.waiting:
		var to := Vector2(w.x, w.y)
		assert_float(MeteorFalls.size_k(to)).is_between(0.8, 1.21)
		sizes[snappedf(MeteorFalls.size_k(to), 0.01)] = true
		assert_float(s.again_burst * MeteorFalls.size_k(to)).is_less(s.radius_base * 0.75)
	assert_int(sizes.size()).is_greater(1)
