extends GdUnitTestSuite
## 적장 글판과 아군 단추 그림 (사용자 12-28 "아군지원 아이콘 맞춰주고 … 카드섹션 정확히 맞춰"): 글이 판 안에 가운데로, 할 일이 끝나면 걷히고, 말씨는 '내달려라' 하나.

const BOSSES := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "silla_relief_chief", "yodong_murongxi",
	"four_garrisons_chief", "jurchen_chieftain", "tsushima_pirate_chief", "cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]


func _words() -> Array:
	return BossTextWarm.texts(BOSSES.map(func(id: String) -> Resource: return load("res://data/enemies/%s.tres" % id)))


func after_test() -> void:
	Loc.apply(Loc.KO)


## 글이 번짐의 짙은 속(둘레의 스미는 몫을 뺀 자리) 안에 있고, 글자 몸이 번짐 한가운데에 온다.
func _sits(r: Rect2, mid: Vector2, wide: float, tall: float, px: float, why: String) -> void:
	assert_float(r.size.x).override_failure_message(why).is_greater_equal(wide + px * 1.5)
	assert_float(r.size.y).override_failure_message(why).is_greater_equal(tall + px * 1.2)
	assert_vector(r.get_center()).override_failure_message(why).is_equal_approx(mid, Vector2(1, 1))


## 대장 싸움의 띠 글 전부: 한국어·영어 × 폰·폴드 안·밖. 화면에서 안 잘리고, 번짐이 글보다 넓고, 가운데가 같다.
func test_the_plate_holds_every_word() -> void:
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		var seen := 0
		var words := _words()
		for vp: Vector2 in [Vector2(720, 1280), Vector2(1170, 1280), Vector2(720, 1730)]:
			for w: Array in words:
				var s: String = w[1]
				if s.contains("0123") or s.length() < 2:  # 셈 숫자 묶음 (한 줄로 안 뜬다)
					continue
				seen += 1
				var why := "%s %s %d" % [lang, s, w[2]]
				var px := BigBeatCueView.fit_line(s, w[2], vp.x)
				if lang == Loc.KO:
					assert_int(px).override_failure_message(why).is_equal(w[2])  # 한국어는 줄이지 않는다
				var rows := s.split("\n").size()
				var wide := InkPlate.wide_of(s, px)
				assert_float(wide).override_failure_message(why).is_less_equal(vp.x * BigBeatCueView.FIT)
				var gap := 1.15 * px * (rows - 1)
				_sits(InkPlate.around(vp.x * 0.5, 256.0, px, rows, wide), Vector2(vp.x * 0.5, 256.0 + gap * 0.5 - px * InkPlate.GLYPH_MID), wide, px + gap, px, why)
		assert_int(seen).is_greater(90)


## 글꼴의 진짜 글자 몸이 GLYPH_MID에 있나 (한글 한 줄의 위·아래 끝의 가운데).
func test_glyph_middle_is_measured_from_the_font() -> void:
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string("내달려라", UiStyle.TITLE_FONT, 84)
	var top := INF
	var end := -INF
	for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		var size := Vector2i(84, 0)
		var off := ts.font_get_glyph_offset(g["font_rid"], size, g["index"])
		var box := ts.font_get_glyph_size(g["font_rid"], size, g["index"])
		top = minf(top, off.y)
		end = maxf(end, off.y + box.y)
	assert_float(-(top + end) * 0.5 / 84.0).is_equal_approx(InkPlate.GLYPH_MID, 0.06)


## 영웅 대사 컷인: 두 줄 안에 다 들어가고 번짐이 글을 덮는다 (한·영).
func test_hero_lines_sit_on_their_wash() -> void:
	var look := load("res://data/ui/hero_line.tres") as HeroLineLook
	var font := UiStyle.TITLE_FONT
	var px := look.cutin_font_px
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		var n := 0
		for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			for raw in HeroLines.for_hero(id).lines:
				if raw == "":
					continue
				n += 1
				var s := Loc.t(raw)
				for vp: Vector2 in [Vector2(720, 1280), Vector2(1170, 1280)]:
					var tw := vp.x * look.cutin_text_w
					var all := font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, tw, px)
					var why := "%s %s" % [lang, s]
					assert_int(roundi(all.y / font.get_height(px))).override_failure_message(why).is_less_equal(2)
					var gap := all.y - font.get_height(px)
					_sits(HeroLineCutin.plate(s, look, vp, 500.0), Vector2(vp.x * look.cutin_text_x + tw * 0.5, 500.0 + gap * 0.5 - px * InkPlate.GLYPH_MID), all.x, px + gap, px, why)
		assert_int(n).is_greater(3)


## 화면을 가로지르는 띠의 글(물결·짝패·머리 위 대사)은 가장 좁은 화면에서도 안 잘린다 (한·영).
func test_band_words_fit_the_narrowest_screen() -> void:
	var d := WaveBannerData.default()
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		var rows: Array = [[UiStyle.BODY_FONT, Loc.t(d.elite_note), d.note_size]]
		for i in d.ordinals.size():
			rows.append([UiStyle.TITLE_FONT, Loc.t(d.title_for(i)), d.title_size])
			rows.append([UiStyle.TITLE_FONT, Loc.t(d.clear_format) % Loc.t(d.title_for(i)), d.title_size])
		for f in DirAccess.get_files_at("res://data/upgrades/synergies"):
			var s := load("res://data/upgrades/synergies/" + f) as SynergyDef if f.ends_with(".tres") else null
			if s:
				rows.append([UiStyle.TITLE_FONT, Loc.t("짝이 맞았다 · ") + Loc.t(s.title), 40])
		for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			for l in HeroLines.for_hero(id).lines:
				rows.append([UiStyle.TITLE_FONT, Loc.t(l), 44])
		assert_int(rows.size()).is_greater(20)
		for r: Array in rows:
			assert_float(InkPlate.wide_of(r[1], r[2], r[0])).override_failure_message("%s %s" % [lang, r[1]]).is_less(720.0 * 0.94)


