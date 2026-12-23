extends GdUnitTestSuite
## 맞은 영웅의 몸 (사용자 12-23 "날리면 날아가고 날아가는 방향, 내려찍으면 넘어지고 짜부라지고, 띄우면 뜨고, 평타는"):
## 내려찍기는 안 뜨고 눌림, 쓸기는 칼 가는 쪽, 못 움직이는·무적 시간은 예전보다 안 김, 평타는 손을 안 뺏음, 3D 몸 동작.

const DT := 1.0 / 60.0
const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 12-23 전 (test/23.1): 날기 + 쓰러짐 초, 가장 먼 거리 px.
const BEFORE := {EnemyAttackData.Kind.CONE: 1.25, EnemyAttackData.Kind.CHARGE: 1.25, EnemyAttackData.Kind.THRUST: 1.25,
	EnemyAttackData.Kind.SLAM: 1.35, EnemyAttackData.Kind.SHOCKWAVE: 1.35}
const BEFORE_PX := {EnemyAttackData.Kind.CONE: 550.0, EnemyAttackData.Kind.CHARGE: 550.0, EnemyAttackData.Kind.THRUST: 550.0,
	EnemyAttackData.Kind.SLAM: 50.0, EnemyAttackData.Kind.SHOCKWAVE: 50.0}


func before_test() -> void:
	GameTime.reset_all()


func after_test() -> void:
	GameTime.reset_all()


func _d() -> HeroKnockData:
	return HeroKnockData.get_default()


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	var v := Node2D.new()
	v.name = "PlayerView"
	p.add_child(v)
	add_child(p)
	p.set_physics_process(false)
	p.health.max = 9999
	p.health.current = 9999
	return p


func _boss(at: Vector2, kind: EnemyAttackData.Kind, damage: int, aim: Vector2, side: int = 0) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	var ed := SOLDIER.duplicate() as EnemyData
	ed.is_boss = true
	e.data = ed
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	var a := EnemyAttackData.new()
	a.kind = kind
	a.damage = damage
	a.sweep_side = side
	e.attack.data = a
	e.attack.aim_dir = aim
	e.attack.state = EnemyAttack.State.WINDUP  # 치는 순간: 예고가 다 참 (남은 초 0)
	e.attack.hit_damage = func(_x: EnemyAttackData, _p: Player) -> int: return damage
	return e


func _big() -> int:
	return BigHit.DATA.min_damage + 5


## 맞은 순간부터 다시 움직일 수 있을 때까지: [초, 간 거리, 가장 높이 뜬 px].
func _knock(p: Player, e: Enemy) -> Array:
	assert_bool(HeroKnockRun.try_start(e, e.attack.data, p)).is_true()
	var t := 0.0
	var pos := Vector2.ZERO
	var top := 0.0
	while p.knock.active() and t < 5.0:
		t += DT
		pos += p.compute_velocity(DT) * DT
		top = maxf(top, p.knock.lift())
	return [t, pos.length(), top]


func test_slam_does_not_lift_and_skids_away() -> void:
	var p := _player()
	var r := _knock(p, _boss(p.global_position + Vector2(0, -80), EnemyAttackData.Kind.SLAM, _big(), Vector2.DOWN))
	assert_float(r[2]).is_equal(0.0)
	assert_float(r[1]).is_equal_approx(_d().slam_px, 1.0)  # 누운 채 예전 뜸만큼 적에게서 떨어진다
	assert_float(_d().slam_time + _d().slam_down).is_equal_approx(_d().launch_time + _d().down_time, 0.001)


func test_slam_squashes_flat_then_recovers() -> void:
	var p := _player()
	var fx: HeroKnockFx = auto_free(HeroKnockFx.new())
	fx.player = p
	add_child(fx)
	fx._process(DT)
	var v := p.get_node("PlayerView") as Node2D
	p.knock.start(HeroKnockData.Knock.SLAM, Vector2.DOWN, _d())
	p.compute_velocity(DT)
	fx._process(DT)
	assert_float(v.scale.y).is_less(0.5)
	assert_float(v.scale.x).is_greater(1.2)
	assert_float(v.position.y).is_equal(0.0)
	var tall := 0.0
	for i in 20:
		p.compute_velocity(DT)
		fx._process(DT)
		tall = maxf(tall, v.scale.y)
	assert_float(tall).is_greater(1.1)  # 튀어 올랐다가
	assert_vector(v.scale).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.01)


