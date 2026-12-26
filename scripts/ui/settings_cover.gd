class_name SettingsCover
extends RefCounted
## 설정이 열린 동안 그 위 층의 고르는 화면(패 고르기·고른 뒤 붓글씨·판 시작 물음·입은 패)을 잠깐 숨긴다 (12-24 메뉴 훑기).
## 그 화면들은 설정(HUD 층)보다 위에 그려져, 패 고르는 중에 톱니나 뒤로 가기를 누르면 설정이 패 밑에 깔려 안 보였고
## 물음 화면은 설정 단추 누름까지 제가 먹었다. 닫으면 그대로 다시 보인다 (고르던 패·물음은 그대로).

static var _hidden: Array[Control] = []


static func attach(main: Node) -> void:
	_hidden.clear()
	main.settings.opened.connect(cover.bind(main))
	main.settings.closed.connect(uncover)


static func cover(main: Node) -> void:
	uncover()
	for layer in main.find_children("*", "CanvasLayer", true, false):
		if (layer as CanvasLayer).layer <= 1:
			continue
		for c in layer.get_children():
			if (c is UpgradeCards or c is LessonAsk or c is RushWorn or c is FormNameBrush) and (c as Control).visible:
				(c as Control).hide()
				_hidden.append(c)


static func uncover() -> void:
	for c in _hidden:
		if is_instance_valid(c):
			c.show()
	_hidden.clear()
