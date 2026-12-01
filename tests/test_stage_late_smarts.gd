extends GdUnitTestSuite
## 전장별 다듬기 (사용자 2026-12-01 "추천", 서툰 봇 20% 띠 맞추기 — 수치 그대로, 대형 안 뺌):
##   한1 한산 철포 대장은 북잡이가 북을 치는 동안 마지막 박자에만 쏜다 (EnemyData.fire_on_beat, 북잡이 drum_volley는 보통에서도)
##   만1 만주 5·6물결 반달은 구성원 사이가 광개토 낙뢰 연쇄 거리보다 넓다 (manchuria_khitan_arc_wide)
##   초1 초충도 풍뎅이 '굴려 막기'를 보통 6물결부터 (지킬 방아깨비 무리를 6물결에 둘)

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CAPTAIN := preload("res://data/enemies/waegun_gunner_captain.tres")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")
const GW := preload("res://data/heroes/gwanggaeto.tres")


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _foe(d: EnemyData, at: Vector2, target: Node2D) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	e.target = target
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


func _hero() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	return p


func test_captain_holds_fire_while_drummer_drums_and_fires_on_last_beat() -> void:
	assert_bool(CAPTAIN.fire_on_beat).is_true()
	assert_object(DRUMMER.drum_volley).is_not_null()
	assert_int(DRUMMER.drum_volley.max_joiners).is_equal(0)  # 보통: 잡몹은 박자에 안 덤빈다 (대장만 박자)
	var p := _hero()
	var cap := _foe(CAPTAIN, Vector2(0, -300), p)
	assert_bool(cap.attack.beat_hold.is_valid()).is_true()
	assert_bool(bool(cap.attack.beat_hold.call())).is_false()  # 북잡이 없음: 제때 쏜다
	var drum := _foe(DRUMMER, Vector2(200, -300), p)
	var dv := drum.get_node_or_null("DrumVolley") as DrumVolley
	assert_object(dv).is_not_null()
	assert_bool(bool(cap.attack.beat_hold.call())).is_true()  # 북 치는 동안은 스스로 안 쏨
	cap.attack.state = EnemyAttack.State.READY
	dv.strike()
	assert_int(cap.attack.state).is_equal(EnemyAttack.State.WINDUP)  # 마지막 박자에 겨눔
	drum.health.current = 0
	assert_bool(DrumVolley.drumming_near(cap)).is_false()  # 북잡이가 쓰러지면 다시 제때


## 박자를 놓치면 받침 (시험판 10 한산 멈춤, 메인 결정 가): 철포 대장이 마지막으로 친 뒤 solo_after초(묶음 간격+1)가 지나도록
## 박자를 못 받았으면 북잡이가 살아 있어도 혼자 쏜다. 그 전엔 박자를 기다린다 (박자 맞춰 쏘는 모습 그대로).
func test_captain_fires_alone_after_missing_the_beat() -> void:
	var d: DrumVolleyData = DRUMMER.drum_volley
	assert_float(d.solo_after).is_equal_approx(d.every + 1.0, 0.001)
	var beat := load("res://data/enemies/traits/drum_volley_beat.tres") as DrumVolleyData  # 성질 박자도 (묶음 간격을 바꾸면 함께)
	assert_float(beat.solo_after).is_equal_approx(beat.every + 1.0, 0.001)
	var p := _hero()
	var cap := _foe(CAPTAIN, Vector2(0, -300), p)
	_foe(DRUMMER, Vector2(200, -300), p)
	cap.attack._since_strike = d.solo_after - 0.1
	assert_bool(bool(cap.attack.beat_hold.call())).is_true()  # 아직 박자를 기다림
	cap.attack._since_strike = d.solo_after
	assert_bool(bool(cap.attack.beat_hold.call())).is_false()  # 놓쳤다: 혼자 쏨
	cap.attack._cooldown = 0.0
	cap.attack.hold_left = 0.0
	cap.attack.tick(0.01, cap.global_position, p)
	assert_int(cap.attack.state).is_equal(EnemyAttack.State.WINDUP)


func test_manchuria_late_arcs_are_wider_than_the_lightning_chain() -> void:
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	var chain: float = GW.kit.charge.chain_range
	for i in [4, 5]:
		for f: FormationData in st.waves.waves[i].formations:
			var offs := FormationLayout.offsets(f, f.count, Vector2.DOWN)
			for k in offs.size() - 1:
				assert_float(offs[k].distance_to(offs[k + 1])).override_failure_message("w%d" % (i + 1)).is_greater(chain + 30.0)
	for f: FormationData in st.waves.waves[1].formations:  # 앞 물결 반달은 그대로 (광개토가 쓸어 버리는 맛)
		var o := FormationLayout.offsets(f, f.count, Vector2.DOWN)
		assert_float(o[0].distance_to(o[1])).is_less_equal(chain)


func test_chochungdo_roll_shell_from_wave_6_with_hoppers_to_guard() -> void:
	var beetle := load("res://data/enemies/cc_beetle.tres") as EnemyData
	var on := beetle.active_traits(0, 6).map(func(t: EnemyTraitData) -> StringName: return t.id)
	assert_array(on).contains([&"chochungdo_roll_shell"])
	assert_array(beetle.active_traits(0, 5)).is_empty()
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	var w6: WaveData = st.waves.waves[5]
	assert_int(w6.formations.size()).is_equal(2)
	assert_str(String(w6.formations[0].member.id)).is_equal("cc_grasshopper")
