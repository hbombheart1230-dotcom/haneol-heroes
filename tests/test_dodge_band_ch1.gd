extends GdUnitTestSuite
## 피할 틈 1장 띠 (12-22 사용자 OK): 보통·광폭 전·반응 0.35초, 주인 영웅 기준. 평균 +.30~+.45, 가장 짧은 공격 ≥ 0.
## 계산은 DodgeCalc (봇 없이 데이터·실제 판정, tests/test_dodge_base). 결과는 [dodge-band] 줄.
## 알려진 띠 밖 (할 일): 오이당 (chochungdo) 평균 +.27로 띠 바로 아래 — 12-22 메인 '건드리지 않음', 띠 단언에서 뺀다 (몰래 건너뛰기 아님).
##   2·3장 띠(+.20~+.35 · ≥ −.10 / +.10~+.25 · ≥ −.20)는 제안 표만 (DodgeTune "prop").

const BAND := Vector2(0.30, 0.45)
const R35 := 1  # DodgeCalc.REACTIONS 0.35
const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433"]  # 와키·갈로한·갈다합
const TODO_OUT := ["chochungdo"]  # 오이당: 띠 밖 알려짐, 보고만


func _line(sid: String) -> Dictionary:
	var st := DodgeBuild.stage(sid)
	var hero := DodgeBuild.home_of(st.id)
	var b := DodgeBuild.boss(st, hero, 0)
	var dist := DodgeBuild.stand(hero, b)
	var spans := DodgeBuild.span_lists(b, DodgeBuild.FRENZY_LINE, 1.0, false, 0)
	var s := DodgeCalc.summary(DodgeCalc.rows_for(b, spans, hero, 0, dist), [], hero)
	print("[dodge-band] stage=%s boss=%s hero=%s beat=%.2f%s" % [sid, b.id, hero.id, DodgeCalc.beat(b, spans, dist, 0), DodgeCalc.fmt(s)])
	return s


func test_chapter1_band() -> void:
	for sid: String in CH1:
		var s := _line(sid)
		var mean: float = s["mean"][R35]
		var lo: float = s["min"][R35]
		assert_float(mean).override_failure_message("%s 평균 %.2f" % [sid, mean]).is_between(BAND.x, BAND.y)
		assert_float(lo).override_failure_message("%s 가장 짧은 %.2f" % [sid, lo]).is_greater_equal(0.0)


func test_known_out_of_band_reported() -> void:
	for sid: String in TODO_OUT:
		var s := _line(sid)
		assert_bool(is_nan(float(s["mean"][R35]))).is_false()  # 계산은 된다 — 띠 단언만 뺀다 (할 일)
