extends GdUnitTestSuite
## 주인 영웅 부르기 규칙 (HomeSummonRules)과 단추 (HomeSummonButton): 누가 주인인지, 횟수, 누름. 피해는 고른 영웅과 같음 (test_ally_same_hits).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const STAGES := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433",
	"shin_saimdang": "chochungdo"}
## 화면 글에 외래어를 쓰지 않는다 (hh-korean-wording).
const LOANWORDS := ["스킬", "버튼", "보스", "레벨", "카드", "소환", "웨이브", "튜토리얼"]


## 단추가 쓰는 Main 자리만 갖춘 가짜 (실제 main 장면 없이 누름을 본다).
class FakeMain:
	extends Node
	var player: Player
	var spawner: EnemySpawner
	var heroes: Array = []
	var state := GameState.new(0.0)
	var waiting_pick := false
	var tutorial_director: TutorialDirector
	var hud: Control
	var stage: StageTheme
	var stage_id: StringName

	func run_stage_id() -> StringName:
		return stage_id

	func stage_by_id(_id: StringName) -> StageTheme:
		return stage


func _heroes() -> Array:
	var out: Array = []
	for id in HEROES:
		out.append(load("res://data/heroes/%s.tres" % id))
	return out


func _by_id(hs: Array, id: String) -> HeroData:
	return hs[HEROES.find(id)]


func test_home_hero_is_the_stage_owner_only_away() -> void:
	var hs := _heroes()
	for me in HEROES:
		for owner in HEROES:
			var home := HomeSummonRules.home_hero(hs, _by_id(hs, me), StringName(STAGES[owner]))
			if owner == me:
				assert_object(home).is_null()  # 자기 전장: 부를 주인이 없다
			else:
				assert_str(String(home.id)).is_equal(owner)


func test_each_home_hero_uses_its_full_charge_skill() -> void:
	var hs := _heroes()
	var want := {"yi_sun_sin": "칼바람", "gwanggaeto": "낙뢰", "sejong": "성좌진", "shin_saimdang": "화폭 펼치기"}
	for owner in HEROES:
		var me := "sejong" if owner != "sejong" else "yi_sun_sin"
		var r := HomeSummonRules.new()
		assert_bool(r.begin(hs, _by_id(hs, me), StringName(STAGES[owner]))).is_true()
		assert_str(r.skill().display_name).is_equal(want[owner])
	assert_float(HomeSummonData.get_default().charge).is_equal(1.0)


## 시계 규칙 (recharge_rule clock, 12-24까지의 값 — 지금 값은 test_summon_recharge_rule): 판 시작 때 한 번 차 있고, 쓰면 recharge_time초에 다시 한 번,
## 최대 한 번 보관. 우두머리 덤은 없다 (charges_boss 0).
func test_charges_refill_by_time() -> void:
	var d := HomeSummonData.get_default().duplicate() as HomeSummonData
	d.recharge_rule = &"clock"
	var r := HomeSummonRules.new(d)
	var hs := _heroes()
	var t := r.data.recharge_time
	assert_float(t).is_equal(60.0)
	assert_bool(r.begin(hs, _by_id(hs, "sejong"), &"hansan_1592")).is_true()
	assert_int(r.charges).is_equal(1)
	assert_float(r.fill()).is_equal(1.0)
	assert_bool(r.tick(t)).is_false()  # 이미 다 참 (최대 한 번)
	assert_bool(r.use()).is_true()
	assert_bool(r.use()).is_false()
	assert_bool(r.on_boss()).is_false()  # 우두머리 덤 없음
	assert_bool(r.tick(t * 0.5)).is_false()
	assert_float(r.fill()).is_equal_approx(0.5, 0.001)
	assert_bool(r.tick(t * 0.5 + 0.01)).is_true()
	assert_int(r.charges).is_equal(1)
	assert_int(r.data.charges_max).is_equal(1)


func test_own_stage_has_no_summon() -> void:
	var r := HomeSummonRules.new()
	var hs := _heroes()
	assert_bool(r.begin(hs, _by_id(hs, "yi_sun_sin"), &"hansan_1592")).is_false()
	assert_int(r.charges).is_equal(0)
	assert_bool(r.on_boss()).is_false()
	assert_bool(r.use()).is_false()


func test_screen_text_has_no_loanwords() -> void:
	var d := HomeSummonData.get_default()
	for s in [d.hint_text, d.hint_more_text]:
		for w in LOANWORDS:
			assert_bool(s.contains(w)).override_failure_message("%s in %s" % [w, s]).is_false()


