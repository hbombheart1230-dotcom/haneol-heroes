extends GdUnitTestSuite
## 적장 획은 맞기 전부터 그어져 맞는 틀에 다 그어진다 (35, StrikeLead), 큰 한 방의 숨 (SlamBeat). 진짜 자료와 진짜 길로 — 치는 때는 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	StrikeLeadData.data().every = true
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


func _open(id: String, move: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	for d: EnemyAttackData in e.data.patterns:
		if BossElementFx.move_id(d) == move:
			e.attack.data = d
	assert_str(BossElementFx.move_id(e.attack.data)).is_equal(move)
	e.attack._end_windup()
	e.attack.state = EnemyAttack.State.READY
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyAttackFx.windup(e)
	return e


func _strokes() -> Array:
	return Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return n is ElementStrokeFx and not n.is_queued_for_deletion())


## 예고 끝까지: [미리 그어지기 시작한 때 (치기 전 초), 치기까지 걸린 초].
func _run(e: Enemy) -> Array:
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	assert_object(lead).is_not_null()
	lead.set_process(false)
	var began := -1.0
	var t := 0.0
	while e.attack.state == EnemyAttack.State.WINDUP and t < 5.0:
		e.attack.tick(DT, e.global_position, null)
		t += DT
		if e.attack.state == EnemyAttack.State.WINDUP:
			lead._process(DT)
			if began < 0.0 and lead._on:
				began = e.attack.strike_left()
	return [began, t]


func test_stroke_is_whole_on_the_hit_frame() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	var d := e.attack.data
	var had := _strokes().size()
	var got := _run(e)
	assert_float(got[0]).is_between(StrikeLead.LEAD - 0.02, StrikeLead.LEAD)
	assert_float(got[1]).is_equal_approx(d.windup, DT * 1.5)  # 치는 때는 그대로
	var n := _strokes().size()
	assert_int(n).is_greater(had)
	EnemyAttackFx.strike(e)
	assert_int(_strokes().size()).is_equal(n)  # 두 번 긋지 않는다
	assert_float((_strokes().back() as ElementStrokeFx)._t).is_greater_equal((_strokes().back() as ElementStrokeFx).data.draw_on - 0.001)


func test_cut_windup_leaves_nothing() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	var had := _strokes().size()
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	lead.set_process(false)
	while e.attack.strike_left() > 0.05:
		e.attack.tick(DT, e.global_position, null)
		lead._process(DT)
	assert_int(_strokes().size()).is_greater(had)
	e.attack.cancel()
	lead._process(DT)
	assert_int(_strokes().size()).is_less_equal(had)


func test_turned_aim_is_drawn_again() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	_run(e)
	e.attack.aim_dir = e.attack.aim_dir.rotated(0.5)
	assert_bool(StrikeLead.land(e, e.attack.data)).is_false()


## 맞는 순간 터지는 그래픽은 원래 제때: 앞당기지 않는다.
func test_bursts_keep_their_own_time() -> void:
	var e := _open("boss_general", "도끼 내려찍기")
	assert_object(MetaRef.live(e, StrikeLead.META)).is_null()


## 숨: 몸의 시계만 꼭대기에서 멎고, 처음과 끝은 그대로 이어진다.
func test_breath_holds_at_the_top_only() -> void:
	var stop := 0.3
	assert_float(SlamBeat.shown_left(1.0, 1.0, stop)).is_equal_approx(1.0, 0.001)
	assert_float(SlamBeat.shown_left(stop + SlamBeat.BREATH, 1.0, stop)).is_equal_approx(stop, 0.001)
	assert_float(SlamBeat.shown_left(stop + 0.01, 1.0, stop)).is_equal_approx(stop, 0.001)
	assert_float(SlamBeat.shown_left(0.1, 1.0, stop)).is_equal(0.1)
	var was := 9.0
	for i in 61:
		var x := SlamBeat.shown_left(1.0 - i / 60.0, 1.0, stop)
		assert_float(x).is_less_equal(was)
		was = x
	assert_float(SlamBeat.shown_left(0.45, 0.5, stop)).is_equal(0.45)  # 짧은 예고는 나누지 않는다


