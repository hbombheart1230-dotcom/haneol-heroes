extends SceneTree
## 조사용: 글자 크기를 프레임마다 바꾸는 두 그림의 프레임당 시간 (처음 판 / 같은 것 두 번째 판).
##  zone = 경복궁 구역 넘기 가림(ZoneHopCover GLYPHS), roar = 우두머리 막대 아래 큰 '광폭'(BossBarDrawer 외침).

const FRAMES := 40
var _c: Control
var _k := 0.0
var _what := "zone"
var _ms := PackedFloat32Array()
var _feel: ZoneHopFeel
var _fd: BossFrenzyData


func _initialize() -> void:
	_c = Control.new()
	_c.size = Vector2(720, 1280)
	root.add_child(_c)
	_c.draw.connect(_draw_it)
	_feel = load("res://data/stages/zones/gyeongbokgung_hop_feel.tres") as ZoneHopFeel
	_fd = load("res://data/combat/boss_frenzy.tres") as BossFrenzyData
	_go()


func _go() -> void:
	for what in ["zone", "roar"]:
		_what = what
		for pass_i in 2:
			_ms.clear()
			for f in FRAMES:
				_k = float(f) / (FRAMES - 1)
				_c.queue_redraw()
				await process_frame
			var tot := 0.0
			var mx := 0.0
			for v in _ms:
				tot += v
				mx = maxf(mx, v)
			print("[anim] %s pass=%d total=%.1fms max=%.2fms mean=%.2fms" % [what, pass_i + 1, tot, mx, tot / _ms.size()])
	quit()


func _draw_it() -> void:
	var t := Time.get_ticks_usec()
	if _what == "zone":
		ZoneHopCover.draw(_c, Rect2(Vector2.ZERO, _c.size), _k, Vector2.UP, _feel, _k)
	else:  # BossBarDrawer 외침 글씨와 같은 크기 공식 (t = 0 → 0.2 동안 커졌다 돌아옴)
		var px := int(_fd.roar_label_size * (1.0 + 0.25 * maxf(0.0, 1.0 - _k * 0.2 * 5.0)))
		UiStyle.text(_c, UiStyle.TITLE_FONT, Vector2(200, 200 + px * 0.8), _fd.label, px, Color.WHITE, 400.0, Color(0, 0, 0, 0.95), 14)
	_ms.append((Time.get_ticks_usec() - t) / 1000.0)
