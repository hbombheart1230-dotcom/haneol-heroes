class_name DashLookFx
extends Node2D
## 내닫기 생김새 효과 (DashLookData, PlayerView가 영웅 그림 뒤에 붙인다):
## 피하는 내닫기 = 지나간 자리마다 지금 자세 그림을 옅은 색으로 남기는 잔상, 치는 내닫기 = 도착할 때 출발 → 도착 칼 궤적 한 줄.
## 영웅 회피 생김새의 지나간 길 띠는 DashLookData.style_path로 끈다. 잔상 자리는 미리 잡은 배열을 돌려 쓴다 (프레임마다 할당 없음).

const MAX := 12

var player: Player
var sprite: AnimatedSprite2D
## 잔상: 월드 자리, 지난 시간 (음수 = 비었음), 그 칸 그림.
var _pos := PackedVector2Array()
var _age := PackedFloat32Array()
var _tex: Array[Texture2D] = []
## 칸마다 색 (a < 0 = 내닫기 잔상 색 afterimage_color·afterimage_alpha 그대로).
var _col := PackedColorArray()
## 칸마다 남는 시간 (0 = 내닫기 잔상 afterimage_life).
var _life := PackedFloat32Array()
var _next: int = 0
var _gap_left: float = 0.0
var _start := Vector2.ZERO
## 구운 칸을 3D 화면 판 크기로 늘리는 배율 (구운 칸으로 바꿨을 때만 1이 아님).
var _baked_scale := 1.0


func _init(p: Player = null, s: AnimatedSprite2D = null) -> void:
	player = p
	sprite = s
	_pos.resize(MAX)
	_age.resize(MAX)
	_age.fill(-1.0)
	_tex.resize(MAX)
	_col.resize(MAX)
	_life.resize(MAX)
	if player:
		player.dash_started.connect(_on_dash_started)
		player.dash_ended.connect(_on_dash_ended)


func _on_dash_started(_dir: Vector2) -> void:
	var d := DashLook.data(player)
	if d == null:
		return
	_start = player.global_position
	_gap_left = 0.0
	if player.dash_runner:
		player.dash_runner.draw_path = d.style_path


## 치는 내닫기가 끝남: 칼 궤적 한 줄 (출발 → 도착).
func _on_dash_ended() -> void:
	var d := DashLook.data(player)
	if d == null or not d.strike_line or not player.dash_strikes:
		return
	if _start.distance_squared_to(player.global_position) < 16.0:
		return
	var col := player.hero.attack.swing_color.lerp(Color.WHITE, d.line_lighten)
	Feedback.vfx_stroke(_start, player.global_position, d.line_width, d.line_time, col)


func _process(delta: float) -> void:
	if sprite != null and not is_instance_valid(sprite):
		queue_free()
		return
	var d := DashLook.data(player)
	if d == null:
		return
	for i in MAX:
		if _age[i] >= 0.0:
			_age[i] = _age[i] + delta if _age[i] + delta < _life_of(i, d) else -1.0
	if DashLook.is_evade(player) and d.afterimages > 0:
		_gap_left -= delta
		if _gap_left <= 0.0:
			_gap_left = maxf(d.afterimage_gap, 0.005)
			_leave(mini(d.afterimages, MAX))
	queue_redraw()


## 지금 자리·칸을 잔상 하나로 (count개를 돌려 쓴다). at: 남길 월드 자리 (비면 플레이어 자리), anim: 구운 칸 동작 (비면 내닫기).
func _leave(count: int, at: Variant = null, anim: String = "", col := Color(0, 0, 0, -1), life := 0.0) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex is ViewportTexture:  # 실시간 3D: 화면 판은 늘 지금 자세라 잔상이 몸에 겹쳐 안 보인다 → 구운 내닫기 칸 (F3)
		tex = _baked_frame(tex, anim)
	if tex == null:
		return
	_next = (_next + 1) % maxi(count, 1)
	_pos[_next] = at if at is Vector2 else player.global_position
	_age[_next] = 0.0
	_tex[_next] = tex
	_col[_next] = col
	_life[_next] = life


