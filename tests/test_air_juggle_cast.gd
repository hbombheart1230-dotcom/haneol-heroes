extends GdUnitTestSuite
## 띄워서 패기 실제 기술 (광개토): 뇌진격은 마지막 박에 끌려 모인 잡몹을 약 70 띄우고 (정예는 안 뜸, 기절만),
## 정복자의 일격은 둘레 잡몹을 약 120. 끄면 안 뜸.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


var last_list: Array = []
## 띄운 순간 받은 가장 큰 넉백 (적 인스턴스 id → 벡터), _cast가 프레임마다 적는다.
var kicks := {}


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
			if AirJuggle.flying(e) and e.knockback.length() > (kicks.get(e.get_instance_id(), Vector2.ZERO) as Vector2).length():
				kicks[e.get_instance_id()] = e.knockback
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


## 띄울 때 벌리기 (12-16 main): 끌려 모인 잡몹 둘이 띄워지는 순간 서로 다른 바깥 쪽으로 약 spread_px만큼 (넉백) —
## 손으로 굴린 물리의 자리는 기계마다 달라 (CI 56 vs 로컬) 거리 대신 받은 넉백의 크기·방향을 본다.
func test_quake_spreads_lifted_trash() -> void:
	var soldiers := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_soldier.tres"]  # 셋째 자리는 뇌진격 반경 밖
	kicks.clear()
	await _cast(SkillCaster.Slot.TAP, soldiers, 60)
	assert_int(kicks.size()).is_equal(2)
	var want := AirJuggle.data().spread_px * (last_list[0] as Enemy).knockback_damping
	var angles: Array = []
	for v: Vector2 in kicks.values():
		assert_float(v.length()).is_greater(want * 0.8)
		angles.append(v.angle())
	angles.sort()
	for k in angles.size() - 1:
		assert_float(angles[k + 1] - angles[k]).is_greater(deg_to_rad(30.0))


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

