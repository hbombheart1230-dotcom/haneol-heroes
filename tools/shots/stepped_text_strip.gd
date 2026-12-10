extends SceneTree
## 비교 그림: 경복궁 구역 넘기 가림 글자(k 0.25·0.5·0.8)와 '광폭' 외침 글씨(튀어나오는 중 크기 넷)를 한 장에.
## SteppedText 전후 비교용 (가지마다 같은 장면을 찍어 겹쳐 본다). 인자: 출력 png 경로.

const CELL := Vector2(360, 420)
const KS := [0.25, 0.5, 0.8]
const POP := [0.0, 0.05, 0.1, 0.15]
var _c: Control


func _initialize() -> void:
	root.size = Vector2i(int(CELL.x * 4), int(CELL.y * 2))
	_c = Control.new()
	_c.size = Vector2(root.size)
	root.add_child(_c)
	_c.draw.connect(_draw_all)
	_go()


func _go() -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://stepped_text_strip.png"
	root.get_texture().get_image().save_png(out)
	print("[shot] %s" % out)
	quit()


func _draw_all() -> void:
	_c.draw_rect(Rect2(Vector2.ZERO, _c.size), Color(0.55, 0.5, 0.42))
	var feel := load("res://data/stages/zones/gyeongbokgung_hop_feel.tres") as ZoneHopFeel
	for i in KS.size():
		ZoneHopCover.draw(_c, Rect2(Vector2(CELL.x * i, 0), CELL), KS[i], Vector2.UP, feel, 0.4)
	var d := load("res://data/combat/boss_frenzy.tres") as BossFrenzyData
	var st: Script = load("res://scripts/ui/stepped_text.gd") if ResourceLoader.exists("res://scripts/ui/stepped_text.gd") else null
	for i in POP.size():  # BossBarDrawer._frenzy 외침 글씨와 같은 크기·자리 공식 (막대 대신 빈 띠)
		var r := Rect2(CELL.x * i + 20, CELL.y + 40, CELL.x - 40, 30)
		_c.draw_rect(r, Color(0.86, 0.2, 0.12))
		var t: float = POP[i] / d.roar_banner_time
		var px := int(d.roar_label_size * (1.0 + 0.25 * maxf(0.0, 1.0 - t * 5.0)))
		var at := Vector2(r.position.x, r.end.y + 40.0 + px * 0.8)
		if st:  # 고친 판: BossBarDrawer가 SteppedText로 그린다
			st.call("text", _c, UiStyle.TITLE_FONT, at, d.label, px, Color(d.bar_glow_color, 1.0), r.size.x, Color(0, 0, 0, 0.95), 14)
		else:
			UiStyle.text(_c, UiStyle.TITLE_FONT, at, d.label, px, Color(d.bar_glow_color, 1.0), r.size.x, Color(0, 0, 0, 0.95), 14)
