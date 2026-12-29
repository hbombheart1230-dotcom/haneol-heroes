extends GdUnitTestSuite
## 대형 걸어 들어오기 (12-13 A, OffscreenCatchupData.formation_walk_in): 가운데가 화면 밖이면 멈춤·장전 동안에도 영웅 쪽으로 걷고
## 겨누지 않는다. 화면 안쪽에 들면 halt_time 뒤 겨눔(예고)이 먼저 — 들어오자마자 쏘지 않는다. 장전 시간은 그대로 (사격 간격 안 줄어듦).

const GUNNER := preload("res://data/enemies/waegun_gunner.tres")

var cam: Camera2D
var sp: EnemySpawner
var hero: Player


func before_test() -> void:
	OffscreenCatchup.reset()
	cam = Camera2D.new()
	cam.position_smoothing_enabled = false
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	hero = Player.new()  # 겨눔(begin_windup)은 진짜 영웅이 있어야 시작된다 (charge_cancel_rig와 같은 차림)
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	hero.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(hero)
	hero.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.active = false
	add_child(sp)
	sp.target = hero
	await get_tree().process_frame
	hero.global_position = CameraView.rect(get_viewport()).get_center()


func after_test() -> void:
	OffscreenCatchup.reset()
	if is_instance_valid(cam):
		cam.queue_free()
	if is_instance_valid(hero):
		hero.queue_free()


func _data() -> FormationData:
	var d := FormationData.new()
	d.shape = FormationData.Shape.LINE
	d.count = 1
	d.member = GUNNER
	d.halt_time = 0.35
	d.reload_time = 2.4
	d.move_time = 2.6
	d.stop_range = 360.0
	return d


## 화면 위 밖 멀리에 선 대형, 멈춤 단계 (막 겨누려는 참).
var member: Enemy


func _brain(d: FormationData) -> FormationBrain:
	var r := CameraView.rect(get_viewport())
	var b := FormationBrain.new(d, sp, Vector2(r.get_center().x, r.position.y - 400.0), Vector2.DOWN)
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = GUNNER
	b.join(e, 0)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = b.anchor
	member = e
	b.cycle._go(FormationCycle.Phase.HALT, 0.0)
	return b


func test_cycle_holds_halt_while_walking_in() -> void:
	var d := _data()
	var c := FormationCycle.new(d)
	c._go(FormationCycle.Phase.HALT, 0.0)
	for i in 30:
		c.tick(0.1, false, true, true)
	assert_int(c.phase).is_equal(FormationCycle.Phase.HALT)  # 화면 밖: 겨누지 않음
	c.tick(0.1, false, true, false)
	assert_int(c.phase).is_equal(FormationCycle.Phase.HALT)  # 들어온 순간에도 바로 안 겨눔 (멈춤 시간 다시)
	c.tick(0.3, false, true, false)
	assert_int(c.phase).is_equal(FormationCycle.Phase.AIM)


func test_reload_still_counts_while_walking_in() -> void:
	var c := FormationCycle.new(_data())
	c._go(FormationCycle.Phase.RELOAD, 2.4)
	c.tick(1.0, false, true, true)
	assert_int(c.phase).is_equal(FormationCycle.Phase.RELOAD)  # 장전은 줄지 않음
	c.tick(1.5, false, true, true)
	assert_int(c.phase).is_equal(FormationCycle.Phase.MOVE)


func test_offscreen_formation_walks_in_then_aims_after_halt() -> void:
	# 구성원은 자기 자리를 따라 다닌다 (시험에서는 물리를 꺼서 손으로 옮김). 예고(겨눔 windup)는 화면 안쪽에 든 뒤 halt_time이 지나야 시작.
	var d := _data()
	var b := _brain(d)
	var y0 := b.anchor.y
	var wound_off := false
	var entered_t := -1.0
	var wind_t := -1.0
	var t := 0.0
	for i in 600:
		t += 1.0 / 60.0
		b.tick(1.0 / 60.0)
		member.global_position = b.slot_point(0)
		var inside := OffscreenCatchup.hold_ready(get_viewport(), b.anchor)
		var winding := member.attack.state == EnemyAttack.State.WINDUP
		if winding and not inside:
			wound_off = true
		if inside and entered_t < 0.0:
			entered_t = t
		if winding:
			wind_t = t
			break
	assert_float(b.anchor.y).is_greater(y0 + 300.0)  # 멈춤 단계에도 걸어 들어옴
	assert_bool(wound_off).is_false()  # 화면 밖에서 예고 없음
	assert_float(entered_t).is_greater(0.0)
	assert_float(wind_t).is_greater(0.0)  # 들어온 뒤 예고가 실제로 나온다
	assert_float(wind_t - entered_t).is_greater_equal(d.halt_time - 0.02)  # 들어온 뒤 멈춤 시간이 지나야


