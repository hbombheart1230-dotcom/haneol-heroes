extends GdUnitTestSuite
## 기술 단추의 패 점 (SkillStepMarks, 사용자 12-28 '가'): 점 수 = 고른 패 (보통 3 + 3, 어려움·지옥 4 + 4), 다 참·변형 뒤 테, 새 판은 0,
## 바뀔 때만 다시 그림, 글·아군 단추·내닫기 칸과 안 겹침.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SLOTS: Array[StringName] = [&"tap", &"dash", &"charge"]
const VIEWS: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 1600), Vector2(1152, 1280)]  # 보통 · S20 · 폴드 안쪽

var _mode: int
var tc: TouchController
var sc: SkillCaster


func before_test() -> void:
	_mode = SkillGrowthData.mode
	SkillGrowthData.mode = 0
	sc = auto_free(SkillCaster.new())
	tc = auto_free(TouchController.new())
	tc.skill_caster = sc
	tc.skill_button_enabled = false


func after_test() -> void:
	SkillGrowthData.mode = _mode
	SynergyState.reset()


func _build(hero: String) -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = (load("res://data/heroes/%s.tres" % hero) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	sc.kit = b.hero.kit
	return b


func _put(b: RunBuild, slot: StringName, row: StringName, n: int) -> void:
	var u: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(c: UpgradeDef) -> bool: return c.row == row and c.mods[0].target == slot)[0]
	for i in n:
		b.apply(u)


## [칸 수, 넓게, 많이, 모습]
func _seen(i: int) -> Array:
	return SkillStepMarks.looks(tc)[i].slice(3)


func test_dots_match_the_cards_in_every_mode_for_every_hero() -> void:
	for mode: int in 3:
		SkillGrowthData.mode = mode
		var n := 3 if mode == 0 else 4
		for hero: String in HEROES:
			for i in SLOTS.size():
				var b := _build(hero)
				var why := "%s %s %d" % [hero, SLOTS[i], mode]
				assert_int(SkillStepMarks.looks(tc).size()).is_equal(3)  # 반격(넷째)은 단추가 없다
				assert_array(_seen(i)).override_failure_message(why).is_equal([n, 0, 0, SkillStepMarks.Look.DOTS])
				_put(b, SLOTS[i], &"wide", 2)
				_put(b, SLOTS[i], &"many", 1)
				assert_array(_seen(i)).override_failure_message(why).is_equal([n, 2, 1, SkillStepMarks.Look.DOTS])
				_put(b, SLOTS[i], &"wide", n - 2)
				assert_array(_seen(i)).override_failure_message(why).is_equal([n, n, 1, SkillStepMarks.Look.DOTS])  # 한 줄만 참
				_put(b, SLOTS[i], &"many", n - 1)
				assert_array(_seen(i)).override_failure_message(why).is_equal([n, n, n, SkillStepMarks.Look.FULL])
				assert_array(_seen((i + 1) % 3)).override_failure_message(why).is_equal([n, 0, 0, SkillStepMarks.Look.DOTS])  # 다른 단추는 그대로


## 변형을 고르면 구릿빛 테, 짝패를 더 골라도 그대로. 새 판(원본에서 다시)은 빈 점.
func test_form_then_pair_then_a_new_run() -> void:
	for hero: String in HEROES:
		var b := _build(hero)
		for slot in SLOTS:
			_put(b, slot, &"wide", 3)
			_put(b, slot, &"many", 3)
		b.apply(FormSides.cards(b.hero, &"tap")[1])
		var want := [SkillStepMarks.Look.FORMED, SkillStepMarks.Look.FULL, SkillStepMarks.Look.FULL]
		assert_array(SkillStepMarks.looks(tc).map(func(l: Array) -> int: return l[6])).override_failure_message(hero).is_equal(want)
		for u in b.hero.major_pool.upgrades.filter(func(c: UpgradeDef) -> bool: return c.pair.size() == 2):
			b.apply(u)
		assert_array(SkillStepMarks.looks(tc).map(func(l: Array) -> int: return l[6])).override_failure_message(hero).is_equal(want)
		_build(hero)
		for i in 3:
			assert_array(_seen(i)).override_failure_message(hero).is_equal([3, 0, 0, SkillStepMarks.Look.DOTS])


## 보이는 것이 바뀔 때만 다시 그린다: 재사용 대기가 돌아도 그대로, 패·난이도·단추 켜기는 바로.
func test_redraws_only_when_a_step_changes() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud.controller = tc
	var m: SkillStepMarks = auto_free(SkillStepMarks.make(hud))
	var b := _build("yi_sun_sin")
	assert_bool(m.refresh()).is_true()
	sc._cd[SkillCaster.Slot.TAP] = 2.0
	for i in 60:
		sc._cd[SkillCaster.Slot.TAP] -= 1.0 / 60.0
		assert_bool(m.refresh()).is_false()
	_put(b, &"tap", &"wide", 1)
	assert_bool(m.refresh()).is_true()
	assert_bool(m.refresh()).is_false()
	SkillGrowthData.mode = 1
	assert_bool(m.refresh()).is_true()
	tc.skill_button_enabled = true
	assert_bool(m.refresh()).is_true()
	assert_int(SkillStepMarks.looks(tc).size()).is_equal(1)  # 큰 단추 하나
	assert_bool(m.refresh()).is_false()