## 제 붓 획(EliteBrush)을 가진 정예·중장과 돌진은 여기서 또 긋지 않는다: 어느 기술도 두 길이 함께 걸리지 않는다.
func test_never_two_leads_for_one_move() -> void:
	var led := 0
	for id in ["waegun_elite", "waegun_gunner_captain", "waegun_captain", "myeong_shadow", "myeong_inferno", "my_raid_warrior"]:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = load("res://data/enemies/%s.tres" % id)
		add_child(auto_free(e))
		e.set_physics_process(false)
		var own := EliteBrush.of(e)
		for d: EnemyAttackData in e.data.patterns + [e.data.attack]:
			if d == null:
				continue
			if EliteBrush.led(own, d) or d.kind == EnemyAttackData.Kind.CHARGE or FirePool.of(d):
				led += 1
				assert_bool(StrikeLead.fits(e, d)).override_failure_message("%s %s" % [id, d.resource_path]).is_false()
	assert_int(led).is_greater(0)


## 맞기 전의 획은 예고 원을 넘지 않고, 맞는 틀에 제 크기가 된다.
func test_stays_inside_the_telegraph_until_the_hit() -> void:
	var e := _open("waegun_commander", "군기 꽂기")
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	_run(e)
	assert_bool(lead._strokes.is_empty()).is_false()
	var kept: Array = lead._strokes.map(func(s: Array) -> Variant: return s[0])
	for x: Variant in kept:
		if x is ElementStrokeFx and x.line_len <= 0.0:
			assert_float(x.radius * maxf(x.spiral_in, x.spiral_out) * x.scale.x).is_less_equal(e.attack.data.radius + 0.5)
	assert_bool(StrikeLead.land(e, e.attack.data)).is_true()
	for x: Variant in kept:
		if x is ElementStrokeFx:
			assert_float(x.scale.x).is_equal(1.0)


## 미리 그은 그림도 맞는 틀에 가장 진하다 (몸을 덮는 오래된 그림으로 여겨 흐려지지 않게).
func test_picture_is_strongest_on_the_hit_frame() -> void:
	var e := _open("waegun_commander", "군기 꽂기")
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	_run(e)
	var arts: Array = lead._arts.duplicate()
	assert_bool(arts.is_empty()).is_false()
	StrikeLead.land(e, e.attack.data)
	for a: Array in arts:
		var it: Dictionary = a[1]
		if it.has("size") and a[0] is Array and it.has("rot"):
			assert_float(float(it["t"]) - float(it["early"])).is_equal_approx(0.0, 0.001)
			assert_float(float(it["life"]) - float(it["t"])).is_greater(0.1)


## 목록에 없는 기술은 예전 그대로: 미리 긋지 않고, 몸도 멈칫하지 않는다.
func test_skipped_move_is_untouched() -> void:
	StrikeLeadData.data().every = false
	var e := _open("waegun_commander", "군기 꽂기")
	assert_bool(StrikeLeadData.skips(e, e.attack.data)).override_failure_message(StrikeLeadData.key(e, e.attack.data)).is_true()
	assert_object(MetaRef.live(e, StrikeLead.META)).is_null()
	assert_bool(SlamBeat.breathes(e)).is_false()


## 다 그어진 획은 미리 그은 만큼 머물렀다가 마른다: 맞은 뒤 보이는 시간이 예전보다 짧지 않다.
func test_stroke_stays_as_long_as_before() -> void:
	var e := _open("waegun_commander", "부채바람 세 자락")
	var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
	_run(e)
	var x := _strokes().back() as ElementStrokeFx
	EnemyAttackFx.strike(e)
	var full := x.data.draw_on + x.delay
	var t := 0.0
	while is_instance_valid(x) and not x.is_queued_for_deletion() and t < 3.0:
		if is_instance_valid(lead) and not lead.is_queued_for_deletion():
			lead._process(DT)
		if x.is_processing():
			x._process(DT)
		t += DT
	assert_float(t).is_greater_equal(full + x.data.hold + x.data.dry - 0.05 if is_instance_valid(x) else full)


