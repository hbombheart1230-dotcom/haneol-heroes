extends GdUnitTestSuite
## 손맛 연구 A (12-07): 광개토 무거운 박힘 · 사임당 붓 탁 · 세종 물러서며 던지기.
## 18.2 기본(사용자 12-08 OK)을 18.3에서 영웅 파일에 굳히고 시험 스위치는 뺌. 숫자는 데이터에서 읽는다 (기준 4절).

const GW := "res://data/heroes/gwanggaeto.tres"
const SA := "res://data/heroes/shin_saimdang.tres"
const SE := "res://data/heroes/sejong.tres"
const YI := "res://data/heroes/yi_sun_sin.tres"
const DT := 1.0 / 60.0


func _bites() -> Array[BladeBiteData]:
	return [(load(GW) as HeroData).blade_bite, (load(SA) as HeroData).blade_bite]


func _backstep() -> float:
	return (load(SE) as HeroData).attack.throw_backstep


## 굳힌 값 (사용자 12-08 "기본값 쓰고"): 광개토 박힘 0.08 켬 · 사임당 붓 탁 켬 · 세종 뒷걸음 18.
func test_baked_values() -> void:
	assert_str((load(GW) as HeroData).blade_bite.resource_path).is_equal("res://data/heroes/bite/gwanggaeto_08.tres")
	assert_str((load(SA) as HeroData).blade_bite.resource_path).is_equal("res://data/heroes/bite/shin_saimdang.tres")
	assert_float(_backstep()).is_equal(18.0)


## 광개토 박힘: 3타가 가장 길고 마무리와 같으며, 순신보다 느리게 빠진다 (무게 — 순신은 1.5배 빠르게 튕김).
func test_heavy_bite_is_heavier_than_yi() -> void:
	var yi := (load(YI) as HeroData).blade_bite
	for b: BladeBiteData in [(load(GW) as HeroData).blade_bite]:
		assert_bool(b.enabled and b.finisher).is_true()
		assert_float(b.stop_for(3)).is_greater(b.stop_for(1))
		# 사용자 20.14 (12-18, 메인 지시; 시험 기준 변경): 뇌진격 멈춤은 1박 칼 박힘 한 번 약 70ms만, 누르는 순간 멈칫 없음 — '끊김'·쉼 없음 피드백
		assert_float(b.finisher_stop).is_equal_approx(0.07, 0.001)
		assert_float(b.finisher_cast_stop).is_equal(0.0)
		assert_float(b.release_speed).is_less(yi.release_speed)


## 사임당 붓 탁도 넷째 탭은 무거운 마무리 박힘 (12-09 사용자, 예전엔 for_hero null). 순신은 마무리 박힘 그대로.
func test_brush_tap_leaves_finisher() -> void:
	var sa := (load(SA) as HeroData).duplicate() as HeroData
	assert_bool(sa.blade_bite.enabled).is_true()
	assert_object(FinisherBite.for_hero(sa)).is_not_null()  # 12-09 사용자: 사임당 4타도 무거운 마무리 (북·진동·0.14초)
	assert_object(FinisherBite.for_hero(load(YI) as HeroData)).is_not_null()
	assert_object(FinisherBite.for_hero(null)).is_null()


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load(SE)
	add_child(p)
	return p


## 세종 물러서기: 가까운 적 반대쪽으로 값만큼, 멀거나 0이면 없음.
func test_backstep_away_from_near_target() -> void:
	var d := BasicAttackData.new()
	d.throw_backstep = _backstep()
	var p := _player()
	assert_bool(RangedAim.backstep(p, Vector2(d.throw_backstep_range * 0.5, 0), d)).is_true()
	var moved := 0.0
	for i in 30:
		moved += p.compute_velocity(DT).x * DT
	assert_float(moved).is_equal_approx(-d.throw_backstep, 0.5)
	assert_bool(RangedAim.backstep(p, Vector2(d.throw_backstep_range + 10.0, 0), d)).is_false()
	d.throw_backstep = 0.0
	assert_bool(RangedAim.backstep(p, Vector2(10, 0), d)).is_false()


## 박힘을 켜도 칼이 닿는 시각(피해 지연)은 지금 게임의 상한 그대로 (멈춤 하나만 바뀜, 검토 12-07).
func test_bite_keeps_hit_timing() -> void:
	var cap := Feedback.feel_data().melee_delay_max
	for b in _bites():
		# 12-09 맞춤: 피해가 칼·붓 닿는 칸에 (사임당 붓은 0.25초에 닿음 → 상한 0.25), 동작 1.25배 빠르게
		assert_float(b.contact_max).is_less_equal(maxf(cap, 0.25) if b == (load(SA) as HeroData).blade_bite else cap)
		assert_float(b.swing_speed).is_between(1.0, 1.25)


## 실제 던지기(RangedShot.release)를 거쳐도 물러서기가 쏜 반동에 덮이지 않는다 (검토 12-07: 반동은 덮어쓰기).
func test_backstep_survives_shot_recoil() -> void:
	var p: Player = auto_free(Player.new())  # test_ranged_feel과 같은 맨 영웅 (영웅 데이터 없이 평타 자료만)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var a: AutoAttack = auto_free(AutoAttack.new())
	a.player = p
	a.projectile_scene = preload("res://scenes/projectile.tscn")
	a.projectile_parent = self
	a.data = BasicAttackData.new()
	a.data.use_melee = false  # 가까워도 던진다 (세종처럼)
	a.data.throw_backstep = _backstep()
	add_child(a)
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = p.global_position + Vector2(0, -a.data.throw_backstep_range * 0.5)
	var shots: Array = []
	a.projectile_fired.connect(func(pr: Projectile) -> void: shots.append(pr))
	a.tick(DT, [e])
	assert_int(shots.size()).is_greater(0)
	var moved := 0.0
	for i in 30:
		moved += p.compute_velocity(DT).y * DT
	assert_float(moved).is_equal_approx(a.data.throw_backstep, 0.5)  # 적(위) 반대쪽 = 아래로 값만큼


## 내닫기 중·묶인 동안은 물러서지 않는다.
func test_backstep_not_while_dashing_or_rooted() -> void:
	var d := BasicAttackData.new()
	d.throw_backstep = _backstep()
	var p := _player()
	p.cc_guard.root(self, 0.5, 0.0)
	assert_bool(RangedAim.backstep(p, Vector2(40, 0), d)).is_false()
	p.cc_guard.free_root()
	assert_bool(p.request_dash(Vector2.UP)).is_true()
	assert_bool(RangedAim.backstep(p, Vector2(40, 0), d)).is_false()
