extends GdUnitTestSuite
## 판마다 역사 한 장면 (12-16 안 가): 되풀이 아군 사건 셋은 판에서 빠지고, 판마다 한 번 오는 장면(SetPieceTrigger)이 붙는다.
## 장면은 우두머리 피해·밀림 0, 적장 절반, 장면 동안 새 적 예고·다른 사건 멈춤 (SetPieceHush).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const YI := preload("res://data/heroes/yi_sun_sin.tres")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const SET_PIECES := {
	"hansan_1592": "hansan_crane_wing", "myeongnyang_1597": "myeongnyang_anwi", "noryang_1598": "noryang_joint_fire",
	"yodong_402": "yodong_sukgun", "gyeongbokgung_1433": "gyeongbok_juhwa", "tsushima_1419": "tsushima_gihae",
	"four_garrisons_1443": "four_garrisons_pajeo", "chochungdo": "chochungdo_butterflies",
	"chochungdo2_garden": "ojuk_dream_dragon", "mukpodo_garden": "mukpodo_ripe_grapes",
	"manchuria_395": "manchuria_gaema", "silla_relief_400": "silla_relief_cavalry",
}

var _now := 100.0


func before_test() -> void:
	_now = 100.0
	EnemyAttack.clock = func() -> float: return _now
	EnemyAttack.active_windups = 0
	SetPieceHush.reset()


func after_test() -> void:
	EnemyAttack.clock = Callable()
	SetPieceHush.reset()
	for n in get_children():
		if n is StageHazards:
			n.free()


func _piece(n: String) -> BattleEventData:
	return load("res://data/stages/setpieces/%s.tres" % n) as BattleEventData


func _lists(stage: String) -> Array:
	var t := load("res://data/stages/%s.tres" % stage) as StageTheme
	var out: Array = []
	if not t.hazards.is_empty():
		out.append(t.hazards)
	for z in t.zones:
		if z and not z.hazards.is_empty():
			out.append(z.hazards)
	return out


func _host(last_wave: bool) -> StageHazards:
	var hz := StageHazards.new()
	add_child(hz)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	h.current = 100
	p.add_child(h)
	add_child(p)
	p.hero = YI
	p.set_physics_process(false)
	hz.player = p
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	var ws := WaveSetData.new()
	ws.waves = [WaveData.new(), WaveData.new()] as Array[WaveData]
	sp.waves = WaveRunner.new(ws)
	sp.waves.index = 1 if last_wave else 0
	sp.waves.phase = WaveRunner.Phase.RUN
	hz.spawner = sp
	return hz


func _enemy(boss: bool, elite: bool) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	var d := SOLDIER.duplicate() as EnemyData
	d.is_boss = boss
	d.is_elite = elite
	e.data = d
	return e


func test_set_piece_data() -> void:
	for n: String in SET_PIECES.values():
		var d := _piece(n)
		assert_object(d).override_failure_message(n).is_not_null()
		assert_bool(d.is_set_piece()).override_failure_message(n).is_true()
		assert_int(d.side).is_equal(BattleEventData.Camp.ALLY)
		assert_int(d.hits).override_failure_message(n).is_equal(BattleEventData.Hits.ENEMIES)
		assert_int(d.hero_damage).is_equal(0)
		assert_float(d.commander_scale).is_equal(0.5)
		assert_object(d.show).override_failure_message(n).is_not_null()
		for c: Color in [d.tell_color(), d.show.shot_color, d.show.puff_color]:  # 빨강(적 예고)·금색(무력화 성공) 아님
			assert_bool(c.r - maxf(c.g, c.b) < 0.25).override_failure_message("%s %s" % [n, c]).is_true()


func test_stages_have_one_set_piece_and_no_recurring_ally_event() -> void:
	for stage: String in SET_PIECES.keys():
		for list: Array in _lists(stage):
			var pieces := 0
			for h in list:
				var d := h as BattleEventData
				if d == null:
					continue
				assert_bool(d.side == BattleEventData.Camp.ALLY and not d.is_set_piece()) \
					.override_failure_message("%s: 되풀이 아군 사건 %s" % [stage, d.resource_path]).is_false()
				pieces += 1 if d.is_set_piece() else 0
			assert_int(pieces).override_failure_message(stage).is_equal(1)