## 구운 시트의 내닫기 칸 (지금 바라보는 쪽), 3D 화면 판 크기에 맞춰 늘린 그림. 없으면 null.
func _baked_frame(live: Texture2D, want: String = "") -> Texture2D:
	var sheet := player.hero.sprite_sheet if player.hero else null
	var d := DashLook.data(player)
	if sheet == null or d == null:
		return null
	var anim := want if want != "" and sheet.has_anim(want) else _anim(sheet, d)
	var at := sheet.frame_texture(anim, sheet.dir_index(player.facing), clampi(d.evade_frame, 0, sheet.frame_count(anim) - 1))  # 그 동작 그림만 읽는다
	if at == null:
		return null
	_baked_scale = live.get_size().x / maxf(at.get_size().x, 1.0)
	return at


static func _anim(sheet: SpriteSheetSet, d: DashLookData) -> String:
	return String(d.evade_anim) if sheet.has_anim(String(d.evade_anim)) else "run"


## 영웅 h의 잔상 구운 동작 그림을 미리 읽는다 (처음 쓸 때 읽느라 끊기지 않게, 잔상이 쓰는 동작만 — 시트 전체가 아니라).
## 내닫기 잔상 동작 + 기술 몸 동작의 순간이동 잔상(BodyMotionData.blink_ghost)이 쓰는 동작들 (순신 4타 세 벰: 첫 공격 때
## attack·attack2·attack3를 읽느라 S20에서 60~100ms 세 번 끊겼다, 끊김 12-11). 영웅 자료를 따라가 모으므로 영웅·기술이 늘어도 그대로.
## 판 시작(Main.begin_run: 고른 영웅)·같이 싸우기 준비(HomeSummonButton.begin: 불려 올 영웅) 때 부른다.
static func warm(h: HeroData) -> void:
	var sheet := h.sprite_sheet if h else null
	if sheet == null:
		return
	for anim in warm_anims(h):
		sheet.texture(sheet.anim_names.find(anim))


## 잔상이 쓸 구운 동작 이름 (시트에 있는 것만, 겹침 없이). 순수 계산.
static func warm_anims(h: HeroData) -> PackedStringArray:
	var out := PackedStringArray()
	var sheet := h.sprite_sheet if h else null
	if sheet == null:
		return out
	if h.dash_look:
		out.append(_anim(sheet, h.dash_look))
	for m in _ghost_motions(h):
		for a in m.anims:
			if sheet.has_anim(String(a)) and not out.has(String(a)):
				out.append(String(a))
	return out


## h에서 자료 연결을 따라 닿는 잔상 남기는 순간이동 몸 동작 (그림·장면·스크립트·시트로는 내려가지 않는다).
static func _ghost_motions(h: HeroData) -> Array[BodyMotionData]:
	var out: Array[BodyMotionData] = []
	var seen := {}
	var todo: Array = [h]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is SpriteSheetSet or v is AudioStream or v is Mesh:
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is BodyMotionData:
			var m := v as BodyMotionData
			if m.kind == BodyMotionData.Kind.BLINK and m.blink_ghost and not out.has(m):
				out.append(m)
			continue
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out


## 순간이동 벰(BodyMotion.blink) 잔상: 몸이 떠나는 자리 at에 지금 자세(구운 칸은 anim)를 하나 남긴다 (내닫기 잔상과 같은 칸·색·수명).
## col: 이 잔상 색·처음 진하기 (a < 0이면 내닫기 잔상 색).
func leave_at(at: Vector2, anim: String = "", col := Color(0, 0, 0, -1), life := 0.0) -> void:
	if DashLook.data(player) != null:
		_leave(MAX, at, anim, col, life)


func _life_of(i: int, d: DashLookData) -> float:
	return _life[i] if _life[i] > 0.0 else d.afterimage_life


func live_count() -> int:
	var n := 0
	for a in _age:
		n += int(a >= 0.0)
	return n


func _draw() -> void:
	var d := DashLook.data(player)
	if d == null or sprite == null:
		return
	for i in MAX:
		if _age[i] < 0.0 or _tex[i] == null:
			continue
		var k := 1.0 - _age[i] / maxf(_life_of(i, d), 0.001)
		var sc := sprite.scale * (_baked_scale if not (_tex[i] is ViewportTexture) else 1.0)  # 구운 칸은 3D 판 크기로
		var size := _tex[i].get_size()
		var at := to_local(_pos[i]) - to_local(player.global_position) + sprite.position + sprite.offset \
			- (size * 0.5 if sprite.centered else Vector2.ZERO) * sc
		draw_set_transform(at, 0.0, sc)
		var c := _col[i] if _col[i].a >= 0.0 else Color(d.afterimage_color, d.afterimage_alpha)
		draw_texture(_tex[i], Vector2.ZERO, Color(c, c.a * k * k))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