func test_control_loss_and_distance_never_longer_than_before() -> void:
	for kind: int in BEFORE:
		var p := _player()
		var r := _knock(p, _boss(p.global_position + Vector2(0, -80), kind, _big(), Vector2.DOWN, 1 if kind == EnemyAttackData.Kind.CONE else 0))
		assert_float(r[0]).override_failure_message("kind %d: %.3f s" % [kind, r[0]]).is_less_equal(float(BEFORE[kind]) + DT * 1.5)
		assert_float(r[1]).override_failure_message("kind %d: %.0f px" % [kind, r[1]]).is_less_equal(float(BEFORE_PX[kind]) + 2.0)
		assert_bool(p.is_invulnerable()).is_true()  # 일어난 뒤 보호 0.3초 그대로
		for i in ceili(_d().rise_invuln / DT) + 1:
			p.compute_velocity(DT)
		assert_bool(p.is_invulnerable()).is_false()


func test_sweep_follows_the_blade_both_ways() -> void:
	for side: int in [1, -1]:
		var p := _player()
		var e := _boss(p.global_position + Vector2(0, -120), EnemyAttackData.Kind.CONE, _big(), Vector2.DOWN, side)
		HeroKnockRun.try_start(e, e.attack.data, p)
		# 적이 아래(영웅)를 본다: side 1 = 적의 왼쪽(화면 오른쪽) → 오른쪽(화면 왼쪽)
		assert_float(p.knock.dir().x * side).override_failure_message("side %d dir %s" % [side, p.knock.dir()]).is_less(-0.4)
		assert_float(p.knock.dir().y).is_greater(0.3)  # 적 쪽으로는 안 감
		assert_int(p.knock.turn).is_equal(HeroKnock.Turn.SPIN)


func test_charge_and_thrust_directions() -> void:
	var p := _player()
	# 오른쪽으로 달리는 돌진, 영웅은 줄 위쪽 가장자리
	var c := _boss(p.global_position + Vector2(-200, 45), EnemyAttackData.Kind.CHARGE, _big(), Vector2.RIGHT)
	HeroKnockRun.try_start(c, c.attack.data, p)
	assert_float(p.knock.dir().x).is_greater(0.85)
	assert_float(p.knock.dir().y).is_less(-0.2)  # 서 있던 쪽(위)으로 비껴
	var q := _player()
	var t := _boss(q.global_position + Vector2(-200, 45), EnemyAttackData.Kind.THRUST, _big(), Vector2.RIGHT)
	HeroKnockRun.try_start(t, t.attack.data, q)
	assert_vector(q.knock.dir()).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)
	assert_int(q.knock.kind).is_equal(HeroKnockData.Knock.PUSH)


## 날아가는 첫 순간만 날아가는 쪽으로 늘어나고, 벽에 튕기면 없다. 끝나면 그림 변환이 남지 않는다.
func test_flight_stretch_is_short() -> void:
	var p := _player()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, _d())
	p.compute_velocity(DT)
	assert_float(HeroKnockFx.stretch_at(p.knock, _d()).x).is_equal_approx(_d().stretch - 1.0, 0.001)
	for i in ceili((_d().stretch_time + _d().stretch_fade) / DT) + 1:
		p.compute_velocity(DT)
	assert_vector(HeroKnockFx.stretch_at(p.knock, _d())).is_equal(Vector2.ZERO)
	var fx: HeroKnockFx = auto_free(HeroKnockFx.new())
	fx.player = p
	add_child(fx)
	var v := p.get_node("PlayerView") as Node2D
	fx._stretch(Vector2(0.1, 0.1))
	assert_bool(v.transform.is_equal_approx(Transform2D.IDENTITY)).is_false()
	fx._stretch(Vector2.ZERO)
	assert_bool(v.transform.is_equal_approx(Transform2D.IDENTITY)).is_true()


## 솟구침: 꼭대기에서 재주는 끝났고 팔다리를 활짝 편다. 예전 포물선보다 오래 높이 있다.
func test_launch_hangs_spread_at_the_top() -> void:
	var p := _player()
	var pose := HeroKnockPose.new()
	p.knock.start(HeroKnockData.Knock.LAUNCH, Vector2.DOWN, _d())
	p.knock.turn = HeroKnock.Turn.FLIP
	var high := 0
	while p.knock.flying():
		if p.knock.lift() > _d().launch_height * 0.75:
			high += 1
		if absf(p.knock.progress() - 0.5) < 0.03:
			pose.update(p.knock, HeroKnockPoseData.get_default())
			assert_float(pose.spread).is_greater(0.95)
			assert_float(pose.flip).is_equal_approx(-TAU, 0.01)
		p.compute_velocity(DT)
	assert_float(high * DT).is_greater(_d().launch_time * 0.55)  # 포물선이면 절반


