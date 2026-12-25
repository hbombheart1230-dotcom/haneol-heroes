extends GdUnitTestSuite
## 화폭 넓게 = 가장자리가 안으로 접힌다 (32, CanvasFold): 접힌 폭의 적만 한 번 더 맞고 반경 절반까지만 쓸려 온다.
## 대장은 안 끌리고, 영웅 둘레로는 들이지 않고, 0장은 아무것도 없다.

const SA := preload("res://data/heroes/shin_saimdang.tres")
const R := 300.0

var _p: Player
var _all: Array = []


func _ctx() -> SkillContext:
	_p = Player.new()
	_p.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	_p.add_child(h)
	add_child(auto_free(_p))
	var c := SkillContext.new()
	c.player = _p
	c.world = self
	c.hit_stop_enabled = false
	_all = []
	c.enemy_source = func() -> Array: return _all
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	c.fx = fx
	return c


func _foe(path: String, at: Vector2) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load(path)
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.health.max = 99999
	e.health.current = 99999
	_all.append(e)
	return e


func _soldier(at: Vector2) -> Enemy:
	return _foe("res://data/enemies/waegun_soldier.tres", at)


## 접힘을 끝까지 돌린다.
func _play(n: CanvasFold) -> void:
	n.set_physics_process(false)
	for i in 90:
		n._physics_process(1.0 / 60.0)


func test_no_card_no_fold_and_each_card_folds_deeper_to_half() -> void:
	var c := _ctx()
	var s := _p.hero.kit.charge as CanvasSkill
	assert_object(CanvasFold.start(c, s, Vector2.ZERO, R, 0)).is_null()
	var lands := [1, 2, 3, 4, 9].map(func(k: int) -> float: return CanvasFold.land_of(s, k))
	assert_array(lands).is_equal(Array(s.fold_land) + [s.fold_land[3]])
	assert_float(CanvasFold.land_of(s, 4)).is_equal(0.5)
	for k in 3:
		assert_float(s.fold_land[k + 1]).is_less(s.fold_land[k])
	assert_float(CanvasFold.land_of(s.small_one(1.0), 4)).is_equal(1.0)  # 겹화폭의 작은 화폭은 안 접힌다
	var n: CanvasFold = auto_free(CanvasFold.start(c, s, Vector2.ZERO, R, 4))
	assert_bool(SkillArtLayer.lowers(n)).is_true()


func test_swept_foes_are_hit_once_and_stop_near_half() -> void:
	var c := _ctx()
	_p.global_position = Vector2(0, 2000)
	var s := _p.hero.kit.charge as CanvasSkill
	var far := _soldier(Vector2(280, 40))
	var mid := _soldier(Vector2(-190, 0))
	var core := _soldier(Vector2(0, 90))
	var boss := _foe("res://data/enemies/boss_general.tres", Vector2(0, -250))
	var hits := {}
	for e: Enemy in _all:
		hits[e] = 0
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[e] += 1)
	_play(auto_free(CanvasFold.start(c, s, Vector2.ZERO, R, 4)))
	assert_array([hits[far], hits[mid], hits[core], hits[boss]]).is_equal([1, 1, 0, 1])
	assert_float(far.global_position.x).is_between(R * 0.5, R * 0.68)
	assert_float(mid.global_position.x).is_between(-R * 0.68, -R * 0.5 + 1.0)
	assert_float(far.global_position.x).is_greater(absf(mid.global_position.x))  # 앞뒤 차례가 남는다
	assert_vector(core.global_position).is_equal(Vector2(0, 90))
	assert_vector(boss.global_position).is_equal(Vector2(0, -250))
	assert_float(far._stun_left).is_greater(0.3)


## 영웅이 접히는 길에 서 있어도 (끌어서 조준) 적이 몸에 붙지 않는다.
func test_never_dragged_onto_the_hero() -> void:
	var c := _ctx()
	_p.global_position = Vector2(150, 0)
	var s := _p.hero.kit.charge as CanvasSkill
	var a := _soldier(Vector2(295, 0))
	var near := _soldier(Vector2(230, 0))
	_play(auto_free(CanvasFold.start(c, s, Vector2.ZERO, R, 4)))
	assert_float(a.global_position.distance_to(_p.global_position)).is_greater_equal(s.fold_clear - 1.0)
	assert_float(near.global_position.x).is_equal_approx(230.0, 1.0)
	assert_float(CanvasFold.clear_share(Vector2(50, 0), Vector2(50, 0), Vector2.ZERO, 100.0)).is_equal(1.0)  # 멀어지는 쪽은 막지 않는다


## 접힐 적은 마지막 타에 밖으로 밀지 않는다. 안쪽 적은 예전처럼 밀린다. 0장이면 아무도 '접힐 적'이 아니다.
func test_only_the_margin_is_under_the_paper() -> void:
	assert_bool(CanvasFold.under(Vector2(200, 0), R, 0.5)).is_true()
	assert_bool(CanvasFold.under(Vector2(100, 0), R, 0.5)).is_false()
	assert_bool(CanvasFold.under(Vector2(0, -299), R, 1.0)).is_false()
