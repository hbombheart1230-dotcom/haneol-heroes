class_name ResultDrawer
extends RefCounted
## 결과 화면 (하데스 참고): 어둡게 덮고 가운데 옻칠 판, 붓글씨 제목, 기록, 단추 모양 안내.
## 단추 둘: "다시 하기" (같은 전장), "전장 목록" (그 영웅의 전장 고르기). 터치 판정은 RunEnd.action_at.

const TITLE_DOWN := 28.0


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
			"%s · %s" % [Loc.t(hud.stage.year_label), Loc.t(hud.stage.title)], UiStyle.NOTE_PX, Color(UiStyle.PAPER, 0.75), w)
	if not victory:
		_defeat_lines(hud, cv, panel, side)
	if not victory and not side and hud.run_record.has("goal"):  # 진 판: 칭호 없이 '다음에 노릴 것'만 (버튼 아래 빈자리)
		TitleSeal.draw_goal(cv, panel, hud.run_record, panel.end.y - 26.0)
	if path_shown(hud):
		var pl := path_label(hud)
		UiStyle.button(cv, path_rect(s), pl, UiStyle.fit_px(UiStyle.TITLE_FONT, pl, 28, path_rect(s).size.x - 24.0))
	UiStyle.button(cv, replay_rect(s, down(hud)), "다시 하기", 36)
	UiStyle.button(cv, list_rect(s, down(hud)), "전장 목록", 36)
	if victory and not side:
		_victory_lines(hud, cv, panel)
		ResultRecord.draw(cv, panel, hud.run_record)  # 판 아래 기록 띠: 깬 시간·쓰러짐·맞음·새 기록·인장 (12-08)
	if hud.perf and hud.show_touch_debug and GameSettings.show_stats:
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - 30), hud.perf.summary(), 18,
			Color(1, 1, 0.6, 0.8), w, Color(0, 0, 0, 0.6), 3)


## 진 판 줄들: 마지막 한 방 (16.1 안 '다') + 가장 많이 맞은 것 (흰 글), 그 아래 다음에 할 것 (금빛) —
## 같이 싸우기를 안 불렀으면 그 두 줄, 아니면 다시 하면 먼저 받는 패. 한 줄씩 차례로 놓아 겹치지 않는다 (예전엔 원정에서 둘이 겹쳤다).
static func _defeat_lines(hud: Hud, cv: CanvasItem, panel: Rect2, side: bool) -> void:
	var next := PackedStringArray()
	if not side:
		if hud.summon_button:
			next = hud.summon_button.defeat_lines()
		if next.is_empty() and hud.lesson_line != "":
			next.append(hud.lesson_line)
	var rows: Array = []
	if hud.player:
		for line in [DefeatHint.final_line(hud.player.hit_log), "" if side or next.size() > 1 else DefeatHint.cause_line(hud.player.hit_log)]:  # 곁 모드: 둘째 줄 자리는 기록 줄 (겹쳤다, 12-23 촬영)
			if line != "":
				rows.append([line, UiStyle.PAPER])
	for line in next:
		rows.append([line, UiStyle.GOLD])
	for i in rows.size():
		var px := UiStyle.shrink_px(UiStyle.BODY_FONT, rows[i][0], UiStyle.BODY_PX, panel.size.x - 24.0)
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(panel.position.x, panel.position.y + DefeatHint.row_y(i, rows.size())), rows[i][0], px, rows[i][1], panel.size.x)


## 결과 판 위쪽 끝 y (영웅 대사가 판을 가리지 않게 그 위에 뜬다).
static func panel_top(view: Vector2) -> float:
	return _panel(view).position.y


static func _panel(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 300.0, view.y * 0.26, 600.0, 510.0)


## 칭호가 뜬 이긴 판에서만 두 단추를 내리는 만큼 (글 다섯 줄이 붙지 않게, 12-29). 그림과 누름(RunEnd.action_at)이 같은 값을 쓴다.
static func down(hud: Hud) -> float:
	return TITLE_DOWN if hud != null and hud.run_record.has("title") and hud.state != null and hud.state.result == GameState.Result.VICTORY \
		and not SideResult.on(hud) and not path_shown(hud) else 0.0


