class_name PilsalChainView
extends Node2D
## 구루시마 필살 답 그림 (12-17 사용자 "스킬 영웅들꺼나 있는거 빌려쓰지말고 만들어"): 제 쇠사슬·네 갈래 갈고리·끊김·물보라 —
## 모두 Codex image_gen 붓 그림 (assets/vfx/kur_*.png). 빨강·금 없음 (빨강은 예고만, 금은 무력화 순간만).
## 날아감 → 갑판을 물음(팽팽, 떨림) → 끊김(우두머리 쪽 반이 튕겨 감기고 끊긴 고리가 튐 + 뱃전 물보라) → 걷힘.
## 사슬은 고리 이음 (ChainLinks, MultiMesh 그림자 + 고리), 갈고리 한 장, 끊기는 0.9초 동안 최대 3장 더.
## 12-17 읽기 고침 (Codex·Claude 영상 검토: 갈고리가 잔해로 보이고 칠 곳이 안 보임): 땅 그림자, 갈고리 박힌 자리 먹 자국,
## 칠 곳(답 물체 자리)을 옆에서 가리키는 붓 화살, 칠 곳이 화면 밖이면 가장자리 붓 화살촉. 물 때 그리기 +5장 (그림자·자국·화살 셋).
## 12-28: 숨쉬던 붓 고리는 갈고리에 걸린 털 화환으로 보여 다른 대장들과 같은 화살로 바꿨다.

const EDGE_PX := 110.0  # 화면 밖 사슬 끝 화살 (46은 두 획이 가늘어 안 보임, 와키 12-18과 같은 크기)
const LINKS := preload("res://data/fx/kur_chain_links.tres")  # 고리 이음 (12-17 사용자 '가')
const HOOK := preload("res://assets/vfx/kur_hook.png")
const SNAP := preload("res://assets/vfx/kur_snap.png")
const SPRAY := preload("res://assets/vfx/kur_spray.png")
const SHADOW := Color(0.0, 0.0, 0.02, 0.45)
const MARK := Color(0.96, 0.92, 0.82, 0.95)  # 칠 곳 화살: 한지빛 (빨강=예고·금=기꺾이 아님)
const NEAR_PX := 84.0  # 칠 곳 화살 (AnswerMark의 가까운 화살과 같은 크기)
const NEAR_GAP := 78.0  # 칠 곳에서 화살까지
const NEAR_SWAP := 34.0  # 영웅이 화살 쪽으로 이만큼 넘어오면 화살이 반대쪽으로 (사슬 위에서 오가도 안 튀게 틈을 둔다)
const TOP_Z := 22  # 다른 대장 화살(AnswerMarkData.top_z)과 같은 층
const HOOK_PX := 96.0
const SNAP_T := 0.9
const CRACK_PX: Array[float] = [120.0, 175.0]
const CRACK_UP := 85.0  # 칠 자리에서 대장 쪽으로 이만큼 위 고리가 갈라진다 (칠 자리는 영웅 몸·표식에 묻힘, 12-22 영상)
const SNAP_AXIS := 0.32  # 끊김 그림 속 사슬이 누운 각 (라디안: 왼쪽 위 → 오른쪽 아래)
const LEFT_T := 1.8  # 못 끊고 끝남: 갈고리는 빈 갑판에 박힌 채 남았다 걷힘 (12-17 Codex v4 '피할 때 갈고리가 사라져 흐름이 끊김')
## 여러 장 효과 (12-17 플립북): 갈고리가 갑판을 무는 순간 갈라짐·먼지·나무 조각이 칸을 넘기며 튄다 (갈고리 밑).
const BITE_CUE := preload("res://data/vfx/flipbook/kur_bite_cue.tres")
## 끊는 순간: 불꽃 별 · 고리가 갈라져 양쪽으로 튐 (사슬 방향으로 돌림).
const SNAP_CUE := preload("res://data/vfx/flipbook/kur_snap_cue.tres")

