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
	var px := int((load("res://scripts/fx/reward_fx.gd") as Script).get_property_default_value("text_px"))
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
	var px := int((load("res://scripts/ui/boss_banner.gd") as Script).get_property_default_value("name_px"))
	var fit := BossBanner.fit_px(stage.boss.display_name, px, view_w - d.group_side_margin * 2.0)
	assert_bool(_has(list, stage.boss.display_name, fit, 10)).is_true()
	assert_bool(_has(list, "적장 출현", 32, 6)).is_true()


## 안내 띠 글과 승리 도장, 그리고 영웅·전장을 주면 모두 한 목록에 (FxWarmup.warm_texts가 그대로 넘긴다).
func test_full_list_has_tips_and_finale() -> void:
	var list := FxWarmup.warm_texts(load(HERO) as HeroData, load(STAGE) as StageTheme, 330.0)
	var tl := TipList.get_default()
	if tl and not tl.tips.is_empty():
		var px := int((load("res://scripts/ui/first_time_tip.gd") as Script).get_property_default_value("font_px"))
		assert_bool(_has(list, tl.tips[0].text.split("\n")[0], px, 5)).is_true()
	assert_bool(_has(list, FinaleStamp.DATA.text, FinaleStamp.DATA.font_px, 18)).is_true()
	assert_bool(_has(list, "경지 오름", 48, 7)).is_true()  # 앞 예열(HUD)도 그대로
