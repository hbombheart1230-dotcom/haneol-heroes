extends GdUnitTestSuite
## 이름대로 보이는 대장 기술 (39): 소다 올가미 = 밧줄 하나, 오이당 긴 혀 = 입에서 나온 혀, 묵포공 꼬리 = 등 뒤에서 영웅 앞을 지나는 획. 판정·시간은 그대로.

const Rig := preload("res://tests/boss_check_windows_rig.gd")
const FROG := preload("res://data/enemies/cc_frog.tres")
const SODA := preload("res://data/enemies/tsushima_pirate_chief.tres")
const MUKPO := preload("res://data/enemies/mukpodo_squirrel.tres")
const DT := 1.0 / 60.0

var rig: Rig
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Feedback.instance = _was
	Rig.teardown()


func _ready_to_hit(b: Enemy, d: EnemyAttackData, serial: int) -> void:
	b.set_process(false)
	b.set_physics_process(false)
	b.target = rig.player
	b.attack.data = d
	b.attack.state = EnemyAttack.State.WINDUP
	b.attack.windup_serial = serial
	b.attack.late_hold = 0.0
	b.attack._holding = false
	b.attack._chain_hit = false
	b.attack.aim_dir = Vector2.DOWN
	b.attack.aim_origin = b.global_position
	b.attack.target_point = rig.player.global_position
	b.attack._windup_total = d.windup
	b.attack._timer = 0.0001


func _soda_throw() -> EnemyAttackData:
	for a: EnemyAttackData in SODA.patterns:
		if a.move_name == "올가미 던지기":
			return a
	return null


## 혀 하나가 치는 순간 예고 띠의 끝에 닿고, 되감기며 영웅에 붙어 끄는 내내 따라오다가, 다 끌면 입으로 돌아가 사라진다.
func test_the_long_tongue_holds_the_pulled_hero() -> void:
	var d := FROG.boss_feel.frenzy_pull if FROG.boss_feel and FROG.boss_feel.frenzy_pull else load("res://data/enemies/frenzy/chochungdo_tongue_pull.tres") as EnemyAttackData
	var b := rig.boss(FROG)
	rig.player.global_position = b.global_position + Vector2(0, 380)
	_ready_to_hit(b, d, 41)
	var v := TongueLashFx.stand(b)
	assert_object(v).is_not_null()
	v.set_process(false)
	v._process(DT)
	assert_float(v._tongue.tip.distance_to(b.global_position + Vector2(0, d.length))).is_less(6.0)
	b.attack.last_hit = true
	assert_bool(BossElementFx.burst(b, d, b.data.attack_fx)).is_true()  # 이끼 띠는 안 나온다
	for i in 10:
		rig.player.global_position += Vector2(0, -20)
		v._process(DT)
		if i * DT > d.pull_time * TongueLashFx.SNATCH:
			assert_float(v._tongue.tip.distance_to(rig.player.global_position + TongueLashFx.CHEST)).is_less(1.0)
	for i in 60:
		if not v.is_queued_for_deletion():
			v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()


## 빗나가도 띠 끝까지 뻗었다 돌아온다. 띠 밖으로는 안 나간다.
func test_a_missed_tongue_reaches_the_end_of_its_lane() -> void:
	var d := load("res://data/enemies/frenzy/chochungdo_tongue_pull.tres") as EnemyAttackData
	var b := rig.boss(FROG)
	rig.player.global_position = b.global_position + Vector2(300, 200)
	_ready_to_hit(b, d, 42)
	var v := TongueLashFx.stand(b)
	v.set_process(false)
	b.attack.last_hit = false
	assert_bool(TongueLashFx.strike(b, d)).is_true()
	assert_vector(v._tongue.tip).is_equal_approx(b.global_position + Vector2(0, d.length), Vector2.ONE)


## 소다 올가미: 띠(THRUST)로 던지지만 묶는 기술이다. 고리는 띠 위 띠 폭만큼, 정말 묶였을 때만 감긴다.
func test_soda_throws_a_rope_along_the_lane_and_binds() -> void:
	var d := _soda_throw()
	assert_object(d).is_not_null()
	for bound: bool in [true, false]:
		var b := rig.boss(SODA)
		rig.player.global_position = b.global_position + Vector2(0, 300)
		_ready_to_hit(b, d, 50 + int(bound))
		var v := LassoSnareFx.stand(b)
		assert_object(v).is_not_null()
		v.set_process(false)
		assert_bool(v.line).is_true()
		assert_bool(v.drag).is_false()
		assert_float(v.radius).is_equal(d.width * 0.5)
		v._process(DT)
		if bound:
			assert_bool(rig.player.cc_guard.root(b, d.root_time, 0.0)).is_true()
		b.attack.last_hit = bound
		assert_bool(BossElementFx.burst(b, d, b.data.attack_fx)).is_true()
		v._process(v.data.cinch + 0.01)
		assert_int(v.phase).is_equal(LassoSnareFx.Phase.HOLD if bound else LassoSnareFx.Phase.REEL)
		rig.player.cc_guard.free_root()
		v.free()


## 꼬리: 획은 등 뒤에서 시작해 길 한가운데에서 영웅 앞을 지난다 (뒤집혀 맞는 순간 절반이 몸 뒤에 숨던 것).
func test_the_tail_stroke_passes_in_front_of_the_hero() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var d: EnemyAttackData = null
	for a: EnemyAttackData in load("res://data/enemies/draw/mukpo_pool.tres").skills:
		if a.resource_name == "tail_swipe":
			d = a
	var b := rig.boss(MUKPO)
	_ready_to_hit(b, d, 60)
	assert_bool(BossHitFx.strike(b, d, load("res://data/vfx/enemy/mukpo_fx.tres"))).is_true()
	var fx: BladeCutFx = null
	for c in fb.fx.get_children():
		if c is BladeCutFx:
			fx = c
	assert_object(fx).is_not_null()
	fx.set_process(false)
	var mid := fx.at(0.5, 0.0).rotated(fx.rotation)
	assert_float(mid.normalized().dot(Vector2.DOWN)).is_greater(0.99)
	assert_float(fx.at(0.0, 0.0).rotated(fx.rotation).normalized().dot(Vector2.UP)).is_greater(0.99)


## 휜 배는 늘 영웅이 선 띠 쪽: 입이 옆으로 비켜나 있어도 혀가 바깥으로 불룩하지 않다.
func test_the_tongue_bows_toward_the_lane() -> void:
	var d := load("res://data/enemies/frenzy/chochungdo_tongue_pull.tres") as EnemyAttackData
	for off: float in [-70.0, 70.0]:
		var b := rig.boss(FROG)
		rig.player.global_position = b.global_position + Vector2(0, 240)
		_ready_to_hit(b, d, 43 + int(off > 0.0))
		var v := TongueLashFx.stand(b)
		v.set_process(false)
		v._mouth = Vector2(off, -320)
		v._head.rig = null  # 자료의 입 자리로
		v._process(DT)
		var way := v._tongue.tip - v._tongue.mouth
		assert_float((way.orthogonal() * v._tongue.hook).x * off).is_less(0.0)
		v.free()
