extends GdUnitTestSuite
## 영웅 제어 B (사용자 12-08): B0 보이게(움찔·소리·묶임 먹 그물) + B1 큰 한 방 밀림. 18.3: 사용자 12-07 '켜, 수치는 추천대로'
## → 보이게 켬·밀림 120px를 자원(hero_cc_feel.tres)에 굳히고 시험 스위치는 뺌. 끄면(show 거짓·0px) 제어 수·움직임 그대로. 숫자는 데이터에서 읽는다 (기준 4절).

const DT := 1.0 / 60.0

var _keep_show: bool
var _keep_px: float


func before_test() -> void:
	var c := HeroCcFeelData.get_default()
	_keep_show = c.show
	_keep_px = c.big_push_px
	c.show = true  # 아래 시험은 켬을 본다 (끄는 시험이 바꿔도 다음 시험에 안 새게 고정)
	c.big_push_px = 120.0


func after_test() -> void:
	var c := HeroCcFeelData.get_default()
	c.show = _keep_show
	c.big_push_px = _keep_px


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
	return p


## 큰 한 방을 치는 정예처럼: hit_damage가 걸려 있고 피해가 문턱 이상. kind·밀치기·묶기는 인자로.
func _enemy(p: Player, kind: EnemyAttackData.Kind = EnemyAttackData.Kind.SLAM, big: bool = true) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2(-60, 0)  # 영웅 왼쪽 → 오른쪽으로 밀린다
	var d := EnemyAttackData.new()
	d.kind = kind
	d.damage = BigHit.DATA.min_damage + 10
	e.attack.data = d
	if big:
		e.attack.hit_damage = func(_d: EnemyAttackData, _p: Player) -> int: return 30
	return e


func _travel(p: Player, seconds: float) -> Vector2:
	var pos := Vector2.ZERO
	var t := 0.0
	while t < seconds:
		t += DT
		pos += p.compute_velocity(DT) * DT
	return pos


## 18.3 굳힘: 자원 파일 = 보이게 켬 · 큰 한 방 밀림 120px.
func test_baked_on() -> void:
	assert_bool(_keep_show).is_true()
	assert_float(_keep_px).is_equal(120.0)


## B1: 큰 한 방에 맞으면 적 반대쪽으로 big_push_px만큼 밀린다.
func test_big_hit_pushes_away() -> void:
	var c := HeroCcFeelData.get_default()
	var p := _player()
	var e := _enemy(p)
	EnemyActions.control(e, e.attack.data, p)
	assert_bool(p.cc_guard.pulling()).is_true()
	assert_float(_travel(p, c.big_push_time + 0.2).x).is_equal_approx(c.big_push_px, 1.0)


## 끔(0) = 지금 게임: 제어가 걸리지 않고 (버팀도 안 생김) 움직임 0.
func test_off_changes_nothing() -> void:
	var c := HeroCcFeelData.get_default()
	c.big_push_px = 0.0
	var p := _player()
	var e := _enemy(p)
	var before := p.cc_guard.taken
	EnemyActions.control(e, e.attack.data, p)
	assert_int(p.cc_guard.taken).is_equal(before)
	assert_bool(p.cc_guard.active()).is_false()
	assert_float(_travel(p, 0.4).length()).is_equal_approx(0.0, 0.01)


## 잡몹(큰 한 방 아님)·끌기·제 밀치기·묶기 공격엔 더하지 않는다.
func test_only_plain_big_hits() -> void:
	var p := _player()
	var grunt := _enemy(p, EnemyAttackData.Kind.SLAM, false)
	EnemyActions.control(grunt, grunt.attack.data, p)
	assert_bool(p.cc_guard.active()).is_false()
	var own := _enemy(p)
	own.attack.data.push_distance = 40.0
	own.attack.data.pull_time = 0.2
	EnemyActions.control(own, own.attack.data, p)
	assert_float(_travel(p, 0.5).x).is_equal_approx(40.0, 1.0)  # 제 밀치기만
	var q := _player()
	var rooter := _enemy(q)
	rooter.attack.data.root_time = 0.8
	EnemyActions.control(rooter, rooter.attack.data, q)
	assert_bool(q.cc_guard.rooted()).is_true()  # 밀림이 버팀을 먼저 걸어 묶기를 막지 않는다
	assert_bool(q.cc_guard.pulling()).is_false()


