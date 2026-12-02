extends SceneTree
## 시안 (코드 아님, 사용자 OK 전): 전장 고르기에서 고른 난이도에 켜지는 것을 짧게 보여 주기 — 2026-12-02 "똑똑해진다가 추상적이다".
##   (가) 난이도 단추를 누르면 아래 줄 바로 위에 풀이 상자 (제목 + 세 줄, 몇 초 뒤 사라짐)
##   (나) 전장 패의 부제 자리에 한 줄 (어려움·지옥일 때만)
## 글은 build/plan/smarts_what_turns_on.md(자동 표)에서 손으로 줄였다. 크기: 보통 폰 720×1280, 폴드 겉화면 720×1680.
## godot -s res://tools/shots/difficulty_info_shot.gd -- <출력 폴더>

const BOX := {
	&"normal": ["보통에서 달라지는 것", "뒤 물결에서 무사가 철포병 앞을 막는다", "바닥 예고가 내내 보인다", "큰 한 방은 체력의 3할 남짓"],
	&"hard": ["어려움에서 달라지는 것", "졸병이 마무리 고리를 보면 흩어진다", "철포병 줄이 더 서고 수군 장수 기술 셋", "바닥 예고는 맞기 직전에만"],
	&"hell": ["지옥에서 달라지는 것", "중간 우두머리 버릇 셋 · 장수 기술 넷", "우두머리 단계가 하나 더", "바닥 예고 없이 몸짓과 소리만"],
}
const CARD := {
	&"hard": "어려움 · 흩어지는 졸병 · 기술 셋 · 짧은 예고",
	&"hell": "지옥 · 버릇 셋 · 기술 넷 · 단계 더 · 몸짓 예고",
}


class Info extends Control:
	var screen: StageSelect
	var mode := "box"
	var diff: StringName = &"hard"

	func _draw() -> void:
		var vp := size
		if mode == "box":
			var lines: Array = BOX[diff]
			var h := 46.0 + 34.0 * (lines.size() - 1) + 14.0
			var r := Rect2(24, vp.y - 150 - 16 - h, vp.x - 48, h)
			UiStyle.panel(self, r, Color(UiStyle.LACQUER, 0.97), UiStyle.GOLD)
			UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(r.position.x + 22, r.position.y + 38), lines[0], 28, UiStyle.GOLD, -1)
			for i in range(1, lines.size()):
				UiStyle.text(self, UiStyle.BODY_FONT, Vector2(r.position.x + 22, r.position.y + 38 + 34.0 * i), "· " + lines[i], 22,
					Color(UiStyle.PAPER, 0.9), -1, Color(0, 0, 0, 0.6), 3)
			# 단추와 잇는 작은 꼭지
			var b := DifficultyPick.rect(vp)
			var tip := Vector2(b.get_center().x, r.end.y)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-12, 0), tip + Vector2(12, 0), tip + Vector2(0, 14)]), UiStyle.GOLD)
		elif CARD.has(diff):
			for i in screen.slot_count():
				if screen.state_of(i) == CampaignProgress.State.LOCKED or screen.state_of(i) == CampaignProgress.State.COMING:
					continue
				var c := screen.card_rect(i)
				draw_rect(Rect2(c.position.x + 206, c.position.y + 126, c.size.x - 206 - 150, 30), UiStyle.LACQUER)  # 부제 가리기 (시안만)
				UiStyle.text(self, UiStyle.BODY_FONT, Vector2(c.position.x + 214, c.position.y + 148), CARD[diff], 19,
					Color(UiStyle.GOLD, 0.9), -1, Color(0, 0, 0, 0.6), 3)


var sv: SubViewport


func _initialize() -> void:
	_run()


func _shot(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(path)


func _run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	var real: Array[StageTheme] = []
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		real.append(load("res://data/stages/%s.tres" % id))
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var all: Array[HeroData] = []
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		all.append(load("res://data/heroes/%s.tres" % id))
	GameSettings.hero_clears = {"yi_sun_sin": 1}
	GameSettings.hero_cleared = {"yi_sun_sin": PackedStringArray(["hansan_1592"])}
	GameSettings.level_cleared = {"yi_sun_sin/0": PackedStringArray(["hansan_1592"]), "yi_sun_sin/1": PackedStringArray(["hansan_1592"])}
	for sz in [Vector2i(720, 1280), Vector2i(720, 1680)]:
		sv = SubViewport.new()
		sv.size = sz
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sv)
		var screen := StageSelect.new()
		screen.size = Vector2(sz)
		sv.add_child(screen)
		var info := Info.new()
		info.size = Vector2(sz)
		info.screen = screen
		sv.add_child(info)
		await process_frame
		for diff in [&"normal", &"hard", &"hell"]:
			GameSettings.difficulty_id = diff
			screen.open(yi, CampaignProgress.new(real, {"yi_sun_sin": PackedStringArray(["hansan_1592"])}), all)
			for m in ["box", "card"]:
				if m == "card" and diff == &"normal":
					continue
				info.mode = m
				info.diff = diff
				info.queue_redraw()
				screen.queue_redraw()
				await _shot(dir.path_join("diff_%s_%s_%d.png" % [m, diff, sz.y]))
		sv.queue_free()
		await process_frame
	GameSettings.hero_cleared = {}
	GameSettings.level_cleared = {}
	quit()
