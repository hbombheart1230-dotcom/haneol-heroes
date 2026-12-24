class_name BossPilsalSky
extends Node2D
## 대장 필살 동안 어두워지는 하늘 (BossPilsalLookData, 12-16). 우두머리마다 하나 (우두머리 메타), 바닥 바로 위 층.
## rise: 외침(BigBeatCueView)·필살 예고(EnemyAttackFx.windup)가 부른다 — 처음 부를 때 큰 북 한 겹.
## 큰 박자가 RUN인 동안과 마지막 필살 예고 뒤 hold초 동안 차오르고 (마지막 칼까지 어둡게), 아니면(사슬 끝·접힘·죽음) 옅어져 사라진다. 시간은 실제 초. 시뮬에서는 만들지 않는다.

const META := &"boss_pilsal_sky"
const GROUP := &"boss_pilsal_sky"

var boss: Enemy
var data: BossPilsalLookData
var sky_a := 0.0
var _hold := 0.0
var _fading := false  # 옅어지는 중 (그 사이 새 필살이 오르면 북을 다시 친다)


static func of(e: Enemy) -> BossPilsalSky:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):
		return null
	var v: Variant = e.get_meta(META)
	return v as BossPilsalSky if is_instance_valid(v) else null


## 필살 시작 (외침·예고). 이미 있으면 붙잡는 시간만 늘린다.
static func rise(e: Enemy) -> void:
	var d := BossPilsalLookData.data()
	if not d.enabled or d.sky_art == null or GameTime.clock.is_valid() or e == null or not e.is_inside_tree() or PilsalTell.plain(e):  # 그냥 필살은 어두워지지 않는다 (12-24)
		return
	var s := of(e)
	var had := s != null
	if s == null:
		s = _make(e, d)
		if s == null:
			return
	if drums_on_rise(had, s._fading):
		var fb := Feedback.instance
		if fb and d.drum != &"" and not BigMoment.fire(&"pilsal_arm"):
			fb.play(d.drum, 0.0)
	s._fading = false
	s._hold = maxf(s._hold, d.hold)


## 북을 칠 때인가 (순수 판단, 시험용): 새 하늘이거나, 옅어지던 하늘에 새 필살이 오를 때 (검토 12-16: 걷히는 중 시작한 필살에 북이 빠지던 것).
## 같은 필살 사슬 안의 거듭 부름(외침·예고)은 차오르는 중이라 다시 치지 않는다.
static func drums_on_rise(had_sky: bool, fading: bool) -> bool:
	return not had_sky or fading


static func _make(e: Enemy, d: BossPilsalLookData) -> BossPilsalSky:
	var arena := arena_for(e)
	if arena == null:  # 바닥 층이 없으면 하늘도 없다 (적 위에 덮이지 않게)
		return null
	var s := BossPilsalSky.new()
	s.boss = e
	s.data = d
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.add_to_group(GROUP)
	arena.add_child(s)
	var low := arena.get_node_or_null("LowHpVignette")
	if low:  # 낮은 체력 먹빛 바로 뒤 = 무대 위험 예고보다 아래 (광개토 하늘과 같은 자리)
		arena.move_child(s, low.get_index() + 1)
	e.set_meta(META, s)
	return s


## 하늘을 다는 바닥 층: 적의 부모(EnemySpawner)와 형제인 Arena (main 아래). 적·영웅·예고는 모두 그 뒤에 그려져 하늘 위에 남는다.
## 검토 12-16: 예전엔 적의 부모 아래에서 찾아 늘 못 찾고 EnemySpawner 끝에 붙어 대장·졸병까지 어둡게 덮었다.
static func arena_for(e: Node) -> Node:
	var n := e.get_parent() if e else null
	while n:
		var a := n.get_node_or_null("Arena")
		if a:
			return a
		n = n.get_parent()
	return null


## 결과 화면으로 멈출 때 (Main._freeze_result): 남은 하늘을 모두 걷는다 — 멈춤 동안은 하늘을 그대로 두므로 (검토 12-16).
static func clear_all(tree: SceneTree) -> void:
	if tree == null:
		return
	for n in tree.get_nodes_in_group(GROUP):
		n.queue_free()


