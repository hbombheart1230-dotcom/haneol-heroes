extends GdUnitTestSuite
## 호위 이어받기 (BossEscortHeir, 33): 지옥에서 호위가 쓰러지면 이미 나와 있는 다른 정예·중장 하나가 잇는다. 새로 부르지 않는다.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]

## 호위 말고는 한 줄 공격을 가진 적장을 안 부르는 전장: 앞 물결에서 남은 적장이 있을 때만 잇는다.
const NOBODY := ["noryang_1598", "chochungdo2_garden"]

var sp: EnemySpawner
var player: Player
var now := 100.0
var b: Enemy
var e: Enemy  # 진짜 호위
var near: Enemy
var d: BossEscortData


func before_test() -> void:
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	BossEscort.counts = {}
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).attack:
			(c as Enemy).attack.cancel()  # 시작한 예고를 끝내 둔다 (남은 예고가 노드를 남긴다: test_pocket_guard와 같음)
		c.free()
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _spawn(data: EnemyData, at: Vector2, mode: int) -> Enemy:
	var x := sp.spawn_at(data, at)
	x.set_physics_process(false)
	x.difficulty_mode = mode
	x.target = player
	if x.attack:
		x.attack.cancel()
		x.attack.hold_left = 0.0
	return x


## 만주 대장 + 호위 + 다른 정예 하나 (가까움).
func _fight(mode: int) -> void:
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	sp.elite_data = st.elite
	sp.difficulty_mode = mode
	b = _spawn(BossModePick.apply(st.boss), Vector2.ZERO, mode)
	d = BossEscort.data_of(b)
	b.set_meta(BossEscort.CAME, true)
	e = _spawn(load("res://data/enemies/%s.tres" % d.id), Vector2(-200, 60), mode)
	e.set_meta(BossFrenzyRoar.SUMMONED, true)
	var other := "jurchen_bow_captain" if d.id == &"elite_warrior" else "elite_warrior"
	near = _spawn(load("res://data/enemies/%s.tres" % other), Vector2(180, 100), mode)


func _pass(secs: float) -> void:
	for i in ceili(secs / 0.1):
		now += 0.1
		BossEscort.tick(b, sp)


func _fell() -> void:
	e.health.current = 0


## 쓰러진 뒤 heir_after초는 아무도 없고, 그 뒤 곁의 적장이 잇는다. 적은 늘지 않는다.
func test_another_leader_takes_over() -> void:
	_fight(2)
	_pass(0.3)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(e)
	assert_bool(BossEscort.is_escort(near)).is_false()
	var n := sp.get_child_count()
	_fell()
	_pass(d.heir_after - 0.2)
	assert_object(BossEscortHeir.holder(sp, d)).is_null()
	_pass(0.5)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(near)
	assert_bool(BossEscort.is_escort(near)).is_true()
	assert_bool(near.has_meta(BossEscortWalk.BESIDE)).is_true()
	assert_int(sp.get_child_count()).is_equal(n)
	assert_int(int(BossEscort.counts.get("heir", 0))).is_equal(1)
	assert_object(BossEscort.find(sp, d)).is_null()  # 광폭이 진짜 호위를 다시 부르는 셈(BossFrameCalls.mid_offset)은 그대로


## 보통·어려움은 잇지 않는다. 호위가 온 적이 없어도 잇지 않는다.
func test_only_on_hell_and_only_after_the_escort() -> void:
	for mode in 2:
		_fight(mode)
		_pass(0.3)
		_fell()
		_pass(4.0)
		assert_object(BossEscortHeir.holder(sp, d)).override_failure_message("난이도 %d" % mode).is_null()
		for x: Enemy in [b, e, near]:
			x.free()
	_fight(2)
	e.free()
	_pass(4.0)
	assert_object(BossEscortHeir.holder(sp, d)).is_null()


## 그로기(영웅의 보상) 동안은 고르지 않는다.
func test_nobody_steps_in_during_groggy() -> void:
	_fight(2)
	_pass(0.3)
	_fell()
	b.set_meta(BossBreak.UNTIL, now + 3.0)
	_pass(2.8)
	assert_object(BossEscortHeir.holder(sp, d)).is_null()
	_pass(0.6)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(near)


