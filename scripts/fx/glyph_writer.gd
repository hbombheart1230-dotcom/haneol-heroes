class_name GlyphWriter
extends Node2D
## 붓으로 써지는 스물여덟 자 (세종 정음진 끝마무리, 12-16): 글자가 저마다 바른 획순으로 먹 방울을 이어 써지고(먹빛) →
## 옅게 빛나며 글자 색으로 차오른 뒤 → 한꺼번에 날아간다. 날아가는 글자도 이 노드가 그린다 (탄은 숨김, 판정만):
## 글자 모두가 먹 방울 그림 한 장, 변환 없이 찍혀 그리기 한 묶음 (예전 글자 탄 28개 = 글꼴·외곽선 따로 약 49번).

var data: GlyphWriteData
var color: Color = Color(0.8, 1.0, 0.95)
var px: float = 56.0
## 글자: {"ch", "at"(쓰는 자리, 이 노드 기준), "shot"(WeakRef Projectile)}.
var letters: Array[Dictionary] = []
## 다 써지면 한 번 부른다 (탄을 놓아 준다).
var on_launch: Callable = Callable()
## 날아가는 시간(초): 이만큼 지나면 노드가 지워진다.
var fly_life: float = 0.7
var _age: float = 0.0
var _launched := false


## 있으면 도는 글자와 같은 붓 그물로 (SjBand, 패 v4 — 먹빛 큰 글꼴 획이 딴 그림처럼 보였다). 스물여덟 자가 그리기 한 번.
var look: SjLetterData
var _band: SjBand
var _wash: Array[GlyphInk] = []
var _under: Array[GlyphInk] = []
var _glow: Array[GlyphInk] = []
var _core: Array[GlyphInk] = []


func _process(delta: float) -> void:
	_age += delta
	var go := data.launch_at(letters.size())
	if not _launched and _age >= go:
		_launched = true
		if on_launch.is_valid():
			on_launch.call()
	if _age >= go + fly_life:
		queue_free()
		return
	_update()


## 글자 i가 써진 몫 (0~1).
func written(i: int) -> float:
	return clampf((_age - data.stagger * i) / maxf(data.write_time, 0.001), 0.0, 1.0)


## 글자 조각(GlyphInk)을 옮기고 색만 바꾼다: 방울 그림은 써지는 동안만 다시 그린다 (12-17 S20: 프레임마다 다시 찍으면
## 스물여덟 자 1,600여 장의 GDScript 시간이 경복궁·대마도 끊김을 두 배로). 차례: 한지 물칠 → 먹 밑칠 → 빛 번짐 → 글자.
func _update() -> void:
	if look:
		_update_band()
		return
	if data == null or data.dot_tex == null:
		return
	if _core.is_empty():
		for k in [GlyphInk.Kind.WASH, GlyphInk.Kind.UNDER, GlyphInk.Kind.GLOW, GlyphInk.Kind.CORE]:
			if k == GlyphInk.Kind.WASH and data.wash.a <= 0.0:
				continue
			for l in letters:
				var g := GlyphInk.make(self, l["ch"], px, data, k)
				[_core, _under, _glow, _wash][k].append(g)
	var go := data.launch_at(letters.size())
	var glow := clampf((_age - (go - data.glow_time)) / maxf(data.glow_time, 0.001), 0.0, 1.0)
	var fade := clampf((go + fly_life - _age) / maxf(data.fade_out, 0.001), 0.0, 1.0)
	var core := Color(data.ink).lerp(color, glow)
	core.a *= fade
	var under := Color(data.ink, data.ink.a * fade)
	var wash := Color(data.wash, data.wash.a * fade)
	var shine := Color(color, data.glow_alpha * glow * fade)
	for i in letters.size():
		var at: Vector2 = letters[i]["at"]
		var shown := written(i)
		if _launched:
			var shot: Projectile = MetaRef.valid((letters[i]["shot"] as WeakRef).get_ref()) as Projectile if letters[i].get("shot") else null
			if shot == null:
				shown = 0.0
			else:
				at = to_local(shot.global_position)
		if not _wash.is_empty():
			_wash[i].show_at(at, shown, wash)
		_under[i].show_at(at, shown, under)
		_glow[i].show_at(at, 1.0 if shown > 0.0 else 0.0, shine)
		_core[i].show_at(at, shown, core)


func _update_band() -> void:
	var chars := ""
	var pts := PackedVector2Array()
	for l in letters:
		chars += String(l["ch"])
		var shot: Projectile = MetaRef.valid((l["shot"] as WeakRef).get_ref()) as Projectile if _launched and l.get("shot") else null
		pts.append(to_local(shot.global_position) if shot else (l["at"] as Vector2 if not _launched else Vector2.INF))
	if _band == null:
		_band = SjBand.make(self, look, chars, px, data.stagger, data.write_time, 1.0)
	var go := data.launch_at(letters.size())
	_band.show_at(pts, PackedFloat32Array(), _age, maxf(_age - go, 0.0) if _launched else -1.0, 9.0)
	(_band.material as ShaderMaterial).set_shader_parameter("dry", 1.0 - clampf((go + fly_life - _age) / maxf(data.fade_out, 0.001), 0.0, 1.0))
	for i in pts.size():
		if pts[i] == Vector2.INF:  # 맞고 사라진 글자
			_band.multimesh.set_instance_transform_2d(i, Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO))


## 그리는 도움 함수는 GlyphDots에 (GlyphInk가 이 파일을 거꾸로 부르지 않게 — 전역 클래스 고리, 20.2 폰에서 깨진 꼴). 시험·옛 부름용 그대로.
static func draw_letter(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color,
		d: GlyphWriteData, under: bool) -> int:
	return GlyphDots.letter(c, ch, at, size_px, shown, col, d, under)


static func draw_glow(c: CanvasItem, ch: String, at: Vector2, size_px: float, col: Color, d: GlyphWriteData) -> void:
	GlyphDots.glow(c, ch, at, size_px, col, d)


static func draw_wash(c: CanvasItem, ch: String, at: Vector2, size_px: float, shown: float, col: Color, d: GlyphWriteData) -> int:
	return GlyphDots.wash(c, ch, at, size_px, shown, col, d)