enum Phase { FLY, BITE, SNAP, LEFT }

## 단계가 바뀔 때 (BITE·SNAP·LEFT): at = 박힌 자리·끊긴 자리. 덧그림(fx-flipbook 흙 튐 등)이 여기 붙는다.
signal phase_changed(phase: int, at: Vector2)

var boss: WeakRef
var aim := Vector2.ZERO
var flight := 0.5
var phase := Phase.FLY
var cut := Vector2.ZERO
var _t := 0.0
var _from := Vector2.ZERO
var _sea := Vector2.ZERO
var _target: WeakRef
var _links: ChainLinks
var _target_hp := -1
var _side := 0.0  # 화살이 선 쪽 (0 아직 · 1 · -1)
var _top: Node2D  # 화살 층: 갈고리가 문 자리의 먼지·조각 위 (먼지에 묻혀 안 읽혔다, 33)
var _crack := 0  # 금 간 단계 (0 멀쩡 · 1 · 2, PilsalChainGauge.left)


static func make(e: Enemy, at: Vector2, fly: float) -> PilsalChainView:
	if e.get_parent() == null:
		return null
	var v := PilsalChainView.new()
	v.boss = weakref(e)
	v.aim = at
	v.flight = maxf(fly, 0.05)
	v.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	v.z_index = 1
	v._from = PilsalHookAnswer.mouth(e)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 그늘은 같은 층에서 몸보다 먼저 = 몸 뒤 (사슬 몸은 z로 위)
	v.global_position = Vector2.ZERO
	v._links = ChainLinks.make(v, LINKS, Color(SHADOW, LINKS.shadow_alpha), Vector2(0, LINKS.shadow_drop), true)
	v._links.begin_fly(v._from, at)
	v._top = Node2D.new()
	v._top.z_as_relative = false
	v._top.z_index = TOP_Z
	v._top.draw.connect(v._draw_top)
	v.add_child(v._top)
	return v


func bite(target: Node2D = null) -> void:
	phase = Phase.BITE
	_t = 0.0
	FlipbookFx.cue(BITE_CUE, 0, aim, Vector2.RIGHT, 1.0)
	_target = weakref(target) if target else null
	_links.begin_bite(aim)
	phase_changed.emit(phase, aim)


func snap(at: Vector2) -> void:
	phase = Phase.SNAP
	cut = at
	_t = 0.0
	FlipbookFx.cue(SNAP_CUE, 0, at, aim - _from, 1.0)
	var e := boss.get_ref() as Enemy if boss else null
	_sea = (e.global_position + Vector2(0, e.body_radius * EnemySprite.look(e) * 0.25)) if e else _from
	_links.begin_snap(_from, at)
	phase_changed.emit(phase, at)


## 답 창 끝·접힘: 끊기는 중이 아니면 바로 걷는다.
func release() -> void:
	if phase == Phase.BITE:
		phase = Phase.LEFT
		_t = 0.0
		_links.begin_left()
		phase_changed.emit(phase, aim)
	elif phase == Phase.FLY:
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e and is_instance_valid(e):
		_from = PilsalHookAnswer.mouth(e)
	if (phase == Phase.SNAP and _t >= SNAP_T) or (phase == Phase.LEFT and _t >= LEFT_T):
		queue_free()
		return
	if phase == Phase.BITE:  # 칠 자리(답 물체)가 맞으면 그 둘레 고리가 흔들림
		var te := _target.get_ref() as Enemy if _target else null
		if te and is_instance_valid(te) and te.health:
			if _target_hp >= 0 and te.health.current < _target_hp:
				_links.hit(te.global_position)
				var c := crack_of(PilsalChainGauge.left(te))
				if c > _crack:  # 단계가 넘어가는 순간 고리 조각이 튄다 (끊는 그림 재사용)
					_crack = c
					FlipbookFx.cue(SNAP_CUE, 0, te.global_position + (_from - te.global_position).limit_length(CRACK_UP), aim - _from, 0.6)
			_target_hp = te.health.current
	var fade := 1.0
	if phase == Phase.SNAP:
		fade = 1.0 - clampf(_t / SNAP_T, 0.0, 1.0)
	elif phase == Phase.LEFT:
		fade = 1.0 - ease(clampf(_t / LEFT_T, 0.0, 1.0), 2.5)
	_links.tick(delta, _from, _tip(), fade)
	queue_redraw()
	_top.queue_redraw()


