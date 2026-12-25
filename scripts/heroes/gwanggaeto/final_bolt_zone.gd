class_name FinalBoltZone
extends DamageZone
## 벽력돌파 · 꽂히는 벼락 (32, 몰아치기): 천둥이 꺼진 뒤 길에 남은 가는 불씨가 뒤에서부터 걷히며 앞으로 몰려와 굵어지고,
## 길 끝 둘레에서 가장 센 적 하나에게 한 번 굵게 꽂힌다. 완성의 감전 지대 대신이다 (하늘 벼락 없음: 그것은 짝 '벼락 길').
## 그림은 GwStorm.path_live (불씨) · path_gather (몰려옴) · path_plant (꽂힘).

const EMBER := 0.3   ## 불씨로 남아 있는 시간 (초)
const NEAR := 60.0   ## 꽂히는 자리에서 이 둘레(px)의 적도 조금 맞는다 (땅이 갈라지는 만큼)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var reach: float = 240.0  ## 길 끝에서 이 안의 적에게 꽂힌다 (px)
var share: float = 0.35  ## 둘레 적이 받는 몫
var wait: float = 0.5  ## 달려간 벼락이 꺼질 때까지 (초)
var storm: GwStorm
var _step := 0


## 꽂힐 적: 길 끝 둘레, 화면 안에서 가장 센 적 (시험).
func aim() -> Enemy:
	return StrongestFoe.of(_fair(ctx.enemies_in_radius(b, reach)))


func _fair(foes: Array[Enemy]) -> Array[Enemy]:
	return StrongestFoe.fair(BeatHits.alive(foes), b)


func _ready() -> void:
	super()
	_next = wait


func _physics_process(delta: float) -> void:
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
			_next += GwStorm.GATHER
			if is_instance_valid(storm):
				storm.path_gather(a, b)
		3:
			_plant()
			queue_free()


func _plant() -> void:
	ticks = 1
	var foe := aim()
	var at := foe.global_position if foe else b
	if is_instance_valid(storm):
		storm.path_plant(b, at)
	if foe == null:
		return
	for en in _fair(ctx.enemies_in_radius(at, NEAR)):
		if en != foe:
			ctx.tick_hit(en, maxi(roundi(damage * share), 1))
	ctx.tick_hit(foe, damage, true)
	ctx.shake(0.3)
