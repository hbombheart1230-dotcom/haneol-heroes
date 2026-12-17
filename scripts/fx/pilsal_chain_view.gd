class_name PilsalChainView
extends Node2D
## 구루시마 필살 답 그림 (12-17 사용자 "스킬 영웅들꺼나 있는거 빌려쓰지말고 만들어"): 제 쇠사슬·네 갈래 갈고리·끊김·물보라 —
## 모두 Codex image_gen 붓 그림 (assets/vfx/kur_*.png). 빨강·금 없음 (빨강은 예고만, 금은 무력화 순간만).
## 날아감 → 갑판을 물음(팽팽, 떨림) → 끊김(우두머리 쪽 반이 튕겨 감기고 끊긴 고리가 튐 + 뱃전 물보라) → 걷힘.
## 그리기: 보통 2장 (사슬 한 장을 반복 무늬로 + 갈고리), 끊기는 0.9초 동안 최대 5장.
## 12-17 읽기 고침 (Codex·Claude 영상 검토: 갈고리가 잔해로 보이고 칠 곳이 안 보임): 굵은 사슬 + 땅 그림자, 갈고리 박힌 자리 먹 자국,
## 칠 곳(답 물체 자리)에 숨쉬는 한지빛 붓 고리, 칠 곳이 화면 밖이면 가장자리 붓 화살촉. 물 때 그리기 +4장 (그림자·자국·고리 둘).

const EDGE_PX := 110.0  # 화면 밖 사슬 끝 화살 (46은 두 획이 가늘어 안 보임, 와키 12-18과 같은 크기)
const LINKS := preload("res://data/fx/kur_chain_links.tres")  # 고리 이음 (12-17 사용자 '가', 스위치 '사슬 그림')
const CHAIN := preload("res://assets/vfx/kur_chain.png")
const HOOK := preload("res://assets/vfx/kur_hook.png")
const SNAP := preload("res://assets/vfx/kur_snap.png")
const SPRAY := preload("res://assets/vfx/kur_spray.png")
const CHAIN_H := 44.0  # 사슬 굵기(px) — 30은 잔해처럼 가늘었음 (12-17 검토)
const SHADOW := Color(0.0, 0.0, 0.02, 0.45)
const SHADOW_DROP := Vector2(0.0, 14.0)
const MARK := Color(0.96, 0.92, 0.82, 0.95)  # 칠 곳 고리: 한지빛 (빨강=예고·금=기꺾이 아님)
const MARK_R := 46.0
const HOOK_PX := 96.0
const SNAP_T := 0.9
const LEFT_T := 1.8  # 못 끊고 끝남: 갈고리는 빈 갑판에 박힌 채 남았다 걷힘 (12-17 Codex v4 '피할 때 갈고리가 사라져 흐름이 끊김')
## 여러 장 효과 (12-17 플립북, 스위치 '여러 장 효과'): 갈고리가 갑판을 무는 순간 갈라짐·먼지·나무 조각이 칸을 넘기며 튄다 (갈고리 밑).
const BITE_CUE := preload("res://data/vfx/flipbook/kur_bite_cue.tres")
## 끊는 순간 (같은 스위치): 불꽃 별 · 고리가 갈라져 양쪽으로 튐 (사슬 방향으로 돌림).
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
	v.global_position = Vector2.ZERO
	if LINKS.enabled and LINKS.atlas:
		v._links = ChainLinks.make(v, LINKS, Color(SHADOW, LINKS.shadow_alpha), Vector2(0, LINKS.shadow_drop))
		v._links.begin_fly(v._from, at)
	return v


func bite(target: Node2D = null) -> void:
	phase = Phase.BITE
	_t = 0.0
	FlipbookFx.cue(BITE_CUE, 0, aim, Vector2.RIGHT, 1.0)
	_target = weakref(target) if target else null
	if _links:
		_links.begin_bite(aim)
	phase_changed.emit(phase, aim)


func snap(at: Vector2) -> void:
	phase = Phase.SNAP
	cut = at
	_t = 0.0
	FlipbookFx.cue(SNAP_CUE, 0, at, aim - _from, 1.0)
	var e := boss.get_ref() as Enemy if boss else null
	_sea = (e.global_position + Vector2(0, e.body_radius * EnemySprite.look(e) * 0.25)) if e else _from
	if _links:
		_links.begin_snap(_from, at)
	phase_changed.emit(phase, at)


## 답 창 끝·접힘: 끊기는 중이 아니면 바로 걷는다.
func release() -> void:
	if phase == Phase.BITE:
		phase = Phase.LEFT
		_t = 0.0
		if _links:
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
	if _links and phase == Phase.BITE:  # 칠 자리(답 물체)가 맞으면 그 둘레 고리가 흔들림
		var te := _target.get_ref() as Enemy if _target else null
		if te and is_instance_valid(te) and te.health:
			if _target_hp >= 0 and te.health.current < _target_hp:
				_links.hit(te.global_position)
			_target_hp = te.health.current
	if _links:
		var fade := 1.0
		if phase == Phase.SNAP:
			fade = 1.0 - clampf(_t / SNAP_T, 0.0, 1.0)
		elif phase == Phase.LEFT:
			fade = 1.0 - ease(clampf(_t / LEFT_T, 0.0, 1.0), 2.5)
		_links.tick(delta, _from, _tip(), fade)
	queue_redraw()


## 이번 틀 사슬 고리 가운데 (세계 좌표, 우두머리 쪽부터). 옛 그림이면 곧은 선 위 점들.
func link_points() -> PackedVector2Array:
	if _links:
		return _links.centres()
	var out := PackedVector2Array()
	var tip := _tip()
	for i in 13:
		out.append(_from.lerp(tip, i / 12.0))
	return out


