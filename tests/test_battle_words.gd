extends GdUnitTestSuite
## 적장 글판과 아군 단추 그림 (사용자 12-28 "아군지원 아이콘 맞춰주고 … 카드섹션 정확히 맞춰"): 글이 판 안에 가운데로, 할 일이 끝나면 걷히고, 말씨는 '내달려라' 하나.

const BOSSES := ["waegun_commander", "myeongnyang_kurushima", "noryang_shimazu", "boss_general", "silla_relief_chief", "yodong_murongxi",
	"four_garrisons_chief", "jurchen_chieftain", "tsushima_pirate_chief", "cc_frog", "chochungdo2_mantis", "mukpodo_squirrel"]


func _words() -> Array:
	return BossTextWarm.texts(BOSSES.map(func(id: String) -> Resource: return load("res://data/enemies/%s.tres" % id)))


func _wide(s: String, px: int) -> float:
	return BigBeatCueView.wide_of(s, px)


## 어느 글이든 판 안에 있고, 판도 글도 화면 가운데. 가장 좁은 화면에서 잘리는 글이 없다.
func test_the_plate_holds_every_word() -> void:
	var seen := 0
	for vp: Vector2 in [Vector2(720, 1280), Vector2(1170, 1280), Vector2(720, 1730)]:
		for w: Array in _words():
			var s: String = w[1]
			if s.contains("0123") or s.length() < 2:  # 셈 숫자 묶음 (한 줄로 안 뜬다)
				continue
			seen += 1
			var rows := s.split("\n").size()
			var r := BigBeatCueView.plate_rect(vp, 256.0, w[2], rows, _wide(s, w[2]))
			assert_float(_wide(s, w[2])).override_failure_message("%s %d" % [s, w[2]]).is_less_equal(vp.x * BigBeatCueView.FIT)
			assert_float(r.size.x).override_failure_message(s).is_greater(_wide(s, w[2]) + w[2])
			assert_float(r.get_center().x).is_equal_approx(vp.x * 0.5, 0.01)
			assert_float(r.get_center().y).is_equal_approx(256.0 + w[2] * (1.15 * (rows - 1) * 0.5 - BigBeatCueView.GLYPH_MID), 0.01)
	assert_int(seen).is_greater(90)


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
	for id: String in BOSSES:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		var r := BossIntroDraw.line_plate(e, vp, 900.0)
		assert_float(r.get_center().x).is_equal_approx(360.0, 0.01)
		for s in [e.intro.title, e.intro.line]:
			assert_float(r.size.x).override_failure_message("%s %s" % [id, s]).is_greater(UiStyle.BODY_FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px)
		assert_bool(r.position.y < 900.0 - px and r.end.y > 900.0 + px * 1.6).is_true()