func _button(me: String, stage_owner: String) -> HomeSummonButton:
	var m := FakeMain.new()
	m.heroes = _heroes()
	m.stage = load("res://data/stages/%s.tres" % STAGES[stage_owner])
	m.stage_id = StringName(STAGES[stage_owner])
	m.player = Player.new()
	var h := Health.new()
	h.name = "Health"
	m.player.add_child(h)
	m.player.hero = _by_id(m.heroes, me)
	var caster := SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = m.player
	caster.enemy_source = func() -> Array: return []
	caster.hit_stop_enabled = false
	m.player.add_child(caster)
	m.spawner = EnemySpawner.new()
	m.spawner.boss_data = m.stage.boss
	m.add_child(m.spawner)
	m.add_child(m.player)
	m.hud = Control.new()
	m.add_child(m.hud)
	add_child(m)
	m.spawner.set_physics_process(false)
	m.player.set_physics_process(false)
	var b := HomeSummonButton.attach(m)
	b.begin()
	return b


func after_test() -> void:
	for c in get_children():
		if c is FakeMain:
			c.free()
	var scene := get_tree().current_scene if get_tree().current_scene else get_tree().root
	for c in scene.get_children():
		if c is SkillCutin:
			c.free()
	BossSim.reset_globals()
	SkillCutin.reset()


func test_button_press_summons_once_and_is_consumed() -> void:
	var b := _button("sejong", "yi_sun_sin")
	assert_bool(b.shown()).is_true()
	assert_str(b.hint).contains("순신")
	var c := b.center()
	var got := [0]
	b.summoned.connect(func(h: HeroData) -> void:
		got[0] += 1
		assert_str(String(h.id)).is_equal("yi_sun_sin"))
	assert_bool(b.handle_touch(0, c + Vector2(300, 0), true)).is_false()  # 단추 밖은 영웅 조작으로
	assert_bool(b.handle_touch(0, c, true)).is_true()
	assert_bool(b.handle_touch(0, c, false)).is_true()
	assert_int(got[0]).is_equal(1)
	assert_int(b.rules.charges).is_equal(0)
	assert_bool(b.spent()).is_true()
	assert_bool(b.handle_touch(0, c, true)).is_false()  # 다 쓴 흐린 단추는 누름을 안 먹는다 (아군 지원 단추와 같게)
	assert_int(got[0]).is_equal(1)
	assert_object(b.ally).is_not_null()  # 같이 싸우는 주인 영웅 (AllyHero)
	assert_bool(b.ally.body.is_invulnerable()).is_true()  # 불려 온 영웅은 맞지 않는다
	assert_object(b.ally.body.walk_area).is_equal(b.main.player.walk_area)  # 걸을 수 있는 곳 (#216) 그대로
	b.rules.tick(b.data.recharge_time + 0.1)  # 시간으로는 안 찬다
	assert_int(b.rules.charges).is_equal(0)
	b.on_boss()  # 대장이 나타나면 다시 찬다. 알림은 아군 지원 단추와 같은 때·같은 줄
	assert_int(b.rules.charges).is_equal(1)
	assert_float(b._refill_wait).is_equal(AllyCallData.get_default().refill_delay)
	b._tick_refill(AllyCallData.get_default().refill_delay + 0.1)
	assert_bool(b.spent()).is_true()  # 부른 영웅이 아직 싸우는 중: 찼어도 흐리게, 알림은 물러간 뒤
	assert_bool(b.saying_refill()).is_false()
	b.ally.body.free()
	b.ally.free()
	b._tick_refill(0.1)
	assert_bool(b.saying_refill()).is_true()
	assert_bool(b.spent()).is_false()
	assert_float(b._flash).is_greater(0.0)
	Loc.apply("en")  # 영어에서도 두 단추의 같은 줄이 두 번 뜨지 않게
	b._say_hint(AllyCallData.get_default().refill_text)
	assert_str(b.hint).is_equal(Loc.t(AllyCallData.get_default().refill_text))
	assert_bool(b.saying_refill()).is_true()
	Loc.apply("ko")


func test_button_hidden_on_own_stage_and_during_tutorial_or_pick() -> void:
	var own := _button("yi_sun_sin", "yi_sun_sin")
	assert_bool(own.shown()).is_false()
	assert_bool(own.handle_touch(0, own.center(), true)).is_false()
	var b := _button("gwanggaeto", "sejong")
	assert_bool(b.shown()).is_true()
	b.main.waiting_pick = true
	assert_bool(b.shown()).is_false()
	b.main.waiting_pick = false
	b.main.state.player_died()
	assert_bool(b.shown()).is_false()


