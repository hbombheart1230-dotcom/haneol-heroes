extends GdUnitTestSuite
## 피할 틈 기준표 (12-22 메인 '일단 기준부터 잡아', 보고만 — 게임 값을 바꾸지 않는다). 셈은 DodgeGeom·DodgeBuild·DodgeCalc.
## 손으로 맞춰 볼 수 있는 쉬운 예 셋 (원 가운데·띠 옆·이미 밖) + 보고: 4영웅 × 12우두머리 × 3난이도 × 광폭 전/뒤, 중장·정예.
## 줄: [dodge-base] 묶음, [dodge-attack] 공격 고리마다, [dodge-far] 멀리 선 자리, [dodge-mid] 중장·정예 묶음.
## 피할 틈 = 예고 − 반응(0.25 잘함 / 0.35 보통 / 0.50 서툼) − 걸어 나가는 시간 (가장 짧은 방향).

const FAR := 700.0


func _hero(speed: float) -> HeroData:
	var h := HeroData.new()
	h.move_speed = speed
	h.move_accel_time = 0.0
	h.max_hp = 100
	return h


func _atk(kind: EnemyAttackData.Kind, windup: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.windup = windup
	d.damage = 10
	return d


## 원 (내려찍기, 영웅 자리) 반지름 120, 예고 1.0초, 걷기 400 px/초, 영웅이 가운데 → 0.3초에 나감, 틈 0.45 / 0.35 / 0.20.
func test_circle_center() -> void:
	var d := _atk(EnemyAttackData.Kind.SLAM, 1.0)
	d.radius = 120.0
	var r := DodgeCalc.row(EnemyData.new(), d, _hero(400.0), 0, 100.0, 0, false)
	assert_float(float(r["px"])).is_equal_approx(120.0, 0.5)
	assert_float(float(r["exit"])).is_equal_approx(0.3, 0.005)
	assert_float(float(r["m"][0])).is_equal_approx(0.45, 0.005)
	assert_float(float(r["m"][1])).is_equal_approx(0.35, 0.005)
	assert_float(float(r["m"][2])).is_equal_approx(0.2, 0.005)
	assert_bool(bool(r["threat"])).is_true()


## 띠 (돌진) 길이 420·폭 100, 영웅이 우두머리 앞 200px 가운데 → 옆으로 50px = 0.125초, 예고 0.6초면 틈 0.225 / 0.125 / −0.025.
func test_band_side() -> void:
	var d := _atk(EnemyAttackData.Kind.CHARGE, 0.6)
	d.length = 420.0
	d.width = 100.0
	d.trigger_range = 300.0
	var r := DodgeCalc.row(EnemyData.new(), d, _hero(400.0), 0, 200.0, 0, false)
	assert_float(float(r["px"])).is_equal_approx(50.0, 0.5)
	assert_float(float(r["m"][0])).is_equal_approx(0.225, 0.005)
	assert_float(float(r["m"][1])).is_equal_approx(0.125, 0.005)
	assert_float(float(r["m"][2])).is_equal_approx(-0.025, 0.005)


## 이미 밖: 부채 반지름 100인데 영웅이 200px (사거리 300 안이라 우두머리가 다가오지 않음) → 걸을 것 없음, 닿지 않는 공격.
## 서 있는 우두머리(이동 0)의 사거리 밖 충격파도 닿지 않는다.
func test_already_outside() -> void:
	var d := _atk(EnemyAttackData.Kind.CONE, 0.5)
	d.radius = 100.0
	d.trigger_range = 300.0
	var r := DodgeCalc.row(EnemyData.new(), d, _hero(400.0), 0, 200.0, 0, false)
	assert_float(float(r["px"])).is_equal(0.0)
	assert_bool(bool(r["threat"])).is_false()
	assert_float(float(r["m"][1])).is_equal_approx(0.15, 0.005)
	var still := EnemyData.new()
	still.move_speed = 0.0
	var w := _atk(EnemyAttackData.Kind.SHOCKWAVE, 0.8)
	w.radius = 150.0
	assert_bool(bool(DodgeCalc.row(still, w, _hero(400.0), 0, 200.0, 0, false)["threat"])).is_false()


## 중장은 게임의 고르기(pick_fresh)로 센다: 거리를 두고 선 중장은 닿는 돌진만 쓰고, 우두머리는 번갈아 쓴다.
func test_weights_pick_like_the_game() -> void:
	var rush := _atk(EnemyAttackData.Kind.CHARGE, 0.8)
	rush.trigger_range = 220.0
	var slam := _atk(EnemyAttackData.Kind.SLAM, 0.8)
	slam.trigger_range = 100.0
	var cone := _atk(EnemyAttackData.Kind.CONE, 0.8)
	cone.trigger_range = 100.0
	var list := [rush, slam, cone]
	var e := EnemyData.new()
	e.boss_feel = BossFeelData.new()
	e.boss_feel.pick_by_range = true
	e.preferred_range = 200.0
	assert_float(float(DodgeCalc.weights(e, list, 200.0, 0).get(rush, 0.0))).is_equal_approx(1.0, 0.01)
	e.is_boss = true
	assert_float(float(DodgeCalc.weights(e, list, 200.0, 0).get(rush, 0.0))).is_equal_approx(0.5, 0.02)


func test_report_yi_sun_sin() -> void:
	_boss_report("yi_sun_sin")


func test_report_gwanggaeto() -> void:
	_boss_report("gwanggaeto")


func test_report_sejong() -> void:
	_boss_report("sejong")


func test_report_shin_saimdang() -> void:
	_boss_report("shin_saimdang")


func test_report_commanders() -> void:
	var n := 0
	for hero: HeroData in DodgeBuild.heroes():
		for sid in DodgeBuild.STAGES:
			var st := DodgeBuild.stage(sid)
			var home := hero.campaign != null and hero.campaign.has(st.id)
			for src in DodgeBuild.commanders(st):
				for diff in 3:
					var e := DodgeBuild.commander(src, st, hero, diff)
					var dist := DodgeBuild.stand(hero, e)
					var spans: Array = []
					for sp in DodgeBuild.span_lists(e, 0.0, 1.0, false, diff):
						spans.append({"span": sp["span"], "list": DodgeBuild.commander_list(e, sp["list"], diff)})
					var rows := DodgeCalc.rows_for(e, spans, hero, diff, dist)
					var prow := DodgeCalc.pilsal_rows(e, hero, diff, dist)
					var head := "hero=%s stage=%s enemy=%s tier=%s home=%d diff=%d stand=%.0f" % [hero.id, sid, e.id,
						"mid" if e.boss_feel else "elite", int(home), diff, dist]
					print("[dodge-mid] %s%s" % [head, DodgeCalc.fmt(DodgeCalc.summary(rows, prow, hero))])
					n += 1
					if home:
						for r in rows + prow:
							print("[dodge-attack] %s frenzy=%s %s" % [head, "pilsal" if r["pilsal"] else "mid", DodgeCalc.fmt_row(r)])
	assert_int(n).is_greater(0)


func _boss_report(hid: String) -> void:
	var hero := load("res://data/heroes/%s.tres" % hid) as HeroData
	var n := 0
	for sid in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var home := hero.campaign != null and hero.campaign.has(st.id)
		for diff in 3:
			var b := DodgeBuild.boss(st, hero, diff)
			var dist := DodgeBuild.stand(hero, b)
			var prow := DodgeCalc.pilsal_rows(b, hero, diff, dist)
			for post in [false, true]:
				var lo := 0.0 if post else DodgeBuild.FRENZY_LINE
				var hi := DodgeBuild.FRENZY_LINE if post else 1.0
				var rows := DodgeCalc.rows_for(b, DodgeBuild.span_lists(b, lo, hi, post, diff), hero, diff, dist)
				var head := "hero=%s stage=%s boss=%s home=%d diff=%d frenzy=%s stand=%.0f mobile=%d" % [hid, sid, b.id, int(home), diff,
					"post" if post else "pre", dist, int(DodgeBuild.mobile(b))]
				print("[dodge-base] %s%s" % [head, DodgeCalc.fmt(DodgeCalc.summary(rows, prow, hero))])
				n += 1
				for r in rows:
					print("[dodge-attack] %s %s" % [head, DodgeCalc.fmt_row(r)])
			for r in prow:
				print("[dodge-attack] hero=%s stage=%s boss=%s home=%d diff=%d frenzy=pilsal stand=%.0f %s" % [hid, sid, b.id, int(home), diff, dist, DodgeCalc.fmt_row(r)])
			if diff == 0:  # 멀리 선 자리 (뒤로 빠져 기다리기): 서 있는 우두머리면 닿는 것이 줄어든다
				var far := DodgeCalc.rows_for(b, DodgeBuild.span_lists(b, DodgeBuild.FRENZY_LINE, 1.0, false, 0), hero, 0, FAR)
				print("[dodge-far] hero=%s stage=%s boss=%s dist=%.0f%s" % [hid, sid, b.id, FAR, DodgeCalc.fmt(DodgeCalc.summary(far, [], hero))])
	assert_int(n).is_equal(DodgeBuild.STAGES.size() * 6)


## 제안 시험 (DodgeTune, data/는 그대로): 안마다 그 우두머리를 주인 영웅으로 지금/안 나란히 — [dodge-tune] 묶음 + beat(제 박자),
## [dodge-tune-attack] 안의 공격 줄 (보통 광폭 전만).
func test_tune_proposals() -> void:
	var stages := {}
	for sid in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		stages[String(st.boss.id)] = st
	var seen := {}
	var n := 0
	for variant: String in DodgeTune.VARIANTS:
		for bid: String in DodgeTune.VARIANTS[variant]:
			var st: StageTheme = stages[bid]
			var hero := DodgeBuild.home_of(st.id)
			for v in (["now", variant] if not seen.has(bid) else [variant]):
				for diff in 3:
					var b := DodgeBuild.boss(st, hero, diff)
					var dist := DodgeBuild.stand(hero, b)
					var tune := DodgeTune.of(v, b.id)
					for post in [false, true]:
						var lo := 0.0 if post else DodgeBuild.FRENZY_LINE
						var hi := DodgeBuild.FRENZY_LINE if post else 1.0
						var spans := DodgeBuild.span_lists(b, lo, hi, post, diff, tune)
						var rows := DodgeCalc.rows_for(b, spans, hero, diff, dist)
						var head := "variant=%s stage=%s boss=%s hero=%s diff=%d frenzy=%s beat=%.2f" % [v, st.id, bid, hero.id, diff,
							"post" if post else "pre", DodgeCalc.beat(b, spans, dist, diff)]
						print("[dodge-tune] %s%s" % [head, DodgeCalc.fmt(DodgeCalc.summary(rows, [], hero))])
						n += 1
						if diff == 0:
							for r in rows:
								print("[dodge-tune-attack] %s %s" % [head, DodgeCalc.fmt_row(r)])
			seen[bid] = true
	assert_int(n).is_greater(0)
