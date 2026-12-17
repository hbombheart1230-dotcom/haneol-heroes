extends GdUnitTestSuite
## 띄워서 패기 (AirJuggle, 사용자 12-16 광개토 안 B): 잡몹만·무거운 잡몹 반·정예 안 뜸, 공중 = 못 치고 못 쫓음(기절 대신),
## 착지 묶임(어려움부터 낙법), 기절해도 높이 그대로, 높이 없는 다시 날림이 높이를 덮어쓰지 않음, 광개토 데이터, 스위치.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const SOLDIER := "res://data/enemies/waegun_soldier.tres"


func before_test() -> void:
	AirJuggle.data().enabled = true


func after_test() -> void:
	AirJuggle.data().enabled = true
	EnemyAttack.active_windups = 0


func _enemy(path: String = SOLDIER, mode: int = 0) -> Enemy:
	var d := (load(path) as EnemyData).duplicate() as EnemyData
	d.move_speed = 0.0
	d.max_hp = 100000
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.difficulty_mode = mode
	return e


func _step(e: Enemy, n: int) -> float:
	var peak := 0.0
	for i in n:
		e._physics_process(DT)
		peak = maxf(peak, AirJuggle.height(e))
	return peak


func test_gate_trash_only_heavy_half() -> void:
	assert_float(AirJuggle.lift_scale(_enemy())).is_equal(1.0)
	assert_float(AirJuggle.lift_scale(_enemy("res://data/enemies/waegun_heavy.tres"))).is_equal(0.5)
	assert_float(AirJuggle.lift_scale(_enemy("res://data/enemies/waegun_elite.tres"))).is_equal(0.0)
	assert_float(AirJuggle.lift_scale(_enemy("res://data/enemies/boss_general.tres"))).is_equal(0.0)
	assert_float(AirJuggle.lift_scale(_enemy("res://data/enemies/cc_vine_post.tres"))).is_equal(0.0)
	assert_bool(AirJuggle.launch(_enemy("res://data/enemies/waegun_elite.tres"), 70.0)).is_false()


## 끌려 뜸(EnemyLaunch)도 같은 문: 정예는 안 뜨고 (전에는 넉백 배율 0.4만큼), 잡몹 그대로, 무거운 잡몹 반.
func test_launch_lift_elites_no_longer_lifted() -> void:
	var el := _enemy("res://data/enemies/waegun_elite.tres")
	ComboSteps.launch(el, Vector2.RIGHT, 100.0, 60.0)
	assert_float(el.launch._lift).is_equal(0.0)
	var tr := _enemy()
	ComboSteps.launch(tr, Vector2.RIGHT, 100.0, 60.0)
	assert_float(tr.launch._lift).is_equal(60.0)
	var hv := _enemy("res://data/enemies/waegun_heavy.tres")
	ComboSteps.launch(hv, Vector2.RIGHT, 100.0, 60.0)
	assert_float(hv.launch._lift).is_equal(30.0)


## 띄우면: 기절 대신 공중, 공격 예고 끊김, 쫓지도 치지도 않음. 약 70 떠서 0.6초 안팎에 내려앉고 잠깐 묶인다 (보통).
func test_launch_disables_then_lands_with_short_stun() -> void:
	var e := _enemy()
	e.stun(0.5)
	assert_bool(AirJuggle.launch(e, 70.0)).is_true()
	assert_float(e._stun_left).is_equal(0.0)
	assert_bool(AirJuggle.flying(e)).is_true()
	var peak := 0.0
	var t := 0.0
	while AirJuggle.flying(e) and t < 2.0:
		e._physics_process(DT)
		t += DT
		peak = maxf(peak, AirJuggle.height(e))
		assert_bool(e.attack == null or not e.attack.is_busy()).is_true()
	assert_float(peak).is_equal_approx(70.0, 4.0)
	assert_float(t).is_between(0.72, 0.84)  # float_time 0.8 (12-17 가: 광개토 다음 타 0.645초까지 떠 있게)
	assert_float(e._stun_left).is_greater(0.15)  # 착지 묶임


## 어려움부터 낙법: 서서 내려온다 (착지 묶임 없음), 다시 띄우기 상한 2·1.
func test_hard_and_hell_air_tech() -> void:
	var want := {0: 3, 1: 2, 2: 1}
	for mode: int in want:
		var e := _enemy(SOLDIER, mode)
		AirJuggle.launch(e, 70.0)
		var n := 0
		for i in 6:
			n += 1 if AirJuggle.relift(e) else 0
		assert_int(n).is_equal(want[mode])
	var h := _enemy(SOLDIER, 1)
	AirJuggle.launch(h, 70.0)
	_step(h, 90)
	assert_float(h._stun_left).is_equal(0.0)


