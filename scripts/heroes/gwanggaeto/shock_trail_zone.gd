class_name ShockTrailZone
extends DamageZone
## 벽력돌파 · 벼락 밴 길 (32, 쓸어버리기): 길에 남은 전기가 길과 나란한 줄로 양옆을 타고 점점 바깥으로 번져 나간다.
## 칠 때마다 줄이 한 걸음 더 나가고, 그 순간 줄이 지나는 자리의 적만 맞는다 (화면 안만). 그림은 GwStorm.spread_tick이 같은 자리에.

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var spread: float = 150.0  ## 마지막 줄이 길에서 떨어진 거리 (px)
var lane: float = 70.0  ## 줄 하나가 맞히는 폭 (px)
var storm: GwStorm


## 모두 몇 번 치나.
func beats() -> int:
	return maxi(ceili(duration / interval), 2)


## n번째(1부터) 줄이 길에서 떨어진 거리.
func offset_at(n: int) -> float:
	return spread * clampf(float(n - 1) / (beats() - 1), 0.0, 1.0)


## n번째에 맞는 적 (시험).
func targets(n: int) -> Array[Enemy]:
	var side := (b - a).normalized().orthogonal() * offset_at(n)
	var out: Array[Enemy] = []
	for s: float in ([1.0] if n <= 1 else [1.0, -1.0]):
		for en in ctx.enemies_near_segment(a + side * s, b + side * s, lane * 0.5):
			if not out.has(en) and en.health.is_alive():
				out.append(en)
	return out.filter(func(en: Enemy) -> bool:
		var vp := en.get_viewport() if en.is_inside_tree() else null
		return vp == null or vp.get_camera_2d() == null or AimKeep.on_screen(en, CameraView.rect(vp)))


func _physics_process(delta: float) -> void:
	_age += delta
	_next -= delta
	if _next <= 0.0 and ctx and ticks < beats():
		_next += interval
		ticks += 1
		if is_instance_valid(storm):
			storm.spread_tick(a, b, offset_at(maxi(ticks - 1, 1)), offset_at(ticks))
		for en in targets(ticks):
			ctx.tick_hit(en, damage, ticks == beats())
	if _age >= duration:
		queue_free()
