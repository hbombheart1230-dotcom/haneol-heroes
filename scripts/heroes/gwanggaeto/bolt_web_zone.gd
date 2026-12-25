class_name BoltWebZone
extends DamageZone
## 낙뢰 · 튀는 벼락 (32, 쓸어버리기): 큰 벼락이 꽂힌 적에게서 번갯줄이 옆 적으로, 또 그 옆으로 이어져 그물이 되고,
## 다 이어지면 그물 전체가 한 번 번쩍이며 끝난다. 완성의 거듭 꽂히는 기둥 대신이다.
## 줄 하나 = 이어진 적 하나: 이어질 때 한 번, 그물이 번쩍일 때 한 번 맞는다. 그림은 GwStorm.web_link · web_flash.

const STEP := 0.085  ## 한 칸 건너뛰는 간격 (초)
const FAN := 2       ## 한 적에게서 이어지는 줄 수
const WAVES := 4     ## 몇 칸까지 건너뛰나 (0.35초 안에 그물이 다 된다)
const SFX := &"mat_lightning"

var wait: float = 0.0   ## 큰 벼락이 꽂힐 때까지 (초)
var first: Enemy        # 큰 벼락이 꽂히는 적
var at: Vector2         # 그 자리 (먼저 쓰러져도 거기서 잇는다)
var count: int = 10     ## 이어지는 적의 상한
var link: float = 190.0  ## 한 칸의 길이 (px)
var reach: float = 340.0  ## 큰 벼락 자리에서 이 안까지만
var storm: GwStorm
var links: Array = []  # {from: 이어 준 적 | null, to: 적, a, b: 마지막으로 본 발밑, set: 그림 벌}
var _tips: Array = []  # 이번에 이을 끝 (links의 칸, -1 = 첫 자리)


func _ready() -> void:
	super()
	_next = wait
	_tips = [-1]


func _physics_process(delta: float) -> void:
	_age += delta
	_next -= delta
	if _next > 0.0 or ctx == null:
		return
	ticks += 1
	if ticks <= WAVES and _spread():
		_next += STEP if ticks < WAVES else GwStorm.LIVE_BEAT - STEP * (WAVES - 1)
		return
	if ticks <= WAVES:  # 더 이을 적이 없다: 조금 뒤 번쩍
		ticks = WAVES
		_next += STEP
		return
	_flash()
	queue_free()


## 끝마다 가까운 적 둘에게 잇는다. 하나라도 이었으면 true.
func _spread() -> bool:
	var next := []
	for tip: int in _tips:
		var from: Vector2 = at if tip < 0 else _foot(tip)
		for i in FAN:
			var en := _nearest(from)
			if en == null or links.size() >= count:
				break
			var set_no := storm.web_link(from, en.global_position) if is_instance_valid(storm) else 0
			links.append({"from": tip, "to": en, "b": en.global_position, "set": set_no})
			next.append(links.size() - 1)
			ctx.tick_hit(en, damage)
	_tips = next
	if not next.is_empty() and Feedback.instance:
		Feedback.instance.play(SFX, 0.0, 1.0 + 0.08 * ticks)
	return not next.is_empty()


## 그물 전체가 한 번 번쩍이고, 이어진 적이 모두 한 번 더 맞는다.
func _flash() -> void:
	if links.is_empty():
		return
	if is_instance_valid(storm):
		for i in links.size():
			var from: int = links[i].from
			storm.web_flash(at if from < 0 else _foot(from), _foot(i), links[i].set)
	if Feedback.instance:
		Feedback.instance.play_db(SFX, 5.0, 0.8)
	ctx.shake(0.25)
	for l: Dictionary in links:
		if _here(l.to):
			ctx.tick_hit(l.to, damage)


## 이어진 적의 지금 발밑 (쓰러졌으면 마지막 자리).
func _foot(i: int) -> Vector2:
	if _here(links[i].to):
		links[i].b = links[i].to.global_position
	return links[i].b


func _here(en: Variant) -> bool:
	return is_instance_valid(en) and not en.is_queued_for_deletion() and en.health.is_alive()


## 아직 안 이어진 가장 가까운 적 (한 칸 안, 큰 벼락 자리에서 reach 안, 화면 안).
func _nearest(from: Vector2) -> Enemy:
	var best: Enemy = null
	var far := INF
	for en in StrongestFoe.fair(BeatHits.alive(ctx.enemies_in_radius(from, link)), at):
		if en == first or EnemyLeap.is_hidden(en) or links.any(func(l: Dictionary) -> bool: return is_same(l.to, en)):
			continue
		var d := en.global_position.distance_to(from)
		if d < far and en.global_position.distance_to(at) <= reach:
			far = d
			best = en
	return best