## 기술 기절(뇌진격·정복자는 시전 때 기절) 뒤 띄우면 공중이 기절을 대신한다: 밖에서 보면 묶인 몸 (북 일제·돌격·박자가
## 예고를 걸지 않음), 내려앉은 뒤 남는 것은 착지 묶임뿐 (어려움은 없음). 상한에 걸린 또 띄우기도 같은 기절을 지운다 (독립 검토 12-16).
func test_skill_stun_replaced_by_air() -> void:
	for mode in [0, 1]:
		var e := _enemy(SOLDIER, mode)
		e.stun(0.5)
		AirJuggle.launch(e, 70.0)
		assert_float(e._stun_left).is_equal(0.0)
		assert_bool(e.is_stunned()).is_true()  # 공중 = 묶임
		while AirJuggle.flying(e):
			e._physics_process(DT)
		assert_float(e._stun_left).is_less_equal(AirJuggle.data().land_stun if mode == 0 else 0.0)
	var h := _enemy(SOLDIER, 1)
	AirJuggle.launch(h, 70.0)
	while AirJuggle.relift(h):
		pass
	h.stun(0.5)
	assert_bool(AirJuggle.launch(h, 70.0)).is_false()  # 상한
	assert_float(h._stun_left).is_equal(0.0)


## 끌려 뜬 몸을 높이 없는 기술이 다시 날려도 그 자리에서 바닥으로 뚝 떨어지지 않고 떨어져 내려온다. 기절도 같음. 죽으면 바로.
func test_relaunch_without_height_falls_instead_of_snapping() -> void:
	for how in ["relaunch", "stun_drop", "death"]:
		var l := EnemyLaunch.new()
		l.start(Vector2.RIGHT, 300.0, 0.04, 0.7, 0.04, 80.0)
		for i in 20:
			l.tick(DT)
		var before := l.lift()
		assert_float(before).is_greater(50.0)
		match how:
			"relaunch": l.start(Vector2.RIGHT, 110.0, 0.05, 0.3)
			"stun_drop": l.drop_lift()
			"death": l.drop_lift(true)
		if how == "death":
			assert_float(l.lift()).is_equal(0.0)
			continue
		assert_float(l.lift()).is_equal_approx(before, 0.5)
		var t := 0.0
		while l.lift() > 0.0 and t < 1.0:
			l.tick(DT)
			t += DT
		assert_float(t).is_between(0.1, 0.35)


## 광개토: 2타(강타 아님) 다시 띄움, 3타(강타) 내리꽂기 → 바닥, 낙뢰·벽력돌파 붙잡기, 칼바람 살짝 뜸은 싸움 그대로.
func test_moves_relift_slam_hold_pop() -> void:
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	var e := _enemy()
	AirJuggle.launch(e, 70.0)
	_step(e, 18)
	AirJuggle.on_melee(e, gw.attack, false)
	assert_int(AirJuggle.of(e).lifts).is_equal(1)
	AirJuggle.on_skill_hit(gw.kit.charge, e)
	AirJuggle.on_skill_hit(gw.kit.dash, e)
	assert_int(AirJuggle.of(e).lifts).is_equal(3)
	AirJuggle.on_melee(e, gw.attack, true)
	assert_bool(AirJuggle.of(e).slammed).is_true()
	_step(e, 12)
	assert_float(AirJuggle.height(e)).is_equal(0.0)
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var p := _enemy()
	AirJuggle.on_skill_hit(yi.kit.charge, p)
	assert_float(_step(p, 40)).is_between(30.0, 40.0)
	assert_bool(AirJuggle.flying(p)).is_false()  # 그림만: 치고 쫓는 것은 그대로


