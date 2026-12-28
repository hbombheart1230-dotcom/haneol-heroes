extends GdUnitTestSuite
## 달리는 돌진의 터짐은 몸이 닿거나 섰을 때 (36, ChargeFx), 기절로 끊긴 달리기는 바로 맺는다, 끝 틱의 피함도 이어 노리기가 센다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const KINDS := ["fg_soldier", "waegun_elite", "fg_rider"]  # 졸병 · 정예 · 기마 중장

var hero: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	GameTime.reset_all()
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 9999
	hero.health.current = 9999
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	GameTime.reset_all()


func _launched(id: String, at: Vector2, edit: Callable = Callable(), stale := false) -> Enemy:
	hero.global_position = at
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, Vector2.ZERO)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := e.attack
	var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	a.data = (list.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0] as EnemyAttackData).duplicate()
	if edit.is_valid():
		edit.call(a.data)
	a.shot_gate = Callable()
	a.hold_left = 0.0
	assert_bool(a.begin_windup(Vector2.ZERO, hero)).is_true()
	a._timer = DT * 0.5
	a.last_hit = stale  # 앞 공격의 옛 값
	e._physics_process(DT)
	assert_object(e.charge_run).override_failure_message(id).is_not_null()
	return e


## 비켜선 영웅: 떠날 때도 달리는 동안도 터짐이 없고, 미끄러짐까지 멎은 뒤에 난다.
func test_a_miss_bursts_only_after_the_body_stops() -> void:
	for id: String in ["fg_soldier", "waegun_elite"]:
		var e := _launched(id, Vector2(0, 260))
		var r := e.charge_run
		assert_bool(r.burst).override_failure_message(id).is_false()
		hero.global_position = Vector2(600, 260)
		e.set_physics_process(true)
		var was := e.global_position
		for i in 120:
			await get_tree().physics_frame
			if r.burst:
				break
			was = e.global_position
		assert_bool(r.burst).override_failure_message(id).is_true()
		assert_float(e.global_position.distance_to(r.stop)).override_failure_message("%s %s" % [id, was]).is_less(3.0)
		e.free()


## 서 있는 영웅: 맞은 그 틱에, 몸 앞머리에서.
func test_a_grunt_hit_bursts_at_contact() -> void:
	_hits("fg_soldier")


func test_an_elite_hit_bursts_at_contact() -> void:
	_hits("waegun_elite")


func _hits(id: String) -> void:
	var e := _launched(id, Vector2(0, 200))
	var r := e.charge_run
	for i in 60:
		e._physics_process(DT)
		assert_bool(r.burst).is_equal(hero.health.current < 9999)
		if r.burst:
			break
	assert_bool(r.burst).is_true()
	var at := ChargeFx.front(e, r, r.from.lerp(r.base, clampf(r.elapsed / r.time, 0.0, 1.0)))
	assert_float(at.distance_to(hero.global_position)).is_less(hero.body_radius + 60.0)


## 진짜 그림 층에서: 떠날 때는 길 획만 놓이고, 닿는 틱에 땅의 답(BossHitFx)이 몸 앞머리에 하나 놓인다. 대장이 쓰는 옛 길은 둘을 한꺼번에.
func test_the_ground_answers_at_the_body_not_at_the_lane_end() -> void:
	var was := Feedback.instance
	var home := EnemyFxSet.stage_now
	EnemyFxSet.stage_now = load("res://data/vfx/element/waki_dry_troop.tres")  # 한산
	_layer()
	var e := _launched("waegun_elite", Vector2(0, 150))
	var r := e.charge_run
	var b := EliteBrush.of(e)
	assert_object(b).is_not_null()
	assert_object(b.charge_hit).is_not_null()
	assert_bool(ChargeFx.road_only).is_false()
	assert_int(_count(get_tree().root, "ElementStrokeFx")).is_greater(0)
	assert_int(_count(get_tree().root, "BossHitFx")).is_equal(0)
	for i in 60:
		e._physics_process(DT)
		if r.burst:
			break
	assert_int(_count(get_tree().root, "BossHitFx")).is_equal(1)
	for i in 60:  # 다 미끄러질 때까지 두 번째는 없다 (공통 박자 SlamBeat와 겹치지 않게)
		e._physics_process(DT)
	ChargeFx.stood(e, r)
	assert_int(_count(get_tree().root, "BossHitFx")).is_equal(1)
	Feedback.instance = was
	EnemyFxSet.stage_now = home


