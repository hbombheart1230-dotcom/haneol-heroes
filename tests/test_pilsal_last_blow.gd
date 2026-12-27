extends GdUnitTestSuite
## 필살의 마지막 칼 (메인 12-28): 대장마다 똑같이 무겁다 — 제 그림이 있든 평소 획이든 당김·흔들림·멈춤이 정확히 한 번, 앞 타와 평소 공격에는 없다.

const BOSSES := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "silla_relief_chief", "yodong_murongxi",
	"jurchen_chieftain", "tsushima_pirate_chief", "four_garrisons_chief", "cc_frog", "mukpodo_squirrel", "chochungdo2_mantis"]

var _p: Player
var _sp: EnemySpawner
var _pulls := 0  # 방금 친 타의 당김 수 (예고·앞 당김 때문에 건너뛴 것도 부른 것)
var _shake := 0.0


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true
	_p = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	_p.add_child(h)
	_p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(_p)
	_p.set_physics_process(false)
	var f: Feedback = auto_free(Feedback.new())
	f.camera = auto_free(Camera2D.new())
	add_child(f.camera)
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	f.sfx_enabled = false
	f.player = _p
	add_child(f)
	_sp = auto_free(EnemySpawner.new())
	_sp.enemy_scene = load("res://scenes/enemy.tscn")
	_sp.target = _p
	add_child(_sp)
	_sp.set_physics_process(false)


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	Feedback.instance = null
	GameTime.tracing = false
	GameTime.trace.clear()
	GameTime.reset_all()
	EnemyAttack.active_windups = 0


## d를 친 순간 '필살 마지막 칼' 멈춤이 몇 번 걸리나.
func _stops(e: Enemy, d: EnemyAttackData, last: bool) -> int:
	e.attack.data = d
	e.attack.windup_serial += 1
	e.attack.aim_dir = Vector2.DOWN
	GameTime.reset_all()
	GameTime.tracing = true
	GameTime.trace.clear()
	Feedback.instance.trauma = 0.0
	var before := _asked()
	if last and BossFrame.of(e).pilsal_must_hit:
		PilsalRange.start(e)
		PilsalRange.lock_now(e)
		PilsalBlowFx.play(e)
		PilsalRange.clear(e)
	EnemyActions.on_attack_result(e, EnemyAttack.Result.MISSED)
	GameTime.tracing = false
	_pulls = _asked() - before
	_shake = Feedback.instance.trauma
	return GameTime.trace.filter(func(t: Array) -> bool: return t[5] == &"pilsal_boss").size()


func _asked() -> int:
	var cam := Feedback.instance.camera
	return int(cam.get_meta(PilsalCam.PLAYED, 0)) + int(cam.get_meta(PilsalCam.SKIPPED, 0))


func test_every_last_blow_stops_exactly_once() -> void:
	for id: String in BOSSES:
		var e := _sp.spawn_at(load("res://data/enemies/%s.tres" % id), Vector2(0, -200))
		e.set_physics_process(false)
		var bb := BossBigBeat.attach(e, e.data.boss_feel.big_beat)
		assert_object(bb).override_failure_message(id).is_not_null()
		var chain: Array[EnemyAttackData] = []
		var x := bb.data.attack
		while x and chain.size() < 8:
			chain.append(x)
			x = x.follow_up
		for i in chain.size():
			var last := i == chain.size() - 1
			assert_int(_stops(e, chain[i], last)).override_failure_message("%s %d번째 타" % [id, i + 1]).is_equal(int(last))
			assert_int(_pulls).override_failure_message("%s %d번째 타 당김" % [id, i + 1]).is_equal(int(last))
			if last:
				assert_float(_shake).override_failure_message(id + " 흔들림").is_greater_equal(PilsalCam.data().boss_trauma - 0.001)
		assert_int(_stops(e, e.data.attack if e.data.attack else EnemyAttackData.new(), false)).override_failure_message(id + " 평소 공격").is_equal(0)
		e.free()


## 갈로한은 말 떼와 함께 띠를 달린다: 필살 마지막 타에만 끝날 자리가 걸리고, 친 순간 다 쓰인다.
func test_galohan_rides_with_the_herd() -> void:
	var e := _sp.spawn_at(load("res://data/enemies/boss_general.tres"), Vector2(-40, -200))
	e.set_physics_process(false)
	var bb := BossBigBeat.attach(e, e.data.boss_feel.big_beat)
	var last := bb.data.attack
	while last.follow_up:
		last = last.follow_up
	for d: EnemyAttackData in [last, e.data.attack if e.data.attack else EnemyAttackData.new()]:
		e.attack.data = d
		e.attack.windup_serial += 1
		PilsalRange.start(e)
		PilsalRange.lock_now(e)
		var from := e.get_meta(PilsalRange.CENTER) as Vector2
		PilsalBlowFx.play(e)
		assert_bool(e.has_meta(PilsalShapeFx.RIDE)).is_equal(d == last)
		if d == last:
			assert_float((e.get_meta(PilsalShapeFx.RIDE) as Vector2).distance_to(from)).is_equal_approx(PilsalShapeFx.RIDE_PX, 0.01)
		PilsalRange.clear(e)
		EnemyActions.on_attack_result(e, EnemyAttack.Result.MISSED)
		assert_bool(e.has_meta(PilsalShapeFx.RIDE)).is_false()
