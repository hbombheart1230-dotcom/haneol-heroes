extends GdUnitTestSuite
## 우두머리마다 다른 돌진 (사용자 시험판 11 "돌진도 보스마다 특색을 주자", boss_identity_options.md §2):
## 한산 = 직선 꿰뚫기 (짧은 돌진 260×100 뺌), 만주 = 꺾는 말 돌진 두 번 (이어 달림이 30°까지만 꺾음),
## 경복궁 = 미끄러져 멈춤 (돌진 0.28초 + 늘 120px 미끄러짐). 셋이 같던 0.15초 직선 움직임을 데이터 칸으로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HANSAN := preload("res://data/enemies/waegun_commander.tres")
const MANCHU := preload("res://data/enemies/boss_general.tres")
const GYEONG := preload("res://tests/data/galdahap_19_2e.tres")

var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0  # 예고 수 (정적) — 끝내지 않은 예고가 다음 시험에 남지 않게


func _all_attacks(d: EnemyData) -> Array:
	var out: Array = []
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


func test_short_lunge_is_gone_from_hansan() -> void:
	for a: EnemyAttackData in _all_attacks(HANSAN):
		var short := a.kind == EnemyAttackData.Kind.CHARGE and is_equal_approx(a.length, 260.0) and is_equal_approx(a.width, 100.0)
		assert_bool(short).override_failure_message("한산에 짧은 돌진이 남음").is_false()


## 만주 갈로한: 12-14 말 돌진 2연(꺾어 다시 달림)을 말 위 활 세 발로 바꿈 (사용자 '앞으로 달리는 기술 많아') — 보통 고정 넷에 이어 달리는 돌진 없음.
## 꺾어 달리기 엔진(chain_turn_max_deg)은 아래 시험이 따로 본다.
func test_manchuria_no_chained_ride_and_gyeongbok_slides() -> void:
	var d := MANCHU as EnemyData
	var fixed: Array = d.patterns.duplicate()
	for ph: BossPhaseData in d.phases:
		fixed.append_array(ph.patterns)
	for a: EnemyAttackData in fixed:
		var two := a.kind == EnemyAttackData.Kind.CHARGE and a.follow_up != null and a.follow_up.kind == EnemyAttackData.Kind.CHARGE
		assert_bool(two).override_failure_message("만주 보통에 2연 돌진").is_false()
	for a: EnemyAttackData in _all_attacks(GYEONG):
		if a.kind == EnemyAttackData.Kind.CHARGE:
			assert_float(a.slide_px).is_greater(0.0)
			assert_float(a.charge_time).is_greater(0.15)


## 이어 달리는 돌진은 앞 방향에서 chain_turn_max_deg까지만 영웅 쪽으로 꺾는다.
func test_chained_charge_turns_at_most_the_limit() -> void:
	var first := EnemyAttackData.new()
	first.kind = EnemyAttackData.Kind.CHARGE
	first.windup = 0.4
	first.length = 300.0
	var second := first.duplicate() as EnemyAttackData
	second.chain_turn_max_deg = 30.0
	first.follow_up = second
	var a := EnemyAttack.new(first)
	player.global_position = Vector2(0, 300)  # 아래
	assert_bool(a.begin_windup(Vector2.ZERO, player)).is_true()
	assert_vector(a.aim_dir).is_equal_approx(Vector2.DOWN, Vector2(0.001, 0.001))
	a._end_windup()
	a.state = EnemyAttack.State.READY
	a._next_pattern(0.0)  # 이어치기 차례 (_chained)
	player.global_position = Vector2(300, 0)  # 영웅은 오른쪽으로 90° 옮김
	assert_bool(a.begin_windup(Vector2.ZERO, player)).is_true()
	assert_float(rad_to_deg(Vector2.DOWN.angle_to(a.aim_dir))).is_equal_approx(-30.0, 0.5)  # 30°만 꺾음
	a._end_windup()
	a.state = EnemyAttack.State.READY
	a.data = first
	a.last_charge_clipped = true  # 앞 돌진이 벽에 막힘 → 제한 없이 다시 겨눔
	assert_bool(a.begin_windup(Vector2.ZERO, player)).is_true()
	a._end_windup()
	a.state = EnemyAttack.State.READY
	a._next_pattern(0.0)
	assert_bool(a.begin_windup(Vector2.ZERO, player)).is_true()
	assert_vector(a.aim_dir).is_equal_approx(Vector2.RIGHT, Vector2(0.001, 0.001))


## 돌진 끝에서 늘 미끄러진다 (slide_px) — 맞았을 때도.
func test_slide_extends_the_charge_end() -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = GYEONG
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var d: EnemyAttackData = null
	for a: EnemyAttackData in _all_attacks(GYEONG):
		if a.kind == EnemyAttackData.Kind.CHARGE and a.follow_up == null:
			d = a
			break
	e.attack.data = d
	player.global_position = Vector2(0, 200)
	e.target = player
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	var want := e.attack.charge_end() + e.attack.aim_dir * d.slide_px
	EnemyActions.on_attack_result(e, EnemyAttack.Result.HIT)
	assert_object(e._charge_tw).is_not_null()
	e._charge_tw.custom_step(5.0)  # 끝까지
	assert_float(e.global_position.distance_to(want)).is_less(2.0)
