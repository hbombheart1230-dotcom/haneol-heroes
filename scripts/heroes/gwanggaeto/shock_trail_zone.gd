class_name ShockTrailZone
extends DamageZone
## 벽력돌파 · 벼락 밴 길 (32, 쓸어버리기): 길을 달려간 벼락 한 획이 길에 남아 네 번 다시 번쩍인다. 번쩍일 때마다 줄기에서 가지가
## 가까운 적에게 뻗어 닿고, 닿은 적만 맞는다 (영웅에서 340 안, 화면 안만, 갈수록 많이). 마지막은 줄기가 굵게 터져 길 위의 적도 맞고 끝난다.
## 그림은 GwStorm.path_live (줄기) · path_limb (가지) — 가지 하나 = 맞는 적 하나.

const ROOT := 110.0  ## 길 위의 적에게도 가지가 보이게, 길을 따라 이만큼(px) 떨어진 줄기에서 뻗는다 (먼 적일수록 바로 옆에서)
const SFX := &"mat_lightning"
const TRUNK := 34.0  ## 마지막에 굵게 터지는 줄기의 반 폭 (px)
const NEAR := 60.0   ## 여기까지는 길 위의 적 (천둥도 맞는다), 여기서 FAR까지 갈수록 가지가 세다
const FAR := 100.0
const OVER := 2      ## 한 번에 떼 위로 지나가는 가지 수 (환한 0.1초만)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var spread: float = 250.0  ## 가지가 길에서 닿는 거리 (px)
var counts := PackedInt32Array([2, 4, 6, 6])  ## 번쩍일 때마다 뻗는 가지 수
var shares := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])  ## 졸병 · 정예 · 중장 · 대장이 받는 배율
var far_k: float = 1.0  ## 길에서 먼 졸병이 받는 배율: 흩어진 적을 찾아가 치는 쪽
var wait := 0.5  ## 달려간 벼락이 꺼질 때까지 기다리는 시간 (초): 그 뒤에 같은 획이 다시 번쩍인다
var storm: GwStorm
var _times := {}  # 적마다 맞은 수 (덜 맞은 적부터 고른다: 번쩍일 때마다 다른 데로 뻗는다)


## n번째(0부터)에 가지가 뻗을 적 (시험): 덜 맞은 적부터, 그 가운데 길에 가장 가까운 적과 가장 먼 적을 번갈아 (늘 떼 안팎으로 함께 뻗게).
func reached(n: int) -> Array[Enemy]:
	var left: Array[Enemy] = []
	if is_instance_valid(ctx.player):  # 가지는 지금 영웅에서 340 안만 (마지막 줄기는 길 위의 곧은 타격이라 화면 안이면 된다)
		left = StrongestFoe.fair(_near(spread), ctx.player.global_position).filter(func(en: Enemy) -> bool: return en.data == null or en.data.auto_target)  # 목책 같은 세움 것은 찾아가지 않는다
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
		return en.health.is_alive() and not EnemyLeap.is_hidden(en) and (vp == null or vp.get_camera_2d() == null or AimKeep.on_screen(en, CameraView.rect(vp))))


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
	_sound(last)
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
		ctx.tick_hit(en, amount(en))  # 마지막도 적마다의 큰 타격 획은 안 낸다 (한꺼번에 겹쳐 낙서로 보였다): 크기는 줄기가 낸다
	if last:
		ctx.shake(0.2)


func _draw_limbs(foes: Array[Enemy], last: bool) -> void:
	var n := foes.size()
	var row := range(n)
	row.sort_custom(func(p: int, q: int) -> bool: return Vector2(_side(foes[p]), p) < Vector2(_side(foes[q]), q))
	for slot in n:  # 길 따라 선 차례대로 뿌리를 고르게 나눈다 (한쪽에 몰리지 않고 서로 엇갈리지 않게)
		var i: int = row[slot]
		var k := lerpf(_side(foes[i]), (slot + 0.5) / n, 0.5)
		var back := ROOT * clampf(1.0 - _off(foes[i]) / 130.0, 0.0, 1.0) / maxf(a.distance_to(b), 1.0)
		k += back if k + back <= 1.0 else -back
		var foot := foes[i].global_position + (Vector2(0, -34) if i < OVER else Vector2.ZERO)
		storm.path_limb(clampf(k, 0.0, 1.0), foot, i < OVER, last)
	if foes.is_empty():  # 칠 적이 없으면 짧게 바닥으로만
		for s: float in [0.3, 0.7]:
			storm.path_limb(s, a.lerp(b, s) + (b - a).normalized().rotated(1.1 if s < 0.5 else -1.1) * 60.0, false, last)


## 길에서 그 적의 옆 자리 (0 시작 ~ 1 끝).
func _side(en: Enemy) -> float:
	var d := b - a
	return clampf((en.global_position - a).dot(d) / maxf(d.length_squared(), 1.0), 0.0, 1.0)


## 번쩍임마다 벼락 소리 하나 (가지마다가 아니라). 마지막은 낮고 크게.
func _sound(last: bool) -> void:
	if Feedback.instance == null:
		return
	if last:
		Feedback.instance.play_db(SFX, 5.0, 0.8)
	else:
		Feedback.instance.play(SFX, 0.0, 1.1)


## 그 적이 한 번에 받는 피해 (계급마다 몫이 다르다: 떼를 쓸어버리는 쪽, 대장 하나에게는 완성보다 약하다).
func amount(en: Enemy) -> int:
	var rank := clampi(StrongestFoe.rank(en), 0, shares.size() - 1)
	var k := 1.0 if rank > 0 else lerpf(1.0, far_k, clampf((_off(en) - NEAR) / (FAR - NEAR), 0.0, 1.0))
	return maxi(roundi(damage * shares[rank] * k), 1)