## 쓰는 목록은 판에서 복제한 대장(파일 이름 없음)에도 맞고, 적힌 이름은 모두 지금 있는 적이다.
func test_list_names_real_enemies() -> void:
	StrikeLeadData.data().every = false
	var names := {}
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData if f.trim_suffix(".remap").ends_with(".tres") else null
		if d:
			names[d.display_name] = true
	assert_int(StrikeLeadData.data().moves.size()).is_greater(100)
	for k in StrikeLeadData.data().moves:
		assert_bool(names.has(k.get_slice("/", 0))).override_failure_message(k).is_true()
	var e := _open("noryang_shimazu", "불판자 길")
	e.data = e.data.duplicate() as EnemyData
	assert_str(e.data.resource_path).is_empty()
	assert_bool(StrikeLeadData.skips(e, e.attack.data)).override_failure_message(StrikeLeadData.key(e, e.attack.data)).is_false()



## 맞기 전 그림의 크기 (순수): 띠는 폭까지, 부채꼴은 그 자리의 폭까지.
func test_room_is_the_telegraph() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.THRUST
	d.width = 80.0
	assert_float(StrikeLead.room(d, 200.0)).is_equal(80.0)
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 230.0
	d.angle_degrees = 90.0
	assert_float(StrikeLead.room(d, 0.0)).is_equal(460.0)
	assert_float(StrikeLead.room(d, 150.0)).is_equal_approx(113.1, 0.1)
	assert_float(StrikeLead.room(d, 229.0)).is_equal(24.0)
	d.kind = EnemyAttackData.Kind.SLAM
	assert_float(StrikeLead.room(d, 0.0)).is_equal(460.0)


## 맞기 전 획은 부채꼴 각 안에서만, 맞는 틀에 제 쓸기로 돌아온다.
func test_cone_strokes_stay_in_the_fan_until_the_hit() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 230.0
	d.angle_degrees = 100.0
	var x: ElementStrokeFx = auto_free(ElementStrokeFx.new())
	x.data = ElementStrokeData.new()
	x.radius = 156.0
	x.half = 0.9
	x.shift = 0.3
	StrikeLead.narrow(x, d, Vector2.RIGHT)
	x._build(0.0, 1.0)
	assert_float(StrikeLead.spill(x._pts, Vector2.RIGHT)).is_less_equal(deg_to_rad(50.0) + 0.001)
	assert_float(x.half).is_between(0.2, 0.9)


## 원소를 빌린 정예의 찌르기 (37): 획은 미리 긋되 끝 터짐은 맞는 틀에 한 번. 끊기면 터지지 않는다. 터짐은 실제 판처럼 EnemySpawner 밑에.
func test_borrowed_thrust_bursts_only_on_the_hit() -> void:
	var was := EnemyFxSet.stage_now
	EnemyFxSet.stage_now = load("res://data/vfx/element/galohan_earth.tres") as BossElementSet
	for cut: bool in [false, true]:
		var host := Node2D.new()
		host.name = "EnemySpawner"
		add_child(host)
		var tips := func() -> int: return host.get_children().filter(func(n: Node) -> bool: return n is BossHitFx).size()
		var had := _strokes().size()
		var e := _open("elite_warrior", "창 찌르기")
		if cut:
			var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
			lead.set_process(false)
			while e.attack.strike_left() > 0.04:
				e.attack.tick(DT, e.global_position, null)
				lead._process(DT)
			assert_int(_strokes().size()).is_greater(had)
			e.attack.cancel()
			lead._process(DT)
			assert_int(tips.call()).is_equal(0)
		else:
			_run(e)
			assert_int(_strokes().size()).is_greater(had)
			assert_int(tips.call()).is_equal(0)
			EnemyAttackFx.strike(e)
			assert_int(tips.call()).is_equal(1)
		remove_child(host)
		host.free()
	EnemyFxSet.stage_now = was
