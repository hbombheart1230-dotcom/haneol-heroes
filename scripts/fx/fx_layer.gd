class_name FxLayer
extends Node2D
## 임시 전투 이펙트 (월드 좌표, _draw 기반). 정식 그래픽 아님.
## 링(해룡참 물결), 선(파도격 검기 잔상), 타격 불꽃을 짧게 그린다.

var _fx: Array[Dictionary] = []
var _shown := false  # 지난 프레임에 그린 것이 있었는지 (비운 뒤 한 번 지우기)
## 0이 아니면 다음 피해 숫자를 이 열쇠(적 id)의 숫자에 더한다 (WaveRake가 타 직전에 넣고 바로 지운다: 다다닥 쌓이는 합산 숫자).
static var stack_key: int = 0
## 패 고르기 화면이 떠 있는 동안 피해 숫자·글자를 그리지 않는다 (SealChoice).
static var numbers_hidden: bool = false
## 쌓인 숫자는 타마다 이만큼 커진다 (최대 STACK_GROW_MAX배, 글꼴 크기는 그대로 늘려 그림).
const STACK_GROW := 0.07
const STACK_GROW_MAX := 1.6
## 붓 획·글자 기록 상한 (한꺼번에 많이 나와도 배열이 끝없이 크지 않게; 넘으면 가장 오래된 것을 빼고 새 것을 그린다).
const MAX_FX := 256
const PINCH_TIME := 0.17  ## 고리를 조이는 한 박자 (pinch_rings): 돌아오는 초와 안으로 드는 몫
const PINCH_K := 0.12
const PINCH_WET := 0.5  ## 그때 0.8까지 진해지는 몫. 옅게 둔 고리(먹)는 훨씬 덜 진해져 제 색 고리가 앞선다 — 오므라드는 것이 주인공


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 별비처럼 크게 그린 그림을 작게 떨어뜨려도 매끈 (밉맵 없는 그림은 그대로)


## countdown: 사는 내내 천천히 퍼진다 (떨어질 때까지 남은 시간을 보여 주는 예고 고리, 세종 유성). 아니면 fx_ring_grow초에 다 퍼짐.
## edge: 옅은 테 고리 (먹 외곽선 없이, color 알파 그대로 — 광폭 먹 고리 밑 한지빛 테, FrenzyRing).
## tex·size: 다른 고리 그림과 지름 배율 (광폭 원소 고리 FrenzyElementData, 12-22). 비면 feel 고리 그림·fx_ring_size.
## band: 획의 굵기 (1 = 그림 그대로, 바깥 끝은 그대로 두고 안쪽 끝만 다가온다, RingBand).
func add_ring(pos: Vector2, radius: float, duration: float, color: Color, countdown: bool = false, edge: bool = false,
		tex: Texture2D = null, size: float = 0.0, band: float = 1.0) -> void:
	_fx.append({"kind": "ring", "pos": pos, "r": radius, "t": 0.0, "dur": duration, "color": color, "seed": VfxRng.f() * TAU,
		"countdown": countdown, "edge": edge, "tex": tex, "size": size, "band": band})


## pos에 duration초로 그려 둔 고리(같은 자리의 다른 고리는 빼고)를 한 번 안으로 조인다: 새 고리 없이 같은 먹 고리가 PINCH_TIME초 동안 조금 짙어지며 오므라들었다 돌아온다 (화폭의 조임, 12-28).
func pinch_rings(pos: Vector2, duration: float) -> void:
	for f in _fx:
		if f["kind"] == "ring" and f["pos"] == pos and is_equal_approx(f["dur"], duration):
			# 박자는 갈수록 잦아진다: 다음 조임 전에 다 돌아오게 앞 간격보다 짧게 (조임이 많아도 하나하나 보인다)
			f["pinch_over"] = minf(PINCH_TIME, (float(f["t"]) - float(f["pinch"])) * 0.75) if f.has("pinch") else PINCH_TIME
			f["pinch"] = f["t"]


func add_slash(from: Vector2, to: Vector2, width: float, duration: float, color: Color) -> void:
	_make_room()
	_fx.append({"kind": "slash", "a": from, "b": to, "w": width, "t": 0.0, "dur": duration, "color": color})


## 지금 그리고 있는 기록 수 (FrameLog).
func record_count() -> int:
	return _fx.size()


