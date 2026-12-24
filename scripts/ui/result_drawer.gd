class_name ResultDrawer
extends RefCounted
## 결과 화면 (하데스 참고): 어둡게 덮고 가운데 옻칠 판, 붓글씨 제목, 기록, 단추 모양 안내.
## 단추 둘: "다시 하기" (같은 전장), "전장 목록" (그 영웅의 전장 고르기). 터치 판정은 RunEnd.action_at.


## c = 그리는 곳 (Hud의 맨 위 층, 비면 Hud 자신).
static func draw(hud: Hud, c: CanvasItem = null) -> void:
	var cv: CanvasItem = c if c else hud
	var s := hud.size
	var state := hud.state
	cv.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.62))
	var victory := state.result == GameState.Result.VICTORY
	var title := (("적장 퇴각" if state.boss_retreated else "우두머리 격파") if state.boss_killed else "생존 성공") if victory else "쓰러졌다"
	var side := SideResult.on(hud)  # 곁 모드 판 (끝없는 싸움·적장 사냥): 제 제목·값·기록 줄
	if side:
		title = SideResult.title(hud)
	var panel := _panel(s)
	UiStyle.panel(cv, panel, UiStyle.LACQUER, UiStyle.GOLD)
	var cx := panel.position.x
	var w := panel.size.x
	UiStyle.text(cv, UiStyle.TITLE_FONT, Vector2(cx, panel.position.y + 110), title, UiStyle.fit_px(UiStyle.TITLE_FONT, title, 96, w - 64.0, 44),
		UiStyle.GOLD if victory or side else Color(0.9, 0.3, 0.25), w)  # 곁 모드는 이김·짐이 없다: 금빛
	UiStyle.gold_rule(cv, Vector2(panel.get_center().x, panel.position.y + 145), w * 0.34)
	var stats := Loc.t("처치 %d   ·   %d:%02d") % [state.kills, floori(state.elapsed / 60.0), floori(state.elapsed) % 60]
	if hud.progress:
		stats = Loc.t("경지 %d   ·   ") % hud.progress.level + stats
	if side:
		SideResult.draw(hud, cv, panel)
	else:
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.position.y + 205), stats, 30, UiStyle.PAPER, w)
	if hud.stage and not side:
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.position.y + 250),
			"%s · %s" % [Loc.t(hud.stage.year_label), Loc.t(hud.stage.title)], 22, Color(UiStyle.PAPER, 0.7), w)
	if not victory and hud.player:  # 쓰러짐: 마지막 한 방 (16.1 안 '다') + 가장 많이 맞은 것
		var y := panel.position.y + 292
		for line in [DefeatHint.final_line(hud.player.hit_log), "" if side else DefeatHint.cause_line(hud.player.hit_log)]:  # 곁 모드: 둘째 줄 자리는 기록 줄 (겹쳤다, 12-23 촬영)
			if line != "":
				UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, y), line, 24, UiStyle.PAPER, w)
				y += 36
	if not victory and not side and hud.run_record.has("goal"):  # 진 판: 칭호 없이 '다음에 노릴 것'만 (버튼 아래 빈자리)
		TitleSeal.draw_goal(cv, panel, hud.run_record, panel.end.y - 34.0)
	if path_shown(hud):
		var pl := path_label(hud)
		UiStyle.button(cv, path_rect(s), pl, UiStyle.fit_px(UiStyle.TITLE_FONT, pl, 28, path_rect(s).size.x - 24.0, 16))
	UiStyle.button(cv, replay_rect(s), "다시 하기", 36)
	UiStyle.button(cv, list_rect(s), "전장 목록", 36)
	if not victory and hud.summon_button and not side:  # 쓰러짐: 같이 싸우기를 안 불렀으면 다시 데려오는 두 줄
		var lines := hud.summon_button.defeat_lines()
		for i in lines.size():
			UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - 185 + i * 28), lines[i], 22, Color(UiStyle.GOLD, 0.9), w)
	if victory and not side:
		_victory_lines(hud, cv, panel)
		ResultRecord.draw(cv, panel, hud.run_record)  # 판 아래 기록 띠: 깬 시간·쓰러짐·맞음·새 기록·인장 (12-08)
	if hud.perf and hud.show_touch_debug and GameSettings.show_stats:
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - 30), hud.perf.summary(), 18,
			Color(1, 1, 0.6, 0.8), w, Color(0, 0, 0, 0.6), 3)


## 결과 판 위쪽 끝 y (영웅 대사가 판을 가리지 않게 그 위에 뜬다).
static func panel_top(view: Vector2) -> float:
	return _panel(view).position.y


static func _panel(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 300.0, view.y * 0.26, 600.0, 510.0)