## 반격 얼굴이 떠 있는 동안 그 자리에는 점이 없다 (반격은 단추가 없다).
func test_no_dots_under_the_counter_face() -> void:
	_build("yi_sun_sin")
	sc._counter_left = sc.kit.counter_window
	assert_int(SkillStepMarks.looks(tc).size()).is_equal(2)
	tc.skill_button_enabled = true
	assert_array(SkillStepMarks.looks(tc)).is_empty()


## 점·테가 그림, 이름·조작 글, 아군 단추 둘, 내닫기 네 칸과 안 겹친다.
func test_marks_keep_clear_of_the_neighbours() -> void:
	var r := SkillButtonDrawer.STATUS_R
	var low := r + SkillButtonDrawer.STEP_DROP
	for n in [3, 4]:
		var dot := SkillStepMarks.step(r, n) * SkillStepMarks.DOT + SkillStepMarks.BACK_PX
		assert_float(low - dot).is_greater_equal(r)  # 그림 아래
		assert_float(low + dot).is_less_equal(r + SkillButtonDrawer.HINT_DROP - UiStyle.BODY_FONT.get_ascent(UiStyle.NOTE_PX) * 0.72)  # 조작 글 위
		for j in n * 2:
			assert_float(absf(SkillStepMarks.dot_at(j, n, r, low).x) + dot).is_less_equal(r + 2.0)
	var inner := r * (SkillStepMarks.FRAME_AT - SkillStepMarks.FRAME_BACK * 0.5)
	assert_float(inner).is_greater_equal(r - 0.01)  # 붓 테는 그림을 안 가린다
	var outer := r * (SkillStepMarks.FRAME_AT + SkillStepMarks.FRAME_BACK * 0.5)
	assert_float(outer).is_less(r + 8.0)  # 이름 글 바닥 줄 아래
	var ally := AllyCallData.get_default()
	var home := HomeSummonData.get_default()
	for vp: Vector2 in VIEWS:
		var left := SkillButtonDrawer.status_center(vp, 0).x - outer
		assert_float(left).is_greater(ally.center(vp).x + ally.radius + 7.0)
		assert_float(left).is_greater(home.button_center(vp).x + home.button_radius + 7.0)
		assert_float(left).is_greater(48.0 + 3 * 56.0 + InkUiStyle.default().pip_radius)
		var big := vp - tc.skill_button_offset
		var bottom := big.y + tc.skill_button_radius * 1.1 + 12.0
		assert_float(bottom).is_less(ally.center(vp, true).y - ally.radius - 7.0)
		assert_float(bottom).is_less(home.button_center(vp, true).y - home.button_radius - 7.0)
		assert_bool(SkillButtonDrawer.status_rect(vp).has_point(SkillButtonDrawer.status_center(vp, 0) + Vector2(0, r + SkillButtonDrawer.HINT_DROP + 3.0))).is_true()


## 기술 이름(아래 줄·윗줄)과 손짓 글이 옆 칸 글·화면 끝에 안 닿는다: 네 영웅, 한·영 (12-29 글자 키운 뒤).
func test_names_and_hints_do_not_touch_their_neighbours() -> void:
	var font := UiStyle.BODY_FONT
	var w := func(s: String) -> float:
		return font.get_string_size(Loc.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, SkillButtonDrawer.word_px(font, s)).x if s != "" else 0.0
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for hero: String in HEROES:
			var kit := (load("res://data/heroes/%s.tres" % hero) as HeroData).kit
			for first: SkillDef in [kit.tap, kit.counter]:  # 톡 자리는 반격 얼굴로 바뀐다
				var names: Array = [first, kit.dash, kit.charge].map(func(d: SkillDef) -> PackedStringArray: return SkillButtonDrawer.name_lines(font, d.display_name))
				var rows: Array = [SkillButtonDrawer.HINTS]
				for up in 2:
					rows.append(names.map(func(l: PackedStringArray) -> String: return l[l.size() - 1 - up] if up < l.size() else ""))
				for row: Array in rows:
					for i in 2:
						var gap: float = SkillButtonDrawer.STATUS_GAP - (w.call(row[i]) + w.call(row[i + 1])) * 0.5
						assert_float(gap).override_failure_message("%s %s %s" % [lang, hero, row]).is_greater_equal(4.0)
					assert_float(w.call(row[2]) * 0.5).is_less(SkillButtonDrawer.STATUS_RIGHT)
	Loc.apply(Loc.KO)


## Hud에 붙는 자리: 단추 층의 자식이라 단추 위, 처치·시간 글 아래.
func test_hud_owns_the_marks_over_the_buttons() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud._ready()
	assert_object(hud.layers[1].get_node_or_null("Steps")).is_not_null()