## 상한이 찼으면 가장 오래된 기록을 뺀다 (막 생긴 무너짐 붓 획·글이 부하 때 안 보이지 않게).
func _make_room() -> void:
	if _fx.size() >= MAX_FX:
		_fx.pop_front()


func add_spark(pos: Vector2, color: Color = Color(1, 1, 1)) -> void:
	_fx.append({"kind": "spark", "pos": pos, "t": 0.0, "dur": 0.22, "color": color, "seed": VfxRng.f() * 10.0})


## 꺾인 번개 줄기 a→b: 마디마다 옆으로 흔든 점을 한 번만 만들어 두고 (그릴 때 배열을 만들지 않음),
## 넓고 옅은 빛 + 가는 흰 심지로 그린다.
func add_bolt(from: Vector2, to: Vector2, width: float, duration: float, color: Color, segments: int = 6,
		jitter: float = 26.0, alpha: float = 1.0, shadow: Color = Color(0, 0, 0, 0), shadow_width: float = 1.8) -> void:
	var pts := PackedVector2Array()
	var n := maxi(segments, 1)
	var side := (to - from).orthogonal().normalized()
	for i in n + 1:
		var k := float(i) / n
		var off := 0.0 if i == 0 or i == n else VfxRng.range_f(-jitter, jitter)
		pts.append(from.lerp(to, k) + side * off)
	_fx.append({"kind": "bolt", "pts": pts, "w": width, "t": 0.0, "dur": duration, "color": color, "a": alpha, "sh": shadow, "shw": shadow_width})


## 굽은 띠 (내닫기 물결 등): 넓고 옅은 빛 + 몸 + 밝은 물마루 선. 바래며 가늘어진다.
func add_ribbon(pts: PackedVector2Array, width: float, duration: float, color: Color) -> void:
	_make_room()
	_fx.append({"kind": "ribbon", "pts": pts, "w": width, "t": 0.0, "dur": duration, "color": color})


## 하늘에서 떨어지는 그림 (유성): from → to를 duration초 동안 점점 빠르게. angle_deg = 그림이 원래 날아가는 방향.
## 반환: 넣은 기록 (drop으로 지울 수 있다, tex가 없으면 빈 사전).
## size = 그림의 긴 변 (가로세로 비율 그대로). color = 물들임 (흰 그림 + 금빛 = 금빛 별).
func add_fall(tex: Texture2D, from: Vector2, to: Vector2, duration: float, size: float, angle_deg: float = 0.0,
		color: Color = Color.WHITE, wide: float = 1.0) -> Dictionary:
	if tex == null:
		return {}
	var rec := {"kind": "fall", "tex": tex, "a": from, "b": to, "t": 0.0, "dur": maxf(duration, 0.01), "size": size,
		"rot": (to - from).angle() - deg_to_rad(angle_deg), "color": color, "wide": wide}
	_fx.append(rec)
	return rec


## 몸 위 짧은 붓 그림 (짜인 연출 '몸 위 0.1초', FxBeat.over_tex): pos 가운데, dir 쪽으로 길이 length · 폭 width.
## 사는 동안 조금 길어지고 (1 → 1.15) 끝으로 갈수록 빨리 옅어진다. 적 몸 위에 그려지는 유일한 기술 그림 길이라 짧게만.
func add_brush(tex: Texture2D, pos: Vector2, dir: Vector2, length: float, width: float, duration: float,
		color: Color, rim: float = 0.0) -> void:
	if tex == null:
		return
	_make_room()
	_fx.append({"kind": "brush", "tex": tex, "pos": pos, "rot": dir.angle(), "len": length, "w": width, "t": 0.0,
		"dur": maxf(duration, 0.01), "color": color, "rim": rim})


## add_fall 등이 돌려준 기록을 바로 지운다 (그만둔 유성: 구역을 넘은 뒤 그림만 떨어지지 않게).
func drop(rec: Dictionary) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		if is_same(_fx[i], rec):
			_fx.remove_at(i)


## 놓인 기록을 모두 거둔다 (구역 넘기가 된 내닫기의 흔적, PlayerGroundFx.hop_off).
func clear() -> void:
	_fx.clear()
	queue_redraw()


