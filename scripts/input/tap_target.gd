class_name TapTarget
extends RefCounted
## 적을 찍어 겨눔 고르기 (사용자 12-24 "세종 그냥 적을 찍으면 타겟이 바뀌는 건"): 끝까지 붙잡는 영웅(AimKeep.FULL = 세종·사임당)만.
## 치는 탭은 그대로 화면 아무 데나. 앞 탭들과 move_px 넘게 떨어진 자리를 톡 찍고 거기 적이 있으면 그 탭부터 그 적.
## 한 자리에서 두드리는 엄지 밑으로 적이 지나가도 바뀌지 않는다: 고르는 것은 손가락을 옮겨 찍은 그 탭 하나뿐이고, 최근 탭 자리
## (두 엄지로 번갈아 두드리는 손)와 방금 손을 뗀 자리(끌다가 그 자리에서 다시 두드림)도 '앞 자리'로 센다.
## 누른 순간의 자리와 적으로 정하고, 톡으로 끝났을 때만 쓴다 (끌기·튕기기·기 모으기·단추는 TouchController가 부르지 않는다).
## 화면 → 게임 자리는 흔들림을 뺀 화면(CameraView)으로: 눈이 겨누는 것은 흔들리는 한 틀이 아니라 그 가운데다.

## 최근 탭 [자리, 시각] (화면 px ÷ TouchUnit = 손가락 단위). 고른 탭은 바로 앞 것만 센다.
var _taps: Array = []
var _lift := Vector2.INF
var _lift_at := -INF
var _found: Enemy
var _down := Vector2.ZERO
## 마지막 톡이 고른 것 (손가락 기록용, 고르지 않았으면 빈 것): {id, rank, same = 이미 겨누던 적, moved = 앞 탭에서 옮긴 px}.
var note := {}


## 손가락이 닿은 순간. raw = 화면 px, unit = 손가락 단위(TouchUnit).
func down(p: Player, raw: Vector2, unit: float, time: float) -> void:
	_down = raw / unit
	_found = null
	var d := AimKeepData.get_default()
	if d.tap_pad_px <= 0.0 or p == null or p.hero == null or AimKeep.mode(p.hero.attack) != AimKeep.Mode.FULL or not moved(_down, time):
		return
	_found = at(p, raw, d.tap_pad_px * unit)


## 앞 자리들에서 옮겨 찍었나 (첫 탭은 견줄 자리가 없어 고르지 않는다).
func moved(at_px: Vector2, time: float) -> bool:
	var d := AimKeepData.get_default()
	if _taps.is_empty():
		return false
	for i in _taps.size():
		var t: Array = _taps[i]
		if (i == _taps.size() - 1 or time - float(t[1]) <= d.tap_recent_sec) and at_px.distance_to(t[0]) <= d.tap_move_px:
			return false
	return time - _lift_at > d.tap_recent_sec or at_px.distance_to(_lift) > d.tap_move_px


## 톡으로 끝났다. 고른 적이 있으면 그 적 (치기 바로 앞에 부른다).
func tapped(p: Player, time: float) -> Enemy:
	var e := _found if is_instance_valid(_found) else null
	_found = null
	note = {}
	if e:
		var k := AimKeep.of(p)
		if k == null or not AimKeep.seen(e, p.global_position, AimKeep.view_of(p, p.hero.attack)):
			e = null
		else:
			note = {"id": String(e.data.id), "rank": AimKeep.rank(e), "same": is_same(k.struck, e),
				"moved": _down.distance_to(_taps[-1][0]) if not _taps.is_empty() else 0.0}
			k.pick(e)
			FirstTimeTip.notify(&"foe_picked")
			_taps.clear()  # 고른 뒤엔 그 자리만 앞 자리 (다른 적으로 바로 또 옮길 수 있게)
	_taps.append([_down, time])
	if _taps.size() > 4:
		_taps.pop_front()
	_lift = _down
	_lift_at = -INF
	return e


## 끌기·튕기기로 끝났다: 뗀 자리에서 다시 두드리는 것은 고르기가 아니다.
func lifted(at_px: Vector2, time: float) -> void:
	_found = null
	_lift = at_px
	_lift_at = time


## 화면 자리 → 게임 자리 (흔들림 뺀 화면, 확대 반영). 카메라가 없으면 canvas 변환.
static func to_world(vp: Viewport, raw: Vector2) -> Vector2:
	var r := CameraView.shown_rect(vp)
	var size := vp.get_visible_rect().size
	if not r.has_area() or size.x <= 0.0 or size.y <= 0.0:
		return vp.get_canvas_transform().affine_inverse() * raw
	return r.position + raw / size * r.size


## 찍은 자리에 닿는 적: 몸(발에서 머리까지, 반 너비) + 둘레 pad 화면px 안. 여럿이면 높은 적, 같으면 가까운 몸.
static func at(p: Player, raw: Vector2, pad: float) -> Enemy:
	if not p.is_inside_tree():
		return null
	var vp := p.get_viewport()
	var w := to_world(vp, raw)
	var cam := vp.get_camera_2d()
	var reach := pad / (cam.zoom.x if cam else 1.0)
	var g := GuardIconData.get_default()
	var view := AimKeep.view_of(p, p.hero.attack)
	var best: Enemy = null
	var best_s := INF
	for n in p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.data == null or not e.data.auto_target or AimKeep.is_thing(e) or not AimKeep.seen(e, p.global_position, view):
			continue
		var foot := e.global_position
		var head := foot + Vector2(0, minf(GuardIcon.head_top(e, g), 0.0))
		var off := w.distance_to(Geometry2D.get_closest_point_to_segment(w, foot, head)) - e.body_radius * EnemySprite.look(e)
		if off > reach:
			continue
		var s := maxf(off, 0.0) - 1000.0 * AimKeep.rank(e)
		if s < best_s:
			best_s = s
			best = e
	return best
