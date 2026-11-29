class_name LowHpVignette
extends Node2D
## 체력이 낮으면 화면 가장자리가 먹색으로 숨 쉬듯 어두워진다 (붉은 인주는 적 위험 전용이라 쓰지 않는다).
## 화면 위가 아니라 월드의 바닥(Arena) 바로 위에 그려서, 적 예고·적·영웅·효과는 모두 이 위에 그려진다 (예고를 가리지 않음).
## 화면 기준으로 그리려고 매 프레임 캔버스 변환의 역을 자기 변환으로 쓴다. 가장자리 그림은 한 번 만든 질감을 색만 바꿔 그린다.
## 상태는 HpViewState, 수치는 HeroHpViewData.

@export var player: Player
var view := HpViewState.new()
var _tex: ImageTexture
var _tex_key := Vector3.ZERO  # 화면 너비·높이·깊이: 달라질 때만 다시 만든다
var _last_a: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if player and player.health:
		view.tick(delta / maxf(Engine.time_scale, 0.001), player.health.current, player.health.max)
	var a := alpha_now()
	if a > 0.0 or _last_a > 0.0:  # 안 보이는 동안은 다시 그리지 않는다
		global_transform = get_viewport().get_canvas_transform().affine_inverse()
		queue_redraw()
	_last_a = a


func alpha_now() -> float:
	if player == null or player.health == null or player.health.is_dead():
		return 0.0
	return view.edge_alpha()


func _draw() -> void:
	var a := alpha_now()
	if a <= 0.0:
		return
	var vp := get_viewport_rect().size
	var tex := _edge_texture(vp, view.data.edge_depth)
	var c := view.data.edge_color
	draw_texture_rect(tex, Rect2(Vector2.ZERO, vp), false, Color(c.r, c.g, c.b, a))


## 가장자리에서 안쪽으로 옅어지는 흰색(투명도) 질감. 깊이는 짧은 쪽 변의 비율.
func _edge_texture(vp: Vector2, depth: float) -> ImageTexture:
	var key := Vector3(vp.x, vp.y, depth)
	if _tex != null and key == _tex_key:
		return _tex
	const N := 64
	var d := minf(vp.x, vp.y) * depth
	var fx := maxf(d / maxf(vp.x, 1.0), 0.001)
	var fy := maxf(d / maxf(vp.y, 1.0), 0.001)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var u := (x + 0.5) / N
			var v := (y + 0.5) / N
			var t := minf(minf(u, 1.0 - u) / fx, minf(v, 1.0 - v) / fy)
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 - smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))))
	_tex = ImageTexture.create_from_image(img)
	_tex_key = key
	return _tex