## 피해 숫자 (B6): 위로 떠오르며 사라진다. style 0 = 보통 먹색, 1 = 큰 피해 인장색, 2 = 3타째 강타 금빛·가장 크게.
## scale·alpha: 크기·옅기 배율 (대장 칠 때 단계, BossHitTier — 갑옷은 작고 옅게, 휘청·기꺾은 크게).
## 받는 피해가 늘어난 적을 칠 때의 숫자 (금빛, 크게).
const NUMBER_EXPOSED := 3
const EXPOSED_COLOR := Color(1.0, 0.84, 0.3, 1.0)
const EXPOSED_SCALE := 1.35


## 지금 치는 타의 숫자 크기 배율 (작게 다시 치는 타: 해시계 거듭 쓸기). 친 뒤 1로 되돌린다.
var number_scale := 1.0


func add_number(pos: Vector2, amount: int, style: int = 0, scale: float = 1.0, alpha: float = 1.0) -> void:
	var d := Feedback.feel_data().impact_data()
	if stack_key != 0 and _stack(stack_key, amount):
		return
	if number_count() >= d.max_numbers:
		return  # 떼거리에서 숫자가 화면을 덮지 않게
	var col := d.number_color_heavy if style == 2 else (d.number_color_big if style == 1 else d.number_color)
	var size := d.number_size_heavy if style == 2 else (d.number_size_big if style == 1 else d.number_size)
	if style == NUMBER_EXPOSED:
		col = EXPOSED_COLOR
		size = roundi(maxf(d.number_size_big, d.number_size) * EXPOSED_SCALE)
	if scale * number_scale != 1.0:
		size = maxi(roundi(size * scale * number_scale), 1)
	if alpha != 1.0:
		col = Color(col, col.a * alpha)
	_fx.append({"kind": "number", "pos": pos + Vector2(VfxRng.range_f(-10, 10), 0), "text": str(amount), "size": size,
		"t": 0.0, "rt": 0.0, "dur": d.number_time, "color": col})


## 같은 열쇠의 숫자에 더한다 (살아 있으면). 반환: 더했으면 true.
func _stack(key: int, amount: int) -> bool:
	for f in _fx:
		if f["kind"] == "number" and int(f.get("key", 0)) == key and float(f["t"]) < float(f["dur"]):
			f["total"] = int(f.get("total", int(f["text"]))) + amount
			f["text"] = str(f["total"])
			f["hits"] = int(f.get("hits", 1)) + 1
			f["t"] = 0.0
			return true
	return false


## 방금 생긴 숫자(pos 근처)에 열쇠를 붙인다: 이어지는 타가 이 숫자에 쌓인다 (물결 첫 타는 HitBox가 넣어 열쇠가 없다).
static func tag_last_number(key: int, pos: Vector2) -> void:
	var fb := Feedback.instance
	var l: FxLayer = fb.fx if fb else null
	if l == null:
		return
	for i in range(l._fx.size() - 1, -1, -1):
		var f := l._fx[i]
		if f["kind"] == "number" and float(f["t"]) < 0.05 and (f["pos"] as Vector2).distance_to(pos) < 60.0:
			f["key"] = key
			return


## 반격·뒤치기 글자: 숫자보다 조금 위에서 떠오른다. size > 0이면 그 크기, dur_mult로 머무는 시간 배율.
func add_label(pos: Vector2, text: String, color: Color, size: int = -1, dur_mult: float = 1.0, outline: int = -1, tag: StringName = &"") -> void:
	if tag != &"":
		_drop_tag(tag)
	var d := Feedback.feel_data().impact_data()
	_make_room()
	text = Loc.t(text)
	var fs := size if size > 0 else d.label_size
	var w := maxf(160.0, UiStyle.TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0)  # 긴 글이 160칸에서 잘리던 것 ('튕겨내기' → '튕겨내')
	_fx.append({"kind": "number", "pos": pos + Vector2(0, -34), "text": text, "size": fs, "t": 0.0,
		"dur": d.number_time * 1.3 * dur_mult, "color": color, "w": w, "rim": outline if outline > 0 else d.number_outline, "tag": tag})


## 이 이름표를 단 글이 떠 있나.
func has_tag(tag: StringName) -> bool:
	return _fx.any(func(f: Dictionary) -> bool: return f.get("tag", &"") == tag)


## 이 이름표를 단 글을 바로 거둔다 (필살 답 글 PilsalWhy: 늘 하나만 떠 있다).
func _drop_tag(tag: StringName) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		if _fx[i].get("tag", &"") == tag:
			_fx.remove_at(i)


