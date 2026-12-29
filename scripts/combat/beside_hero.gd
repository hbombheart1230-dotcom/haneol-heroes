class_name BesideHero
extends RefCounted
## 영웅 옆 열로 다가와 서기 (38, 대마도 소다): 그림이 큰 대장이 화면 아래쪽에서 오면 옆구리가 영웅을 덮었다 (1초 넘게 덮인 때의 39%가 대장이 와서).
## 크기는 그대로 두고 서는 자리로 푼다. CommanderSpacingData.beside에 든 대장만, 나머지는 아무것도 안 바뀐다.
##   걷기 (BossRanks.skirt): 가는 데가 영웅을 덮는 열이면 옆 열로 — 이미 열 안이면 먼저 옆으로 나온다. 서 있거나 치는 중에는 안 움직인다.
##   따라붙는 내닫기 (BossChaseDash._aim): 끝 자리가 열 안이면 옆 자리를 겨눈다. 회복 끝 옆걸음 (BossRanks.open_dir): 열 안에 내려서면 반대 옆으로.
## 쪽은 가는 길이 + 화면 밖으로 잘리는 폭이 적은 쪽. 얼굴이 화면 밖이거나 못 걷는 데면 다른 쪽. 고른 쪽은 지킨다 (좌우로 오가지 않게).

const SIDE := &"beside_side"  ## [고른 시각, 쪽 ±1]
const STAND := &"beside_stand"  ## 옆 자리에 닿아 서 있다
const HERO_HALF := 28.0  ## 영웅 그림 반폭 (px)
const SLIP := 20.0  ## 열 안으로 치는 안쪽 여유: 경계에서 떨지 않게
const LOOSE := 45.0  ## 옆 열의 바깥쪽 여유 (px)
const LOOK := 0.35  ## 지금 걸음이 이만큼 (초) 뒤에 열에 드나


static func takes(boss: Enemy) -> bool:
	var d := CommanderSpacing.data()
	return d.rank_on and boss != null and boss.data != null and boss.data.id in d.beside


## 순수: 대장 자리 off (영웅에서)가 영웅을 덮는 열 안인가. half 열 반폭, tall 대장 발에서 그림 위 끝까지.
static func covers(off: Vector2, half: float, tall: float) -> bool:
	return off.y > 0.0 and off.y < tall and absf(off.x) < half - SLIP


## 순수: 서는 옆 거리. 닿는 거리 (trigger)가 짧은 기술이면 그만큼 안으로, 그래도 안 닿으면 0 (규칙 끔).
static func half_for(width: float, trigger: float, pad: float) -> float:
	var least := width * 0.5 + HERO_HALF - 12.0
	return 0.0 if trigger < least + 10.0 else clampf(trigger * 0.88, least, width * 0.5 + HERO_HALF + pad)


## 순수: 한쪽의 값 (작을수록 좋다). x 대장, 열 자리 to, 화면 가운데 cam (모두 영웅에서), view 화면 반폭, body 그림 반폭.
static func cost(x: float, to: float, cam: float, view: float, body: float, face: float) -> float:
	if view == INF:
		return absf(to - x)
	var lost := maxf(cam - view - (to - body), 0.0) + maxf(to + body - (cam + view), 0.0)
	return absf(to - x) + lost + (1000.0 if absf(to - cam) > view - face else 0.0)


## 순수: 옆 자리로 가는 쪽. 열 안이면 옆으로 먼저 나오고, 아래 멀리면 비스듬히, 옆이면 곧장.
static func way(off: Vector2, goal: Vector2, half: float, tall: float) -> Vector2:
	var dx := goal.x - off.x
	if off.y > 0.0 and off.x * signf(goal.x) < half - SLIP:
		return Vector2(signf(goal.x), -0.35 if off.y > goal.y + 40.0 else 0.0).normalized() if off.y < tall else Vector2(signf(dx), -1.0).normalized()
	return (goal - off).normalized()


static func _half(boss: Enemy) -> float:
	var a := boss.attack.data if boss.attack else null
	return half_for(CommanderSpacing.drawn(boss).x, a.trigger_range if a else INF, CommanderSpacing.data().beside_pad)


static func _tall(boss: Enemy) -> float:
	var s := CommanderSpacing.drawn(boss)
	return s.y - s.z


static func _open(boss: Enemy, at: Vector2) -> bool:
	var sp := boss.get_parent() as EnemySpawner
	return sp == null or WalkArea.contains(sp.walk_area, at)


