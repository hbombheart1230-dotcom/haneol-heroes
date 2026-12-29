class_name FinalBoltZone
extends DamageZone
## 벽력돌파 · 꽂히는 벼락 (32, 몰아치기): 천둥이 꺼진 뒤 길에 남은 가는 불씨가 뒤에서 앞으로 한꺼번에 달려와,
## 길 끝 둘레에서 가장 센 적 하나의 몸에 창처럼 한 번 박힌다. 완성의 감전 지대 대신이다 (하늘 벼락 없음: 그것은 짝 '벼락 길').
## 그림은 GwStorm.path_ember (불씨) · path_lance (달려와 박힘) · path_plant (땅).

const SFX := &"mat_lightning"
const EMBER := 0.2   ## 불씨로 남아 있는 시간 (초)
const PASS := 45.0   ## 창이 뚫고 지나가는 길의 반 폭 (px): 스친 적도 조금 맞는다
const NEAR := 60.0   ## 꽂히는 자리에서 이 둘레(px)의 적도 조금 맞는다 (땅이 갈라지는 만큼)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var reach: float = 240.0  ## 길 끝에서 이 안의 적에게 꽂힌다 (px)
var share: float = 0.5  ## 둘레 적과 스친 적이 받는 몫
var wait: float = 0.5  ## 달려간 벼락이 꺼질 때까지 (초)
var storm: GwStorm
var spot := Vector2.ZERO  ## 창이 박히는 자리 (겨눈 순간의 발밑)
var _step := 0
var _mark: Enemy  # 겨눈 적


## 꽂힐 적: 길 끝 둘레, 화면 안에서 가장 센 적 (시험).
func aim() -> Enemy:
	return StrongestFoe.of(_fair(ctx.enemies_in_radius(b, reach)))


## 고를 수 있는 적: 맞는 적 가운데 지금 화면 안.
func _fair(foes: Array[Enemy]) -> Array[Enemy]:
	return StrongestFoe.fair(_struck(foes), b)


## 맞는 적: 기술을 낸 자리(멈춘 길 끝)에서 340 안. 쓰고 비켜도 손해가 아니게 영웅의 지금 자리는 안 본다.
func _struck(foes: Array[Enemy]) -> Array[Enemy]:
	return StrongestFoe.within(BeatHits.alive(foes), b).filter(func(en: Enemy) -> bool: return not EnemyLeap.is_hidden(en))


func _ready() -> void:
	super()
	_next = wait


func _physics_process(delta: float) -> void:
	if over():
		queue_free()
		return
	_age += delta
	_next -= delta
	if _next > 0.0 or ctx == null:
		return
	_step += 1
	match _step:
		1:
			_next += EMBER
			if is_instance_valid(storm):
				storm.path_ember(a, b, EMBER)
		2:
			var foe := aim()
			if foe == null:  # 꽂을 적이 없으면 불씨가 그냥 꺼진다
				queue_free()
				return
			_next += GwStorm.GATHER
			if Feedback.instance:  # 달려오는 소리 하나 (박힐 때 크게 하나)
				Feedback.instance.play(SFX, 0.0, 1.25)
			_mark = foe
			spot = foe.global_position
			if is_instance_valid(storm):
				storm.path_lance(a, spot + Vector2(0, -24))
		3:
			_plant()
			queue_free()


## 창이 박힌 자리(spot)의 가장 센 적 하나에게 큰 것, 그 둘레와 창이 뚫고 지나간 적에게는 조금. 달려오는 사이 비킨 적은 빗나간다.
func _plant() -> void:
	ticks = 1
	if Feedback.instance:
		Feedback.instance.play_db(SFX, 6.0, 0.72)
	if is_instance_valid(storm):
		storm.path_plant(spot, 100.0, true)  # 무리의 발밑에 다 가리지 않게
	ctx.shake(0.35)
	var here := _struck(ctx.enemies_in_radius(spot, NEAR))
	var foe := StrongestFoe.of(here.filter(func(en: Enemy) -> bool: return en == _mark or StrongestFoe.seen(en)))  # 겨눈 적은 화면 끝 밖으로 비켜도 큰 것
	for en in _struck(ctx.enemies_near_segment(a, spot, PASS)):
		if not here.has(en):
			here.append(en)
	for en in here:
		if en != foe:
			ctx.tick_hit(en, maxi(roundi(damage * share), 1))
	if foe:
		ctx.tick_hit(foe, damage, true)