## 밀림은 버팀을 걸지 않는다: 큰 한 방 뒤에도 같은·다른 적의 묶기가 예전처럼 걸린다 (독립 검토 12-08).
## 이미 버팀 중이면 밀리지 않는다 (앞 끌기를 덮어쓰지 않게).
func test_push_starts_no_guard() -> void:
	var p := _player()
	var e := _enemy(p)
	EnemyActions.control(e, e.attack.data, p)
	assert_bool(p.cc_guard.pushing()).is_true()
	assert_bool(p.cc_guard.active()).is_false()
	var other := _enemy(p)
	assert_bool(p.cc_guard.root(other, 0.8, 3.0)).is_true()
	var q := _player()
	q.apply_control(self, Vector2(0, 200), 0.3)
	var e2 := _enemy(q)
	EnemyActions.control(e2, e2.attack.data, q)
	assert_bool(q.cc_guard.pushing()).is_false()
	assert_float(_travel(q, 0.5).x).is_equal_approx(0.0, 0.5)  # 앞 끌기(아래로)만


## 내닫기가 큰 한 방 밀림을 끊는다. 다른 끌기·밀치기는 예전처럼 끊기지 않는다.
func test_dash_breaks_big_push_only() -> void:
	var p := _player()
	var e := _enemy(p)
	EnemyActions.control(e, e.attack.data, p)
	_travel(p, DT)
	assert_bool(p.request_dash(Vector2.UP)).is_true()
	p.compute_velocity(DT)
	assert_bool(p.cc_guard.pulling()).is_false()
	var q := _player()
	q.apply_control(self, Vector2(200, 0), 0.3)
	assert_bool(q.request_dash(Vector2.UP)).is_true()
	q.compute_velocity(DT)
	assert_bool(q.cc_guard.pulling()).is_true()


func _react(p: Player) -> HeroCcReact:
	var r: HeroCcReact = auto_free(HeroCcReact.new())
	r.player = p
	r.data = HeroCcFeelData.new()
	r.data.net_tex = null  # 그리기 없이 값만
	add_child(r)
	r._process(DT)
	return r


## B0: 제어가 걸리면 밀린 쪽으로 기울었다가 다 밀리면 돌아온다. 끄면 안 기운다.
func test_flinch_leans_toward_push_then_returns() -> void:
	var p := _player()
	var r := _react(p)
	p.apply_control(self, Vector2(120, 0), 0.25)
	r._process(r.data.lean_time * 0.5)
	assert_float(r.lean()).is_greater(deg_to_rad(r.data.lean_deg) * 0.5)
	r._process(r.data.lean_time)
	assert_float(r.lean()).is_greater(0.0)  # 밀리는 동안은 기운 채 (12-23), 다 밀리면 돌아온다
	p.cc_guard.pull_step(1.0)
	r._process(r.data.lean_time)
	r._process(DT)
	assert_float(r.lean()).is_equal(0.0)
	r.data.show = false
	p.cc_guard.tick(5.0)
	p.apply_control(self, Vector2(120, 0), 0.25)
	r._process(r.data.lean_time * 0.5)
	assert_float(r.lean()).is_equal(0.0)


## 눈보라 (메인 12-26): 0.3초 넘게 밀리면 바람 쪽으로 기울어 버티고, 치거나 내닫으면 곧바로 풀린다. 짧은 바람엔 안 기운다.
func test_long_wind_braces_until_the_hero_acts() -> void:
	var p := _player()
	var r := _react(p)
	var gust := func(seconds: float) -> void:
		var t := 0.0
		while t < seconds:
			t += DT
			p.hinder.blow(Vector2.RIGHT, 0.1)
			p.hinder.tick(DT)
			r._process(DT)
	gust.call(r.data.brace_after * 0.8)
	assert_float(r.lean()).is_equal(0.0)
	gust.call(2.0)
	assert_float(r.lean()).is_less(-deg_to_rad(r.data.lean_deg) * 0.9)  # 바람(오른쪽)을 거슬러 왼쪽으로
	p._swing_left = 0.2
	r._process(DT)
	assert_float(r.lean()).is_equal(0.0)
	gust.call(0.2)
	assert_float(r.lean()).is_equal(0.0)  # 치는 동안은 안 굽힌다
	p._swing_left = 0.0
	gust.call(1.0)
	assert_float(r.lean()).is_less(0.0)
	p.hinder.tick(1.0)  # 바람이 그침 → 천천히 돌아온다
	for i in 120:
		r._process(DT)
	assert_float(r.lean()).is_equal(0.0)


## B0: 묶인 동안 먹 그물이 보이고, 풀리면 바랜다.
func test_net_while_rooted() -> void:
	var p := _player()
	var r := _react(p)
	p.cc_guard.root(self, 0.8, 0.0)
	r._process(DT)
	assert_float(r.net_alpha()).is_equal(1.0)
	p.cc_guard.free_root()
	r._process(HeroCcReact.NET_FADE + DT)
	assert_float(r.net_alpha()).is_equal(0.0)
