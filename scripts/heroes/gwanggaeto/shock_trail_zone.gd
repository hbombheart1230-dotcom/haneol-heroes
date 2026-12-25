class_name ShockTrailZone
extends DamageZone
## 벽력돌파 · 벼락 밴 길 (32, 쓸어버리기): 길을 달려간 벼락 한 획이 길에 남아 네 번 다시 번쩍인다. 번쩍일 때마다 줄기에서 가지가
## 가까운 적에게 뻗어 닿고, 닿은 적만 맞는다 (화면 안만, 갈수록 많이). 마지막은 줄기가 굵게 터져 길 위의 적도 맞고 끝난다.
## 그림은 GwStorm.path_live (줄기) · path_limb (가지) — 가지 하나 = 맞는 적 하나.

const ROOT := 110.0  ## (길 위의 적, 멀수록 1/4까지 준다) 가지는 적의 바로 옆이 아니라 길을 따라 이만큼(px) 떨어진 줄기에서 뻗는다 (길 위의 적에게도 가지가 보이게)
const TRUNK := 34.0  ## 마지막에 굵게 터지는 줄기의 반 폭 (px)
const OVER := 2      ## 한 번에 떼 위로 지나가는 가지 수 (환한 0.1초만)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var spread: float = 250.0  ## 가지가 길에서 닿는 거리 (px)
var counts := PackedInt32Array([2, 4, 6, 6])  ## 번쩍일 때마다 뻗는 가지 수
var wait := 0.5  ## 달려간 벼락이 꺼질 때까지 기다리는 시간 (초): 그 뒤에 같은 획이 다시 번쩍인다
var storm: GwStorm
var _times := {}  # 적마다 맞은 수 (덜 맞은 적부터 고른다: 번쩍일 때마다 다른 데로 뻗는다)


## n번째(0부터)에 가지가 뻗을 적 (시험): 덜 맞은 적부터, 그 가운데 길에 가장 가까운 적과 가장 먼 적을 번갈아 (늘 떼 안팎으로 함께 뻗게).
func reached(n: int) -> Array[Enemy]:
	var left := _near(spread)
	var rank := {}
	for i in left.size():
		rank[left[i]] = Vector2(_off(left[i]), i)
	left.sort_custom(func(p: Enemy, q: Enemy) -> bool: return rank[p] < rank[q])
	var out: Array[Enemy] = []
	while out.size() < counts[n] and not left.is_empty():
		var least: int = left.map(_hit_times).min()
		var tier := left.filter(func(e: Enemy) -> bool: return _hit_times(e) == least)
		var en: Enemy = tier[0] if out.size() % 2 == 0 else tier[-1]
		out.append(en)
		left.erase(en)
	return out


func _hit_times(en: Enemy) -> int:
	return int(_times.get(en.get_instance_id(), 0))


## 마지막에 굵게 터지는 줄기 위의 적.
func on_trunk() -> Array[Enemy]:
	return _near(TRUNK)


func _near(half: float) -> Array[Enemy]:
	return ctx.enemies_near_segment(a, b, half).filter(func(en: Enemy) -> bool:
		var vp := en.get_viewport() if en.is_inside_tree() else null
		return en.health.is_alive() and (vp == null or vp.get_camera_2d() == null or AimKeep.on_screen(en, CameraView.rect(vp))))


func _off(en: Enemy) -> float:
	return Geometry2D.get_closest_point_to_segment(en.global_position, a, b).distance_to(en.global_position)


func _ready() -> void:
	super()
	_next = wait


func _physics_process(delta: float) -> void:
	_age += delta
	_next -= delta
	if _next <= 0.0 and ctx and ticks < counts.size():
		_next += GwStorm.LIVE_BEAT
		_flash(ticks)
		ticks += 1
	if ticks >= counts.size() and _next <= 0.0:
		queue_free()


func _flash(n: int) -> void:
	var last := n == counts.size() - 1
	var foes := reached(n)
	if is_instance_valid(storm):
		if n == 0:
			storm.path_live(a, b, counts.size())
		_draw_limbs(foes, last)
	if last:
		for en in on_trunk():
			if not foes.has(en):
				foes.append(en)
	for en in foes:
		_times[en.get_instance_id()] = _hit_times(en) + 1
		ctx.tick_hit(en, damage)  # 마지막도 적마다의 큰 타격 획은 안 낸다 (한꺼번에 겹쳐 낙서로 보였다): 크기는 줄기가 낸다
	if last:
		ctx.shake(0.2)


func _draw_limbs(foes: Array[Enemy], last: bool) -> void:
	var long := maxf(a.distance_to(b), 1.0)
	for i in foes.size():
		var foot := foes[i].global_position
		var k := clampf((foot - a).dot(b - a) / (long * long), 0.0, 1.0)
		var back := ROOT * clampf(1.0 - _off(foes[i]) / 130.0, 0.25, 1.0) / long * (1.0 if i % 2 == 0 else -1.0)
		if k + back < 0.0 or k + back > 1.0:
			back = -back
		storm.path_limb(clampf(k + back, 0.0, 1.0), foot + (Vector2(0, -34) if i < OVER else Vector2.ZERO), i < OVER, last)
	if foes.is_empty():  # 칠 적이 없으면 짧게 바닥으로만
		for s: float in [0.3, 0.7]:
			var at := a.lerp(b, s)
			storm.path_limb(s, at + (b - a).normalized().rotated(1.1 if s < 0.5 else -1.1) * 60.0, false, last)
