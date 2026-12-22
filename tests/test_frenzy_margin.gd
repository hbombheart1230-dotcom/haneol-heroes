extends GdUnitTestSuite
## 광폭 뒤 피할 틈 (12-22 광폭 몰아치기 제약, 보고만): 보통·주인 영웅, 12 우두머리 [frenzy-margin] 줄 — 피할 틈 기준표 도구
## (DodgeBuild·DodgeCalc, 손 놓고 피하기) 그대로. 광폭 문턱 = 틀 frenzy_at (지금 광폭 시점 '지금' 50% 고정; 뽑기를 켜면 DodgeBuild.FRENZY_LINE).
##   pre/post = 광폭 전/뒤 m35 (반응 .35) 평균/가장 짧은, need = 걸어서 못 피해 내닫아야 하는 고리 수,
##   none = 내닫기로도 못 피하는 고리 수 (예고 − .35 − 내닫기 시간 < 0, 내닫기 시간 = 거리 ≤ dash_distance면 dash_duration × 비, 넘으면 + 남은 거리 걷기).

const R35 := 1
const REACT := 0.35


func test_report_frenzy_margin() -> void:
	var n := 0
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var b := DodgeBuild.boss(st, hero, 0)
		var dist := DodgeBuild.stand(hero, b)
		var line := DodgeBuild.FRENZY_LINE if FrenzyRoll.data() and FrenzyRoll.data().on else b.boss_feel.frame.frenzy_at
		var parts := PackedStringArray()
		for post in [false, true]:
			var rows := DodgeCalc.rows_for(b, DodgeBuild.span_lists(b, 0.0 if post else line, line if post else 1.0, post, 0), hero, 0, dist)
			var s := DodgeCalc.summary(rows, [], hero)
			var need := 0
			var none := PackedStringArray()
			for r in rows:
				if not bool(r["threat"]):
					continue
				if float(r["m"][R35]) < 0.0:
					need += 1
					if float(r["windup"]) - REACT - dash_time(float(r["px"]), hero) < 0.0:
						none.append("%s#%d(%.2f)" % [r["root"], r["idx"], r["windup"]])
			parts.append("%s=%.2f/%.2f need=%d none=%d%s" % ["post" if post else "pre", s["mean"][R35], s["min"][R35], need, none.size(),
				" [" + ",".join(none) + "]" if not none.is_empty() else ""])
		print("[frenzy-margin] boss=%s stage=%s hero=%s line=%.2f %s" % [b.display_name, sid, hero.id, line, " ".join(parts)])
		n += 1
	assert_int(n).is_equal(DodgeBuild.STAGES.size())


## 내닫기로 빠져나가는 시간: 내닫기 한 번 거리 안이면 그 몫만큼 dash_duration, 넘으면 남은 거리를 걷는다.
static func dash_time(px: float, hero: HeroData) -> float:
	if px <= 0.0:
		return 0.0
	if is_inf(px):
		return INF
	if px <= hero.dash_distance:
		return hero.dash_duration * px / maxf(hero.dash_distance, 1.0)
	return hero.dash_duration + DodgeGeom.exit_time(px - hero.dash_distance, hero.move_speed, hero.move_accel_time)