func test_switch_off_keeps_old_cycle() -> void:
	OffscreenCatchup.get_default().formation_walk_in = false
	var d := _data()
	var b := _brain(d)
	var y0 := b.anchor.y
	for i in 30:
		b.tick(1.0 / 60.0)
	assert_int(b.cycle.phase).is_not_equal(FormationCycle.Phase.HALT)  # 예전처럼 화면 밖에서도 겨눔 단계로 (쏘기는 shot_ok가 막음)
	assert_float(b.anchor.y).is_equal_approx(y0, 0.01)


func test_hold_ring_latches_after_walking_in_during_halt() -> void:
	# 제자리 둘레: 멈춤 단계에 걸어 들어와도 화면 안쪽에 들면 '섰음' — 그 뒤 영웅이 멀어져도 다시 따라오지 않는다.
	var d := _data()
	d.move = FormationData.Move.HOLD
	var b := _brain(d)
	for i in 600:
		b.tick(1.0 / 60.0)
		if b._held:
			break
	assert_bool(b._held).is_true()
	var a0 := b.anchor
	hero.global_position += Vector2(0, 2000)
	for i in 120:
		b.tick(1.0 / 60.0)
	assert_float(b.anchor.distance_to(a0)).is_less(1.0)


func test_walk_in_speed_keeps_up_with_the_hero_then_drops_inside() -> void:
	# ① 걸어 들어오는 가운데는 영웅 걷는 속도 × walk_in_hero_mult 이상, 화면 안에 들면 원래 속도 (_walk_speed 0).
	hero.move_speed = 393.0
	var d := _data()
	var b := _brain(d)
	var a0 := b.anchor
	b.tick(1.0 / 60.0)
	var want := 393.0 * OffscreenCatchup.get_default().walk_in_hero_mult / 60.0
	assert_float(b.anchor.distance_to(a0)).is_greater_equal(want - 0.01)
	assert_float(b.walk.speed).is_greater_equal(393.0)
	for i in 600:
		b.tick(1.0 / 60.0)
		member.global_position = b.slot_point(0)  # 구성원도 따라 들어온다 (밖에 남으면 구성원 밖 걸어 들어오기가 이어짐)
		if FormationWalkIn.inside(b, get_viewport()):  # 쏘는 줄은 몸 가운데까지 들어와야 다 온 것 (12-29)
			break
	b.tick(1.0 / 60.0)
	assert_float(b.walk.speed).is_equal(0.0)


func test_member_follows_walk_in_speed() -> void:
	hero.move_speed = 393.0
	var b := _brain(_data())
	b.tick(1.0 / 60.0)
	member.global_position = b.slot_point(0) + Vector2(0, -300)  # 자리에서 멀리 처짐
	assert_float(b.steer(member).length()).is_greater_equal(b.walk.speed * OffscreenCatchup.get_default().member_follow_mult - 0.01)


func test_fit_side_squeezes_line_width_only() -> void:
	# ② 노량 총수 줄 10명 × 64px ≈ 576px → 화면 폭 안으로. 깊이(영웅 쪽)는 그대로, 가운데도 그대로.
	var d := FormationData.new()
	d.shape = FormationData.Shape.LINE
	d.spacing = 64.0
	d.rows = 1
	var o := FormationLayout.offsets(d, 10, Vector2.DOWN)
	var f := FormationLayout.fit_side(d, o, Vector2.DOWN, 250.0)
	assert_float(f[9].x - f[0].x).is_equal_approx(250.0, 0.01)
	assert_float(f[0].x + f[9].x).is_equal_approx(0.0, 0.01)
	for p in f:
		assert_float(p.y).is_equal_approx(0.0, 0.001)
	assert_float(FormationLayout.fit_side(d, o, Vector2.DOWN, 1000.0)[0].x).is_equal_approx(o[0].x, 0.001)  # 이미 들어오면 그대로
	d.shape = FormationData.Shape.RING
	assert_float(FormationLayout.fit_side(d, o, Vector2.DOWN, 250.0)[0].x).is_equal_approx(o[0].x, 0.001)  # 줄·호만


func test_arc_fit_keeps_depth() -> void:
	var d := FormationData.new()
	d.shape = FormationData.Shape.ARC
	d.spacing = 70.0
	d.radius = 300.0
	var o := FormationLayout.offsets(d, 9, Vector2.DOWN)
	var f := FormationLayout.fit_side(d, o, Vector2.DOWN, 200.0)
	for i in o.size():
		assert_float(f[i].y).is_equal_approx(o[i].y, 0.001)
	assert_float(f[8].x - f[0].x).is_less_equal(200.01)