func _layer() -> void:
	var stage: Node2D = auto_free(Node2D.new())
	add_child(stage)
	var fb := Feedback.new()
	fb.fx = FxLayer.new()
	stage.add_child(fb.fx)
	stage.add_child(fb)
	Feedback.instance = fb


## 땅 울림(SlamBeat)도 몸을 따른다: 달리는 도중 피한 것으로 맺어져도 그 자리에서 안 울리고, 섰을 때 한 번.
func test_the_ground_waits_for_the_body_after_an_early_dodge() -> void:
	var was := Feedback.instance
	_layer()
	var e := _launched("fg_clan_chief", Vector2(0, 340))
	var r := e.charge_run
	assert_bool(StrikeLeadData.skips(e, r.d)).override_failure_message(StrikeLeadData.key(e, r.d)).is_false()
	assert_bool(SlamBeat._bare_charge(e, r.d)).is_true()
	e.attack._evaded = true
	e._physics_process(DT)
	assert_object(e.charge_run).is_null()
	assert_int(GroundHitFx.shared()._live).is_equal(0)
	ChargeFx.stood(e, r)
	var n := GroundHitFx.shared()._live
	assert_int(n).is_greater(0)
	ChargeFx.stood(e, r)
	assert_int(GroundHitFx.shared()._live).is_equal(n)
	Feedback.instance = was


## '맞았다' 그림은 이번 돌진이 맞은 그 틀에만: 앞 공격이 맞았던 옛 값(last_hit)이 남아 있어도 달리는 동안엔 없다.
func test_a_grunt_flash_belongs_to_this_run() -> void:
	_flashes("fg_soldier")


func test_an_elite_flash_belongs_to_this_run() -> void:
	_flashes("waegun_elite")


func _flashes(id: String) -> void:
	var was := Feedback.instance
	_layer()
	var e := _launched(id, Vector2(0, 200), Callable(), true)
	var l := PaintFlashLayer.shared()
	assert_bool(e.attack.last_hit).is_false()
	assert_int(l.live_count()).is_equal(0)
	var r := e.charge_run
	for i in 60:
		e._physics_process(DT)
		assert_bool(l.live_count() > 0).is_equal(hero.health.current < 9999)
		if r.burst:
			break
	assert_int(l.live_count()).is_greater(0)
	Feedback.instance = was


## 빗나가 선 자리: 흰 번쩍·붓 호는 없고 (그새 last_hit이 다른 값이 되어도) 땅 울림과 먼지만.
func test_a_missed_run_never_says_hit() -> void:
	var was := Feedback.instance
	for id: String in ["fg_soldier", "waegun_elite", "fg_clan_chief"]:
		_layer()
		hero.health.current = 9999
		var e := _launched(id, Vector2(0, 260), Callable(), true)
		var r := e.charge_run
		hero.global_position = Vector2(900, 260)
		for i in 40:
			e._physics_process(DT)
		assert_object(e.charge_run).override_failure_message(id).is_null()
		assert_int(hero.health.current).is_equal(9999)
		e.attack.last_hit = true
		var road := _arts()
		ChargeFx.stood(e, r)
		assert_bool(r.burst and r.flashed).override_failure_message(id).is_true()
		assert_int(PaintFlashLayer.shared().live_count()).override_failure_message(id).is_equal(0)
		assert_int(_arts()).override_failure_message(id).is_equal(road)  # 군대의 밝은 맞닿음 그림도 없다
		if id != "fg_soldier":
			assert_int(GroundHitFx.shared()._live).override_failure_message(id).is_greater(0)
		e.free()
	Feedback.instance = was


