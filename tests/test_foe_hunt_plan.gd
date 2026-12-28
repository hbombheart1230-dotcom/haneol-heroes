extends GdUnitTestSuite
## 적장 사냥의 칸 짜기 (FoeHuntPlan): 공통 벌판, 바퀴마다 겹치는 적장. (칸 셈·졸병 없음·잠금은 test_foe_hunt)

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _stage(id: StringName) -> StageTheme:
	return load("res://data/stages/%s.tres" % id)


func _each(f: Callable) -> void:
	for h: String in HEROES:
		var slots := (load("res://data/heroes/%s.tres" % h) as HeroData).campaign.slots
		for i in slots.size():
			f.call(_stage(slots[i].id), i)


## 지도는 공통 벌판 하나 (사용자 12-24 "맵도 바꿔, 공통 맵으로"): 바닥·걷는 터·소품은 벌판 것, 적·대장·이름·음악은 제 전장 것.
func test_every_stage_fights_on_the_common_field() -> void:
	var d := FoeHunt.data()
	var field: StageTheme = load(d.field)
	assert_str(String(field.id)).is_equal("survival_field")
	for k in FoeHuntPlan.MAP_KEYS:
		assert_bool(k in field).override_failure_message(String(k)).is_true()
	_each(func(st: StageTheme, i: int) -> void:
		var h := FoeHuntPlan.stage(st, {"host": st.id, "bosses": [st.id], "mids": []}, d)
		var why := String(st.id)
		assert_array(Array(h.walk_area)).override_failure_message(why).is_equal(Array(field.walk_area))
		assert_object(h.floor_tile).override_failure_message(why).is_same(field.floor_tile)
		assert_bool(h.background_rect == field.background_rect and h.background_path == field.background_path).override_failure_message(why).is_true()
		assert_float(h.hurt_blink_alpha).override_failure_message(why).is_equal(field.hurt_blink_alpha)  # 깜빡임은 밟고 선 바닥 것 (37)
		assert_array(h.hazards).override_failure_message(why).is_empty()
		assert_object(h.breakable).override_failure_message(why).is_null()
		assert_object(h.survival).override_failure_message(why).is_null()  # 끝없는 싸움의 물결 규칙은 안 따라온다
		assert_str(String(h.id)).is_equal(String(st.id))
		assert_str(h.title).is_equal("적장 사냥")
		assert_str(h.year_label).is_empty()
		assert_bool(h.title.contains(st.title)).is_false()  # 벌판인데 전장 이름이면 헷갈린다
		assert_object(h.boss).is_same(st.boss)
		assert_bool(h.song == st.song and _same(h.element, st.element) and h.smarts == null and h.grunt_traits.is_empty()).override_failure_message(why).is_true())
	assert_object(field.survival).is_not_null()  # 원본 벌판은 그대로


## 목차에 적은 원소가 전장 것과 같다 (다음 싸움은 전장을 열지 않고 목차로 원소를 바꾼다).
func _same(a: BossElementSet, b: BossElementSet) -> bool:
	return (a == null and b == null) or (a != null and b != null and a.resource_path == b.resource_path)


func test_numbers_and_format() -> void:
	var d := FoeHunt.data()
	assert_float(d.xp_of(0)).is_greater(d.xp_of(2))  # 몸풀기 싸움일수록 경험치를 더 쳐 준다
	assert_bool(d.more_format.contains("%s") and d.more_format.contains("%d")).is_true()
	for id in d.walk_speed:
		assert_bool(ResourceLoader.exists("res://data/enemies/%s.tres" % id)).override_failure_message(String(id)).is_true()


