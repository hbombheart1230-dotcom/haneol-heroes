extends GdUnitTestSuite
## 0.5 전장 8곳의 이야기 한 줄 (사용자 확인 전 초안): 들어갈 때(subtitle)·이길 때(victory_line)가 있고,
## 폴드 7 겉화면(가장 좁은 720 폭)에서 한 줄에 들어가며, 외래어·번호·죽음 글이 없다.

const IDS := ["myeongnyang_1597", "noryang_1598", "yodong_402", "silla_relief_400", "tsushima_1419",
	"four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]
const HEROES := ["순신", "광개토", "사임당", "세종"]
## 시작 띠 한 줄은 화면 폭 (720) 안, 결과 판 한 줄은 판 폭 (600) 안 (여백 포함).
const BANNER_LIMIT := 680.0
const PANEL_LIMIT := 560.0


func test_every_new_stage_has_entry_and_victory_lines_that_fit_one_line() -> void:
	for id in IDS:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_str(st.subtitle).override_failure_message("들어갈 때 줄 없음: " + id).is_not_empty()
		assert_str(st.victory_line).override_failure_message("이길 때 줄 없음: " + id).is_not_empty()
		assert_bool(st.subtitle.contains("\n")).is_false()
		for hero in HEROES:  # 영웅 이름을 끼우는 줄은 네 이름 모두 잰다
			var line := st.entry_line(hero)
			var w1 := UiStyle.BODY_FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			assert_float(w1).override_failure_message("%s 시작 띠 줄이 넓음: %d px" % [id, int(w1)]).is_less_equal(BANNER_LIMIT)
			var n := line.replace(" ", "").length()  # 글자 수는 띄어쓰기를 빼고 센다 (초안 문서와 같게)
			assert_bool(n <= 14).override_failure_message("한 줄 14자 안쪽: %s (%d)" % [line, n]).is_true()
		var w2 := UiStyle.BODY_FONT.get_string_size(st.victory_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		assert_float(w2).override_failure_message("%s 결과 줄이 넓음: %d px" % [id, int(w2)]).is_less_equal(PANEL_LIMIT)
		var n2 := st.victory_line.replace(" ", "").length()
		assert_bool(n2 <= 14).override_failure_message("한 줄 14자 안쪽: %s (%d)" % [id, n2]).is_true()


func test_lines_have_no_loanwords_ordinals_or_the_admirals_death() -> void:
	for id in IDS:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		for line in [st.subtitle, st.victory_line]:
			for bad in ["잊", "혼이", "보스", "레벨", "스테이지", "1번", "2번", "3번", "4번"]:
				assert_bool(line.contains(bad)).override_failure_message("%s: '%s'에 '%s'" % [id, line, bad]).is_false()
	var nor := load("res://data/stages/noryang_1598.tres") as StageTheme
	for line in [nor.subtitle, nor.victory_line]:
		for bad in ["이순신", "순신", "죽", "전사", "서거"]:
			assert_bool(line.contains(bad)).override_failure_message("노량에서 순신의 죽음은 다루지 않는다: " + line).is_false()


func test_entry_line_names_the_hero_who_fights() -> void:
	var st := load("res://data/stages/myeongnyang_1597.tres") as StageTheme
	assert_str(st.entry_line("순신")).is_equal("한얼이 순신을 울돌목에 불렀다")
	assert_str(st.entry_line("광개토")).is_equal("한얼이 광개토를 울돌목에 불렀다")
	assert_str(st.entry_line("")).is_equal("한얼이 영웅을 울돌목에 불렀다")
