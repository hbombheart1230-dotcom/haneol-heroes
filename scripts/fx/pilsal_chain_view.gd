class_name PilsalChainView
extends Node2D
## 구루시마 필살 답 그림 (12-17 사용자 "스킬 영웅들꺼나 있는거 빌려쓰지말고 만들어"): 제 쇠사슬·네 갈래 갈고리·끊김·물보라 —
## 모두 Codex image_gen 붓 그림 (assets/vfx/kur_*.png). 빨강·금 없음 (빨강은 예고만, 금은 무력화 순간만).
## 날아감 → 갑판을 물음(팽팽, 떨림) → 끊김(우두머리 쪽 반이 튕겨 감기고 끊긴 고리가 튐 + 뱃전 물보라) → 걷힘.
## 그리기: 보통 2장 (사슬 한 장을 반복 무늬로 + 갈고리), 끊기는 0.9초 동안 최대 5장.

const CHAIN := preload("res://assets/vfx/kur_chain.png")
const HOOK := preload("res://assets/vfx/kur_hook.png")
const SNAP := preload("res://assets/vfx/kur_snap.png")
const SPRAY := preload("res://assets/vfx/kur_spray.png")
const CHAIN_H := 30.0  # 사슬 굵기(px)
const HOOK_PX := 96.0
const SNAP_T := 0.9

enum Phase { FLY, BITE, SNAP }

var boss: WeakRef
var aim := Vector2.ZERO
var flight := 0.5
var phase := Phase.FLY
var cut := Vector2.ZERO
var _t := 0.0
var _from := Vector2.ZERO
var _sea := Vector2.ZERO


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
	return v


func bite() -> void:
	phase = Phase.BITE
	_t = 0.0


func snap(at: Vector2) -> void:
	phase = Phase.SNAP
	cut = at
	_t = 0.0
	var e := boss.get_ref() as Enemy if boss else null
	_sea = (e.global_position + Vector2(0, e.body_radius * EnemySprite.look(e) * 0.25)) if e else _from


## 답 창 끝·접힘: 끊기는 중이 아니면 바로 걷는다.
func release() -> void:
	if phase != Phase.SNAP:
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e and is_instance_valid(e):
		_from = PilsalHookAnswer.mouth(e)
	if phase == Phase.SNAP and _t >= SNAP_T:
		queue_free()
	queue_redraw()


func _tip() -> Vector2:
	match phase:
		Phase.FLY:
			return _from.lerp(aim, ease(clampf(_t / flight, 0.0, 1.0), 0.6))
		Phase.BITE:
			return aim + Vector2(sin(_t * 70.0), cos(_t * 53.0)) * 2.0  # 팽팽히 떨림
	return aim


func _chain(a: Vector2, b: Vector2, alpha: float) -> void:
	var len := a.distance_to(b)
	if len < 2.0:
		return
	var s := CHAIN_H / float(CHAIN.get_height())
	draw_set_transform(a, (b - a).angle(), Vector2(s, s))
	draw_texture_rect(CHAIN, Rect2(0.0, -CHAIN.get_height() * 0.5, len / s, CHAIN.get_height()), true, Color(1, 1, 1, alpha))


func _hook(at: Vector2, dir: Vector2, alpha: float) -> void:
	draw_set_transform(at, dir.angle() - PI * 0.5, Vector2.ONE)
	draw_texture_rect(HOOK, Rect2(-HOOK_PX * 0.5, -HOOK_PX * 0.3, HOOK_PX, HOOK_PX), false, Color(1, 1, 1, alpha))


func _draw() -> void:
	if phase != Phase.SNAP:
		var tip := _tip()
		_chain(_from, tip, 1.0)
		_hook(tip, tip - _from, 1.0)
		draw_set_transform(Vector2.ZERO)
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
