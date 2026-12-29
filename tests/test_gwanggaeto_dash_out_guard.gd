extends GdUnitTestSuite
## 광개토 '가 버티기' (사용자 12-08): 내닫기를 다 쓴(남은 0) 채 휘두르면 그동안 받는 피해 ↓·끌기/밀치기 거리 ↓(무시는 안 함)·먹빛 테두리.
## 새 장치 없이 SwingGuardData(11-25 늘 켬 → 12-03 끔)에 only_dash_out 조건을 붙여 다시 씀. 18.3: 사용자 12-07 '켜, 수치는 추천대로'
## → ×0.85(guard/gwanggaeto_brace_085.tres)를 영웅 파일에 굳히고 시험 스위치는 뺌. 숫자는 데이터에서 읽는다 (기준 4절).

const GW_PATH := "res://data/heroes/gwanggaeto.tres"
const DT := 1.0 / 60.0

var _keep: SwingGuardData
var _gw: HeroData  # 잡아 둬야 캐시에 남는다 (test_off_is_old_game이 바꾼 값을 after_test에서 되돌리게)


func before_test() -> void:
	_gw = load(GW_PATH) as HeroData
	_keep = _gw.swing_guard


func after_test() -> void:
	_gw.swing_guard = _keep


func _player() -> Array:
	var h := load(GW_PATH) as HeroData
	var p: Player = auto_free(Player.new())
	var hp := Health.new()
	hp.name = "Health"
	p.add_child(hp)
	p.hero = h
	add_child(p)
	p.set_physics_process(false)
	var a := AutoAttack.new()
	a.name = "AutoAttack"
	a.player = p
	a.data = h.attack
	a.projectile_scene = preload("res://scenes/projectile.tscn")
	a.projectile_parent = self
	p.add_child(a)
	a.set_physics_process(false)
	return [p, a]


func _travel(p: Player, seconds: float) -> Vector2:
	var pos := Vector2.ZERO
	var t := 0.0
	while t < seconds:
		t += DT
		pos += p.compute_velocity(DT) * DT
	return pos


## 18.3 굳힘: 영웅 파일 = 켬 ×0.85 — '내닫기 다 썼을 때만'·밀림 줄임(무시는 안 함)·테두리.
func test_baked_on() -> void:
	var g := _keep
	assert_object(g).is_same(load("res://data/heroes/guard/gwanggaeto_brace_085.tres"))
	assert_bool(g.only_dash_out).is_true()
	assert_float(g.damage_taken_mult).is_equal_approx(0.85, 0.001)
	assert_float(g.cc_taken_mult).is_between(0.01, 0.99)
	assert_float(g.rim_color.a).is_greater(0.0)


## 버팀은 '휘두르는 중 + 내닫기 남은 0'일 때만. 내닫기가 하나라도 남으면 피해 그대로.
func test_braced_only_when_dash_out() -> void:
	var pa := _player()
	var p: Player = pa[0]
	var a: AutoAttack = pa[1]
	var g := p.hero.swing_guard
	a.busy_for(0.3)
	p.dash.charges = 1
	assert_bool(p.swing_braced()).is_false()
	var before := p.health.current
	p.apply_hit(20)
	assert_int(before - p.health.current).is_equal(20)
	p._hurt_cd = 0.0
	p._hurt_total = 0.0
	p.dash.charges = 0
	assert_bool(p.swing_braced()).is_true()
	before = p.health.current
	p.apply_hit(20)
	assert_int(before - p.health.current).is_equal(roundi(20 * g.damage_taken_mult))
	a.busy_for(0.0)
	a._since_strike = g.tail + 0.1  # 휘두르기가 끝나면 풀림
	assert_bool(p.swing_braced()).is_false()


