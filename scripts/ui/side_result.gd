class_name SideResult
extends RefCounted
## 곁 모드 판의 결과 화면 글 (ResultDrawer에서 나눔): 제목(모드의 end_title), 값 한 줄 (버틴 시간·처치·바퀴 / 이긴 적장·시간),
## 모드 이름, 새 기록이면 "새 기록!", 아니면 으뜸 기록 한 줄. 잠긴 칸에서 멈췄으면 "전체판에서 열림" + "전체판 열기" 단추.
## 값은 Hud.side_result (SideMode.finish가 채운다). 순수 계산 + 그리기.


static func on(hud: Hud) -> bool:
	return hud != null and not hud.side_result.is_empty() and data(hud) != null


static func data(hud: Hud) -> SideModeData:
	return SideMode.data(StringName(hud.side_result.get("mode", &"")))


static func title(hud: Hud) -> String:
	return data(hud).end_title


static func stats(hud: Hud) -> String:
	return data(hud).line_for(hud.side_result.get("values", {}))


## 잠긴 칸에서 멈춘 판인가 (값의 "locked").
static func locked(hud: Hud) -> bool:
	return on(hud) and bool((hud.side_result.get("values", {}) as Dictionary).get("locked", false))


## 단추 위 한 줄: 잠겼으면 그 말, 새 기록이면 "새 기록!", 아니면 으뜸 기록. 덤 줄("note")이 있으면 앞에.
static func record_line(hud: Hud) -> String:
	var v: Dictionary = hud.side_result.get("values", {})
	var note := Loc.t(String(v.get("note", "")))
	var s := Loc.t("다음은 전체판에서 열림") if locked(hud) else Loc.t("새 기록!") if bool(hud.side_result.get("new", false)) \
		else Loc.t("으뜸: %s") % data(hud).line_for(hud.side_result.get("best", {}))
	return s if note == "" else "%s   ·   %s" % [note, s]


## "전체판 열기" 단추 (잠긴 칸에서 멈춘 판만): 두 단추 바로 위, 오른쪽 (엄지 쪽).
static func buy_rect(view: Vector2) -> Rect2:
	var r := ResultDrawer.list_rect(view)
	return Rect2(r.position.x, r.position.y - 96.0, r.size.x, 78.0)


## 결과 판의 곁 모드 줄들 (ResultDrawer가 제목·단추를 그린 사이에 부른다).
static func draw(hud: Hud, cv: CanvasItem, panel: Rect2) -> void:
	var cx := panel.position.x
	var w := panel.size.x
	var s := stats(hud)
	UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.position.y + 205), s, UiStyle.fit_px(UiStyle.BODY_FONT, s, 30, w - 40.0), UiStyle.PAPER, w)
	if not locked(hud):  # 잠겨 멈춘 판은 이 자리에 까닭 줄 (겹쳤다, 12-24)
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.position.y + 250), data(hud).title, UiStyle.NOTE_PX, Color(UiStyle.PAPER, 0.7), w)
	var fresh := bool(hud.side_result.get("new", false)) and not locked(hud)
	var line := record_line(hud)
	if locked(hud):
		UiStyle.text(cv, UiStyle.BODY_FONT, Vector2(cx, panel.end.y - 260), line, UiStyle.BODY_PX, Color(UiStyle.GOLD, 0.9), w)
		UiStyle.button(cv, buy_rect(hud.size), "전체판 열기", UiStyle.BUTTON_PX)
	else:
		UiStyle.text(cv, UiStyle.TITLE_FONT if fresh else UiStyle.BODY_FONT, Vector2(cx, panel.end.y - 170), line,
			UiStyle.fit_px(UiStyle.BODY_FONT, line, 30 if fresh else UiStyle.NOTE_PX, w - 40.0), UiStyle.GOLD if fresh else Color(UiStyle.PAPER, 0.8), w)
