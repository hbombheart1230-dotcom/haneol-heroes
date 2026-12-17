class_name GlyphBloom
extends Node2D
## 글자 고리 금빛 번짐 (12-17 효과 손질 '새로', 세종 정음진; 사용자 빛 허용·정음진 금 예외): 글자마다 밑에 가산 붓 번짐 한 장.
## 글자가 다 써지는 순간 번쩍(flash) → 잔잔한 빛(rest), 그 위로 차례 불빛이 고리를 돈다 (chase, 한 글자씩 밝아짐).
## 그리기: 글자 수만큼 사각 (같은 그림 한 묶음). 점·방울 반복 없음. 부모(OrbitGlyphs)가 매 프레임 at·w를 넘긴다.

var color: Color = Color(1, 0.8, 0.35, 0.0)
var size_px: float = 90.0
var rest: float = 0.45
var flash_time: float = 0.25
## 차례 불빛: 초당 글자 수 (0이면 없음), 더하는 세기.
var chase_speed: float = 6.0
var chase_boost: float = 0.6
var _pts: PackedVector2Array = PackedVector2Array()
var _alpha: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


## 글자 i의 빛 세기 (순수): w = 써진 몫, since_done = 다 써진 뒤 지난 초 (안 써졌으면 음수), phase = 차례 불빛 자리(글자 단위).
static func strength(w: float, since_done: float, i: int, n: int, phase: float, p_rest: float, p_flash: float, boost: float) -> float:
	var s := p_rest * w
	if since_done >= 0.0:
		s += (1.0 - p_rest) * exp(-since_done / maxf(p_flash, 0.01))
	if boost > 0.0 and n > 0:
		var d := absf(fposmod(phase - i + n * 0.5, float(n)) - n * 0.5)
		s += boost * maxf(1.0 - d, 0.0) * w
	return s


## 이번 프레임 글자 자리(고리 기준)·세기를 받아 다시 그린다.
func show_letters(pts: PackedVector2Array, alpha: PackedFloat32Array) -> void:
	_pts = pts
	_alpha = alpha
	queue_redraw()


func _draw() -> void:
	if color.a <= 0.0:
		return
	var tex := VfxTextures.brush_glow()
	if tex == null:
		return
	var h := Vector2.ONE * size_px * 0.5
	for i in mini(_pts.size(), _alpha.size()):
		if _alpha[i] > 0.003:
			draw_texture_rect(tex, Rect2(_pts[i] - h, h * 2.0), false, Color(color, minf(color.a * _alpha[i], 1.0)))
