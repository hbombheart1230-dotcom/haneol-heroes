class_name BackKey
extends RefCounted
## 안드로이드 뒤로 가기: 맨 위에 떠 있는 창부터 하나씩 닫는다 (12-24 메뉴 훑기). 닫을 창이 없으면 설정을 연다 (예전 그대로).
## 예전에는 구매 창·으뜸 다섯 두루마리·원정 보기 위에서 누르면 그 창은 두고 설정이 열렸다.


static func press(main: Node) -> void:
	if StageWait.on(main):  # 고른 전장을 읽는 중: 아무것도 열거나 닫지 않는다
		return
	if not close_top(main) and main.settings:
		main.settings.back()


## 닫은 것이 있으면 true.
static func close_top(main: Node) -> bool:
	var set: SettingsScreen = main.settings
	if set and set.is_open():
		if set.tests.worn and set.tests.worn.is_open():  # 시험 설정 위의 "입은 패": 그것만 (안 닫으면 숨은 채 누름을 계속 먹었다)
			set.tests.worn.close()
		else:
			set.back()
		return true
	if main.coach_screen and main.coach_screen.is_open():
		main.coach_screen.close()  # 조작 안내 화면이 열린 동안엔 그것만 (설정이 아래에 열려 멈춤이 안 풀리는 것을 막는다)
		return true
	var sel: StageSelect = main.stage_select
	if sel == null or not sel.visible:
		return false
	if sel.purchase_panel and sel.purchase_panel.visible:
		sel.purchase_panel.close()
	elif sel.scroll and sel.scroll.visible:
		sel.scroll.hide()
	elif sel.expedition:
		sel.set_expedition(false)
	else:
		return StageSelectTabs.back(sel)  # 무한 갈래면 전장 갈래로, 전장 갈래면 닫을 것이 없다
	return true
