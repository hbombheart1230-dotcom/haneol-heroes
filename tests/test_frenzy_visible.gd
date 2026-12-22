extends GdUnitTestSuite
## 광폭 또렷이 (사용자 시험판 11 "광폭인지 뭔지 하나도 안 보여. 소리로도 알려 주고 보스 피통에도 표시를 확실하게"):
## 외침 소리 여럿을 낮게 겹침 + 음악 잠깐 낮춤, 체력 막대 문턱 눈금·금빛 테두리·채워진 몫, 몸 금빛 고리, 큰 '광폭' 글. 빨강 없음.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://data/enemies/waegun_commander.tres"

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()  # 고정 문턱 전제 (광폭 뽑기 12-22는 test_frenzy_roll)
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


func after_test() -> void:
	FrenzyRoll.override = null
	BossSim.reset_globals()


func test_data_is_loud_and_not_red() -> void:
	var d := load("res://data/combat/boss_frenzy.tres") as BossFrenzyData
	assert_int(d.roar_sfx.size()).is_greater_equal(3)  # 있는 소리 여럿을 겹친다
	assert_float(d.roar_pitch).is_less(1.0)  # 낮게
	assert_float(d.music_duck_db).is_greater(0.0)
	assert_int(d.roar_label_size).is_greater_equal(96)  # 크게
	assert_float(d.roar_banner_time).is_greater_equal(0.8)  # 0.8초 넘게 (화면 띠, 머리 위는 막대에 가렸다)
	for col: Color in [d.bar_mark_color, d.bar_glow_color, d.ring_color, d.refill_color]:
		assert_bool(col.r > 0.9 and col.g > 0.7).override_failure_message("빨강 말고 금빛: %s" % col).is_true()
	assert_float(d.ring_color.a).is_greater(0.0)


func test_roar_marks_the_refill_and_rings_the_body() -> void:
	sp.boss_data = UnframedBoss.of(load(BOSS))  # 공용 광폭 (보스 틀 광폭은 test_boss_frame_frenzy)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.health.current = int(e.health.max * 0.24)
	assert_bool(BossFrenzy.check(e, 0.24)).is_true()
	assert_bool(e.has_meta(BossFrenzyRoar.REFILL)).is_true()
	var rf: Dictionary = e.get_meta(BossFrenzyRoar.REFILL)
	assert_float(float(rf["from"])).is_equal_approx(0.24, 0.01)  # 막대가 이 자리부터 채워진 몫을 밝게
	var aura := e.get_node_or_null(^"BossFrenzyAura") as BossFrenzyAura
	assert_object(aura).is_not_null()
	if aura.el:  # 원소 대장은 금빛 고리 대신 원소 그림 (12-22)
		assert_float(aura.ring_color.a).is_equal(0.0)
		assert_bool(aura.el.aura_tex != null or aura.el.mote_tex != null).is_true()
	else:
		assert_float(aura.ring_color.a).is_greater(0.0)  # 몸 금빛 고리
	assert_float(aura.ring_radius).is_greater(e.body_radius)


func test_duck_without_music_is_safe() -> void:
	var fb := Feedback.new()
	add_child(auto_free(fb))
	fb.duck_music(12.0, 0.1, 1.0, 0.8)  # 음악이 안 돌면 아무것도 안 함 (오류 없이)
	assert_bool(true).is_true()
