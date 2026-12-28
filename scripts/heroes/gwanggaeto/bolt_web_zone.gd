class_name BoltWebZone
extends DamageZone
## 낙뢰 · 튀는 벼락 (32, 쓸어버리기): 큰 벼락이 꽂힌 적에게서 번갯줄이 옆 적으로, 또 그 옆으로 이어져 그물이 되고,
## 다 이어지면 그물 전체가 한 번 번쩍이며 끝난다. 완성의 거듭 꽂히는 기둥 대신이다.
## 줄 하나 = 이어진 적 하나: 이어질 때 한 번, 그물이 번쩍일 때 한 번 맞는다 (번쩍일 때는 뿌리의 적도). 그림은 GwStorm.web_link · web_flash.

const AFTER := 0.16  ## 큰 벼락이 걷히고 첫 줄이 튀기까지 (초)
const STEP := 0.1    ## 한 번 튀는 간격 (초)
const WAVES := [2, 3, 3, 3]  ## 튈 때마다 이어지는 줄 수
const SHORT := 55.0  ## 이보다 짧은 줄이 가장 세고
const LONG := 105.0  ## 이보다 긴 줄은 제 몫만 (px)
const HOLD := 0.16   ## 다 이어진 뒤 함께 번쩍이기까지 (초)
const SFX := &"mat_lightning"

var wait: float = 0.0   ## 큰 벼락이 꽂힐 때까지 (초)
var first: Enemy        # 큰 벼락이 꽂히는 적
var at: Vector2         # 그 자리 (먼저 쓰러져도 거기서 잇는다)
var from := Vector2.ZERO  ## 기술을 낸 자리
var near_k: float = 1.0  ## 짧은 줄의 배율
var mixed: float = 1.0   ## 떨어져 선 떼로 뻗어 간 그물(첫 줄이 link보다 길 때)에서 졸병이 맞는 줄의 배율
var _far := false  # 첫 줄이 link 너머로 뻗었다
var root_damage: int = 0  ## 번쩍일 때 큰 벼락이 꽂힌 적이 맞는 피해
var count: int = 11     ## 이어지는 적의 상한
var link: float = 190.0  ## 한 칸의 길이 (px)
var end: float = 340.0  ## 기술을 낸 자리에서 이 안까지만 (SkillDef.reach_end)
var reach: float = 340.0  ## 큰 벼락 자리에서 이 안까지만
var storm: GwStorm
var links: Array = []  # {from: 이어 준 적 | null, to: 적, a, b: 마지막으로 본 발밑, set: 그림 벌}


func _ready() -> void:
	super()
	_next = wait
	add_to_group(CastLife.RUN_OUT)


## 싸움이 비고 패가 열렸다 (CastLife.settle): 이을 적이 없다.
func run_out() -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	if ctx and over():  # DamageZone와 같은 규칙
		queue_free()
		return
	_age += delta
	_root(-1)
	_next -= delta
	if _next > 0.0 or ctx == null:
		return
	if ticks < WAVES.size() and _spread(WAVES[ticks]):
		ticks += 1
		_next += STEP if ticks < WAVES.size() else HOLD
		return
	if ticks < WAVES.size() and ticks > 0:  # 더 이을 적이 없다: 조금 뒤 번쩍
		ticks = WAVES.size()
		_next += HOLD - STEP
		return
	_flash()
	queue_free()


## 이미 이어진 적들에게서 가장 가까운 적으로 n줄을 잇는다 (늘 가장 짧은 줄이라 서로 엇갈리지 않는다). 하나라도 이었으면 true.
func _spread(n: int) -> bool:
	var nodes := range(-1, links.size())  # 이번에 이은 적에게서는 다음 번에 튄다
	var foes := _open()
	var got := 0
	# 대장·중장·정예에게 꽂히면 첫 줄은 그물의 끝까지 뻗는다: 떨어져 선 떼에 못 닿아 섞임의 졸병이 완성의 0.72배였다 (12-27)
	var on_big := is_instance_valid(first) and StrongestFoe.rank(first) > 0
	while got < n and links.size() < count:
		var far := reach if links.is_empty() and on_big else link  # 첫 줄 하나만
		var best := [INF, -1, null]
		for i: int in nodes:
			var from := _root(i)
			for en: Enemy in foes:
				var d := en.global_position.distance_to(from)
				if d <= far and d < best[0]:
					best = [d, i, en]
		if best[2] == null:
			break
		var to: Enemy = best[2]
		foes.erase(to)
		_far = _far or (links.is_empty() and best[0] > link)
		var set_no := storm.web_link(_root(best[1]), to.global_position) if is_instance_valid(storm) else 0
		links.append({"from": best[1], "to": to, "b": to.global_position, "set": set_no, "hit": roundi(amount(best[0]) * (mixed if _far and StrongestFoe.rank(to) == 0 else 1.0))})
		ctx.tick_hit(to, links[-1].hit)
		got += 1
	if got > 0 and Feedback.instance:
		Feedback.instance.play(SFX, 0.0, 1.0 + 0.08 * ticks)
	return got > 0


## 그물 전체가 한 번 번쩍이고, 이어진 적이 모두 한 번 더 맞는다.
func _flash() -> void:
	if links.is_empty() and not _here(first):
		return
	if is_instance_valid(storm):
		if links.is_empty():  # 튈 데가 없으면 줄 셋이 그 적에게 되돌아온다
			for i in 3:
				var out := Vector2.from_angle(TAU * (i + 0.2) / 3.0) * Vector2(110.0, 70.0)
				storm.web_flash(first.global_position + out, first.global_position, GwStormMesh.LINKS.x + i)
		for i in links.size():
			storm.web_flash(_root(links[i].from), _foot(i), links[i].set)
	if Feedback.instance:
		Feedback.instance.play_db(SFX, 5.0, 0.8)
	ctx.shake(0.25)
	if root_damage > 0 and _here(first) and _near(first):
		ctx.tick_hit(first, root_damage)
	for l: Dictionary in links:
		if _here(l.to) and _near(l.to):
			ctx.tick_hit(l.to, l.hit)


## 길이 px인 줄 하나가 한 번에 주는 피해 (짧을수록 세다).
func amount(px: float) -> int:
	return maxi(roundi(damage * lerpf(near_k, 1.0, clampf((px - SHORT) / (LONG - SHORT), 0.0, 1.0))), 1)


## i번째 이어진 적의 발밑 (-1 = 큰 벼락이 꽂힌 적: 움직이면 따라간다).
func _root(i: int) -> Vector2:
	if FoeMark.here(first):
		at = first.global_position
	return at if i < 0 else _foot(i)


## 이어진 적의 지금 발밑 (쓰러졌으면 마지막 자리).
func _foot(i: int) -> Vector2:
	if _here(links[i].to):
		links[i].b = links[i].to.global_position
	return links[i].b


## 맞는 순간: 기술을 낸 자리에서 기술의 끝 안 (32 범위 규칙).
func _near(en: Enemy) -> bool:
	return not StrongestFoe.within([en] as Array[Enemy], from, end).is_empty()


func _here(en: Variant) -> bool:
	return FoeMark.here(en)


## 아직 안 이어진 적 (큰 벼락 자리에서 reach 안, 기술을 낸 자리에서 340 안, 화면 안). 목책 같은 세움 것과 숨은 적은 빼고.
func _open() -> Array[Enemy]:
	return StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(at, reach)), at).filter(func(en: Enemy) -> bool:
		return en != first and _near(en) and not (en.data and not en.data.auto_target) and not EnemyLeap.is_hidden(en) and not links.any(func(l: Dictionary) -> bool: return is_same(l.to, en)))