func test_cavalry_flipbook_cells_fit_sheet() -> void:
	var sh := load("res://data/vfx/ally/setpiece/goguryeo_cavalry.tres") as AllyShowData
	assert_object(sh.body_sheet).is_not_null()
	assert_int(sh.kind).is_equal(AllyShowData.Kind.RIDERS)
	var rows := ceili(float(sh.body_frames) / sh.body_cols)
	var need := sh.body_region.position + sh.body_region.size * Vector2(sh.body_cols, rows)
	assert_float(need.x).is_less_equal(sh.body_sheet.get_width())
	assert_float(need.y).is_less_equal(sh.body_sheet.get_height())


func test_share_boss_zero_commander_half() -> void:
	var d := _piece("hansan_crane_wing")
	assert_float(SetPieceTrigger.share(d, _enemy(true, false))).is_equal(0.0)
	assert_float(SetPieceTrigger.share(d, _enemy(false, true))).is_equal(0.5)
	assert_float(SetPieceTrigger.share(d, _enemy(false, false))).is_equal(1.0)
	var clock_ev := load("res://data/stages/hazards/hansan_allied_barrage.tres") as BattleEventData  # 되풀이 사건은 그대로 1
	assert_float(SetPieceTrigger.share(clock_ev, _enemy(true, false))).is_equal(1.0)


func test_hush_blocks_events_for_its_time() -> void:
	var hz := _host(true)
	assert_bool(hz.event_free(null)).is_true()
	SetPieceHush.begin(2.0)
	assert_bool(SetPieceHush.holding()).is_true()
	assert_bool(hz.event_free(null)).is_false()
	_now += 2.1
	assert_bool(SetPieceHush.holding()).is_false()
	assert_bool(hz.event_free(null)).is_true()


func test_last_wave_piece_fires_once() -> void:
	var hz := _host(false)
	hz.setup([_piece("hansan_crane_wing")] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	for i in 20:  # 마지막 물결 전에는 안 온다
		ev._physics_process(0.5)
	assert_int(ev.strikes).is_equal(0)
	assert_bool(ev.clock.warning()).is_false()
	hz.spawner.waves.index = 1
	var warned_at := -1
	for i in 40:
		ev._physics_process(0.1)
		_now += 0.1
		if warned_at < 0 and ev.clock.warning():
			warned_at = i
	assert_int(warned_at).is_greater_equal(14)  # trigger_delay 1.5초 뒤
	assert_int(ev.strikes).is_equal(1)
	for i in 400:  # 한 번만
		ev._physics_process(0.1)
		_now += 0.1
	assert_int(ev.strikes).is_equal(1)


func test_strike_skips_boss_halves_commander_and_holds() -> void:
	var hz := _host(true)
	var d := _piece("chochungdo_butterflies")
	hz.setup([d] as Array[StageHazardData])
	var ev := hz.get_child(0) as BattleEvent
	var foes: Array[Enemy] = []
	for k in 3:
		var e: Enemy = ENEMY_SCENE.instantiate()
		var ed := SOLDIER.duplicate() as EnemyData
		ed.is_boss = k == 0
		ed.is_elite = k == 1
		e.data = ed
		add_child(auto_free(e))
		e.set_physics_process(false)
		e.global_position = Vector2(k * 10, 0)
		e.health.max = 999
		e.health.current = 999
		foes.append(e)
	ev.spots = PackedVector2Array([Vector2.ZERO])
	ev.strike()
	assert_int(foes[0].health.current).is_equal(999)
	assert_int(foes[1].health.current).is_equal(999 - roundi(d.enemy_damage * 0.5))
	assert_int(foes[2].health.current).is_equal(999 - d.enemy_damage)
	assert_float(foes[0].attack.hold_left).is_equal(0.0)
	assert_float(foes[1].attack.hold_left).is_equal_approx(d.enemy_hold * 0.5, 0.001)
	assert_float(foes[2].attack.hold_left).is_equal_approx(d.enemy_hold, 0.001)


func test_dragon_path_and_window() -> void:
	assert_float(AllyDragonPainter.head_p(0.0, 0.9)).is_equal_approx(0.5, 0.0001)
	assert_float(AllyDragonPainter.head_p(0.45, 0.9)).is_equal_approx(1.0, 0.0001)
	var s := _piece("ojuk_dream_dragon").show
	assert_int(s.kind).is_equal(AllyShowData.Kind.DRAGON)
	assert_float(AllyShowPlan.after_window(s, 0.0)).is_greater_equal((0.5 + s.dragon_len) * s.dragon_time)