## 붓 그림 하나를 가운데 맞춰 돌려 그린다. 그림이 없으면 false (코드 그림으로 대신).
func _tex_draw(tex: Texture2D, pos: Vector2, size: float, rot: float, col: Color, outline_scale: float = -1.0, outline: bool = true) -> bool:
	if tex == null:
		return false
	draw_set_transform(pos, rot, Vector2.ONE)
	var feel := Feedback.feel_data()
	if outline and feel.fx_ink_outline > 0.0:  # 먹 외곽선: 같은 그림을 조금 크게 먹색으로 먼저 (밝은 바닥에서 테두리)
		var o := size * (outline_scale if outline_scale > 0.0 else feel.fx_ink_outline_scale)
		draw_texture_rect(tex, Rect2(-o * 0.5, -o * 0.5, o, o), false, Color(Ink.INK, col.a * feel.fx_ink_outline))
	draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


func count() -> int:
	return _fx.size()


func number_count() -> int:
	var n := 0
	for f in _fx:
		if f["kind"] == "number":
			n += 1
	return n


func _process(delta: float) -> void:
	if _fx.is_empty():  # 비어 있으면 아무것도 만들지 않는다 (프레임마다 새 배열을 만들던 것, Codex 533d381d) — 비운 뒤 한 번만 지운다
		if _shown:
			_shown = false
			queue_redraw()
		return
	for i in range(_fx.size() - 1, -1, -1):  # 거꾸로 돌며 제자리에서 지우기
		var f: Dictionary = _fx[i]
		f["t"] = float(f["t"]) + delta
		if f.has("rt"):
			f["rt"] = float(f["rt"]) + delta
		if float(f["t"]) >= float(f["dur"]):
			_fx.remove_at(i)
	_shown = true
	# 다 떠올라 머무는 숫자만 남았으면(옅어지기만) 초당 20번, 수가 바뀌면 바로 (2026-12-03 한가한 틀)
	if not _only_resting_numbers() or _pace.due(delta, _fx.size()):
		queue_redraw()


var _pace := RedrawPace.new()


func _only_resting_numbers() -> bool:
	var rise := Feedback.feel_data().impact_data().number_rise_time
	if rise <= 0.0:
		return false  # 떠오름이 판 내내면 늘 움직인다
	for f in _fx:
		if f["kind"] != "number" or not f.has("rt") or float(f["rt"]) < rise or float(f["t"]) < 0.1:
			return false  # 0.1: 쌓일 때 톡 튀는 동안
	return true


## 겹: 모양(고리·획·띠·낙하·번개)은 만든 차례 그대로 (밑칠 → 위 그림: 내닫기 먹 밑칠, 별자리 점) → 타격 튐 → 숫자·글자.
## 튐과 숫자는 따로 모아야 그리기 호출이 묶인다 (번갈면 하나마다 호출). 숫자는 테두리를 모두 그린 뒤 글씨.
## 떨어지는 그림(별비)도 따로 한 겹 (같은 그림끼리 묶임, 성좌진 별비 2026-12-03). 고리도 모양 겹 맨 뒤에 따로 (별자리처럼 획·획·고리가 번갈면 그림이 바뀔 때마다 호출: 성좌진 +6, 2026-12-03 cover_probe).
static func layer_of(kind: String) -> int:
	if kind == "number":
		return 4
	if kind == "spark":
		return 3
	if kind == "ring":
		return 2
	return 1 if kind == "fall" or kind == "brush" else 0


func _draw() -> void:
	for list in _by_layer:
		list.clear()
	for f in _fx:  # 겹마다 다시 훑지 않고 한 번에 나눠 담는다 (12-23)
		if f.has(FrenzyWord.OVER):  # 몸 위 층이 따로 그린다
			continue
		_by_layer[layer_of(f["kind"])].append(f)
	for layer in 4:
		for f: Dictionary in _by_layer[layer]:
			_draw_record(f)
	if not numbers_hidden:
		for outline in [true, false]:
			for f: Dictionary in _by_layer[4]:
				_draw_number(f, outline)


var _by_layer: Array[Array] = [[], [], [], [], []]