## 오른쪽 아래 기술 표시 줄에 맞춤 (사용자 2026-11-26 정정, 12-18 아군 부르기 오른쪽): 기술 원(SkillButtonDrawer._draw_status, 가운데 아래 끝 - 74,
## 반지름 32, 오른쪽 끝에서 60 + 84k)과 이름·안내 글에 겹치지 않고, 테 아래 끝이 기술 원 아래 끝과 같은 줄, 화면 아래 가장자리에서 40px 넘게 떨어짐,
## 켜는 큰 기술 단추(TouchController, 누름 반지름 × 1.3)와도 안 겹침. 아군 부르기(오른쪽 옆)와의 자리는 test_ally_call. 세로 9:16·S20 9:20·폴드 7 펼침.
func test_button_sits_in_line_with_the_skill_row() -> void:
	var d := HomeSummonData.get_default()
	var tc := TouchController.new()
	for vp in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1151, 1280)]:
		var c := d.button_center(vp)
		var outer := d.button_radius + HomeSummonData.RIM
		assert_float(c.y + outer).is_equal_approx(vp.y - 74.0 + 32.0, 1.0)  # 테 아래 끝 = 기술 원 아래 끝
		assert_float(vp.y - (c.y + d.button_radius + 12.0)).is_greater(18.0)  # 누름 영역도 가장자리에서 떨어짐
		assert_float(vp.y - (c.y + outer)).is_greater(40.0)
		var leftmost := Vector2(vp.x - 60.0 - 2 * 84.0, vp.y - 74.0)
		assert_float(leftmost.x - 40.0 - (c.x + outer)).is_greater_equal(0.0)  # 기술 원·이름 글(폭 80)보다 왼쪽
		assert_float(c.x).is_greater(vp.x * 0.4)  # 오른쪽 아래 무리 (아군 부르기 왼쪽이라 720 폭에서 가운데 조금 왼쪽)
		var big: Vector2 = vp - tc.skill_button_offset
		assert_float(c.distance_to(big)).is_greater(tc.skill_button_radius * tc.skill_button_hit_scale + d.button_radius + 12.0)
		var under := d.button_center(vp, true)  # 큰 기술 단추를 켰을 때: 그 아래 줄 (바로 아래는 아군 부르기), 같은 아래 끝 줄
		assert_float(under.x).is_less(big.x)
		assert_float(under.y).is_equal_approx(c.y, 0.1)
		assert_float(under.y - outer).is_greater(big.y + tc.skill_button_radius)  # 큰 단추 그림과 안 겹침
		assert_float(under.distance_to(big)).is_greater(tc.skill_button_radius * tc.skill_button_hit_scale + d.button_radius + 12.0)
		assert_float(under.x - outer).is_greater(8.0)
	tc.free()


## 잘못 눌림 (독립 검토 ①): 단추에서 시작해 움직이면 영웅 움직이기로 넘기고 부르지 않는다. 꾹 눌렀다 떼도 부르지 않는다.
func test_drag_from_the_button_moves_and_holding_does_not_summon() -> void:
	var b := _button("sejong", "yi_sun_sin")
	var c := b.center()
	var d := b.data
	assert_bool(b.handle_touch(0, c, true, 10.0)).is_true()
	assert_bool(b.handle_drag(0, c + Vector2(d.tap_slop * 0.5, 0))).is_false()  # 작은 흔들림은 단추 위 그대로
	assert_bool(b.handle_drag(0, c + Vector2(d.tap_slop + 4.0, 0))).is_true()  # 넘김
	assert_bool(b.handle_touch(0, c + Vector2(d.tap_slop + 4.0, 0), false, 10.2)).is_false()  # 떼기도 영웅 조작 몫
	assert_int(b.rules.charges).is_equal(1)
	b.handle_touch(0, c, true, 20.0)
	b.handle_touch(0, c, false, 20.0 + d.tap_max_time + 0.1)  # 꾹 눌렀다 뗌
	assert_int(b.rules.charges).is_equal(1)
	b.handle_touch(0, c, true, 30.0)
	b.handle_touch(0, c, false, 30.1)  # 톡
	assert_int(b.rules.charges).is_equal(0)


## 전투 화면 도장에는 붉은 인주를 쓰지 않는다 (붉은색은 적 위험 전용).
func test_battle_seals_are_ink_not_red() -> void:
	assert_float(UiStyle.SEAL_INK.r).is_less(0.2)
	for path in ["res://scripts/ui/hero_badge.gd", "res://scripts/ui/home_summon_button.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for red in ["0.66, 0.12, 0.1", "0.9, 0.1, 0.05", "UiStyle.SEAL,", "Ink.SEAL"]:
			assert_bool(src.contains(red)).override_failure_message("%s에 붉은색: %s" % [path, red]).is_false()


## 부르기 기술 = 그 영웅이 쥔 기술 바로 그것 (12-10 '불려 온 영웅이 옛날 판', 12-24 '실제 쓰는 영웅 그대로'): 사본도, 부르기만의 칸도 없다.
func test_summon_skill_is_the_heros_current_skill() -> void:
	var hs := _heroes()
	for owner: String in STAGES:
		var r := HomeSummonRules.new()
		r.begin(hs, _by_id(hs, "sejong" if owner != "sejong" else "yi_sun_sin"), StringName(STAGES[owner]))
		assert_object(r.skill()).override_failure_message(owner).is_same(_by_id(hs, owner).kit.charge)
	var own: Array = []
	for p in HomeSummonEntry.new().get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			own.append(String(p["name"]))
	assert_array(own).contains_exactly_in_any_order(["hero_id", "slot"])
	for p in HomeSummonData.new().get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_bool(String(p["name"]).contains("scale") or String(p["name"]).contains("damage") or String(p["name"]).contains("share")).override_failure_message("부르기만의 피해 값: %s" % p["name"]).is_false()