func test_hero_data_wiring() -> void:
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	assert_float(gw.kit.tap.air_launch_px).is_equal(70.0)
	assert_float(gw.kit.counter.air_launch_px).is_equal(120.0)
	assert_bool(gw.kit.charge.air_hold).is_true()
	assert_bool(gw.kit.dash.air_hold).is_true()
	assert_bool(gw.attack.air_relift).is_true()
	assert_bool(gw.attack.air_slam).is_true()
	assert_float((load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge.air_pop_px).is_equal(35.0)
	for id in ["yi_sun_sin", "sejong", "shin_saimdang"]:  # 세종·사임당은 없음, 순신은 살짝 뜸만
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_bool(h.attack.air_relift or h.attack.air_slam).is_false()
		for s: SkillDef in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
			assert_float(s.air_launch_px).is_equal(0.0)
			assert_bool(s.air_hold).is_false()
			if id != "yi_sun_sin":
				assert_float(s.air_pop_px).is_equal(0.0)


## 데이터 enabled 끔 (시뮬 짝 측정 HH_AP_AIR_JUGGLE=0): 띄우기·다시 띄우기·내리꽂기·살짝 뜸 모두 없음.
func test_switch_off() -> void:
	var e := _enemy()
	AirJuggle.data().enabled = false
	assert_bool(AirJuggle.launch(e, 70.0)).is_false()
	assert_bool(AirJuggle.pop(e, 35.0)).is_false()
	assert_bool(AirJuggle.relift(e)).is_false()
	assert_float(AirJuggle.height(e)).is_equal(0.0)



## 죽으면 공중 몸을 바로 내려놓는다 (죽은 몸은 물리가 멈춘다).
func test_death_clears_air() -> void:
	var e := _enemy()
	AirJuggle.launch(e, 70.0)
	_step(e, 10)
	AirJuggle.on_died(e)
	assert_float(AirJuggle.height(e)).is_equal(0.0)


## 내리꽂기 그림 (AirSlamFx): 3타가 칠 때는 높이만 적고, 땅에 닿을 때 그 높이의 세로 자취 + 발밑 흙먼지 — 붓 그림, 잠깐 뒤 사라짐.
func test_slam_streak_then_dust() -> void:
	var gw := load("res://data/heroes/gwanggaeto.tres") as HeroData
	var e := _enemy()
	AirJuggle.launch(e, 70.0)
	_step(e, 18)
	var before := get_children().filter(func(n: Node) -> bool: return n is AirSlamFx).size()
	AirJuggle.on_melee(e, gw.attack, true)
	assert_float(float(e.get_meta(AirSlamFx.META, 0.0))).is_greater(40.0)  # 맞은 높이
	_step(e, 12)
	var fx := get_children().filter(func(n: Node) -> bool: return n is AirSlamFx)
	assert_int(fx.size()).is_equal(before + 1)  # 땅에 닿음: 자취 + 먼지 한 노드
	var marks: Array = (fx[-1] as AirSlamFx)._marks
	assert_int(marks.size()).is_equal(2)
	assert_float(float(marks[0][1])).is_greater(40.0)
	assert_float(float(marks[1][1])).is_equal(0.0)
	assert_bool(e.has_meta(AirSlamFx.META)).is_false()
	assert_object(AirJuggle.data().slam_streak_tex).is_not_null()
	assert_object(AirJuggle.data().slam_dust_tex).is_not_null()
	for n: AirSlamFx in fx:
		n._process(AirJuggle.data().slam_life + 0.01)
	await get_tree().process_frame
	assert_int(get_children().filter(func(n: Node) -> bool: return n is AirSlamFx and not n.is_queued_for_deletion()).size()).is_equal(0)


## 띄우기 박자 (12-17 '가'): 광개토 평타 간격(0.7 × 0.921 = 0.645초)마다 맞으면 3타까지 떠 있고, 치기를 멈추면 툭 내려앉는다.
## '지금' 값(체공 0.6초·0.55초·3배)이면 3타 직전에 바닥 — 사용자 '너무 빨리 후닥 떨어짐'.
func test_stays_up_on_hero_beat_then_drops() -> void:
	var gap := roundi(0.645 / DT)
	var e := _enemy()
	AirJuggle.launch(e, 70.0)
	for k in 2:  # 뇌진격 → 1타 → 2타 (다시 띄움)
		_step(e, gap)
		assert_bool(AirJuggle.flying(e)).override_failure_message("타 %d 앞에 떨어짐" % (k + 1)).is_true()
		AirJuggle.relift(e)
	_step(e, gap)
	assert_bool(AirJuggle.flying(e)).override_failure_message("3타 앞에 떨어짐").is_true()
	var t := 0
	while AirJuggle.flying(e) and t < 120:
		e._physics_process(DT)
		t += 1
	assert_int(t).override_failure_message("멈춘 뒤 늘어짐 %d칸" % t).is_less(60)  # 멈추면 1초 안에 바닥


func test_old_beat_drops_before_third_hit() -> void:
	var d := AirJuggle.data()
	var keep := [d.drop_after, d.drop_mult]
	d.drop_after = 0.55
	d.drop_mult = 3.0
	var ft := d.float_time
	d.float_time = 0.6
	var gap := roundi(0.645 / DT)
	var e := _enemy()
	AirJuggle.launch(e, 70.0)
	_step(e, gap)
	AirJuggle.relift(e)
	_step(e, gap)
	AirJuggle.relift(e)
	_step(e, gap)
	d.drop_after = keep[0]
	d.drop_mult = keep[1]
	d.float_time = ft
	assert_bool(AirJuggle.flying(e)).is_false()
