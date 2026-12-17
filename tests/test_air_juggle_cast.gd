extends GdUnitTestSuite
## 띄워서 패기 실제 기술 (광개토): 뇌진격은 마지막 박에 끌려 모인 잡몹을 약 70 띄우고 (정예는 안 뜸, 기절만),
## 정복자의 일격은 둘레 잡몹을 약 120. 끄면 안 뜸.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


var last_list: Array = []
## 뜬 동안 영웅에게서 멀어진 가장 큰 거리 (뜬 순간 거리 대비, 적 인스턴스 id → px), _cast가 프레임마다 적는다.
var travel := {}
var _starts := {}


func after_test() -> void:
	AirJuggle.data().enabled = true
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
			if AirJuggle.flying(e):
				var id := e.get_instance_id()
				var d := e.global_position.distance_to((e.target as Node2D).global_position)
				if not _starts.has(id):
					_starts[id] = d
				travel[id] = maxf(float(travel.get(id, 0.0)), d - float(_starts[id]))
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


## 곧장 위 (12-17 사용자 '띄우기는 또 애들 날아가 버린다 위로 뜨는게 아냐'): 끌려 오던 잡몹 둘이 뇌진격 마지막 박에 뜨면
## 공중에서 영웅에게서 멀어지지 않는다 (넉백·벌리기 없음, AirJuggleData.air_drift 0 — 영웅 쪽 끌림만 남음). 20.10은 벌리기 넉백으로 바깥 50px.
func test_quake_lifts_straight_up() -> void:
	var soldiers := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_soldier.tres"]  # 셋째 자리는 뇌진격 반경 밖
	travel.clear()
	_starts.clear()
	await _cast(SkillCaster.Slot.TAP, soldiers, 90)
	assert_int(travel.size()).is_equal(2)
	for v: float in travel.values():
		assert_float(v).is_less(4.0)
