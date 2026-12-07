extends GdUnitTestSuite
## 광개토 '가 버티기' (사용자 12-08): 내닫기를 다 쓴(남은 0) 채 휘두르면 그동안 받는 피해 ↓·끌기/밀치기 거리 ↓(무시는 안 함)·먹빛 테두리.
## 새 장치 없이 SwingGuardData(11-25 늘 켬 → 12-03 끔)에 only_dash_out 조건을 붙여 다시 씀. 시험판 비교 스위치, 18.2 기본 끔 (짝 시뮬 전, 메인 12-07).
## 끔 = guard/gwanggaeto.tres (×1.0, 그림 안 끊김만) = 18.1 게임 그대로. 숫자는 데이터에서 읽는다 (기준 4절).

const GW_PATH := "res://data/heroes/gwanggaeto.tres"
const ID := &"gwanggaeto_dash_out_guard"
const DT := 1.0 / 60.0

var _keep: SwingGuardData


func before_test() -> void:
	_keep = (load(GW_PATH) as HeroData).swing_guard
	(load(GW_PATH) as HeroData).swing_guard = (_item()["values"] as Array)[1]  # 아래 시험은 켬(×0.85)을 본다


func after_test() -> void:
	(load(GW_PATH) as HeroData).swing_guard = _keep


func _item() -> Dictionary:
	for it in TestToggles.items():
		if it["id"] == ID:
			return it
	return {}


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


## 스위치: 끔(×1.0·조건 없음) / 켬 둘, 기본 = 끔 = 영웅 파일 값. 켬은 모두 '내닫기 다 썼을 때만'·밀림 줄임·테두리.
func test_switch_default_off() -> void:
	var it := _item()
	assert_bool(it.is_empty()).is_false()
	var vals := it["values"] as Array
	var off := vals[0] as SwingGuardData
	assert_float(off.damage_taken_mult).is_equal(1.0)
	assert_bool(off.only_dash_out).is_false()
	assert_float(off.cc_taken_mult).is_equal(1.0)
	assert_float(off.rim_color.a).is_equal(0.0)
	assert_int(int(it["default"])).is_equal(0)
	assert_object(_keep).is_same(vals[int(it["default"])])
	for g: SwingGuardData in vals.slice(1):
		assert_bool(g.only_dash_out).is_true()
		assert_float(g.damage_taken_mult).is_less(1.0)
		assert_float(g.cc_taken_mult).is_between(0.01, 0.99)  # 줄이되 무시는 안 함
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
	c.big_push_px = 120.0  # B1 켬으로 (18.2 기본 끔)
	EnemyActions.control(e, d, p)
	assert_float(_travel(p, c.big_push_time + 0.1).x).is_equal_approx(c.big_push_px * k, 1.0)
	c.big_push_px = px


## 끔(스위치 첫 값) = 18.1 그대로: 내닫기 다 써도 피해·밀림 그대로, 테두리 없음.
func test_off_is_old_game() -> void:
	(load(GW_PATH) as HeroData).swing_guard = (_item()["values"] as Array)[0]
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
	var d: EnemyAttackData = null
	var boss := load("res://data/enemies/boss_general.tres") as EnemyData
	var lists: Array = [boss.patterns]
	for ph in boss.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for a: EnemyAttackData in l:
			if a.wall_slam_root > 0.0 and d == null:
				d = a
	assert_object(d).is_not_null()
	var pa := _player()
	var p: Player = pa[0]
	(pa[1] as AutoAttack).busy_for(2.0)
	p.dash.charges = 0
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	BossBinds.wall_slam(e, d, p)
	p.global_position += Vector2(d.push_distance * p.cc_taken_scale(), 0)  # 버틴 만큼만 밀림 (빈 땅)
	await get_tree().create_timer(d.pull_time + 0.15).timeout
	assert_bool(p.cc_guard.rooted()).is_false()