## 지금 차오를 때인가 (순수 판단, 시험용): 큰 박자가 RUN이거나 붙잡는 시간이 남음.
static func wants(running: bool, hold_left: float) -> bool:
	return running or hold_left > 0.0


func _process(delta: float) -> void:
	if data == null:  # _make 없이 만든 것 (시험 등): 그릴 자료가 없으니 걷는다 (12-17)
		queue_free()
		return
	if get_tree().paused:  # 멈춤(메뉴·패 고르기) 동안은 그대로 둔다 — 걷혔다가 돌아오지 않던 것 (검토 12-16)
		return
	var dt := delta / maxf(Engine.time_scale, 0.001)
	var alive := is_instance_valid(boss) and boss.health != null and not boss.health.is_dead()
	var b := BossBigBeat.of(boss) if alive else null
	_hold = maxf(_hold - dt, 0.0)
	var up := alive and wants(b != null and b.state == BossBigBeat.State.RUN, _hold)
	if up:
		sky_a = minf(sky_a + data.sky_max * dt / maxf(data.rise_time, 0.001), data.sky_max)
	_fading = not up
	if not up:
		sky_a = maxf(sky_a - data.sky_max * dt / maxf(data.fade_time, 0.001), 0.0)
		if sky_a <= 0.0:
			queue_free()
			return
	queue_redraw()


func _exit_tree() -> void:
	if is_instance_valid(boss) and boss.has_meta(META) and boss.get_meta(META) == self:
		boss.remove_meta(META)


func _draw() -> void:
	if sky_a <= 0.0:
		return
	draw_set_transform_matrix(global_transform.affine_inverse() * get_viewport().get_canvas_transform().affine_inverse())
	var vp := get_viewport_rect().size
	draw_texture_rect(data.sky_art, Rect2(-vp * 0.15, vp * 1.3), false, Color(data.sky_color, sky_a))
	if data.edge_a > 0.0:  # 둘레는 더 어둡게 (바닥 층이라 적·영웅은 안 덮는다). 하늘보다 먼저 찬다 (시작부터 읽히게)
		var ec := Color(data.sky_color, minf(sky_a / maxf(data.sky_max, 0.001) * data.edge_fast, 1.0) * data.edge_a)
		draw_texture_rect(rim(data.edge_share), Rect2(-vp * BLEED, vp * (1.0 + BLEED * 2.0)), false, ec)


## 화면 밖으로 넘치는 몫: 흔들림·당김이 한 틀 늦어도 끝이 안 드러나게.
const BLEED := 0.08
const RIM_PX := 48
## 부드러운 띠의 폭 = edge_share × 이 배: 예전 띠(끝에서 뚝 끊기던 붓 그림, 평균 진하기 0.75)와 어두움의 양이 같게.
const REACH := 1.5

static var _rim: ImageTexture
static var _rim_share := -1.0


## 화면 자리 (0~1, 밖은 음수·1 넘음) → 둘레 진하기 (순수): 끝에서 1, 안쪽으로 이음매 없이 0. 두 옆이 만나는 모서리도 겹쳐 끊기지 않는다.
static func rim_at(uv: Vector2, share: float) -> float:
	var reach := maxf(share * REACH, 0.001)
	var x := 1.0 - smoothstep(0.0, reach, minf(uv.x, 1.0 - uv.x))
	var y := 1.0 - smoothstep(0.0, reach, minf(uv.y, 1.0 - uv.y))
	return 1.0 - (1.0 - x) * (1.0 - y)


## 둘레 그림 한 장 (처음 한 번 만든다). 12-24: 붓 씻김 그림 네 장을 두르면 그림의 안쪽 끝이 곧은 선이라 화면에 네모난 테가 섰다.
static func rim(share: float) -> ImageTexture:
	if _rim == null or not is_equal_approx(_rim_share, share):
		var img := Image.create(RIM_PX, RIM_PX, false, Image.FORMAT_RGBA8)
		for y in RIM_PX:
			for x in RIM_PX:
				var uv := Vector2((x + 0.5) / RIM_PX, (y + 0.5) / RIM_PX) * (1.0 + BLEED * 2.0) - Vector2(BLEED, BLEED)
				img.set_pixel(x, y, Color(1, 1, 1, rim_at(uv, share)))
		_rim = ImageTexture.create_from_image(img)
		_rim_share = share
	return _rim
