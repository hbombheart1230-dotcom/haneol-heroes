extends GdUnitTestSuite
## 화폭 넓게 = 가장자리에서 먹이 안으로 감긴다 (32, CanvasSwirl): 가장자리의 적만 한 번 더 맞고 반경 절반까지만 쓸려 온다.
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


## 감기는 것을 끝까지 돌린다.
func _play(n: CanvasSwirl) -> void:
	n.set_physics_process(false)
	for i in 90:
		n._physics_process(1.0 / 60.0)


func test_no_card_no_swirl_and_each_card_reaches_deeper_to_half() -> void:
	var c := _ctx()
	var s := _p.hero.kit.charge as CanvasSkill
	assert_object(CanvasSwirl.start(c, s, Vector2.ZERO, R, 0)).is_null()
	var lands := [1, 2, 3, 4, 9].map(func(k: int) -> float: return CanvasSwirl.land_of(s, k))
	assert_array(lands).is_equal(Array(s.curl_land) + [s.curl_land[3]])
	assert_float(CanvasSwirl.land_of(s, 4)).is_between(0.5, 0.6)
	for k in 3:
		assert_float(s.curl_land[k + 1]).is_less(s.curl_land[k])
	assert_float(CanvasSwirl.land_of(s.small_one(1.0), 4)).is_equal(1.0)  # 겹화폭의 작은 화폭은 안 감긴다
	var n: CanvasSwirl = auto_free(CanvasSwirl.start(c, s, Vector2.ZERO, R, 4))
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
	_play(auto_free(CanvasSwirl.start(c, s, Vector2.ZERO, R, 4)))
	assert_array([hits[far], hits[mid], hits[core], hits[boss]]).is_equal([1, 1, 0, 1])
	var stop := R * CanvasSwirl.land_of(s, 4)
	assert_float(far.global_position.length()).is_between(stop - R * 0.05, 280.0 - 40.0)
	assert_float(mid.global_position.length()).is_between(stop - R * 0.05, 190.0)
	assert_vector(core.global_position).is_equal(Vector2(0, 90))
	assert_vector(boss.global_position).is_equal(Vector2(0, -250))
	assert_float(far._stun_left).is_greater(0.3)


## 영웅이 먹이 감기는 길에 서 있어도 (끌어서 조준) 적이 몸에 붙지 않는다.
func test_never_dragged_onto_the_hero() -> void:
	var c := _ctx()
	_p.global_position = Vector2(150, 0)
	var s := _p.hero.kit.charge as CanvasSkill
	var a := _soldier(Vector2(295, 0))
	var near := _soldier(Vector2(230, 0))
	_play(auto_free(CanvasSwirl.start(c, s, Vector2.ZERO, R, 4)))
	assert_float(a.global_position.distance_to(_p.global_position)).is_greater_equal(s.curl_clear - 1.0)
	assert_float(near.global_position.x).is_equal_approx(230.0, 1.0)
	assert_float(CanvasSwirl.clear_share(Vector2(50, 0), Vector2(50, 0), Vector2.ZERO, 100.0)).is_equal(1.0)  # 멀어지는 쪽은 막지 않는다


func test_only_the_margin_is_swept() -> void:
	assert_bool(CanvasSwirl.under(Vector2(200, 0), R, 0.5)).is_true()
	assert_bool(CanvasSwirl.under(Vector2(100, 0), R, 0.5)).is_false()
	assert_bool(CanvasSwirl.under(Vector2(0, -299), R, 1.0)).is_false()


## 붙박이 물체 (깃발·방패·필살 답 물체, 밀림 배율 0)는 맞기만 하고 제자리에 선다.
func test_fixed_props_stay_where_they_stand() -> void:
	var c := _ctx()
	_p.global_position = Vector2(0, 2000)
	var flag := _soldier(Vector2(260, 0))
	flag.data = flag.data.duplicate()
	flag.data.knockback_scale = 0.0
	assert_bool(CanvasSwirl.draggable(flag)).is_false()
	_play(auto_free(CanvasSwirl.start(c, _p.hero.kit.charge as CanvasSkill, Vector2.ZERO, R, 4)))
	assert_vector(flag.global_position).is_equal(Vector2(260, 0))
	assert_int(flag.health.current).is_less(99999)


