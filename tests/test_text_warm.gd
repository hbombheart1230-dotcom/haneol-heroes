extends GdUnitTestSuite
## 판 시작 글자 예열이 넓게 (TextWarm): 강화 받음 글·우두머리 이름·안내 띠·승리 도장도 그 판에 나올 글을 그 크기·테두리로 담는다.
## 싸우는 중 처음 그리면 폰(S20)이 그 틀에 10~20ms 멈칫했다 (v05 측정, 끊김 12-05).

const HERO := "res://data/heroes/yi_sun_sin.tres"
const STAGE := "res://data/stages/hansan_1592.tres"


func _has(list: Array, text_part: String, px: int, outline_px: int) -> bool:
	for t: Array in list:
		if int(t[2]) == px and int(t[3]) == outline_px and String(t[1]).contains(text_part):
			return true
	return false


## 강화 패 이름(크게)과 첫 줄(작게)이 RewardFx._draw와 같은 크기·테두리로 담긴다 — 도장을 고르면 pickup으로 떠오르는 글.
func test_reward_texts_cover_the_heros_upgrades() -> void:
	var hero := load(HERO) as HeroData
	var list := RewardFx.warm_texts(hero)
	var px := RewardFx.TEXT_PX
	var u: UpgradeDef = hero.upgrade_pool.upgrades[0]
	assert_bool(_has(list, u.title, px, 8)).is_true()
	assert_bool(_has(list, u.description.split("\n")[0], int(px * 0.55), 6)).is_true()
	assert_bool(_has(list, "체력 회복", int(px * 0.55), 6)).is_true()


## 전장의 우두머리를 자료에서 찾고, 이름은 화면 폭에 맞춰 줄어든 크기(fit_px)까지 _draw_banner와 같게.
func test_boss_names_use_the_banner_fit_size() -> void:
	var stage := load(STAGE) as StageTheme
	var bosses := TextWarm.bosses(stage)
	assert_bool(bosses.has(stage.boss)).is_true()
	var view_w := 330.0  # 좁은 세로 화면: 긴 이름은 줄어든다
	var list := BossBanner.warm_texts(bosses, view_w)
	var d := WaveBannerData.default()
	var px := BossBanner.NAME_PX
	var fit := BossBanner.fit_px(stage.boss.display_name, px, view_w - d.group_side_margin * 2.0)
	assert_bool(_has(list, stage.boss.display_name, fit, 10)).is_true()
	assert_bool(_has(list, "적장 출현", 32, 6)).is_true()


## 안내 띠 글과 승리 도장, 그리고 영웅·전장을 주면 모두 한 목록에 (FxWarmup.warm_texts가 그대로 넘긴다).
func test_full_list_has_tips_and_finale() -> void:
	var list := FxWarmup.warm_texts(load(HERO) as HeroData, load(STAGE) as StageTheme, 330.0)
	var tl := TipList.get_default()
	if tl and not tl.tips.is_empty():
		var px := FirstTimeTip.FONT_PX
		assert_bool(_has(list, tl.tips[0].text.split("\n")[0], px, 5)).is_true()
	assert_bool(_has(list, FinaleStamp.DATA.text, FinaleStamp.DATA.font_px, 18)).is_true()
	assert_bool(_has(list, "경지 오름", 48, 7)).is_true()  # 앞 예열(HUD)도 그대로


## 정예 무리(중간 우두머리)도 우두머리 띠가 뜬다 (BossBanner가 boss_feel 있는 정예로도 띄움): 이름·부제가 예열에 들어간다.
func test_mid_boss_group_is_warmed() -> void:
	var stage := load(STAGE) as StageTheme
	var bosses := TextWarm.bosses(stage)
	var mids := bosses.filter(func(e: EnemyData) -> bool: return not e.is_boss and e.boss_feel != null)
	assert_int(mids.size()).is_greater(0)
	var list := BossBanner.warm_texts(bosses, 330.0)
	var d := WaveBannerData.default()
	var m: EnemyData = mids[0]
	var fit := BossBanner.fit_px(m.display_name, d.group_name_px, 330.0 - d.group_side_margin * 2.0)
	assert_bool(_has(list, m.display_name, fit, 10)).is_true()
	assert_bool(_has(list, m.boss_feel.intro_subtitle, 32, 6)).is_true()


## 세종 해시계 십이지 글자: 그 크기·숫자 테두리로 예열에 (첫 해시계 때 새 글자판을 만들지 않게). 글자 기술이 없는 영웅은 없음.
func test_sundial_zodiac_is_warmed() -> void:
	var im := Feedback.feel_data().impact_data()
	var list := TextWarm.skill_texts(load("res://data/heroes/sejong.tres") as HeroData, im)
	assert_bool(_has(list, "자축인묘", 40, im.number_outline)).is_true()
	assert_array(TextWarm.skill_texts(load(HERO) as HeroData, im)).is_empty()