## 미리 읽기: 같이 오는 다른 전장의 대장·중장이 판 시작 읽기 목록 (그림·3D 몸)에 들어간다. 중장 칸은 물결에 이미 있다.
func test_guest_commanders_are_warmed_with_the_host() -> void:
	var d := FoeHunt.data()
	var host := FoeHuntPlan.theme(&"noryang_1598")
	var other := FoeHuntPlan.theme(&"four_garrisons_1443")
	var mid: EnemyData = load("res://data/enemies/elite_warrior.tres")
	var h := FoeHuntPlan.stage(host, {"host": host.id, "bosses": [host.id, other.id], "mids": [mid]}, d)
	assert_array(h.also_warm).is_equal([host.boss, other.boss, mid])
	var live := StageApply._live_candidates(h)
	for e: EnemyData in [host.boss, other.boss, mid]:
		assert_bool(live.has(e)).override_failure_message(String(e.id)).is_true()
	var sheets := SheetPreload.collect(h)
	for e: EnemyData in [other.boss, mid]:
		for s in SheetPreload.collect(e):
			assert_bool(sheets.has(s)).override_failure_message(String(e.id)).is_true()
	var m := FoeHuntPlan.stage(host, {"host": host.id, "bosses": [], "mids": [mid]}, d)
	assert_array(m.also_warm).is_equal([mid])
	assert_array(host.also_warm).is_empty()  # 원본은 그대로


## 대장 차림 (사용자 12-24 "큰 대장들은 줄이고 필살 답은 없애고 싸움만", "태생이 거인형은 없어"): 열두 대장 모두 필살·거인 변신·
## 고정 거대형이 꺼지고, 큰 몸은 사람 대장보다 조금 큰 크기로 — 그림·몸·공격 넓이가 같은 비. 걸어 다닌다. 원본은 그대로.
func test_hunt_bosses_are_small_walking_and_without_pilsal() -> void:
	var d := FoeHunt.data()
	assert_bool(d.pilsal).is_false()
	var shrunk := 0
	for path in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + path) as StageTheme
		if st == null or st.boss == null or not FoeHuntPlan.usable(st) or st.survival:
			continue
		var src := st.boss
		var had_beat := src.boss_feel.big_beat != null
		var fixed := src.boss_feel.fixed_giant != null
		var b := FoeHuntBody.fit(src, d)
		var why := String(src.id)
		assert_object(b.boss_feel.big_beat).override_failure_message(why).is_null()
		assert_object(b.boss_feel.giant_form).override_failure_message(why).is_null()
		assert_object(b.boss_feel.fixed_giant).override_failure_message(why).is_null()
		assert_float(b.look_size).override_failure_message(why).is_less(d.small_over)
		assert_float(b.body_radius).override_failure_message(why).is_greater_equal(minf(src.body_radius, d.small_body))
		var k := FoeHuntBody.ratio(src, d)
		assert_float(b.art_scale).override_failure_message(why).is_equal_approx(src.art_scale * k, 0.001)
		assert_float(b.attack_area).override_failure_message(why).is_equal_approx(k, 0.001)
		shrunk += 1 if k < 1.0 else 0
		if fixed and d.walk_speed.has(src.id):
			assert_float(b.move_speed).override_failure_message(why).is_greater(0.0)
		assert_bool(src.boss_feel.big_beat != null).override_failure_message(why + " 원본").is_equal(had_beat)  # 원본은 그대로
		assert_bool(src.boss_feel.fixed_giant != null).override_failure_message(why + " 원본").is_equal(fixed)
		assert_float(src.attack_area).is_equal(1.0)
	assert_int(shrunk).is_greater_equal(3)  # 소다 · 오이당 · 구루시마
	var waki := FoeHuntBody.fit(load("res://data/enemies/waegun_commander.tres"), d)
	assert_float(BossFrame.guard_for(3, waki.boss_feel.frame)).is_equal(1.0)  # 군기가 막아 주지 않는다 (안 끝나는 싸움 없게)
	assert_float(waki.boss_feel.frame.armor).is_equal(d.armor)  # 필살 답·그로기가 없는 모드: 평소 받는 몫을 높인다
	assert_float((load("res://data/enemies/waegun_commander.tres") as EnemyData).boss_feel.frame.armor).is_less(d.armor)  # 본편은 그대로
	var kuru := FoeHuntBody.fit(load("res://data/enemies/myeongnyang_kurushima.tres"), d)
	assert_float(kuru.move_speed).is_equal(85.0)
	assert_float(kuru.boss_feel.chase_speed).is_equal(170.0)  # 쫓아와야 싸움이 된다 (거인이 되기 전 값)
	assert_object(kuru.boss_feel.chase_dash).is_not_null()


