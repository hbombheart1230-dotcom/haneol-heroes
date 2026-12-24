class_name DeathBeat
extends Node2D
## 영웅이 쓰러지는 순간 (16.1 "죽는 게 너무 연결이 안 돼", DeathBeatData): 예전엔 체력 0 그 프레임에 멈추고 결과창이었다.
## 이제 slow_time초(실제 시간) 동안 느린 시간 + 영웅 쪽으로 살짝 확대 + 쓰러지는 자세(PlayerView 'death') + 마지막 한 방 자리에
## 한지빛 붓 고리가 번지고, 그다음 결과창. 판(GameState)은 쓰러진 순간 바로 끝나고 결과 판·멈춤만 늦춘다. Feedback·결과 판이 없으면(시뮬·시험) 예전 그대로.
## 고리는 이 노드 하나가 그린다 (wash + ring, 그리기 2번 — 쓰러지는 동안만).

var data: DeathBeatData
var _age := 0.0


## 쓰러짐 시작. 판은 지금 바로 진 것으로 끝낸다 (GameState.player_died — 자동 조작·승리 판정·강화 고르기는 예전 그대로,
## 독립 검토 12-05: 한 박자 동안 '진행 중'이면 승리로 뒤집히거나 강화 고르기가 열렸다). 한 박자는 보이는 것만: 결과 판·멈춤을 늦춘다.
static func start(main: Node, state: GameState, player: Player) -> void:
	if state == null or not state.is_playing():
		return
	var d := DeathBeatData.get_default()
	var fb := Feedback.instance
	var hud: Hud = main.get(&"hud") if main else null
	var beat := fb != null and fb.is_inside_tree() and hud != null and main.has_method(&"release_result") 		and player != null and player.is_inside_tree() and d.slow_time > 0.0
	if beat:
		hud.result_hold = true
	state.player_died()
	if not beat:
		return
	var tree := main.get_tree()
	BigMoment.fire(&"hero_down")  # 낮은 징 + 쿵 (예전엔 맞는 소리뿐, 기합 비명은 사용자가 끔)
	GameTime.stop_world(tree, d.slow_time, d.slow_scale, 0.0, true, 0.0, &"hero_death")
	_zoom(fb, d)
	HurtVignette.spread_all(tree, d.slow_time, d.edge_ink)  # 화면 가장자리 먹 번짐 (장면 끝 박자 12-08)
	var mark := DeathBeat.new()
	mark.data = d
	mark.global_position = player.global_position
	mark.z_index = 30
	player.get_parent().add_child(mark)
	if d.flash_alpha > 0.0:
		ImpactFx.flash(fb, d.mark_color, d.flash_alpha, 0.0, d.flash_fade, ImpactFx.FLASH_FINALE)
	var main_ref: WeakRef = weakref(main)  # 약한 참조: 판이 먼저 내려가면(자동 조작이 다음 판을 띄움) 람다가 풀린 노드를 잡지 않게 ('Lambda capture … freed', 12-20)
	var mark_ref: WeakRef = weakref(mark)
	tree.create_timer(d.slow_time, false, false, true).timeout.connect(func() -> void:  # 멈추면 기다린다 (설정 창이 한 박자 중에 열리면 닫힌 뒤 결과 판·멈춤 — 재검토 12-06)
		var mn := main_ref.get_ref() as Node
		if mn:
			mn.call(&"release_result")
		var mk := mark_ref.get_ref() as Node
		if mk:
			mk.queue_free())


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