## "다시 하기" 단추 (결과 판 아래 왼쪽).
static func replay_rect(view: Vector2) -> Rect2:
	var p := _panel(view)
	return Rect2(p.position.x + 30.0, p.end.y - 140.0, 255.0, 84.0)


## 대장 바로 판(시험판)에서만: "다시 하기" 위의 패 길 단추. 누르면 다음 길 (RunEnd &"path"), 다시 하기가 그 길로 연다.
static func path_shown(hud: Hud) -> bool:
	return BossRush.on() and hud != null and hud.player != null and hud.player.hero != null and not SideResult.on(hud)


static func path_rect(view: Vector2) -> Rect2:
	var r := replay_rect(view)
	return Rect2(r.position.x, r.position.y - 72.0, list_rect(view).end.x - r.position.x, 62.0)


static func path_label(hud: Hud) -> String:
	var h := hud.player.hero
	var way := RushPath.way_for(h)
	var row := BossRush.table().row(h.id, hud.stage.id) if hud.stage and BossRush.table() else {}
	return Loc.t("패 길: %s  (눌러 바꾸기)") % Loc.t(RushPath.title(h, way if way != &"" else RushPath.MIXED, row))


## "전장 목록" 단추 (결과 판 아래 오른쪽, 엄지 쪽).
static func list_rect(view: Vector2) -> Rect2:
	var p := _panel(view)
	return Rect2(p.end.x - 285.0, p.end.y - 140.0, 255.0, 84.0)


## 이긴 판 아래 줄 두 자리 (겹쳤다, Codex 18): 다음 영웅 열림(HeroUnlock) > 기술 모습 성장(LookTier) > 전장 이긴 말(victory_line).
## 둘이면 '다음 전장이 열렸다' 안내는 뺀다 (그 자리 y+340을 줄이 쓴다).
static func _victory_lines(hud: Hud, cv: CanvasItem, panel: Rect2) -> void:
	var cx := panel.position.x
	var w := panel.size.x
	var rows: Array = []
	if hud.unlock_line != "":
		rows.append("unlock")
	if hud.look_line != "":
		rows.append("look")
	if hud.stage and hud.stage.victory_line != "" and rows.size() < 2:  # 셋은 단추 위에 안 들어간다 (글자 높이로 재면 겹침, Codex 18) — 드문 판이라 전장 이긴 말을 뺀다
		rows.append("stage")
	# 칭호는 늘 44px로 보인다 (새로 딴 것이 안 보이는 판 없음). 줄이 더 있으면 칭호를 조금 위로, 줄을 아래로 내리고 글을 줄인다.
	# 줄이는 차례: '전장 목록에서 다음 전장이 열렸다' → '다음에 노릴 것' → 다른 줄 글자 (칭호는 마지막, 12-24 메인).
	var rec: Dictionary = hud.run_record
	var n := rows.size()
	var has_title := rec.has("title")
	var row_cap := 99 if n == 0 else (30 if n == 1 else 26)
	if has_title:
		var title_y := 296.0 if n == 0 else (290.0 if n == 1 else 288.0)
		TitleSeal.draw_big(cv, panel, rec, title_y, 326.0 if n == 0 else (316.0 if n == 1 else -1.0))
	if hud.stage and n == 0:
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - (156.0 if has_title else 170.0)), "전장 목록에서 다음 전장이 열렸다", 22,
			Color(UiStyle.GOLD, 0.85), w)
	for i in rows.size():
		var y := panel.position.y + 300.0 + 48.0 * i  # 떠오르는 둘째 줄 위 끝 ≥ 첫 줄 아래 끝 +1px, 단추 윗변 y+370 (Codex 18 글자 높이)
		if has_title:
			y = panel.position.y + (350.0 if n == 1 else 326.0 + 30.0 * i)
		match rows[i]:
			"unlock":  # 순서대로 열기: 다음 영웅이 열렸다
				UiStyle.text(cv, UiStyle.TITLE_FONT, Vector2(cx, y), hud.unlock_line, mini(34, row_cap), UiStyle.GOLD, w, Color(0, 0, 0, 0.7), 4)
			"look":  # 붓글씨 한 줄이 1.2초 동안 떠오르고 금빛 줄이 펼쳐진다
				var k := clampf(float(Time.get_ticks_msec() - hud.look_at_ms) / 1200.0, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - k, 3.0)
				y -= 10.0 * (1.0 - e)
				UiStyle.text(cv, UiStyle.TITLE_FONT, Vector2(cx, y), hud.look_line, mini(30, row_cap), Color(UiStyle.GOLD, e), w, Color(0, 0, 0, 0.7 * e), 4)
				UiStyle.gold_rule(cv, Vector2(panel.get_center().x, y + 16.0), w * 0.3 * e, e)
			"stage":
				UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, y), hud.stage.victory_line, mini(26, row_cap), UiStyle.PAPER, w)