## 옆 자리 (영웅에서). 쪽을 고르고 기억한다. 양쪽 다 못 걷는 데면 INF.
static func _goal(boss: Enemy, hero: Vector2, half: float) -> Vector2:
	var d := CommanderSpacing.data()
	var now := FightSense.now()
	var x := boss.global_position.x - hero.x
	var kept: Array = boss.get_meta(SIDE, [])
	var side := 0.0
	if not kept.is_empty() and absf(now - float(kept[0])) < d.beside_keep and x * float(kept[1]) > -half * 0.5 \
			and _open(boss, hero + Vector2(float(kept[1]) * half, d.beside_low)):
		side = kept[1]
	else:
		var sp := boss.get_parent() as EnemySpawner
		var cam := boss.get_viewport().get_camera_2d() if boss.is_inside_tree() else null
		var view := sp.view_half().x if sp and cam else INF
		var c := CameraView.center(cam).x - hero.x if cam else 0.0
		var best := INF
		for s: float in ([1.0, -1.0] if x >= 0.0 else [-1.0, 1.0]):
			var k := cost(x, s * half, c, view, CommanderSpacing.drawn(boss).x * 0.5, d.beside_face)
			if k < best and _open(boss, hero + Vector2(s * half, d.beside_low)):
				best = k
				side = s
	if side == 0.0:
		return Vector2.INF
	boss.set_meta(SIDE, [now, side])
	return Vector2(side * half, d.beside_low)


## 대장의 걸음 v를 고친다. 덮는 열과 상관없으면 그대로. 빠르기는 그대로.
static func walk(boss: Enemy, v: Vector2) -> Vector2:
	if v.length() < 1.0 or not takes(boss):
		return v
	var hero := MetaRef.valid(boss.target) as Node2D
	var half := _half(boss)
	if hero == null or half <= 0.0:
		return v
	var off := boss.global_position - hero.global_position
	var tall := _tall(boss)
	if not covers(off, half, tall) and not covers(off + v * LOOK, half, tall):
		boss.remove_meta(STAND)
		return v
	var goal := _goal(boss, hero.global_position, half)
	if goal == Vector2.INF:
		return v
	var reach := boss.attack.data.trigger_range - 10.0
	var clear := CommanderSpacing.drawn(boss).x * 0.5 - 4.0  # 이만큼 옆이면 영웅 그림이 반 넘게 안 덮인다
	var side := signf(goal.x)
	if off.x * side >= half - SLIP:  # 이미 옆 열이면 옆으로는 안 고치고 곧장 올라온다 (영웅의 잔걸음에 좌우로 흔들리지 않게)
		goal.x = side * minf(off.x * side, clampf(sqrt(maxf(reach * reach - goal.y * goal.y, 0.0)), half, half + LOOSE))
	# 닿으면 선다. 선 뒤에는 닿는 거리 안이고 안 덮는 동안 그대로: 영웅의 잔걸음을 따라 좌우로 오가지 않게
	if off.distance_to(goal) < 10.0 or (boss.has_meta(STAND) and off.length() < reach and absf(off.x) >= clear):
		boss.set_meta(STAND, true)
		return Vector2.ZERO
	boss.remove_meta(STAND)
	return way(off, goal, half, tall) * v.length()


## 따라붙는 내닫기: 영웅과 stop을 남기고 멈출 자리가 열 안이면 대신 겨눌 자리까지 (대장에서), 아니면 INF.
static func dash_to(boss: Enemy, hero: Vector2, stop: float, longest: float) -> Vector2:
	if not takes(boss):
		return Vector2.INF
	var off := boss.global_position - hero
	var half := _half(boss)
	if half <= 0.0 or not covers(off - off.normalized() * clampf(off.length() - stop, 0.0, longest), half, _tall(boss)):
		return Vector2.INF
	var goal := _goal(boss, hero, half)
	return goal - off if goal != Vector2.INF else Vector2.INF


## 회복 끝 옆걸음: 열 안에 내려서면 영웅 방향을 축으로 뒤집은 반대 옆. 거기도 열 안이면 그대로.
static func step_dir(boss: Enemy, dir: Vector2, px: float) -> Vector2:
	var hero := MetaRef.valid(boss.target) as Node2D if takes(boss) else null
	if hero == null:
		return dir
	var off := boss.global_position - hero.global_position
	var half := _half(boss)
	var tall := _tall(boss)
	if half <= 0.0 or not covers(off + dir * px, half, tall):
		return dir
	var n := off.normalized()
	var other := n * 2.0 * dir.dot(n) - dir
	return dir if covers(off + other * px, half, tall) else other