## 이어받은 적은 heir_rest초 뒤부터, 호위와 같은 한 줄(예고 1초, 폭 100 아래)로 대장의 빈틈을 메운다.
func test_the_heir_covers_the_gap_with_one_line() -> void:
	_fight(2)
	_pass(0.3)
	_fell()
	_pass(d.heir_after + 0.2)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(near)
	var s: Dictionary = b.get_meta(BossEscort.STATE)
	assert_float(float(s["cover_at"])).is_greater_equal(now + d.heir_rest - 0.3)
	assert_float(float(s["over_at"])).is_greater_equal(now + d.heir_rest - 0.3)
	s["open"] = now + 5.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 9.0
	near.attack.hold_left = 0.0
	_pass(d.heir_rest - 0.4)
	assert_int(near.attack.state).is_equal(EnemyAttack.State.READY)
	_pass(0.6)
	assert_int(near.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_bool(near.attack.data.has_meta(BossEscort.MINE)).is_true()
	assert_float(near.attack.data.windup).is_equal(d.windup)
	assert_float(near.attack.data.width).is_less_equal(d.max_width)
	assert_object(near.attack.data.follow_up).is_null()


## 이어받는 순간 서서 무기를 치켜든다 (있던 외침 동작). 그동안 걷지도 치지도 않고, 끝나면 대장 곁으로 걷는다. 공격하던 적은 끝낸 뒤에 잇는다.
func test_the_heir_raises_its_weapon_first() -> void:
	_fight(2)
	near.free()
	near = _spawn(load("res://data/enemies/waegun_elite.tres"), Vector2(180, 100), 2)
	assert_bool(near.data.sprite_sheet.has_anim(BossEscortHeir.SHOW)).is_true()
	_pass(0.3)
	_fell()
	near.attack.state = EnemyAttack.State.RECOVER
	_pass(d.heir_after + 0.5)
	assert_object(BossEscortHeir.holder(sp, d)).is_null()
	near.attack.state = EnemyAttack.State.READY
	near.attack._chained = true  # 이어 치는 두 타 사이
	_pass(0.3)
	assert_object(BossEscortHeir.holder(sp, d)).is_null()
	near.attack._chained = false
	_pass(0.1)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(near)
	assert_bool(BossEscortHeir.showing(near)).is_true()
	assert_vector(BossEscortWalk.velocity_of(near)).is_equal(Vector2.ZERO)
	assert_float(near.attack.hold_left).is_greater_equal(d.heir_rest)
	assert_float(d.heir_show).is_less_equal(d.heir_rest)
	_pass(d.heir_show + 0.1)
	assert_bool(BossEscortHeir.showing(near)).is_false()
	assert_vector(BossEscortWalk.velocity_of(near)).is_not_equal(Vector2.INF)  # 치켜든 뒤 곁으로 걷는다


## 진짜 호위가 다시 오면 자리를 돌려준다.
func test_the_real_escort_takes_its_place_back() -> void:
	_fight(2)
	_pass(0.3)
	_fell()
	_pass(d.heir_after + 0.3)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(near)
	var again := _spawn(load("res://data/enemies/%s.tres" % d.id), Vector2(-200, 60), 2)
	again.set_meta(BossFrenzyRoar.SUMMONED, true)
	_pass(0.2)
	assert_object(BossEscortHeir.holder(sp, d)).is_same(again)
	assert_bool(near.has_meta(BossEscortHeir.HEIR)).is_false()
	assert_bool(BossEscort.is_escort(near)).is_false()


## 대장이 부르는 정예·중장 가운데 호위 말고도 이을 적이 하나는 있고 (둘만 없다: NOBODY), 그 한 타는 작은 공격 몫을 넘지 않는다.
func test_every_stage_has_someone_to_take_over() -> void:
	for id: String in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		sp.elite_data = st.elite
		sp.difficulty_mode = 2
		sp.set_waves(st.waves)
		var dd: BossEscortData = BossModePick.apply(st.boss).boss_feel.frame.calls.escort
		var pool: Array[EnemyData] = BossFrenzyRoar.mid_pool(sp)
		pool.append(st.elite)
		var ok := PackedStringArray()
		for data in pool:
			if data == null or data.id == dd.id:
				continue
			var x := _spawn(data, Vector2(200, 0), 2)
			x.set_meta(BossEscortHeir.HEIR, true)
			var src := BossEscort.strike_of(x, dd)
			if src:
				ok.append(String(data.id))
				assert_bool(BossEscort.controls(src)).is_false()
				assert_object(src.path_walls).is_null()
				assert_object(src.spawn_on_strike).is_null()
				assert_float(src.width).is_less_equal(100.0)
				if src.kind != EnemyAttackData.Kind.SHOOT:
					assert_int(x.attack.hit_damage.call(src, player)).override_failure_message("%s %s" % [id, data.id]).is_less_equal(ceili(player.health.max * 0.2))
			x.free()
		print("[heir] %s 호위 %s 이을 적 %s" % [id, dd.id, ", ".join(ok)])
		assert_bool(ok.is_empty()).override_failure_message("%s: 이을 적 %s" % [id, ok]).is_equal(id in NOBODY)
