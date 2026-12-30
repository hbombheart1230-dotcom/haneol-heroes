extends GdUnitTestSuite
## 공통 박자(StrikeLead·SlamBeat, 35)의 울타리: 쓰는 목록(strike_lead.tres) 밖의 기술은 예전 그대로다 — 모든 적의 모든 기술을 진짜 자료로.
## 정예·중장 돌진의 땅의 답은 몸이 닿을 때 (ChargeRun).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	StrikeLeadData.data().every = false
	var f := auto_free(Feedback.new()) as Feedback
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	add_child(f)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0
	Feedback.instance = _was
	StrikeLeadData.data().every = false


func _enemy(d: EnemyData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	return e


## 이 적의 모든 기술과 이어치기.
static func _moves(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var todo: Array = d.patterns.duplicate()
	if d.attack:
		todo.append(d.attack)
	while not todo.is_empty():
		var a: EnemyAttackData = todo.pop_back()
		if a == null or out.has(a):
			continue
		out.append(a)
		todo.append(a.follow_up)
	return out


func test_moves_off_the_list_are_untouched() -> void:
	var off := 0
	var on := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.trim_suffix(".remap").ends_with(".tres") else null
		if d == null or d.attack_fx == null:
			continue
		var e := _enemy(d)
		for a in _moves(d):
			e.attack._end_windup()
			e.attack.data = a
			e.attack.state = EnemyAttack.State.WINDUP
			e.attack._timer = 1.0
			e.attack._windup_total = 1.0
			if not StrikeLeadData.skips(e, a):
				on += 1
				continue
			off += 1
			var who := StrikeLeadData.key(e, a)
			assert_bool(StrikeLead.fits(e, a)).override_failure_message(who).is_false()
			assert_object(StrikeLead.arm(e)).override_failure_message(who).is_null()
			assert_bool(SlamBeat.breathes(e)).override_failure_message(who).is_false()
			assert_bool(SlamBeat.still(e)).override_failure_message(who).is_false()
		e.attack.state = EnemyAttack.State.READY
		e.free()
	assert_int(off).is_greater(50)
	assert_int(on).is_greater(100)


## 자료에 직접 넣은 결(paint_sweep)은 모용희의 부채꼴만 쓴다: 그의 부채꼴은 모두 목록 안.
func test_murongxi_cones_are_all_on_the_list() -> void:
	var e := _enemy(load("res://data/enemies/yodong_murongxi.tres"))
	for a in _moves(e.data):
		if a.kind == EnemyAttackData.Kind.CONE:
			assert_bool(StrikeLeadData.skips(e, a)).override_failure_message(StrikeLeadData.key(e, a)).is_false()


## 미리 긋느라 잠깐 들인 그림은 맞는 틀에 돌려준다 (같은 그림을 쓰는 다른 기술이 달라지지 않게).
func test_lent_art_is_given_back() -> void:
	var v := SkillVfxData.new()
	StrokeReveal.adopt(v, BossBrush.KEY)
	assert_bool(StrokeReveal.owns(v)).is_true()
	StrokeReveal.release(v)
	assert_bool(StrokeReveal.owns(v)).is_false()


func _dust() -> int:
	var g := GroundHitFx.shared()
	return g._live if g else -1


## 방패 돌진의 예고를 막 채운 중장.
func _charging() -> Enemy:
	var e := _enemy(load("res://data/enemies/jurchen_elite.tres"))
	e.attack.data = _moves(e.data).filter(func(a: EnemyAttackData) -> bool: return a.kind == EnemyAttackData.Kind.CHARGE and a.follow_up == null)[0]
	assert_bool(StrikeLeadData.skips(e, e.attack.data)).override_failure_message(StrikeLeadData.key(e, e.attack.data)).is_false()
	assert_int(SlamBeat.rank(e)).is_equal(1)
	e.attack._end_windup()
	e.attack.state = EnemyAttack.State.READY
	assert_bool(EnemyAttackPhase.begin(e.attack, Vector2.ZERO, player)).is_true()
	e.attack._timer = DT * 0.5
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	return e


## 땅의 답은 예고 끝이 아니라 몸이 닿는 틀에.
func test_ground_answers_when_the_charging_body_arrives() -> void:
	player.global_position = Vector2(0, 200)
	var e := _charging()
	var n := 0
	while e.charge_run and n < 90:
		assert_int(_dust()).is_equal(0)
		e._physics_process(DT)
		n += 1
	assert_int(n).is_greater(2)
	assert_bool(e.attack.last_hit).is_true()
	assert_int(_dust()).is_greater(0)


## 달리다 맞아 멈춘 몸은 땅을 치지 않는다.
func test_a_stopped_charge_has_no_answer() -> void:
	player.global_position = Vector2(0, 200)
	var e := _charging()
	e._physics_process(DT)
	e._stop_charge()
	for i in 40:
		e._physics_process(DT)
	assert_object(e.charge_run).is_null()
	assert_int(_dust()).is_equal(0)


## 땅의 답도 어려움에서 한 단계 크다 (33 등급 규칙). 졸병의 내려찍기는 난이도와 상관없이 그대로.
func test_ground_answer_grows_on_hard() -> void:
	var was := SkillGrowthData.mode
	var got := {}
	for mode in 2:
		SkillGrowthData.mode = mode
		for who: String in ["적장", "대장", "졸병"]:
			var f := auto_free(Feedback.new()) as Feedback
			f.fx = auto_free(FxLayer.new())
			add_child(f.fx)
			add_child(f)
			Feedback.instance = f
			VfxRng.seed_for_test(7)
			if who == "졸병":
				GroundHitFx.troop(Vector2.ZERO, 100.0, true)
			else:
				GroundHitFx.burst(Vector2.ZERO, 100.0, false, who == "대장", GroundHitFx.troop_kind())
			var sum := 0.0
			for x in GroundHitFx.shared()._size:
				sum += x.x
			for n in f.fx.get_children():
				if n is BossHitFx:
					for l in (n as BossHitFx).layers():
						sum += l.live() * 100.0
			got["%s%d" % [who, mode]] = sum
	SkillGrowthData.mode = was
	VfxRng.reset()
	for who: String in ["적장", "대장"]:
		assert_float(got[who + "1"]).override_failure_message(str(got)).is_greater(got[who + "0"] * 1.05)
	assert_float(got["졸병1"]).is_equal_approx(got["졸병0"], 0.01)


## 39 칼 베기 다섯: 베는 타는 모두 미리 긋고, 이름이 같은 내려찍기(모용희 둘째 타)는 예전 그대로.
func test_five_cuts_lead_but_the_chop_does_not() -> void:
	for c: Array in [["silla_relief_chief", "칼 베기"], ["four_garrisons_chief", "칼 베기"], ["yodong_murongxi", "칼 휘두르기"], ["myeongnyang_kurushima", "뱃칼 베기"]]:
		var e := _enemy(load("res://data/enemies/%s.tres" % c[0]))
		var led := 0
		for a in _moves(e.data):
			if a.move_name != c[1]:
				continue
			var cut := a.kind != EnemyAttackData.Kind.SLAM
			led += int(cut)
			assert_bool(StrikeLeadData.skips(e, a)).override_failure_message(StrikeLeadData.key(e, a)).is_equal(not cut)
			if cut:
				assert_bool(StrikeLead.fits(e, a)).override_failure_message(StrikeLeadData.key(e, a)).is_true()
				assert_bool(SlamBeat.big(e, a)).override_failure_message(StrikeLeadData.key(e, a)).is_false()
		assert_int(led).override_failure_message(c[0]).is_greater(0)