## 영웅이 길을 막다 비켜도 적이 한 틱에 건너뛰지 않고, 도중에 풀린 적이 있어도 멀쩡하다.
func test_no_jump_when_the_hero_steps_aside_and_freed_foes_are_safe() -> void:
	var c := _ctx()
	_p.global_position = Vector2(150, 0)
	var s := _p.hero.kit.charge as CanvasSkill
	var a := _soldier(Vector2(290, 0))
	var gone := _soldier(Vector2(-290, 0))
	var n: CanvasSwirl = auto_free(CanvasSwirl.start(c, s, Vector2.ZERO, R, 4))
	n.set_physics_process(false)
	var most := R * (1.0 - n.land) / s.curl_secs * 3.0 / 60.0
	var last := a.global_position
	for i in 90:
		n._physics_process(1.0 / 60.0)
		assert_float(a.global_position.distance_to(last)).is_less_equal(most + 0.5)
		last = a.global_position
		if i == int((n.wait + 0.1) * 60.0):
			_all.erase(gone)
			gone.free()
		if i == int((n.wait + 0.2) * 60.0):
			_p.global_position = Vector2(0, 2000)
	assert_float(a.global_position.length()).is_less(280.0)  # 비킨 뒤에는 마저 끌려 온다


## 진짜로 펼친다: 0장은 휘감기가 없고 모두 밖으로 밀린다. 넓게면 가장자리 졸병만 밀지 않고, 안쪽 졸병과 대장은 전처럼 밀린다.
func test_cast_keeps_the_old_push_except_for_the_swept_margin() -> void:
	var c := _ctx()
	var s := _p.hero.kit.charge as CanvasSkill
	_soldier(Vector2(255, 0))
	_soldier(Vector2(0, 60))
	_foe("res://data/enemies/boss_general.tres", Vector2(0, -250))
	for cards: int in [0, 4]:
		s.vfx_level = SkillRows.pack(1, cards, 0) if cards > 0 else 0
		s.cast(c, 1.0)
		var swirls := get_children().filter(func(n: Node) -> bool: return n is CanvasSwirl)
		var rakes := get_children().filter(func(n: Node) -> bool: return n is WaveRake)
		assert_int(swirls.size()).is_equal(1 if cards > 0 else 0)
		assert_int(rakes.size()).is_equal(1)
		var pushed: Array = (rakes[0] as WaveRake)._push.map(func(p: PackedFloat32Array) -> bool: return p[p.size() - 1] > 0.0)
		assert_array(pushed).is_equal([cards == 0, true, true])
		for n: Node in get_children():
			if n is CanvasSwirl or n is WaveRake or n is CanvasBranches or n is DamageZone:
				n.free()


## 벽은 뚫지 않고, 적의 충돌 설정은 그대로 돌아온다.
func test_walls_stop_the_pull() -> void:
	var c := _ctx()
	_p.global_position = Vector2(0, 2000)
	var a := _soldier(Vector2(290, 0))
	var mask := a.collision_mask
	var wall: StaticBody2D = auto_free(StaticBody2D.new())
	wall.collision_layer = 16
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(20, 600)
	shape.shape = box
	wall.add_child(shape)
	add_child(wall)
	wall.global_position = Vector2(230, 0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_play(auto_free(CanvasSwirl.start(c, _p.hero.kit.charge as CanvasSkill, Vector2.ZERO, R, 4)))
	assert_float(a.global_position.x).is_greater(240.0)
	assert_int(a.collision_mask).is_equal(mask)
