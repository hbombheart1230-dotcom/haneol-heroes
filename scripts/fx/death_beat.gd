class_name DeathBeat
extends Node2D
## 영웅이 쓰러지는 순간 (16.1 "죽는 게 너무 연결이 안 돼", DeathBeatData): 예전엔 체력 0 그 프레임에 멈추고 결과창이었다.
## 이제 slow_time초(실제 시간) 동안 느린 시간 + 영웅 쪽으로 살짝 확대 + 쓰러지는 자세(PlayerView 'death') + 마지막 한 방 자리에
## 한지빛 붓 고리가 번지고, 그다음 결과창 (GameState.player_died). Feedback이 없으면(시뮬·시험) 예전처럼 바로 끝낸다.
## 고리는 이 노드 하나가 그린다 (wash + ring, 그리기 2번 — 쓰러지는 동안만).

var data: DeathBeatData
var _age := 0.0


## 쓰러짐 시작. 판이 이미 끝났으면 아무것도 안 한다.
static func start(main: Node, state: GameState, player: Player) -> void:
	if state == null or not state.is_playing():
		return
	var d := DeathBeatData.get_default()
	var fb := Feedback.instance
	if fb == null or not fb.is_inside_tree() or player == null or not player.is_inside_tree() or d.slow_time <= 0.0:
		state.player_died()
		return
	var tree := main.get_tree()
	GameTime.stop(tree, d.slow_time, d.slow_scale, 0.0, true)
	_zoom(fb, d)
	var mark := DeathBeat.new()
	mark.data = d
	mark.global_position = player.global_position
	mark.z_index = 30
	player.get_parent().add_child(mark)
	if d.flash_alpha > 0.0:
		ImpactFx.flash(fb, d.mark_color, d.flash_alpha, 0.0, d.flash_fade, ImpactFx.FLASH_FINALE)
	tree.create_timer(d.slow_time, false, false, true).timeout.connect(func() -> void:
		state.player_died()  # 이미 끝났으면(같은 순간 승리 등) GameState가 무시한다
		if is_instance_valid(mark):
			mark.queue_free())


static func _zoom(fb: Feedback, d: DeathBeatData) -> void:
	if fb.camera == null or d.zoom <= 1.0:
		return
	var base: Vector2 = fb.camera.get_meta(&"base_zoom", fb.camera.zoom)
	var old: Tween = fb.camera.get_meta(&"zoom_tween") if fb.camera.has_meta(&"zoom_tween") else null
	if old and old.is_valid():
		old.kill()
	var tw := fb.camera.create_tween().set_ignore_time_scale(true)
	tw.tween_property(fb.camera, "zoom", base * d.zoom, maxf(d.zoom_in, 0.01)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fb.camera.set_meta(&"zoom_tween", tw)  # 결과창(main._on_ended → ZoneHopFx.clear_zoom)이 되돌린다


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_age += delta / maxf(Engine.time_scale, 0.001)  # 실제 시간 (느린 시간에 늘어지지 않게)
	queue_redraw()


func _draw() -> void:
	if data == null:
		return
	var t := clampf(_age / maxf(data.slow_time, 0.01), 0.0, 1.0)
	var r := lerpf(data.mark_radius.x, data.mark_radius.y, ease(t, 0.4))
	var a := data.mark_alpha * (1.0 - t * 0.6)
	InkPaint.wash(self, Vector2.ZERO, r, Color(data.mark_color, a * 0.35))
	InkPaint.ring(self, Vector2.ZERO, r, Color(data.mark_color, a))
