class_name RunTutorialStart
extends RefCounted
## 판 시작 때 연습 안내를 띄울지 보고 띄운다 (Main.begin_run에서 나눔 — 400줄, 동작 같음). m = Main (class_name 없음).


static func begin(m: Node, hero_id: StringName) -> void:
	if m.tutorial and not FoeHunt.on() and SideMode.of(m) == &"" and GameSettings.tutorial_enabled and not GameSettings.tutorial_done and not GameSettings.tutorial_seen(hero_id):
		var shown: TutorialData = m.tutorial.for_returning(not GameSettings.tutorial_seen_heroes.is_empty() and GameSettings.tutorial_full_for != hero_id)  # 두 번째 영웅부터는 그 영웅만 다른 기술만
		if GameSettings.tutorial_full_for == hero_id:
			GameSettings.tutorial_full_for = &""
		GameSettings.mark_tutorial_seen(hero_id)  # 이 영웅 안내는 뜬 것으로 친다 (도중에 나가도 다음 판에 처음부터 되풀이하지 않는다)
		GameSettings.save_settings()
		m.tutorial_director = TutorialDirector.new(m)
		SheetPreload.preload_from(shown)  # 연습 상대 그림 (전장 자료 밖이라 판 시작 미리 읽기에 없다)
		m.tutorial_director.start(shown)
		if m.coach_screen and not GameSettings.coach_seen and shown == m.tutorial:  # 처음 한 번(전체 튜토리얼일 때만 — 두 번째 영웅부터 줄인 안내엔 안 뜬다) 조작 안내 화면 (누르면 닫히고 이어진다)
			GameSettings.coach_seen = true
			GameSettings.save_settings()
			m.coach_screen.open()
			if m.tutorial_overlay and m.coach_screen.is_open():  # 아래 조작 안내 띠가 밝힌 기술 단추 위로 비친다: 닫힐 때까지 감춤
				m.tutorial_overlay.modulate.a = 0.0
				m.coach_screen.closed.connect(func() -> void: m.tutorial_overlay.modulate.a = 1.0, CONNECT_ONE_SHOT)
