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
## 다음 심장 소리까지 남은 실제 초 (DeathBeatData.heartbeat_below 아래일 때만 센다).
var _beat_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# 카메라(흔들림·따라가기·확대)가 이번 프레임 값을 다 쓴 뒤, 그리기 직전에 맞춘다: _process에서 맞추면 한 프레임 늦어 가장자리가 흔들린다.
	RenderingServer.frame_pre_draw.connect(_sync_to_screen)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync_to_screen):
		RenderingServer.frame_pre_draw.disconnect(_sync_to_screen)


func _sync_to_screen() -> void:
	if is_inside_tree() and _last_a > 0.0:
		global_transform = get_viewport().get_canvas_transform().affine_inverse()


func _process(delta: float) -> void:
	if player and player.health:
		view.tick(delta / maxf(Engine.time_scale, 0.001), player.health.current, player.health.max)
	_heartbeat(delta / maxf(Engine.time_scale, 0.001))
	var a := alpha_now()
	if a > 0.0 or _last_a > 0.0:  # 안 보이는 동안은 다시 그리지 않는다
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
	var db := DeathBeatData.get_default()  # 두 겹: 바깥 먹빛(밝은 바닥) + 안쪽으로 들인 금빛(어두운 바닥)
	draw_texture_rect(tex, Rect2(Vector2.ZERO, vp), false, Color(db.edge_dark, a * db.edge_dark_mult))
	var inset := minf(vp.x, vp.y) * db.low_gold_inset
	draw_texture_rect(tex, Rect2(Vector2(inset, inset), vp - Vector2(inset, inset) * 2.0), false, Color(c.r, c.g, c.b, a))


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


## 체력이 낮으면 숨쉬기 한 번마다 낮은 북 한 번 (심장 소리, 16.1 안 '다'). 체력이 올라가거나 쓰러지면 멈춘다.
func _heartbeat(real_delta: float) -> void:
	var d := DeathBeatData.get_default()
	if not want_heartbeat(player, d.heartbeat_below):
		_beat_left = 0.0
		return
	_beat_left -= real_delta
	if _beat_left <= 0.0:
		_beat_left = maxf(view.data.breath_period, 0.5)
		if Feedback.instance:
			Feedback.instance.play(d.heartbeat_sfx, 0.0, d.heartbeat_pitch)


static func want_heartbeat(p: Player, below: float) -> bool:
	return below > 0.0 and p != null and p.health != null and not p.health.is_dead() and p.health.max > 0 		and float(p.health.current) / float(p.health.max) < below