## 끌려가다 쓰러지면 기운 몸이 돌아온다 (쓰러진 뒤엔 끌림 시계가 멈춤, 독립 검토 12-23). 실제 밀림은 예전처럼 적 반대쪽.
func test_drag_lean_ends_on_death_and_push_stays_away() -> void:
	var p := _player()
	var r: HeroCcReact = auto_free(HeroCcReact.new())
	r.player = p
	r.data = HeroCcFeelData.new()
	r.data.net_tex = null
	add_child(r)
	r._process(DT)
	var e := _boss(p.global_position + Vector2(-150, 0), EnemyAttackData.Kind.PULL, 8, Vector2.RIGHT)
	p.apply_control(e, Vector2(-100, 0), 0.5)
	for i in 20:
		r._process(DT)
	assert_float(absf(r.lean())).is_greater(0.05)  # 끌리는 동안 기운 채
	p.health.damage(p.health.current)
	for i in 20:
		r._process(DT)
	assert_float(r.lean()).is_equal(0.0)
	var q := _player()
	var s := _boss(q.global_position + Vector2(0, -100), EnemyAttackData.Kind.CONE, 8, Vector2.DOWN, 1)
	HitLog.cur = s
	q.apply_hit(8)
	HitLog.cur = null
	assert_vector(q.hurt_beat.dir).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)
	assert_float(q.hurt_beat.look_dir.x).is_less(-0.4)


## 적장에게 맞은 첫 순간 영웅을 효과 위로: 친 적이 위(뒤)에 있을 때만, 졸병·장판은 아님.
func test_drawn_over_effects_only_behind_the_hero() -> void:
	var over := []
	for y: float in [-100.0, 100.0]:
		var p := _player()
		var e := _boss(p.global_position + Vector2(0, y), EnemyAttackData.Kind.CONE, 8, Vector2.DOWN, 1)
		HitLog.cur = e
		p.apply_hit(8)
		HitLog.cur = null
		over.append(p.hurt_beat.over_left > 0.0)
	assert_array(over).is_equal([true, false])
	var q := _player()
	q.apply_hit(8)
	assert_float(q.hurt_beat.over_left).is_equal(0.0)


func test_push_and_slam_keep_the_landing_dash() -> void:
	for k: int in [HeroKnockData.Knock.SLAM, HeroKnockData.Knock.PUSH]:
		var p := _player()
		p.knock.start(k, Vector2.RIGHT, _d())
		var t := 0.0
		while p.knock.flying() and t < 2.0:
			t += DT
			p.compute_velocity(DT)
		assert_bool(p.knock.request_tech()).is_true()
		assert_bool(p.knock.active()).is_false()


func test_push_bounces_off_walls_slam_does_not() -> void:
	var p := _player()
	p.knock.start(HeroKnockData.Knock.PUSH, Vector2.RIGHT, _d())
	assert_bool(p.knock.wall_hit()).is_true()
	assert_vector(p.knock.fly_dir()).is_equal(Vector2.RIGHT)  # 몸은 처음 날아간 쪽 그대로
	p.knock.start(HeroKnockData.Knock.SLAM, Vector2.RIGHT, _d())
	assert_bool(p.knock.wall_hit()).is_false()


## 평타: 꼴과 쪽만 다르고 손은 그대로 — 바로 걷고 내닫을 수 있고, 밀림은 예전과 같은 px.
func test_basic_attack_keeps_control_and_picks_a_style() -> void:
	var want := {EnemyAttackData.Kind.CONE: HeroBlow.Style.SWEEP, EnemyAttackData.Kind.THRUST: HeroBlow.Style.THRUST,
		EnemyAttackData.Kind.SLAM: HeroBlow.Style.SLAM, EnemyAttackData.Kind.SHOCKWAVE: HeroBlow.Style.RISE}
	for kind: int in want:
		var p := _player()
		var e := _boss(p.global_position + Vector2(0, -100), kind, 8, Vector2.DOWN, 1 if kind == EnemyAttackData.Kind.CONE else 0)
		HitLog.cur = e
		assert_bool(p.apply_hit(8)).is_true()
		HitLog.cur = null
		EnemyActions.control(e, e.attack.data, p)
		assert_bool(p.knock.active()).is_false()
		assert_int(p.hurt_beat.style).is_equal(want[kind])
		var pos := Vector2.ZERO
		for i in 20:
			pos += p.compute_velocity(DT) * DT
		assert_float(pos.length()).is_equal_approx(HurtFeelData.get_default().push_px, 1.0)
		assert_bool(p.request_dash(Vector2.UP)).is_true()


