class_name LowHpVignette
extends Node2D
## 체력이 낮으면 화면 가장자리가 먹색으로 숨 쉬듯 어두워진다 (붉은 인주는 적 위험 전용이라 쓰지 않는다).
## 화면 위가 아니라 월드의 바닥(Arena) 바로 위에 그려서, 적 예고·적·영웅·효과는 모두 이 위에 그려진다 (예고를 가리지 않음).
## 화면 기준으로 그리려고 매 프레임 캔버스 변환의 역을 자기 변환으로 쓴다. 가장자리는 붓 먹 얼룩(ink_wash)을 네 변에 늘어놓아 그린다 (12-21).
## 상태는 HpViewState, 수치는 HeroHpViewData.

@export var player: Player
var view := HpViewState.new()
## 가장자리 먹 얼룩 자리 (화면 너비·높이·깊이가 달라질 때만 다시 만든다).
var _blot_list: Array = []
var _blot_key := Vector3.ZERO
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
	var c := view.data.edge_color
	var db := DeathBeatData.get_default()  # 두 겹: 안쪽으로 조금 더 번진 금빛(어두운 바닥) 위에 바깥 먹빛(밝은 바닥)
	var gold := Color(c.r, c.g, c.b, a * BLOT_ALPHA)
	var dark := Color(db.edge_dark, a * db.edge_dark_mult * BLOT_ALPHA)
	var blots := _blots(vp, view.data.edge_depth)
	for b: Array in blots:  # 같은 붓 그림 하나라 그리기 묶음이 이어진다
		draw_texture_rect(BLOT, (b[0] as Rect2).grow((b[0] as Rect2).size.x * (GOLD_GROW + db.low_gold_inset)), false, gold, b[1])
	for b: Array in blots:
		draw_texture_rect(BLOT, b[0], false, dark, b[1])


## 가장자리 먹 번짐 붓 그림 (맨 도형·그라디언트 사각형 대신, 12-21 사용자 안 ①): 화면 밖에 중심을 둔 먹 얼룩을 네 변을 따라 늘어놓아
## 안쪽으로 깊이(짧은 변 × depth)만큼만 번져 들어온다. 크기·자리 흔들림은 고정 무늬 (난수 없음 — 시뮬 결정성).
const BLOT := preload("res://assets/vfx/ink_wash.png")
## 겹친 얼룩이 쌓이니 한 장의 투명도를 낮춘다 (전체 세기 ≈ 예전 띠).
const BLOT_ALPHA := 0.55
## 금빛 겹이 먹빛보다 안쪽으로 더 번지는 몫 (얼룩 크기 비율).
const GOLD_GROW := 0.06
const JITTER := [0.0, 0.37, -0.21, 0.52, -0.44, 0.13, -0.3, 0.46]


## [Rect2, transpose] 목록. 화면 크기·깊이가 같으면 다시 만들지 않는다.
func _blots(vp: Vector2, depth: float) -> Array:
	var key := Vector3(vp.x, vp.y, depth)
	if not _blot_list.is_empty() and key == _blot_key:
		return _blot_list
	_blot_key = key
	_blot_list = []
	var d := minf(vp.x, vp.y) * depth
	var size := d * 2.3  # 얼룩 지름: 가운데가 화면 밖 → 안쪽으로 d쯤 번져 들어온다
	var step := size * 0.55
	var i := 0
	for side in 4:
		var along := vp.x if side < 2 else vp.y
		var n := int(ceil(along / step)) + 1
		for k in n:
			var j: float = JITTER[i % JITTER.size()]
			var t := (k + 0.5 * j) * along / float(n - 1)
			var s := size * (1.0 + 0.18 * j)
			var out := s * (0.5 - 0.06 * j) - d * 0.92  # 중심이 화면 밖으로 나간 거리
			var ctr: Vector2
			match side:
				0: ctr = Vector2(t, -out)
				1: ctr = Vector2(t, vp.y + out)
				2: ctr = Vector2(-out, t)
				_: ctr = Vector2(vp.x + out, t)
			_blot_list.append([Rect2(ctr - Vector2(s, s) * 0.5, Vector2(s, s)), i % 2 == 1])
			i += 1
	return _blot_list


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