func test_one_way_to_say_dash() -> void:
	var dash := 0
	for w: Array in _words():
		assert_str(w[1]).not_contains("내달아")
		dash += int((w[1] as String).contains("내달려"))
	assert_int(dash).is_greater(8)


## 한쪽만 사는 필살은 굳을 때 어느 쪽인지 말한다.
func test_one_sided_blows_say_which_way() -> void:
	for id in ["myeongnyang_kurushima", "boss_general", "jurchen_chieftain"]:
		var f: BossFrameData = (load("res://data/enemies/%s.tres" % id) as EnemyData).boss_feel.frame
		assert_str(f.pilsal_lock_text).override_failure_message(id).is_equal("화살표 쪽으로 내달려라")


## 디버프에서 일찍 벗어나면 할 일 글도 곧 걷힌다. 걸려 있는 동안은 남는다.
func test_the_word_goes_when_the_debuff_ends() -> void:
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	b.data = load("res://data/enemies/waegun_commander.tres")
	add_child(b)
	b.set_physics_process(false)
	var d := BossDebuffData.new()
	d.word = "내달려 끊어라"
	var run := BossTether.new()
	run.d = d
	b.set_meta(BossDebuff.META, run)
	BossDebuff.say(b, d, 1.5)
	var v := BigBeatCueView.of(b)
	v._process(0.05)
	assert_float(v._done).is_greater(1.0)
	b.remove_meta(BossDebuff.META)
	v._process(0.05)
	assert_float(v._done).is_less_equal(0.25)
	BigBeatCueView.dismiss(b)


## 단추 그림은 주인공에 맞춘 자리로 잘리고, 그림 밖으로 크게 나가지 않는다 (나간 만큼은 가장자리 종이가 이어진다).
func test_icon_crop_stays_on_the_picture() -> void:
	for f in DirAccess.get_files_at("res://data/stages/setpieces"):
		var d := load("res://data/stages/setpieces/" + f.trim_suffix(".remap")) as BattleEventData
		var uv := AllyCallButton.icon_uvs(d)
		assert_int(uv.size()).is_equal(40)
		for p in uv:
			assert_bool(Rect2(-0.08, -0.08, 1.16, 1.16).has_point(p)).override_failure_message("%s %s" % [f, p]).is_true()


## 혼자 나오는 대장의 별호·대사는 먹 번짐 안에 들어온다 (바탕과 섞여 안 읽히던 것).
func test_intro_lines_sit_on_their_wash() -> void:
	var vp := Vector2(720, 1280)
	var px := BossIntroFeel.get_default().small_px
	var card := BossIntroCard.new()
	for id: String in BOSSES:
		card.guests[(load("res://data/enemies/%s.tres" % id) as EnemyData).id] = true
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for id: String in BOSSES:
			var e := load("res://data/enemies/%s.tres" % id) as EnemyData
			var title := card.title_of(e)  # 손님 대장은 "객귀 · "가 앞에 붙어 더 길다
			var r := BossIntroDraw.line_plate(e, vp, 900.0, title)
			assert_float(r.get_center().x).is_equal_approx(360.0, 0.01)
			var said := [Loc.t(e.intro.line)]
			if BossIntroDraw.split_name(e.display_name)[0] != "":
				said.append(title)
			for s: String in said:
				assert_float(r.size.x).override_failure_message("%s %s" % [id, s]).is_greater_equal(InkPlate.wide_of(s, BossIntroDraw._sm(s, px, vp.x), UiStyle.BODY_FONT) + px * 1.5)
			assert_bool(r.position.y < 900.0 - px and r.end.y > 900.0 + px * (1.6 if said.size() > 1 else 0.3)).is_true()
	card.free()


## 진짜 그림으로: 글 네 귀퉁이 밑에도 먹이 남아 있다 (둥근 끝이 두 줄 글의 양 끝을 파먹지 않게).
func test_ink_is_solid_under_the_text_corners() -> void:
	var img := InkPlate.BLEED.get_image()
	img.decompress()
	var px := 60.0
	for rows: int in [1, 2]:
		for wide: float in [200.0, 600.0]:
			var r := InkPlate.around(360.0, 300.0, px, rows, wide)
			var cap := r.size.y * InkPlate.CAP / img.get_height()
			for row in rows:
				for up: float in [-0.35, 0.0, 0.35]:
					var y := 300.0 + px * (1.15 * row - InkPlate.GLYPH_MID + up) - r.position.y
					var x := 360.0 - wide * 0.5 - r.position.x
					var v := int(y / r.size.y * img.get_height())
					var u := x / cap * InkPlate.CAP
					for at: float in [u, img.get_width() - 1 - u]:
						assert_float(img.get_pixel(int(at), v).a).override_failure_message("%d줄 %d %d %.2f" % [rows, wide, row, up]).is_greater(0.35)
