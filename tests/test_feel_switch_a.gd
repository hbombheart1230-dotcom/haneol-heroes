extends GdUnitTestSuite
## 손맛 연구 A 비교 스위치 (12-07): 광개토 무거운 박힘 · 사임당 붓 탁 · 세종 물러서며 던지기.
## 첫 값(끔·0)은 18.1 게임, 18.2 기본은 둘째 값 (사용자 12-08), 고르면 값이 들어간다. 숫자는 데이터에서 읽는다 (기준 4절).

const GW := "res://data/heroes/gwanggaeto.tres"
const SA := "res://data/heroes/shin_saimdang.tres"
const SE := "res://data/heroes/sejong.tres"
const YI := "res://data/heroes/yi_sun_sin.tres"
const IDS := [&"gwanggaeto_heavy_bite", &"shin_saimdang_brush_tap", &"sejong_throw_backstep"]
const DT := 1.0 / 60.0


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.test_toggles = {}


func after_test() -> void:
	TestToggles.restore_all()
	HitRecordLog.force = false
	GameSettings.test_toggles = {}


func _item(id: StringName) -> Dictionary:
	for it in TestToggles.items():
		if it["id"] == id:
			return it
	return {}


## 세 후보가 목록에 있고, 18.2 기본 차례 = 둘째 값 = 자원 파일 값 (사용자 12-08 "기본값 쓰고": 박힘 0.08 켬·붓 탁 켬·뒷걸음 18).
## 첫 값(끔·0)은 예전 게임.
func test_three_candidates_default_second() -> void:
	for id in IDS:
		var it := _item(id)
		assert_bool(it.is_empty()).is_false()
		assert_int(int(it["default"])).is_equal(1)
		assert_that((it["values"] as Array)[0]).is_equal(null if id != IDS[2] else 0.0)
	assert_object((load(GW) as HeroData).blade_bite).is_same((_item(IDS[0])["values"] as Array)[1])
	assert_object((load(SA) as HeroData).blade_bite).is_same((_item(IDS[1])["values"] as Array)[1])
	assert_float((load(SE) as HeroData).attack.throw_backstep).is_equal((_item(IDS[2])["values"] as Array)[1])


## 켜면 들어가고, 끄면(기본) 돌아온다. 화면 글자는 '끔'·자원 이름.
func test_on_applies_and_off_restores() -> void:
	HitRecordLog.force = true
	for id in IDS:
		var it := _item(id)
		var tp := TestToggles._resolve(String(it["res"]), String(it["prop"]))
		var vals := it["values"] as Array
		GameSettings.test_toggles[String(id)] = vals.size() - 1
		TestToggles.apply()
		assert_that((tp[0] as Object).get(tp[1])).is_equal(vals[-1])
		GameSettings.test_toggles[String(id)] = 0
		TestToggles.apply()
		assert_that((tp[0] as Object).get(tp[1])).is_equal(vals[0])
	assert_str(TestToggles.value_text(_item(IDS[0]), 0)).is_equal("끔")
	assert_str(TestToggles.value_text(_item(IDS[0]), 1)).ends_with("기본")
	assert_str(TestToggles.value_text(_item(IDS[0]), 2)).is_equal((_item(IDS[0])["values"] as Array)[2].resource_name)


## 광개토 박힘: 3타가 가장 길고 마무리와 같으며, 순신보다 느리게 빠진다 (무게 — 순신은 1.5배 빠르게 튕김).
func test_heavy_bite_is_heavier_than_yi() -> void:
	var yi := (load(YI) as HeroData).blade_bite
	for b: BladeBiteData in (_item(IDS[0])["values"] as Array).slice(1):
		assert_bool(b.enabled and b.finisher).is_true()
		assert_float(b.stop_for(3)).is_greater(b.stop_for(1))
		assert_float(b.stop_for(3)).is_equal_approx(b.finisher_stop, 0.0001)  # stop_times는 float32
		assert_float(b.release_speed).is_less(yi.release_speed)


## 사임당 붓 탁: 손 휘두름만 — 넷째 탭 마무리는 예전 기술 멈춤 그대로 (for_hero null). 순신은 마무리 박힘 그대로.
func test_brush_tap_leaves_finisher() -> void:
	var sa := (load(SA) as HeroData).duplicate() as HeroData
	sa.blade_bite = (_item(IDS[1])["values"] as Array)[1]
	assert_bool(sa.blade_bite.enabled).is_true()
	assert_object(FinisherBite.for_hero(sa)).is_null()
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
	d.throw_backstep = (_item(IDS[2])["values"] as Array)[1]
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
	for id in [IDS[0], IDS[1]]:
		for b: BladeBiteData in (_item(id)["values"] as Array).slice(1):
			assert_float(b.contact_max).is_less_equal(cap)
			assert_float(b.swing_speed).is_equal(1.0)  # 동작 재생 빠르기도 그대로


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
	a.data.throw_backstep = (_item(IDS[2])["values"] as Array)[2]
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
	d.throw_backstep = (_item(IDS[2])["values"] as Array)[2]
	var p := _player()
	p.cc_guard.root(self, 0.5, 0.0)
	assert_bool(RangedAim.backstep(p, Vector2(40, 0), d)).is_false()
	p.cc_guard.free_root()
	assert_bool(p.request_dash(Vector2.UP)).is_true()
	assert_bool(RangedAim.backstep(p, Vector2(40, 0), d)).is_false()