## 공격 넓이: 줄인 대장의 공격 목록은 같은 비의 사본 (이어치기까지), 같은 원본은 같은 사본. 배율 1이면 원본 그대로.
func test_attack_area_scales_pattern_lists() -> void:
	var src: EnemyData = load("res://data/enemies/myeongnyang_kurushima.tres")
	var a := EnemyAttack.new(src.patterns[0], 1.0)
	a.set_patterns(src.patterns)
	assert_object(a.patterns[0]).is_same(src.patterns[0])
	a.area_mult = 0.5
	a.set_patterns(src.patterns)
	assert_int(a.patterns.size()).is_equal(src.patterns.size())
	for i in src.patterns.size():
		assert_float(a.patterns[i].radius).is_equal_approx(src.patterns[i].radius * 0.5, 0.01)
		assert_float(a.patterns[i].length).is_equal_approx(src.patterns[i].length * 0.5, 0.01)
		assert_float(a.patterns[i].windup).is_equal(src.patterns[i].windup)
		if src.patterns[i].follow_up:
			assert_float(a.patterns[i].follow_up.length).is_equal_approx(src.patterns[i].follow_up.length * 0.5, 0.01)
	var frog: EnemyData = load("res://data/enemies/cc_frog.tres")
	var seen := 0
	for src_a: EnemyAttackData in frog.patterns:  # 바닥 표식·장판도 같은 비로
		var c := AttackArea.fit(src_a, 0.5, {})
		if src_a.patch:
			assert_float(c.patch.radius).is_equal_approx(src_a.patch.radius * 0.5, 0.01)
			seen += 1
		if src_a.marks:
			assert_float(c.marks.radius).is_equal_approx(src_a.marks.radius * 0.5, 0.01)
			assert_float(src_a.marks.radius).is_greater(c.marks.radius)  # 원본은 그대로
			seen += 1
	assert_int(seen).is_greater(0)
	var first: EnemyAttackData = a.patterns[0]
	a.set_patterns(src.patterns)
	assert_object(a.patterns[0]).is_same(first)
	a.set_patterns(a.patterns)  # 이미 줄인 목록을 다시 넣어도 두 번 줄지 않는다
	assert_object(a.patterns[0]).is_same(first)



## 바닥 빛·소품은 칸 주인 전장 것 (칸마다 달라 보인다), 지도는 벌판 것. 다음 칸의 적 그림은 싸우는 동안 미리 읽는다.
func test_floor_look_follows_the_host_and_next_rung_is_read_ahead() -> void:
	var d := FoeHunt.data()
	var field := load(d.field) as StageTheme
	var a := load("res://data/stages/hansan_1592.tres") as StageTheme
	var b := load("res://data/stages/chochungdo.tres") as StageTheme
	var fa := FoeHuntPlan.on_field(a, field, d.look_keys)
	var fb := FoeHuntPlan.on_field(b, field, d.look_keys)
	assert_bool(fa.floor_base == a.floor_base and fb.floor_base == b.floor_base).is_true()
	assert_bool(fa.floor_base != fb.floor_base or fa.floor_stain != fb.floor_stain or fa.floor_value != fb.floor_value).override_failure_message("두 전장의 바닥 빛이 같다").is_true()
	assert_str(fa.background_path).is_equal(field.background_path)
	assert_object(fa.floor_tile).is_same(field.floor_tile)
	var files := FoeHuntPlan.files({"host": &"hansan_1592", "bosses": [&"hansan_1592", &"chochungdo"], "mids": ["res://data/enemies/waegun_captain.tres"]})
	for f in files:
		assert_bool(f.begins_with("res://data/enemies/")).override_failure_message(f).is_true()  # 전장은 안 읽는다
	var foes := Array(files).map(func(x: String) -> EnemyData: return load(x) as EnemyData)
	assert_int(foes.size()).is_equal(3)
	var paths := FoeHuntAhead.paths(foes)
	assert_int(paths.size()).is_greater(0)
	for p in paths:
		assert_bool(ResourceLoader.exists(p)).override_failure_message(p).is_true()