func _draw_number(f: Dictionary, outline: bool) -> void:
	var im := Feedback.feel_data().impact_data()
	var k := float(f["t"]) / float(f["dur"])
	var w := float(f.get("w", 160.0))  # 글 칸 너비 (숫자 160, 긴 글은 add_label이 넓힘)
	var np: Vector2 = (f["pos"] as Vector2) + Vector2(-w * 0.5, -im.number_rise * rise_k(f, im) - 30.0)
	var fs := int(f["size"])
	var scaled := f.has("key")  # 쌓이는 숫자: 타마다 커지고, 막 더해진 순간 톡 튄다 (늘려 그림)
	if scaled:
		var grow := minf(1.0 + STACK_GROW * (int(f.get("hits", 1)) - 1), STACK_GROW_MAX)
		grow *= 1.0 + 0.25 * maxf(1.0 - float(f["t"]) / 0.1, 0.0)
		draw_set_transform(np + Vector2(80, 0), 0.0, Vector2.ONE * grow)
		np = Vector2(-80, 0)
	if outline:  # 종이색 테두리 + 먹·인장색 글씨, 떠오르며 흐려짐
		draw_string_outline(UiStyle.TITLE_FONT, np, f["text"], HORIZONTAL_ALIGNMENT_CENTER, w, fs,
			int(f.get("rim", im.number_outline)), Color(im.number_outline_color, 1.0 - k))
	else:
		draw_string(UiStyle.TITLE_FONT, np, f["text"], HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(f["color"] as Color, 1.0 - k))
	if scaled:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 숫자 떠오름 0~1: number_rise_time이 있으면 그 초 안에 빨리(감속) 올라 머문다 (쌓여도 다시 내려오지 않음, rt는 안 되돌림).
static func rise_k(f: Dictionary, im: ImpactFeelData) -> float:
	if im.number_rise_time <= 0.0 or not f.has("rt"):
		return float(f["t"]) / float(f["dur"])
	var x := clampf(float(f["rt"]) / im.number_rise_time, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x)