## 세종 글자 조각: 조각이 닿는 모든 크기(보통·큰 처치)를 8px 단위로 올린 크기마다 자모 전부가 예열에 (테두리는 그 크기 기준).
## 글자 조각이 없는 영웅(순신)은 넣지 않는다.
func test_death_glyph_sizes_are_warmed_for_sejong_only() -> void:
	var d := DeathStyleData.get_default()
	var sejong := load("res://data/heroes/sejong.tres") as HeroData
	var list := DeathFx.warm_texts(sejong)
	for big in [false, true]:
		var k := d.size_k(big)
		for px in range(int(DeathFx.GLYPH_PX.x * k), int(DeathFx.GLYPH_PX.y * k) + 1):
			var b := SteppedText.base_px(px)
			assert_bool(_has(list, d.glyphs, b, maxi(roundi(b / 9.0), 2))).override_failure_message("글자 조각 %d px 빠짐" % b).is_true()
	assert_int(list.size()).is_less_equal(6)
	assert_array(DeathFx.warm_texts(load(HERO) as HeroData)).is_empty()


## 구역 넘기 글자 가림(경복궁): 가림 글자가 차오르며 닿는 단위 크기마다 테두리 없이. 글자 가림이 아닌 전장은 없음.
func test_zone_cover_glyph_sizes_are_warmed() -> void:
	var f := (load("res://data/stages/gyeongbokgung_1433.tres") as StageTheme).zone_hop
	var list := ZoneHopCover.warm_texts(f)
	for i in 40:
		var px := int(f.glyph_px * (0.6 + 0.6 * (i / 39.0)))
		assert_bool(_has(list, f.glyph_set[0], SteppedText.base_px(px), 0)).override_failure_message("가림 %d px 빠짐" % px).is_true()
	assert_array(ZoneHopCover.warm_texts((load(STAGE) as StageTheme).zone_hop)).is_empty()  # 한산: 붓 닦기 가림


## 대형 무너뜨림 글자 ("멀리 꿰뚫음", add_label 크기 따로)도 숫자와 같은 테두리로.
func test_formation_rout_label_is_warmed() -> void:
	var list := FxWarmup.warm_texts(null, null, 0.0)
	var d := FormationRout.DATA
	assert_bool(_has(list, d.label, d.label_size, Feedback.feel_data().impact_data().number_outline)).is_true()


## 필살 답 글 (12-23): 전장마다 그 대장 자료의 안내 글이 띄우는 크기·테두리로 예열에 있다 — 글은 자료에서 읽어 바뀌어도 따라간다.
func test_every_boss_answer_text_is_warmed() -> void:
	var found := 0
	for file in DirAccess.get_files_at("res://data/stages"):
		if not file.trim_suffix(".remap").ends_with(".tres"):
			continue
		var stage := load("res://data/stages/" + file.trim_suffix(".remap")) as StageTheme
		if stage == null or stage.boss == null or stage.boss.boss_feel == null:
			continue
		var list := BossTextWarm.texts(TextWarm.bosses(stage))
		for t: Array in list:
			assert_int(int(t[2])).is_greater(0)
		var feel := stage.boss.boss_feel
		if feel.big_beat and feel.big_beat.label != "":
			assert_bool(_has(list, Loc.t(feel.big_beat.label), BigBeatCueView.LINE_PX, 10)).override_failure_message(file).is_true()
		var a := feel.frame.pilsal_answer if feel.frame else null
		if a and a.hint != "":
			found += 1
			assert_bool(_has(list, Loc.t(a.hint), a.hint_px, 12)).override_failure_message(file).is_true()
			if a.why_text_2 != "":
				assert_bool(_has(list, Loc.t(a.why_text_2), PilsalWhy.PX, Feedback.feel_data().impact_data().number_outline)).override_failure_message(file).is_true()
			if a.why_text != "":
				assert_bool(_has(list, Loc.t(a.why_text), PilsalWhy.PX, Feedback.feel_data().impact_data().number_outline)).override_failure_message(file).is_true()
	assert_int(found).is_greater_equal(8)


## 영어 띠 글이 폰 너비에 맞춰 줄면 그 크기도 예열에 있고, 한국어는 안 준다.
func test_shrunk_english_words_are_warmed_too() -> void:
	var word := "두 번 내달아 떨쳐라!"
	assert_int(BigBeatCueView.fit_line(word, 84, 720.0)).is_equal(84)
	Loc.apply(Loc.EN)
	var px := BigBeatCueView.fit_line(Loc.t(word), 84, 720.0)
	assert_int(px).is_between(50, 83)
	var list: Array = []
	BossTextWarm._put(list, word, 84)
	assert_bool(_has(list, Loc.t(word), px, 12)).is_true()
	Loc.apply(Loc.KO)


## 군기 알림은 톡 커졌다 가라앉는 두 크기 모두 (BossFlagPrompt).
func test_flag_prompt_sizes_are_warmed() -> void:
	var list := BossTextWarm.texts(TextWarm.bosses(load(STAGE) as StageTheme))
	var d := BossFlagData.new()
	for px in [d.prompt_px, d.prompt_px + d.prompt_pop_step_px]:
		assert_bool(_has(list, "깃발을 꺾어라", px, d.prompt_outline)).is_true()
