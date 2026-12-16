extends GdUnitTestSuite
## 띄워서 패기 실제 기술 (광개토): 뇌진격은 마지막 박에 끌려 모인 잡몹을 약 70 띄우고 (정예는 안 뜸, 기절만),
## 정복자의 일격은 둘레 잡몹을 약 120. 끄면 안 뜸.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


var last_list: Array = []


func after_test() -> void:
	AirJuggle.data().enabled = true
	AirJuggle.data().spread_px = 50.0
	BossSim.reset_globals()


func _cast(slot: SkillCaster.Slot, paths: Array, frames: int) -> Array:
	BossSim.reset_globals()
	var hero := load("res://data/heroes/gwanggaeto.tres") as HeroData
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(auto_free(p))
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var list: Array = []
	var i := 0
	for path: String in paths:
		var d := (load(path) as EnemyData).duplicate() as EnemyData
		d.max_hp = 100000
		d.move_speed = 0.0
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = d
		e.target = p
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = Vector2(90 + 40 * i, -40 + 40 * i)
		list.append(e)
		i += 1
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list
	add_child(auto_free(caster))
	caster.set_physics_process(false)
	caster.cast(slot, 1.0, 1.0)
	last_list = list
	var peaks := []
	for e in list:
		peaks.append(0.0)
	for f in frames:
		caster.tick(DT, f * DT)
		for n in get_children():
			if n is WaveRake and not n.is_queued_for_deletion():
				(n as WaveRake)._physics_process(DT)  # 박자 맞음 (BeatHits)은 WaveRake가 친다
		for k in list.size():
			var e: Enemy = list[k]
			e._physics_process(DT)
			peaks[k] = maxf(peaks[k], AirJuggle.height(e))
	return peaks


func test_quake_launches_trash_not_elite() -> void:
	var peaks := await _cast(SkillCaster.Slot.TAP, ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_heavy.tres",
		"res://data/enemies/waegun_elite.tres"], 90)
	assert_float(peaks[0]).is_equal_approx(70.0, 6.0)
	assert_float(peaks[1]).is_equal_approx(35.0, 5.0)  # 무거운 잡몹 반
	assert_float(peaks[2]).is_equal(0.0)


func test_conqueror_launches_high() -> void:
	var peaks := await _cast(SkillCaster.Slot.COUNTER, ["res://data/enemies/waegun_soldier.tres"], 120)
	assert_float(peaks[0]).is_equal_approx(120.0, 8.0)


func test_switch_off_no_launch() -> void:
	AirJuggle.data().enabled = false
	var peaks := await _cast(SkillCaster.Slot.TAP, ["res://data/enemies/waegun_soldier.tres"], 90)
	assert_float(peaks[0]).is_equal(0.0)


## 띄울 때 벌리기 (12-16 main): 끌려 한 점에 모인 잡몹 셋이 띄워지며 바깥 부채로 갈라진다 — 벌리기 끈 것보다 서로 멀다.
func test_quake_spreads_lifted_trash() -> void:
	var soldiers := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_soldier.tres"]
	AirJuggle.data().spread_px = 0.0
	await _cast(SkillCaster.Slot.TAP, soldiers, 60)
	var tight := _min_gap(last_list)
	AirJuggle.data().spread_px = 50.0
	await _cast(SkillCaster.Slot.TAP, soldiers, 60)
	assert_float(_min_gap(last_list)).is_greater(tight + 15.0)


func test_spread_dirs_fan_no_elite() -> void:
	var list: Array = []
	for i in 5:
		var d := (load("res://data/enemies/waegun_elite.tres" if i == 4 else "res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = d
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = Vector2(60, 2 * i)  # 오른쪽 한 점 근처
		list.append(e)
	var dirs := AirJuggle.spread_dirs(list, Vector2.ZERO)
	assert_int(dirs.size()).is_equal(4)  # 정예 빼고
	assert_bool(dirs.has((list[4] as Enemy).get_instance_id())).is_false()
	var angles: Array = []
	for v: Vector2 in dirs.values():
		assert_float(absf(v.angle())).is_less_equal(PI * 0.5 + 0.01)  # 영웅 쪽으로는 안 밂
		angles.append(v.angle())
	angles.sort()
	for k in angles.size() - 1:
		assert_float(angles[k + 1] - angles[k]).is_equal_approx(deg_to_rad(45.0), 0.01)


func _min_gap(list: Array) -> float:
	var best := INF
	for i in list.size():
		for j in range(i + 1, list.size()):
			best = minf(best, (list[i] as Enemy).global_position.distance_to((list[j] as Enemy).global_position))
	return best