func test_blocked_walk_in_gives_up_and_aims() -> void:
	# 걸을 수 있는 곳 끝에 막혀 가운데가 화면에 못 들면 walk_in_stall 뒤 예전처럼 멈춤 → 겨눔 (멈춤에 갇히지 않게).
	var r := CameraView.rect(get_viewport())
	sp.arena_rect = Rect2(r.position.x, r.position.y - 600.0, r.size.x, 100.0)  # 화면 위 밖 띠만 걸을 수 있음
	var b := _brain(_data())
	var left := false
	for i in 180:
		b.tick(1.0 / 60.0)
		if b.cycle.phase != FormationCycle.Phase.HALT:
			left = true
			break
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), b.anchor)).is_false()
	assert_bool(left).is_true()


func test_members_off_walks_in_even_with_centre_on_screen() -> void:
	# 가운데는 화면 안인데 구성원 절반 이상이 밖이고 영웅과 stop_range보다 멀면 걸어 들어온다 (12-13 다음 손잡이).
	var r := CameraView.rect(get_viewport())
	var d := _data()
	d.stop_range = 100.0
	var b := _brain(d)
	b.anchor = r.position + Vector2(60, 160)  # 화면 안 (쏘는 줄이라 몸 가운데까지, 12-29)
	member.global_position = r.position - Vector2(200, 200)  # 구성원은 밖
	assert_bool(OffscreenCatchup.hold_ready(get_viewport(), b.anchor)).is_true()
	assert_bool(b.walk.active(b, hero)).is_true()
	member.global_position = r.get_center() + Vector2(0, -120)  # 구성원 안
	assert_bool(b.walk.active(b, hero)).is_false()
	member.global_position = r.position - Vector2(200, 200)
	d.stop_range = b.anchor.distance_to(hero.global_position) + 1.0  # 이미 쏠 거리 안: 더 다가오지 않음
	assert_bool(b.walk.active(b, hero)).is_false()
	d.stop_range = 100.0
	OffscreenCatchup.get_default().members_off_ratio = 0.0  # 끔: 가운데만 본다
	assert_bool(b.walk.active(b, hero)).is_false()


func test_members_off_ratio_counts_half() -> void:
	var r := CameraView.rect(get_viewport())
	var d := _data()
	d.count = 2
	var b := _brain(d)
	var e2: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e2.data = GUNNER
	b.join(e2, 1)
	add_child(auto_free(e2))
	e2.set_physics_process(false)
	member.global_position = r.get_center()
	e2.global_position = r.position - Vector2(300, 0)
	assert_bool(FormationWalkIn.members_off(b, get_viewport(), 0.5)).is_true()  # 둘 중 하나 = 절반
	assert_bool(FormationWalkIn.members_off(b, get_viewport(), 0.75)).is_false()


func test_walk_in_gives_up_after_max_time() -> void:
	# 구성원이 밖에 남아(자리로 못 감) 가운데만 계속 걸어도 walk_in_max 뒤 그 주기는 그만 → 겨눔으로.
	var r := CameraView.rect(get_viewport())
	var d := _data()
	d.stop_range = 0.0
	var b := _brain(d)
	OffscreenCatchup.get_default().walk_in_max = 0.5
	var left := false
	for i in 120:
		b.tick(1.0 / 60.0)
		member.global_position = r.position - Vector2(300, 300)  # 구성원은 밖에 묶임
		if b.cycle.phase != FormationCycle.Phase.HALT:
			left = true
			break
	assert_bool(left).is_true()


func test_brain_fits_line_on_portrait_screen() -> void:
	# ② 세로 화면이면 대형 자리 옆 폭이 fit_width 안 (FormationBrain._layout).
	var root := get_tree().root
	var old := root.size
	root.size = Vector2i(330, 587)
	await get_tree().process_frame
	var w := OffscreenCatchup.fit_width(get_viewport())
	var d := _data()
	d.count = 10
	d.spacing = 64.0
	var b := FormationBrain.new(d, sp, CameraView.rect(get_viewport()).get_center(), Vector2.DOWN)
	var lo := INF
	var hi := -INF
	for i in 10:
		lo = minf(lo, b.slot_point(i).x)
		hi = maxf(hi, b.slot_point(i).x)
	root.size = old
	await get_tree().process_frame
	assert_float(w).is_greater(0.0)
	assert_float(hi - lo).is_less_equal(w + 0.5)
