extends GdUnitTestSuite
## 말 탄 적은 그림째 기우뚱하지 않는다 (35, 사용자 12-28 "종이말처럼 휘청거리든데"): 합쳐 1.5도까지, 눌림 0.985 위. 맞은 자리·멈춤·밀림은 그대로.

const DT := 1.0 / 60.0
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var player: Player
var sp: EnemySpawner
var _was := 0.0


func before_test() -> void:
	BossSim.reset_globals()
	GameTime.reset_all()
	HitBlow.clear()
	_was = EnemyMotionData.get_default().mount_tilt_deg
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(100, 0)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyMotionData.get_default().mount_tilt_deg = _was
	HitBlow.clear()
	GameTime.reset_all()


## 옆에서 연달아 맞고(큰 타 섞어) 밀리는 동안 그림이 돈 가장 큰 각(도)·가장 눌린 배율·밀림 빠르기.
func _beat(id: String) -> Array:
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, Vector2.ZERO)
	e.set_physics_process(false)
	e.phase_invuln = 0.0
	e.health.max = 99999
	e.health.current = 99999
	var top := 0.0
	var low := 1.0
	for i in 60:
		if i % 10 == 0:
			e.hit_power = HitReaction.Power.BIG if i % 30 == 20 else HitReaction.Power.LIGHT
			e.health.damage(40)
			e.hit_power = HitReaction.Power.LIGHT
			e.knockback = Vector2(-300, 0)
		e.reaction.tick(DT)
		EnemySprite.pose(e, 0.0)
		top = maxf(top, absf(rad_to_deg(e.sprite.rotation)))
		low = minf(low, e.sprite.scale.y / EnemySprite.base_scale(e))
	var out := [top, low, e._freeze_left, e.health.current]
	e.free()
	return out


func test_every_mount_stands_while_being_beaten() -> void:
	var d := EnemyMotionData.get_default()
	for id: String in d.mount_ids:
		d.mount_tilt_deg = _was
		var now := _beat(id)
		d.mount_tilt_deg = -1.0
		var old := _beat(id)
		assert_float(now[0]).override_failure_message(id).is_less_equal(1.51)
		assert_float(now[1]).override_failure_message(id).is_greater_equal(0.984)
		assert_float(old[0]).override_failure_message("%s: 끄면 예전처럼 기운다" % id).is_greater(4.0)
		assert_float(now[2]).override_failure_message("%s 멈춤 시간" % id).is_equal_approx(old[2], 0.0001)
		assert_int(now[3]).override_failure_message("%s 체력" % id).is_equal(old[3])


## 두 발 몸은 그대로 휘청인다.
func test_people_on_foot_still_reel() -> void:
	assert_bool(EnemyMotionData.get_default().mount_ids.has("chaser")).is_false()
	assert_float(_beat("chaser")[0]).is_greater(3.0)


## 뼈가 있는 몸: 온몸 몫은 0, 윗몸은 남는다. 작은 타는 제자리, 큰 타만 반걸음.
func test_a_planted_blow_moves_only_the_upper_body() -> void:
	var l := HitLean.new()
	var d := HitLeanData.get_default()
	l.hit(Vector2.RIGHT, d.mid, false, 1.0, false, d)
	l.plant(false)
	l.tick(d.in_time)
	assert_float(l.body).is_equal(0.0)
	assert_float(l.value().length()).is_greater(0.05)
	assert_vector(l.step()).is_equal(Vector2.ZERO)
	l.hit(Vector2.RIGHT, d.mid, true, 1.0, false, d)
	l.plant(true)
	l.tick(d.in_time)
	assert_float(l.step().length()).is_greater(3.0)
