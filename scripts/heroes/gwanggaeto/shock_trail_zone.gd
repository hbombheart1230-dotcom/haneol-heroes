class_name ShockTrailZone
extends DamageZone
## 벽력돌파 · 벼락 밴 길 (32, 쓸어버리기): 길을 달려간 벼락이 길에 남아 다시 번쩍이고, 그때마다 가지가 양옆으로 더 자란다.
## 번쩍이는 순간 가지가 닿은 데까지(길에서 half_at)의 적이 맞는다 (화면 안만). 그림은 GwStorm.path_live 한 번.

const NEAR := 40.0  ## 처음 번쩍일 때 길에서 닿는 거리 (px)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var spread: float = 150.0  ## 마지막에 길에서 닿는 거리 (px)
var storm: GwStorm


## 모두 몇 번 치나.
func beats() -> int:
	return maxi(ceili(duration / interval), 2)


## n번째(1부터)에 길에서 닿는 거리: 처음에 성큼, 뒤로 갈수록 조금씩 (gw_bolt live_at과 같은 셈).
func half_at(n: int) -> float:
	return maxf(spread * sqrt(float(n) / beats()), NEAR)


## n번째에 맞는 적 (시험).
func targets(n: int) -> Array[Enemy]:
	return ctx.enemies_near_segment(a, b, half_at(n)).filter(func(en: Enemy) -> bool:
		var vp := en.get_viewport() if en.is_inside_tree() else null
		return en.health.is_alive() and (vp == null or vp.get_camera_2d() == null or AimKeep.on_screen(en, CameraView.rect(vp))))


func _ready() -> void:
	super()
	if is_instance_valid(storm):
		storm.path_live(a, b, spread, beats())
	_next = GwStorm.FALL


func _physics_process(delta: float) -> void:
	_age += delta
	_next -= delta
	if _next <= 0.0 and ctx and ticks < beats():
		_next += interval
		ticks += 1
		for en in targets(ticks):
			ctx.tick_hit(en, damage, ticks == beats())
	if _age >= duration + interval:
		queue_free()
