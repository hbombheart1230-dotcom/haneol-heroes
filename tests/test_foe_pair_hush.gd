extends GdUnitTestSuite
## 협공 동안 다른 적이 쉬는 범위 (FoePairHush, 메인 12-26).


const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SHIELD := 1

var player: Player
var sp: EnemySpawner
var pairs: FoePairs
var _at := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 9999
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	pairs = FoePairs.attach(sp)
	pairs.set_physics_process(false)


func after_test() -> void:
	FoePairHush._lines_at = -INF
	FoeHunt.stop()
	BossSim.reset_globals()


func _foe(id: String, at: Vector2, mode: int) -> Enemy:
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _set_up(mode: int) -> void:
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	pairs.herder = null
	pairs.waiter = null
	pairs.done = 0
	pairs.broken = 0
	pairs.delayed = 0
	pairs.dazed = []
	pairs._text_wave = -99
	pairs.only = SHIELD
	player.global_position = Vector2.ZERO
	pairs.pair(_foe("jurchen_elite", Vector2(140, -300), mode), _foe("jurchen_bow_captain", Vector2(-40, -380), mode))


func _open(from: int, flank: int) -> void:
	pairs.data = pairs.data.duplicate()
	pairs.data.open_from = from
	pairs.data.flank_from = flank
	EnemyAttack.clock = func() -> float: return _at


## 먼저 치는 적의 예고를 세우고 left초 남긴다.
func _tell(left: float) -> void:
	pairs.herder.global_position = Vector2(0, -200)
	pairs.waiter.global_position = Vector2(0, -300)
	pairs.herder.attack.state = EnemyAttack.State.WINDUP
	pairs.herder.attack.data = pairs.data.ambush
	pairs.herder.attack.aim_origin = pairs.herder.global_position
	pairs.herder.attack.aim_dir = Vector2.DOWN
	pairs.herder.attack._timer = left


func _ready_grunt(at: Vector2, mode: int) -> Enemy:
	var g := _foe("waegun_soldier", at, mode)
	g.attack._cooldown = 0.0
	return g


func _held(g: Enemy) -> bool:
	g.attack.hold_left = 0.0
	FoePairHush.tick(pairs)
	return g.attack.hold_left > 0.0


## 기본 자료 (아직 안 켬)는 예전 그대로: 치기 한참 앞에도 모두 쉰다.
func test_everyone_rests_when_not_opened() -> void:
	_set_up(1)
	_open(3, 3)
	var g := _ready_grunt(Vector2(150, 0), 1)
	_tell(0.9)
	assert_bool(_held(g)).is_true()
	assert_bool(FoePairHush.lines_held()).is_false()


## 어려움: 치기 0.5초 앞부터만 쉰다. 길 위의 졸병은 언제나 쉰다. 대형은 예고 내내 새 겨눔이 없다.
func test_rest_only_around_the_strike() -> void:
	_set_up(1)
	_open(1, 2)
	var side := _ready_grunt(Vector2(150, 0), 1)
	var way := _ready_grunt(Vector2(0, -90), 1)
	_tell(0.9)
	assert_bool(_held(side)).override_failure_message("옆의 졸병은 제 차례대로").is_false()
	assert_bool(_held(way)).override_failure_message("길 위의 졸병은 쉰다").is_true()
	assert_bool(FoePairHush.lines_held()).is_true()
	assert_bool(GruntSquads.standing(_at)).is_false()
	_tell(0.4)
	assert_bool(_held(side)).is_true()
	assert_bool(GruntSquads.standing(_at)).is_true()


## 지옥: 그 창에서도 길 밖의 한 무리는 친다. 길 위에 선 무리는 쉰다.
func test_one_squad_off_the_way_keeps_hitting() -> void:
	_set_up(2)
	_open(1, 2)
	GruntSquads.clear()
	var g := _ready_grunt(Vector2(150, 0), 2)
	var sd: GruntSquadData = GruntSquadData.get_default().duplicate()
	GruntSquads.report(g.get_instance_id(), sd, _at, Vector2.ZERO, PackedVector2Array(), g.global_position, 0.0, 0)
	GruntSquads.squad_of(g.get_instance_id()).inside = true
	_tell(0.4)
	assert_bool(_held(g)).is_false()
	g.global_position = Vector2(0, -90)
	assert_bool(_held(g)).is_true()
	GruntSquads.clear()


## 다른 적장의 큰 예고는 어느 난이도에서도 끝까지 쉰다.
func test_other_commanders_rest_all_through() -> void:
	_set_up(2)
	_open(1, 2)
	var c := _foe("waegun_captain", Vector2(200, 100), 2)
	_tell(0.9)
	assert_bool(_held(c)).is_true()