## 이번 틀 사슬 고리 가운데 (세계 좌표, 우두머리 쪽부터).
func link_points() -> PackedVector2Array:
	return _links.centres()


func _tip() -> Vector2:
	match phase:
		Phase.FLY:
			return _from.lerp(aim, ease(clampf(_t / flight, 0.0, 1.0), 0.6))
		Phase.BITE:
			return aim + Vector2(sin(_t * 70.0), cos(_t * 53.0)) * 2.0  # 팽팽히 떨림
	return aim


## 순수: 남은 정도 → 금 간 단계 (2/3 아래 1, 1/3 아래 2).
static func crack_of(left: float) -> int:
	return 2 if left <= 0.36 else 1 if left <= 0.7 else 0


## 갈라지는 사슬: 칠 자리 조금 위 (대장 쪽)에 벌어진 고리 그림이 단계마다 크게 (얼마 남았는지 — 사슬 위, 표식 아래).
func _cracks(at: Vector2) -> void:
	if _crack <= 0:
		return
	var px := CRACK_PX[_crack - 1]
	at += (_from - at).limit_length(CRACK_UP)
	draw_set_transform(at, (aim - _from).angle() - SNAP_AXIS, Vector2.ONE)
	draw_texture_rect(SNAP, Rect2(-px * 0.5, -px * 0.5, px, px), false, Color(1, 1, 1, 0.95))
	draw_set_transform(Vector2.ZERO)


## 칠 곳: 옆에서 쿡쿡 가리키는 한지빛 붓 화살, 화면 밖이면 가장자리 붓 화살촉.
func _mark() -> void:
	var w := _target.get_ref() as Node2D if _target else null
	if w == null or not is_instance_valid(w):
		return
	var at := w.global_position - global_position
	var vp := get_viewport()  # 화면 사각은 캔버스 변환으로 (카메라를 Feedback이 못 쥔 판에서도, 12-18 와키 안내와 같은 탈)
	var view := (vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()).grow(-56.0)
	if not view.has_area() or view.has_point(w.global_position):
		var tip := w.global_position + _near_side(w.global_position, view) * (NEAR_GAP + 10.0 * sin(_t * TAU * 1.4)) - global_position
		_arrow(tip, (at - tip).angle(), NEAR_PX)
		return
	var edge := BossFlagGuide.edge_point(view, view.get_center(), w.global_position) - global_position
	var ang := (w.global_position - view.get_center()).angle()
	_arrow(edge, ang, EDGE_PX)


## 화살이 설 쪽: 영웅 반대쪽. 영웅이 뚜렷이 넘어오거나 그 쪽이 화면 밖일 때만 바꾼다 (좌우로 튀지 않게).
func _near_side(at: Vector2, view: Rect2) -> Vector2:
	var e := boss.get_ref() as Enemy if boss else null
	var p := MetaRef.valid(e.target) as Node2D if e and is_instance_valid(e) else null
	_side = keep_side(_side, _from, at, p.global_position if p else view.get_center())
	var out := across(_from, at) * _side
	if view.has_area() and not view.has_point(at + out * NEAR_GAP) and view.has_point(at - out * NEAR_GAP):
		out = -out
	return out


