extends GdUnitTestSuite
## 피할 틈 두 줄 (12-22 메인): '손 놓고 피하기' = 제 빠르기 + 서서 출발 가속 절반 (지금 도구 그대로),
## '치면서 피하기' = 예고를 알아챈 순간 손 평타를 막 휘둘렀다 (가장 나쁜 때) — 처음 swing_slow_time초는 swing_move_mult배,
## 그 뒤 제 빠르기 (영웅 데이터, Player.slow_for ← auto_attack.gd manual_strike; 자동 평타·던지는 탭(세종)은 느려짐 없음).
## 보통·광폭 전·주인 영웅, 12 우두머리 [dodge-two] 줄 (반응 .25/.35/.50 평균/가장 짧은). 와키·갈로한은 22 원래 값(old22)도.

const R35 := 1


## 손 계산: 원 r120 한가운데, 빠르기 400, 느려짐 .2초 × .35 → 느린 동안 28px, 남은 92px / 400 = .23 → .43초; 예고 1.0·반응 .35 → .22.
func test_hand_circle_hitting() -> void:
	var t := DodgeGeom.exit_time_hitting(120.0, 400.0, 0.0, 0.2, 0.35)
	assert_float(t).is_equal_approx(0.43, 0.001)
	assert_float(DodgeGeom.margin(1.0, 0.35, t)).is_equal_approx(0.22, 0.001)
	assert_float(DodgeGeom.exit_time(120.0, 400.0, 0.0)).is_equal_approx(0.3, 0.001)  # 손 놓고: .30 → .35


## 느린 동안 다 빠져나가는 짧은 길: 20px / (400 × .35) = .143초. 느려짐 없음(세종 던지는 탭)은 손 놓고와 같다.
func test_hand_short_and_no_slow() -> void:
	assert_float(DodgeGeom.exit_time_hitting(20.0, 400.0, 0.0, 0.2, 0.35)).is_equal_approx(20.0 / 140.0, 0.001)
	assert_float(DodgeGeom.exit_time_hitting(120.0, 400.0, 0.06, 0.0, 1.0)).is_equal_approx(0.33, 0.001)
	var sj := DodgeCalc.swing_slow(load("res://data/heroes/sejong.tres") as HeroData)
	assert_float(sj.x).is_equal(0.0)
	var yi := DodgeCalc.swing_slow(load("res://data/heroes/yi_sun_sin.tres") as HeroData)
	assert_float(yi.x).is_equal_approx(0.15, 0.001)


func test_report_two_lines() -> void:
	var n := 0
	for sid in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var hero := DodgeBuild.home_of(st.id)
		var b := DodgeBuild.boss(st, hero, 0)
		var dist := DodgeBuild.stand(hero, b)
		for v in ["now", "old22"]:
			var tune := DodgeTune.of(v, b.id) if v != "now" else {}
			if v != "now" and tune.is_empty():
				continue
			var rows := DodgeCalc.rows_for(b, DodgeBuild.span_lists(b, DodgeBuild.FRENZY_LINE, 1.0, false, 0, tune), hero, 0, dist)
			var hands := DodgeCalc.summary(rows, [], hero)
			var hit := DodgeCalc.summary(rows, [], hero, "m_hit")
			var sl := DodgeCalc.swing_slow(hero)
			print("[dodge-two] stage=%s boss=%s hero=%s variant=%s slow=%.2fx%.2f hands=%s hit=%s" % [sid, b.id, hero.id, v, sl.x, sl.y,
				_mm(hands), _mm(hit)])
			n += 1
			if DodgeBuild.step_of(st.id) == 0 or v == "old22":
				for r in rows:
					if bool(r["threat"]):
						print("[dodge-two-attack] boss=%s variant=%s %s#%d windup=%.2f exit=%.2f exit_hit=%.2f m35=%.2f m35_hit=%.2f" % [b.id, v,
							r["root"], r["idx"], r["windup"], r["exit"], r["exit_hit"], r["m"][R35], r["m_hit"][R35]])
	assert_int(n).is_greater_equal(DodgeBuild.STAGES.size())


func _mm(s: Dictionary) -> String:
	var out := PackedStringArray()
	for j in DodgeCalc.REACTIONS.size():
		out.append("%.2f/%.2f" % [s["mean"][j], s["min"][j]])
	return " ".join(out)
