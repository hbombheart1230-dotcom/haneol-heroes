extends GdUnitTestSuite
## 셈 없는 필살의 외침 (12-14): 와키 '아주 빠름' 틀은 check_time 0이라 무력화 셈이 없다 → 외침 글(BigBeat.label)이 화면에 안 뜨고,
## BossMoveName도 큰 박자 이름을 건너뛰어 필살 이름이 아예 안 보였다. 이제 BigBeatCueView.shout가 외침만 SHOUT_TIME초 띄운다 (막대·남은 초 없음).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")
const VFAST := preload("res://data/enemies/waki/mode_vfast.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func test_vfast_has_no_check_but_a_shout_label() -> void:
	assert_float(VFAST.frame.check_time).is_equal(0.0)
	assert_str(VFAST.big_beat.label).is_not_empty()


func test_shout_only_shows_label_then_closes() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	BigBeatCueView.shout(b, "칼을 받아라!")
	var v := BigBeatCueView.of(b)
	assert_object(v).is_not_null()
	assert_bool(v.shout_only).is_true()
	assert_str(v.label).is_equal("칼을 받아라!")
	assert_bool(BossBreakCheck.checking(b)).is_false()
	v._process(0.1)  # 셈이 없어도 곧바로 닫히지 않는다
	assert_object(BigBeatCueView.of(b)).is_not_null()
	v._process(BigBeatCueView.SHOUT_TIME)
	assert_object(BigBeatCueView.of(b)).is_null()


func test_shout_skips_empty_label() -> void:
	var b: Enemy = sp.spawn_at(BOSS, Vector2.ZERO)
	b.set_physics_process(false)
	BigBeatCueView.shout(b, "")
	assert_object(BigBeatCueView.of(b)).is_null()
