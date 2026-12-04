extends GdUnitTestSuite
## 광폭 함성·포효 몸짓 (FrenzyCry · FrenzyRoarMotion, 사용자 2026-12-04 "광폭 모션이랑 함성 막 지르는거 넣어줘"):
## 우두머리 함성(voice 'frenzy') 뒤 둘레 졸개 가까운 넷까지 따라 외침, 광폭 중 공격 사이 외침(voice 'taunt'),
## 영웅 반대쪽으로 몸 젖힘·커짐·떨림(그림만), 외침 때 붓 획 튐. 시뮬·시험 시계에서는 아무것도 하지 않는다 (판 난수·시각 그대로).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSSES := ["res://data/enemies/waegun_commander.tres", "res://data/enemies/boss_general.tres",
	"res://data/enemies/jurchen_chieftain.tres", "res://data/enemies/cc_frog.tres"]
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var sp: EnemySpawner
var player: Player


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


func after_test() -> void:
	BossSim.reset_globals()


func _boss() -> Enemy:
	sp.boss_data = load(BOSSES[0])
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	e.global_position = Vector2(0, 0)
	player.global_position = Vector2(300, 0)
	return e


func _soldier(at: Vector2) -> Enemy:
	var m := sp.spawn_at(load(SOLDIER), at)
	m.set_physics_process(false)
	return m


func test_four_bosses_cry_and_shake_in_data() -> void:
	var bank: SoundBank = load("res://data/audio/sfx_bank.tres")
	for path: String in BOSSES:
		var ed := load(path) as EnemyData
		var d := ed.boss_feel.frenzy
		assert_str(String(ed.voice.lines.get(&"frenzy", &""))).is_equal("v_boss_cry")
		assert_str(String(ed.voice.lines.get(&"taunt", &""))).is_equal("v_boss_taunt")
		assert_str(String(d.cry_sfx)).is_equal("v_minion_cry")
		assert_int(d.cry_max).is_between(1, 4)
		assert_float(d.motion_time).is_greater(0.6)
		assert_float(d.taunt_every.x).is_greater_equal(4.0)  # 가끔만
		assert_int(d.burst_strokes).is_greater(0)
		assert_float(d.burst_color.r).is_less(0.5)  # 먹 (붉은색은 예고 전용)
	for k: StringName in [&"v_boss_cry", &"v_boss_taunt", &"v_minion_cry"]:
		assert_bool(bank.has(k)).override_failure_message(String(k)).is_true()
	assert_int(bank.max_of(&"v_minion_cry")).is_equal(4)  # 겹쳐도 넷까지 (귀 아프지 않게)
	assert_int(bank.max_of(&"v_boss_cry")).is_equal(1)


func test_followers_are_nearest_minions_in_radius() -> void:
	var e := _boss()
	var near := [_soldier(Vector2(100, 0)), _soldier(Vector2(0, 200)), _soldier(Vector2(-300, 0)),
		_soldier(Vector2(0, -400)), _soldier(Vector2(500, 0))]
	_soldier(Vector2(2000, 0))  # 둘레 밖
	var got := FrenzyCry.followers(e, 900.0, 4)
	assert_int(got.size()).is_equal(4)
	assert_object(got[0]).is_same(near[0])
	assert_object(got[3]).is_same(near[3])
	assert_bool(got.has(e)).is_false()
	near[0].health.kill()
	assert_bool(FrenzyCry.followers(e, 900.0, 4).has(near[0])).is_false()  # 죽은 졸개는 안 외친다


func test_roar_motion_leans_away_from_hero_then_settles() -> void:
	var e := _boss()
	var d := (e.data.boss_feel.frenzy as BossFrenzyData).duplicate() as BossFrenzyData
	FrenzyRoarMotion.start(e, d)
	var m: Dictionary = e.get_meta(FrenzyRoarMotion.META)
	m["t0"] = FrenzyRoarMotion.now() - d.motion_in - 0.05  # 다 젖힌 때
	var o := FrenzyRoarMotion.offset(e)
	assert_float(float(o[0])).is_less(0.0)  # 영웅이 오른쪽: 왼쪽(뒤)으로 젖힘
	assert_float(absf(float(o[0]))).is_greater(deg_to_rad(d.lean_deg) * 0.8)
	assert_float(float(o[1])).is_greater(1.0)  # 커짐
	var foot := e.sprite.position + e.sprite.scale  # 그림이 실제로 바뀐다
	EnemySprite.pose(e, 0.0)
	assert_float(e.sprite.rotation).is_less(0.0)
	assert_bool(e.sprite.position + e.sprite.scale != foot).is_true()
	m["t0"] = FrenzyRoarMotion.now() - d.motion_time - 0.1  # 끝남
	assert_array(FrenzyRoarMotion.offset(e)).is_equal([0.0, 1.0, 0.0])
	assert_bool(e.has_meta(FrenzyRoarMotion.META)).is_false()
	EnemySprite.pose(e, 0.0)
	assert_float(e.sprite.rotation).is_equal_approx(0.0, 0.0001)  # 돌아온다


func test_nothing_under_sim_clock() -> void:
	var e := _boss()
	_soldier(Vector2(100, 0))
	EnemyAttack.clock = func() -> float: return 0.0  # 시뮬 시계
	assert_object(FrenzyCry.live()).is_null()
	FrenzyCry.start(e, e.data.boss_feel.frenzy)
	assert_bool(e.has_meta(FrenzyRoarMotion.META)).is_false()  # 판 그림·시각을 바꾸지 않는다
	assert_bool(e.has_meta(FrenzyCry.TAUNT)).is_false()
	FrenzyCry.tick(e, 30.0)  # 시계가 없으면 그냥 지나간다


func test_aura_bursts_brush_strokes_while_flaring() -> void:
	var e := _boss()
	var a := BossFrenzyAura.attach(e, e.data.boss_feel.frenzy)
	assert_object(a).is_not_null()
	assert_int(a.burst).is_greater(0)
	a.flare(1.0)
	a._process(0.3)
	a.queue_redraw()
	await get_tree().process_frame  # 그리다 오류 나지 않는다 (붓 획 + 고리)
	assert_float(a._flare_left).is_greater(0.0)