func test_other_hits_keep_the_plain_flinch() -> void:
	assert_int(HeroBlow.small_style(null, &"attack", false)).is_equal(HeroBlow.Style.PLAIN)
	assert_int(HeroBlow.small_style(null, &"mark", true)).is_equal(HeroBlow.Style.SLAM)
	assert_int(HeroBlow.small_style(null, &"mark", false)).is_equal(HeroBlow.Style.PLAIN)
	var e := _boss(Vector2(0, -100), EnemyAttackData.Kind.CONE, 8, Vector2.DOWN, 1)
	assert_int(HeroBlow.small_style(e, &"arrow", false)).is_equal(HeroBlow.Style.PLAIN)
	e.attack.data.hurt_style = HeroBlow.Style.SLAM  # 자료가 정하면 그것 (시마즈 내려베기: 띠 모양이지만 위에서)
	assert_int(HeroBlow.small_style(e, &"attack", false)).is_equal(HeroBlow.Style.SLAM)
	e.attack._timer = 0.3  # 아직 겨누는 중인데 맞음 = 이 공격이 아니다 (그림자 분신)
	assert_int(HeroBlow.small_style(e, &"attack", false)).is_equal(HeroBlow.Style.PLAIN)
	e.attack._timer = 0.0
	e.data.is_boss = false
	assert_int(HeroBlow.small_style(e, &"attack", false)).is_equal(HeroBlow.Style.PLAIN)  # 졸병은 예전 그대로


## 열두 대장의 큰 부채꼴 (제 밀치기 없는 것)은 칼 가는 쪽이 정해져 있다. 필살 사슬의 옛 동작(3D 전용 동작 없음)은 뺀다.
func test_every_boss_big_sweep_has_a_side() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var e := load("res://data/enemies/" + f) as EnemyData
		if e == null or not e.is_boss:
			continue
		n += 1
		var list: Array = e.patterns.duplicate()
		for ph in e.phases:
			list.append_array(ph.patterns)
		if e.boss_feel and e.boss_feel.draw_pool:
			list.append_array(e.boss_feel.draw_pool.skills)
		for a: EnemyAttackData in list:
			var x := a
			for i in 6:
				if x == null:
					break
				if x.kind == EnemyAttackData.Kind.CONE and BigHit.is_big(x) and x.push_distance <= 0.0:
					assert_int(x.sweep_side).override_failure_message("%s %s" % [f, x.resource_scene_unique_id]).is_not_equal(0)
				x = x.follow_up
	assert_int(n).is_equal(12)


func test_every_hero_has_both_body_clips() -> void:
	var pd := HeroKnockPoseData.get_default()
	for id: String in HEROES:
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		for k in [pd.fly_anim, pd.fall_anim]:
			var c := d.clip(String(k))
			assert_bool(c.is_empty()).override_failure_message("%s %s" % [id, k]).is_false()
			var a := load(String(c["file"])) as Animation
			assert_float(a.length).is_greater_equal(pd.lie_fly if k == pd.fly_anim else pd.lie_fall)


func test_pose_lies_along_the_flight_and_stands_up_in_time() -> void:
	var pd := HeroKnockPoseData.get_default()
	var p := _player()
	var pose := HeroKnockPose.new()
	p.knock.start(HeroKnockData.Knock.FLY, Vector2.LEFT, _d())
	p.knock.turn = HeroKnock.Turn.FLIP
	var turned := false
	var last := 0.0
	while p.knock.active():
		assert_bool(pose.update(p.knock, pd)).is_true()
		assert_vector(pose.face).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)  # 등 쪽으로 날아가 눕는다
		turned = turned or absf(pose.flip) > 1.0
		last = pose.time
		p.compute_velocity(DT)
	assert_bool(turned).is_true()
	assert_float(last).is_equal_approx(pd.rise_to, 0.12)  # 끝날 때는 거의 일어나 있다
	assert_bool(pose.update(p.knock, pd)).is_false()


## 3D 무릎 꺾기는 엉덩이를 내리고 (발은 제자리), 끄면 뼈대에 손대지 않는다.
func test_body_bend_lowers_the_hips() -> void:
	var d := load("res://data/live3d/yi_sun_sin.tres") as Live3DHeroData
	var r: Node = auto_free(Rig.new())
	add_child(r)
	r.setup(d, {})
	var sk := r.pivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var got := {}
	sk.skeleton_updated.connect(func() -> void:
		for b in ["Hips", "LeftFoot"]:
			got[b] = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin)
	r.play_body("idle", true, 0.0, 0.0)
	for i in 4:
		await get_tree().process_frame
	var hips: Vector3 = got["Hips"]
	var foot: Vector3 = got["LeftFoot"]
	r.set_body(Vector2.ZERO, 0.0, 0.0, deg_to_rad(40.0))
	for i in 3:
		await get_tree().process_frame
	assert_float((got["Hips"] as Vector3).y).is_less(hips.y - 0.05)
	assert_float((got["LeftFoot"] as Vector3).distance_to(foot)).is_less(0.08)
	r.set_body(Vector2.ZERO, 0.0, 0.0, 0.0)
	assert_bool(r._bend.active).is_false()