## "다시 하기" 단추 (결과 판 아래 왼쪽).
static func replay_rect(view: Vector2, lower: float = 0.0) -> Rect2:
	var p := _panel(view)
	return Rect2(p.position.x + 30.0, p.end.y - 140.0 + lower, 255.0, 84.0)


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
static func list_rect(view: Vector2, lower: float = 0.0) -> Rect2:
	var p := _panel(view)
	return Rect2(p.end.x - 285.0, p.end.y - 140.0 + lower, 255.0, 84.0)


## 이긴 뒤 '다음 전장' 한 줄: 제 전장이고 다음 칸이 있을 때만. 다음 칸이 전체판 몫이면 열렸다고 하지 않는다 (예전엔 마지막 전장·원정·잠긴 칸에서도 열렸다고 했다).
## fresh = 이번에 처음 이겨 정말 열렸나 (Hud.next_opened): 다시 이긴 판에는 '열렸다'고 하지 않는다.
static func next_line(hero: HeroData, stage: StageTheme, fresh: bool = true) -> String:
	if hero == null or stage == null:
		return ""
	var id := CampaignProgress.next_of(hero, stage.id)
	if id == &"":
		return ""
	if FullUnlock.slot_locked(hero.id, hero.campaign.ids().find(id)) and not OpenAll.on():
		return "다음 전장은 전체판에서 이어집니다"
	return "전장 목록에서 다음 전장이 열렸다" if fresh else ""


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
	var row_cap := 99 if n == 0 else (30 if n == 1 else UiStyle.BODY_PX)
	if has_title:
		var title_y := 302.0
		TitleSeal.draw_big(cv, panel, rec, title_y, 334.0 if n == 0 else (331.0 if n == 1 else -1.0))
	var next := next_line(hud.player.hero if hud.player else null, hud.stage, hud.next_opened)
	if next != "" and (n == 0 or (n < 2 and not has_title)):
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - (140.0 if has_title else 170.0)), next, UiStyle.BODY_PX, Color(UiStyle.GOLD, 0.9), w)
	for i in rows.size():
		var y := panel.position.y + 300.0 + 48.0 * i  # 떠오르는 둘째 줄 위 끝 ≥ 첫 줄 아래 끝 +1px, 단추 윗변 y+370 (Codex 18 글자 높이)
		if has_title:
			y = panel.position.y + (370.0 if n == 1 else 343.0 + 34.0 * i)
		match rows[i]:
			"unlock":  # 순서대로 열기: 다음 영웅이 열렸다
				UiStyle.text(cv, UiStyle.TITLE_FONT, Vector2(cx, y), hud.unlock_line, mini(34, row_cap), UiStyle.GOLD, w, Color(0, 0, 0, 0.7), 4)
			"look":  # 붓글씨 한 줄이 1.2초 동안 떠오르고 금빛 줄이 펼쳐진다
				var k := clampf(float(Time.get_ticks_msec() - hud.look_at_ms) / 1200.0, 0.0, 1.0)
				var e := 1.0 - pow(1.0 - k, 3.0)
				y -= 10.0 * (1.0 - e)
				UiStyle.text(cv, UiStyle.TITLE_FONT, Vector2(cx, y), hud.look_line, UiStyle.shrink_px(UiStyle.TITLE_FONT, hud.look_line, mini(30, row_cap), w - 48.0), Color(UiStyle.GOLD, e), w, Color(0, 0, 0, 0.7 * e), 4)
				if not has_title:  # 칭호와 함께면 자리가 좁아 금선이 단추 위에 얹힌다
					UiStyle.gold_rule(cv, Vector2(panel.get_center().x, y + 16.0), w * 0.3 * e, e)
			"stage":
				UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, y), hud.stage.victory_line, mini(UiStyle.BODY_PX, row_cap), UiStyle.PAPER, w)