## 군대 공용 맞닿음 그림 수 (그림 층의 조각).
func _arts() -> int:
	var n := 0
	var all: Array = Feedback.instance.fx.get_children()
	all.append(EnemyAttackFx.floor_layer())
	for l: Variant in all:
		if l is VfxDecals:
			n += (l as VfxDecals)._items.size() + (l as VfxDecals)._strips.size()
	return n


## 끝 틱에 섰다가 먼저, 맞음이 뒤에 와도: 맞았다 그림은 나오고 땅의 답은 한 번뿐.
func test_a_hit_right_after_the_stand_is_still_shown() -> void:
	var was := Feedback.instance
	_layer()
	var e := _launched("fg_clan_chief", Vector2(0, 340))
	var r := e.charge_run
	ChargeFx.stood(e, r)
	assert_int(PaintFlashLayer.shared().live_count()).is_equal(0)
	var n := GroundHitFx.shared()._live
	ChargeFx.hit(e, r)
	assert_int(PaintFlashLayer.shared().live_count()).is_greater(0)
	assert_int(GroundHitFx.shared()._live).is_equal(n)
	Feedback.instance = was


func _count(n: Node, kind: String) -> int:
	var c := int(n.get_script() != null and (n.get_script() as Script).get_global_name() == kind)
	for k in n.get_children():
		c += _count(k, kind)
	return c


## 기마는 제 그림(RiderFx)이 있으니 공용 터짐은 없다.
func test_riders_use_their_own() -> void:
	var e := _launched("fg_rider", Vector2(0, 260))
	assert_bool(e.charge_run.burst).is_true()
	assert_bool(SlamBeat._bare_charge(e, e.attack.data)).is_false()  # 공통 땅 울림도 두 번 안 난다


## 달리다 기절: 터짐 없이, 기절이 풀리기를 기다리지 않고 다음 틱에 한 번만 빗나감으로 맺는다.
func test_a_stun_mid_run_settles_at_once() -> void:
	for id: String in KINDS:
		var e := _launched(id, Vector2(0, 340))
		var r := e.charge_run
		var rider := r.burst
		var n := e.attack.strikes
		e._physics_process(DT)
		e._stun_left = 2.0
		e._stop_charge()
		e._physics_process(DT)
		assert_object(e.charge_run).override_failure_message(id).is_null()
		assert_int(e.attack.strikes).override_failure_message(id).is_equal(n + 1)
		assert_bool(e.attack.last_hit).is_false()
		for i in 20:
			e._physics_process(DT)
		assert_int(e.attack.strikes).is_equal(n + 1)
		assert_bool(r.burst).override_failure_message(id).is_equal(rider)
		e.free()


## 미끄러짐 없는 돌진의 끝 틱: 트윈이 먼저 끝나 있어도 그 틱의 피함을 이 돌진의 것으로 센다.
func test_an_evade_on_the_last_tick_still_counts() -> void:
	var e := _launched("waegun_elite", Vector2(0, 260), func(d: EnemyAttackData) -> void:
		d.slide_px = 0.0
		d.miss_overshoot = 0.0)
	assert_bool(ChargeRun.just_evaded(e, Vector2(0, 260))).is_true()
	e._charge_tw.custom_step(10.0)  # 트윈만 끝까지
	assert_bool(e.is_charging()).is_false()
	assert_object(e.charge_run).is_not_null()
	assert_bool(ChargeRun.just_evaded(e, Vector2(0, 260))).is_true()
	assert_bool(ChargeRun.just_evaded(e, Vector2(900, 260))).is_false()
	e._stop_charge()  # 끊긴 몸은 아니다
	assert_bool(ChargeRun.just_evaded(e, Vector2(0, 260))).is_false()