## 순수: 지금 쪽(0 = 아직)과 영웅 자리 → 다음 쪽. 영웅이 화살 쪽으로 NEAR_SWAP 넘게 와야 바뀐다.
static func keep_side(side: float, from: Vector2, at: Vector2, hero: Vector2) -> float:
	if side == 0.0 or (across(from, at) * side).dot(hero - at) > NEAR_SWAP:
		return away_side(from, at, hero)
	return side


## 순수: 사슬과 직각인 쪽 (사슬도 갈고리도 안 가린다).
static func across(from: Vector2, at: Vector2) -> Vector2:
	return (at - from).normalized().orthogonal() if at.distance_squared_to(from) > 1.0 else Vector2.RIGHT


## 순수: 두 쪽 가운데 영웅 반대쪽 (치러 온 영웅 몸을 화살이 안 덮는다). 1 또는 -1.
static func away_side(from: Vector2, at: Vector2, hero: Vector2) -> float:
	return -1.0 if across(from, at).dot(hero - at) > 0.0 else 1.0


func _arrow(at: Vector2, ang: float, px: float) -> void:
	InkPaint.stamp(_top, InkPaint.DOT, at, 0.0, Vector2.ONE * px * 1.25, Color(SHADOW, 0.75))  # 먹 방울 바탕 (와키 화살과 같은 꼴)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, ang, Vector2(px, px * 0.8) * 1.2, SHADOW)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at, ang, Vector2(px, px * 0.8), MARK)


func _hook(at: Vector2, dir: Vector2, alpha: float) -> void:
	draw_set_transform(at, dir.angle() - PI * 0.5, Vector2.ONE)
	draw_texture_rect(HOOK, Rect2(-HOOK_PX * 0.5, -HOOK_PX * 0.3, HOOK_PX, HOOK_PX), false, Color(1, 1, 1, alpha))


func _draw_top() -> void:
	if phase == Phase.FLY or phase == Phase.BITE:
		_mark()


func _draw() -> void:
	if phase == Phase.LEFT:  # 박힌 갈고리 + 자국만, 사슬은 0.3초에 늘어져 걷힘
		var k := clampf(_t / LEFT_T, 0.0, 1.0)
		var fade := 1.0 - ease(k, 2.5)
		draw_set_transform(aim + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
		InkPaint.wash(self, Vector2.ZERO, HOOK_PX * 0.75, Color(SHADOW, 0.6 * fade))
		_hook(aim, aim - _from, fade)
		draw_set_transform(Vector2.ZERO)
		return
	if phase != Phase.SNAP:
		var tip := _tip()
		if phase == Phase.BITE:  # 박힌 자리 먹 자국 (납작한 번짐)
			draw_set_transform(aim + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
			InkPaint.wash(self, Vector2.ZERO, HOOK_PX * 0.75, Color(SHADOW, 0.6))
		var pts := link_points()
		_hook(tip, (tip - pts[pts.size() - 2]) if pts.size() >= 2 else tip - _from, 1.0)  # 마지막 고리 방향
		draw_set_transform(Vector2.ZERO)
		var w := _target.get_ref() as Node2D if _target else null
		if w and is_instance_valid(w):
			_cracks(w.global_position - global_position)
		return
	var k := clampf(_t / SNAP_T, 0.0, 1.0)
	var fade := 1.0 - k
	_hook(aim, aim - cut, fade)
	var bs := lerpf(120.0, 230.0, ease(k, 0.4))
	draw_set_transform(cut, 0.0, Vector2.ONE)
	draw_texture_rect(SNAP, Rect2(-bs * 0.5, -bs * 0.5, bs, bs), false, Color(1, 1, 1, minf(1.0, fade * 1.6)))
	var ss := lerpf(160.0, 300.0, ease(k, 0.5))
	draw_set_transform(_sea, 0.0, Vector2.ONE)
	draw_texture_rect(SPRAY, Rect2(-ss * 0.5, -ss * 0.75, ss, ss), false, Color(1, 1, 1, minf(1.0, fade * 1.4)))
	draw_set_transform(Vector2.ZERO)
