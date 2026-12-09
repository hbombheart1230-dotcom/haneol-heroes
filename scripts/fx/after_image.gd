class_name AfterImage
extends Node2D
## 재주 순간의 몸 잔상 (12-09 Codex: 재주마다 색·모양 하나): 적 그림의 지금 칸을 한 색으로 남겨 흐려지게.
## 그림자 걸음·내닫기 따라 하기 = 검은 잔상, 분신 = 비치는 먹빛 사본 (사라짐·분신 순간만 비침 허용). 먼지·조각 없음.
## move_to가 있으면 그 자리로 미끄러지며 흐려진다 (분신이 진짜 자리에서 갈라져 나감).

const BLACK := Color(0.03, 0.02, 0.05, 0.85)
const INK := Color(0.32, 0.38, 0.62, 0.55)

var tex: Texture2D
var flip := false
var scale_v := Vector2.ONE
var offset_v := Vector2.ZERO
var color := BLACK
var life := 0.45
var from := Vector2.ZERO
var to := Vector2.INF
var _t := 0.0


## e의 지금 그림을 at(비면 제자리)에 남긴다. 그림이 없으면 아무것도 안 함.
static func spawn(e: Enemy, col: Color, life_s: float = 0.45, move_to: Vector2 = Vector2.INF) -> AfterImage:
	if e == null or not is_instance_valid(e) or e.sprite == null or e.sprite.sprite_frames == null or e.get_parent() == null:
		return null
	var s := e.sprite
	if not s.sprite_frames.has_animation(s.animation):
		return null
	var a := AfterImage.new()
	a.tex = s.sprite_frames.get_frame_texture(s.animation, s.frame)
	if a.tex == null:
		return null
	a.flip = s.flip_h
	a.scale_v = s.global_scale
	a.offset_v = s.offset
	a.color = col
	a.life = life_s
	a.from = s.global_position
	a.to = move_to + (s.global_position - e.global_position) if move_to != Vector2.INF else Vector2.INF
	a.top_level = true
	a.global_position = a.from
	a.z_index = e.z_index
	e.get_parent().add_child(a)
	return a


func _process(delta: float) -> void:
	_t += delta
	if _t >= life:
		queue_free()
		return
	if to != Vector2.INF:
		var k := 1.0 - pow(1.0 - minf(_t / (life * 0.5), 1.0), 3.0)
		global_position = from.lerp(to, k)
	queue_redraw()


func _draw() -> void:
	if tex == null:
		return
	var c := color
	c.a *= 1.0 - _t / maxf(life, 0.001)
	var sz := tex.get_size() * scale_v
	var r := Rect2(offset_v * scale_v - sz * 0.5, sz)
	if flip:
		r.size.x = -r.size.x
		r.position.x += sz.x
	draw_texture_rect(tex, r, false, c)