## 버티는 동안 끌기·밀치기(광폭 밀고 당기기도 같은 길)·큰 한 방 밀림 거리 × cc_taken_mult.
func test_shorter_push_while_braced() -> void:
	var pa := _player()
	var p: Player = pa[0]
	(pa[1] as AutoAttack).busy_for(0.6)
	p.dash.charges = 0
	var k := p.hero.swing_guard.cc_taken_mult
	assert_bool(p.apply_control(self, Vector2(200, 0), 0.3)).is_true()
	assert_float(_travel(p, 0.4).x).is_equal_approx(200.0 * k, 1.0)
	p.cc_guard.tick(9.0)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2(-60, 0)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.damage = BigHit.DATA.min_damage + 10
	e.attack.data = d
	e.attack.hit_damage = func(_d: EnemyAttackData, _p: Player) -> int: return 30
	(pa[1] as AutoAttack).busy_for(0.6)
	var c := HeroCcFeelData.get_default()
	var px := c.big_push_px
	c.big_push_px = 120.0  # B1 값 고정 (18.3 기본도 120)
	EnemyActions.control(e, d, p)
	assert_float(_travel(p, c.big_push_time + 0.1).x).is_equal_approx(c.big_push_px * k, 1.0)
	c.big_push_px = px


## 끔(×1.0·조건 없음·테두리 없음, 18.1 값) = 장치가 아무것도 안 바꾼다: 내닫기 다 써도 피해·밀림 그대로.
func test_off_is_old_game() -> void:
	var off := SwingGuardData.new()
	off.damage_taken_mult = 1.0
	_gw.swing_guard = off
	var pa := _player()
	var p: Player = pa[0]
	(pa[1] as AutoAttack).busy_for(0.6)
	p.dash.charges = 0
	assert_bool(p.swing_guarded()).is_true()  # 그림 안 끊김(keep_pose)은 그대로
	var before := p.health.current
	p.apply_hit(20)
	assert_int(before - p.health.current).is_equal(20)
	p.cc_guard.tick(9.0)
	assert_bool(p.apply_control(self, Vector2(200, 0), 0.3)).is_true()
	assert_float(_travel(p, 0.4).x).is_equal_approx(200.0, 1.0)
	var rim := EvadeRim.new(p, null)
	assert_float(rim.strength()).is_equal(0.0)
	rim.free()


## 버티는 동안 먹빛 테두리 (EvadeRim, 그 색), 내닫기가 돌아오면 꺼짐.
func test_ink_rim_while_braced() -> void:
	var pa := _player()
	var p: Player = pa[0]
	(pa[1] as AutoAttack).busy_for(0.6)
	p.dash.charges = 0
	var rim := EvadeRim.new(p, null)
	assert_float(rim.strength()).is_equal(1.0)
	assert_that(rim.rim_color(1.0)).is_equal(p.hero.swing_guard.rim_color)
	p.dash.charges = 1
	assert_float(rim.strength()).is_equal(0.0)
	rim.free()


## 만주 밀어내기 '벽에 꽝': 버텨서 덜 밀린 것을 벽에 막힌 것으로 보지 않는다 (빈 땅에선 안 묶임, 검토 12-08).
func test_braced_push_in_open_ground_does_not_wall_slam() -> void:
	var d := EnemyAttackData.new()  # 만주 돌진 둘째 타(Gu_ride2, follow_up 안이라 무늬 목록엔 없음)의 묶기 칸
	d.push_distance = 320.0
	d.pull_time = 0.3
	d.wall_slam_root = 0.6
	var pa := _player()
	var p: Player = pa[0]
	(pa[1] as AutoAttack).busy_for(2.0)
	p.dash.charges = 0
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	BossBinds.wall_slam(e, d, p)
	p.global_position += Vector2(d.push_distance * p.cc_taken_scale(), 0)  # 버틴 만큼만 밀림 (빈 땅)
	for i in ceili((d.pull_time + 0.15) * Engine.physics_ticks_per_second):  # 벽 꽝은 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
		await get_tree().physics_frame
	assert_bool(p.cc_guard.rooted()).is_false()