func _draw_record(f: Dictionary) -> void:
	var feel := Feedback.feel_data()
	var k := float(f["t"]) / float(f["dur"])
	var c: Color = f["color"]
	match f["kind"]:
		"ring":  # 범위·예고: 붓으로 그린 고리 그림을 기술 색으로 (그림이 없으면 먹선)
			var gk := k if feel.fx_ring_grow <= 0.0 or f.get("countdown", false) else 1.0 - pow(1.0 - clampf(float(f["t"]) / feel.fx_ring_grow, 0.0, 1.0), 2.0)
			var wet := clampf(1.0 - (float(f["t"]) - float(f["pinch"])) / maxf(float(f["pinch_over"]), 0.01), 0.0, 1.0) if f.has("pinch") else 0.0
			var a := maxf(1.0 - k, lerpf(1.0 - k, 0.8, PINCH_WET * wet * pow((f["color"] as Color).a, 3.0)))
			var r := float(f["r"]) * (0.35 + 0.65 * gk) * (1.0 - PINCH_K * wet)  # 처음 fx_ring_grow초에 다 퍼지고 그 자리에서 옅어짐
			var art: Texture2D = f["tex"] if f.get("tex") else (feel.fx_ring_art if feel.fx_ring_art else feel.ring_art)
			var edge: bool = f.get("edge", false)
			var size := float(f.get("size", 0.0))
			if float(f.get("band", 1.0)) < 1.0 and art:
				RingBand.draw(self, art, f["pos"], r * (size if size > 0.0 else feel.fx_ring_size), float(f.get("seed", 0.0)) + k, Color(c, a), f["band"], feel)
			elif not _tex_draw(art, f["pos"], r * (size if size > 0.0 else feel.fx_ring_size), float(f.get("seed", 0.0)) + k, Color(c, (c.a if edge else 1.0) * a),
					feel.fx_ring_outline_scale if feel.fx_ring_art else -1.0, not edge):
				Ink.ring(self, f["pos"], r, 16.0 * (1.0 - k) + 3.0, Color(c.darkened(0.35), a * 0.85))
		"slash":  # 붓 획 검기
			var a2: Vector2 = f["a"]
			var d2: Vector2 = (f["b"] as Vector2) - a2
			var w2 := float(f["w"]) * (1.0 - k * 0.6) * 2.4
			if feel.stroke_art:
				draw_set_transform(a2, d2.angle(), Vector2.ONE)
				draw_texture_rect(feel.stroke_art, Rect2(0.0, -w2 * 0.5, d2.length(), w2), false, Color(c, 1.0 - k))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				Ink.stroke(self, a2, f["b"], float(f["w"]) * (1.0 - k * 0.6), Color(c.darkened(0.3), 1.0 - k))
		"fall":  # 떨어지는 유성: 가속하며 내려온다
			var tex: Texture2D = f["tex"]
			var p: Vector2 = (f["a"] as Vector2).lerp(f["b"], k * k)
			var s := float(f["size"]) / maxf(maxf(tex.get_width(), tex.get_height()), 1.0)
			var sz := Vector2(tex.get_width() * float(f.get("wide", 1.0)), tex.get_height()) * s
			if absf(float(f["rot"])) < 0.001:  # 수직 별비: 변환 없이 (변환 명령이 끼면 묶음이 끊긴다, 성좌진 별비 +10)
				draw_texture_rect(tex, Rect2(p - sz * 0.5, sz), false, f["color"])
			else:
				draw_set_transform(p, float(f["rot"]), Vector2.ONE)
				draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, f["color"])
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"brush":  # 몸 위 짧은 붓 그림
			var bt: Texture2D = f["tex"]
			var bl := float(f["len"]) * (1.0 + 0.15 * k)
			var bw := float(f["w"])
			var ba := c.a * (1.0 - k * k)
			var rim := float(f.get("rim", 0.0))
			draw_set_transform(f["pos"], float(f["rot"]), Vector2.ONE)
			if rim > 0.0:  # 먹 테두리 먼저 (조금 길고 넓게)
				draw_texture_rect(bt, Rect2(-bl * 0.53, -bw * rim * 0.5, bl * 1.06, bw * rim), false, Color(Ink.INK, ba * 0.9))
			draw_texture_rect(bt, Rect2(-bl * 0.5, -bw * 0.5, bl, bw), false, Color(c, ba))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"bolt":  # 꺾인 번개: 넓은 빛 + 흰 심지
			var pts: PackedVector2Array = f["pts"]
			var st := Feedback.feel_data()
			var w := float(f["w"]) * (1.0 - k * st.bolt_thin)
			var ba := (1.0 - k) * float(f["a"])  # a = 기술 모습 단계가 흐리게 한 몫 (보통 1)
			# 붓 그림 마디 (꺾은선 없음): (먹 그림자) · 번진 빛 · 거친 붓 몸 · 흰 붓 심
			var sh: Color = f.get("sh", Color(0, 0, 0, 0))
			if sh.a > 0.0:  # 밝은 바닥에서도 줄기가 읽히게 밑에 넓은 먹 (SkillVfxData.ink_shadow)
				InkPaint.path(self, InkPaint.EDGE, pts, w * st.bolt_body_width * 2.2 * float(f.get("shw", 1.8)), Color(sh, sh.a * ba))
			InkPaint.path(self, InkPaint.STREAK, pts, w * st.bolt_glow_width * 1.6, Color(c, ba * st.bolt_glow_alpha))
			InkPaint.path(self, InkPaint.EDGE, pts, w * st.bolt_body_width * 2.2, Color(c, ba))
			InkPaint.path(self, InkPaint.STREAK, pts, w * st.bolt_core_width * 2.4, Color(1, 1, 1, ba))
		"ribbon":  # 굽은 띠: 빛 · 몸 · 물마루
			var rp: PackedVector2Array = f["pts"]
			var rw := float(f["w"]) * (1.0 - k * 0.5)
			InkPaint.path(self, InkPaint.STREAK, rp, rw * 1.6, Color(c, c.a * (1.0 - k) * 0.35))  # 붓 그림 마디 (꺾은선 없음)
			InkPaint.path(self, InkPaint.EDGE, rp, rw * 0.8, Color(c, c.a * (1.0 - k)))
			InkPaint.path(self, InkPaint.STREAK, rp, maxf(rw * 0.25, 4.0), Color(c.lightened(0.6), c.a * (1.0 - k)))
		"spark":  # 타격 튐: 물보라 붓 그림
			var p3: Vector2 = f["pos"]
			if not _tex_draw(feel.splat_art, p3, 36.0 + 30.0 * k, float(f.get("seed", 0.0)), Color(c, (1.0 - k) * 0.9)):
				Ink.splash(self, p3, 10.0 + 14.0 * k, Color(Ink.INK, (1.0 - k) * 0.8), float(f.get("seed", 0.0)))
