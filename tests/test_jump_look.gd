extends GdUnitTestSuite
## 뛴 몸의 입체감 (JumpLook, 사용자 12-29): 모든 뛰기가 한 높이를 읽어 그림자는 땅에서 작고 옅게, 몸은 조금 크게, 앞뒤로 눌림.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var player: Player


func before_test() -> void:
	EnemyLeap.live = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 400)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	return e


func test_shadow_shrinks_fades_and_is_full_on_the_ground() -> void:
	assert_vector(JumpLook.shadow(0.0)).is_equal(Vector2.ONE)
	var last := Vector2(2, 2)
	for i in 11:
		var s := JumpLook.shadow(JumpLook.rise(LeapFeelData.default().air_full_px * i / 10.0))
		assert_float(s.x).is_less(last.x)
		assert_float(s.y).is_less(last.y)
		last = s
	assert_float(last.x).is_between(0.4, 0.6)
	assert_float(JumpLook.body_scale(1.0)).is_between(1.08, 1.12)


## 작은 뛰기: 몸은 오르고 그림자 몫은 따라 바뀌며, 내려앉으면 제 크기와 눌림. 뛰는 동안 자리는 그림이 옮기지 않는다.
func test_hop_reads_height_and_lands_pressed() -> void:
	var e := _enemy("cc_grasshopper")
	var b := e.brain
	b._hop_cd = 0.02
	assert_float(JumpLook.press(e)).is_equal(1.0)  # 뛰기 직전
	b.tick_hop(0.03, Vector2.DOWN, false)
	assert_bool(b.is_hopping()).is_true()
	b.tick_hop(b.beh.hop_time * 0.5, Vector2.DOWN, false)
	var at := e.global_position
	EnemySprite.pose(e, 0.0)
	assert_float(JumpLook.height(e)).is_equal_approx(b.beh.hop_height, 0.5)
	assert_float(e.air_k).is_greater(0.95)
	assert_float(JumpLook.press(e)).is_equal(0.0)
	var high := JumpLook.ink(e, 0.26)
	assert_float(high).is_greater(0.3)  # 꼭대기에서도 밝은 바닥에서 보인다
	assert_vector(e.global_position).is_equal(at)
	b.tick_hop(b.beh.hop_time, Vector2.DOWN, false)
	EnemySprite.pose(e, 0.0)
	assert_float(e.air_k).is_equal(0.0)
	assert_float(JumpLook.press(e)).is_greater(0.9)
	assert_float(JumpLook.ink(e, 0.26)).is_greater(high)  # 닿는 틀에 가장 진함
	b.tick_hop(LeapFeelData.default().land_time + 0.01, Vector2.DOWN, false)
	assert_float(JumpLook.press(e)).is_equal(0.0)
	EnemySprite.pose(e, 0.0)
	assert_float(JumpLook.ink(e, 0.26)).is_equal_approx(0.26, 0.001)  # 다시 서 있는 그림자


## 몸이 커져도 발은 뜬 높이만큼만 오른다 (커진 몫만큼 아래로 삐져나오지 않게).
func test_feet_rise_by_the_height_only() -> void:
	var e := _enemy("cc_grasshopper")
	EnemySprite.pose(e, 0.0)
	var base := e.sprite.position.y / e.sprite.scale.y
	e.brain._hop_left = e.brain.beh.hop_time * 0.5
	EnemySprite.pose(e, 0.0)
	assert_float((e.sprite.position.y + JumpLook.height(e)) / e.sprite.scale.y).is_equal_approx(base, 0.5)


## 크게 뛰는 공격은 저마다 따로 적지 않아도 모두 그림자가 작아진다.
func test_every_leap_attack_shrinks_its_shadow() -> void:
	for id: String in ["waegun_elite", "my_raid_warrior", "gu_samurai_chief", "silla_wae_jumper", "tsushima_wako", "noryang_ninja", "four_garrisons_chief"]:
		var e := _enemy(id)
		var list: Array = e.data.patterns.duplicate()
		list.append(e.data.attack)
		if e.data.group_charge:
			list.append(e.data.group_charge.charge)
		var hit := list.filter(func(a: EnemyAttackData) -> bool: return a != null and a.leap and a.leap_style == EnemyAttackData.LeapStyle.JUMP)
		assert_array(hit).override_failure_message(id).is_not_empty()
		e.attack.data = hit[0]
		assert_bool(e.attack.begin_windup(e.global_position, player)).override_failure_message(id).is_true()
		EnemyActions.on_windup(e)
		assert_float(JumpLook.press(e)).override_failure_message(id).is_greater(0.9)  # 뛰기 직전
		e.attack._timer = e.attack.data.leap_lock + 0.05
		assert_float(EnemyLeap.grow_k(e)).override_failure_message(id).is_less(0.6)
		e.attack._timer = 0.01
		assert_float(EnemyLeap.grow_k(e)).override_failure_message(id).is_greater(0.95)
		EnemyLeap.live = 0


## 뛰기 시계가 멈추는 기절 동안에는 눌린 채·짙은 그림자로 굳지 않는다.
func test_stun_does_not_freeze_the_press() -> void:
	var e := _enemy("cc_grasshopper")
	e.brain._hop_cd = 0.02
	assert_float(JumpLook.press(e)).is_equal(1.0)
	e._stun_left = 1.0
	assert_float(JumpLook.press(e)).is_equal(0.0)
	e.brain._hopped = true
	e.brain._hop_cd = e.brain.beh.hop_interval
	EnemySprite.pose(e, 0.0)
	assert_float(e.air_on).is_equal(0.0)
	e._stun_left = 0.0
	assert_float(JumpLook.press(e)).is_equal(1.0)


## 제자리에 머무는 거인(hop_stop 안)은 뛰지 않으니 눌리지도 않는다.
func test_no_press_when_no_hop_follows() -> void:
	var e := _enemy("cc_frog")
	e.brain._hop_cd = 0.02
	player.global_position = Vector2(0, 100)
	assert_float(JumpLook.press(e)).is_equal(0.0)
	player.global_position = Vector2(0, 600)
	assert_float(JumpLook.press(e)).is_equal(1.0)