func _tip() -> Vector2:
	match phase:
		Phase.FLY:
			return _from.lerp(aim, ease(clampf(_t / flight, 0.0, 1.0), 0.6))
		Phase.BITE:
			return aim + Vector2(sin(_t * 70.0), cos(_t * 53.0)) * 2.0  # 팽팽히 떨림
	return aim


func _chain(a: Vector2, b: Vector2, alpha: float, tint: Color = Color.WHITE) -> void:
	if _links:  # 고리 이음이 그린다 (ChainLinks, MultiMesh)
		return
	var len := a.distance_to(b)
	if len < 2.0:
		return
	var s := CHAIN_H / float(CHAIN.get_height())
	draw_set_transform(a, (b - a).angle(), Vector2(s, s))
	draw_texture_rect(CHAIN, Rect2(0.0, -CHAIN.get_height() * 0.5, len / s, CHAIN.get_height()), true, Color(tint, tint.a * alpha))


## 칠 곳: 숨쉬는 한지빛 붓 고리 (먹 그림자 위), 화면 밖이면 가장자리 붓 화살촉.
func _mark() -> void:
	var w := _target.get_ref() as Node2D if _target else null
	if w == null or not is_instance_valid(w):
		return
	var at := w.global_position - global_position
	var pulse := 0.8 + 0.2 * sin(_t * TAU * 1.6)
	InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.6, Vector2.ONE * MARK_R * 2.3 * pulse, SHADOW)
	InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.6, Vector2.ONE * MARK_R * 2.0 * pulse, MARK)
	var vp := get_viewport()  # 화면 사각은 캔버스 변환으로 (카메라를 Feedback이 못 쥔 판에서도, 12-18 와키 안내와 같은 탈)
	var view := (vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()).grow(-56.0)
	if not view.has_area() or view.has_point(w.global_position):
		return
	var edge := BossFlagGuide.edge_point(view, view.get_center(), w.global_position) - global_position
	var ang := (w.global_position - view.get_center()).angle()
	InkPaint.stamp(self, InkPaint.DOT, edge, 0.0, Vector2.ONE * EDGE_PX * 1.25, Color(SHADOW, 0.75))  # 먹 방울 바탕 (와키 화살과 같은 꼴)
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, edge, ang, Vector2(EDGE_PX, EDGE_PX * 0.8) * 1.2, SHADOW)
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, edge, ang, Vector2(EDGE_PX, EDGE_PX * 0.8), MARK)


func _hook(at: Vector2, dir: Vector2, alpha: float) -> void:
	draw_set_transform(at, dir.angle() - PI * 0.5, Vector2.ONE)
	draw_texture_rect(HOOK, Rect2(-HOOK_PX * 0.5, -HOOK_PX * 0.3, HOOK_PX, HOOK_PX), false, Color(1, 1, 1, alpha))


func _draw() -> void:
	if phase == Phase.LEFT:  # 박힌 갈고리 + 자국만, 사슬은 0.3초에 늘어져 걷힘
		var k := clampf(_t / LEFT_T, 0.0, 1.0)
		var fade := 1.0 - ease(k, 2.5)
		draw_set_transform(aim + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
		InkPaint.wash(self, Vector2.ZERO, HOOK_PX * 0.75, Color(SHADOW, 0.6 * fade))
		var cf := 1.0 - clampf(_t / 0.3, 0.0, 1.0)
		if cf > 0.0:
			_chain(_from, aim, cf)
		_hook(aim, aim - _from, fade)
		draw_set_transform(Vector2.ZERO)
		return
	if phase != Phase.SNAP:
		var tip := _tip()
		if phase == Phase.BITE:  # 박힌 자리 먹 자국 (납작한 번짐)
			draw_set_transform(aim + Vector2(0, 8), 0.0, Vector2(1.0, 0.45))
			InkPaint.wash(self, Vector2.ZERO, HOOK_PX * 0.75, Color(SHADOW, 0.6))
		_chain(_from + SHADOW_DROP, tip + SHADOW_DROP, 1.0, SHADOW)  # 땅 그림자 (사슬이 갑판 위에 떠 있게)
		_chain(_from, tip, 1.0)
		var pts := link_points()
		_hook(tip, (tip - pts[pts.size() - 2]) if _links and pts.size() >= 2 else tip - _from, 1.0)  # 고리 이음: 마지막 고리 방향
		draw_set_transform(Vector2.ZERO)
		_mark()
		return
	var k := clampf(_t / SNAP_T, 0.0, 1.0)
	var fade := 1.0 - k
	_chain(_from, _from.lerp(cut, 1.0 - ease(k, 0.35)), fade)  # 우두머리 쪽 반: 튕겨 감김
	_chain(cut, aim, fade)  # 갈고리 쪽 반: 늘어져 남음
	_hook(aim, aim - cut, fade)
	var bs := lerpf(120.0, 230.0, ease(k, 0.4))
	draw_set_transform(cut, 0.0, Vector2.ONE)
	draw_texture_rect(SNAP, Rect2(-bs * 0.5, -bs * 0.5, bs, bs), false, Color(1, 1, 1, minf(1.0, fade * 1.6)))
	var ss := lerpf(160.0, 300.0, ease(k, 0.5))
	draw_set_transform(_sea, 0.0, Vector2.ONE)
	draw_texture_rect(SPRAY, Rect2(-ss * 0.5, -ss * 0.75, ss, ss), false, Color(1, 1, 1, minf(1.0, fade * 1.4)))
	draw_set_transform(Vector2.ZERO)
