class_name ScrollBloomFx
extends Node2D
## 짝패 '피어난 그림'의 꽃 (32): 화폭에 갇혔던 적마다 매화가 가운데부터 차례로 벌어졌다가, 꽃잎이 사방으로 터져 나간다.
## 새 그림 없음 (SaPlumBrush의 꽃, 꽃잎 한 장). 적 위 층 (아래에 두면 화폭의 먹과 타격 그림에 묻혀 안 보인다): 그래서 몸을 덮는 것은 0.2초뿐이고, 대장·중장의 꽃은 예고를 가리지 않게 머리 위에 핀다. 그리기 한 번. 크기·각도·기울기는 저마다 달라 도장처럼 늘어서지 않는다.

const OPEN := 0.14
const STAY := 0.06   ## 다 핀 채 머무는 초
const BURST := 0.34  ## 꽃잎이 터져 나가는 초
const PETALS := 7    ## 꽃 하나에서 날리는 꽃잎
const SIZES: Array[float] = [1.15, 0.7, 0.95, 0.6, 0.85]  ## 가까운 적부터 돌아가며
const FLOWER := 128.0
const BIG := 1.35    ## 대장·중장의 꽃

var _blooms: Array[Dictionary] = []  ## {ref 적, at 자리, up 몸에서 꽃까지, late, size, turn, squash, lean, fling 꽃잎마다 [각, 거리]}
var _t := 0.0


static func start(ctx: SkillContext, center: Vector2, foes: Array[Enemy], late: Callable) -> ScrollBloomFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := ScrollBloomFx.new()
	var near: Array[Enemy] = foes.duplicate()
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	for i in near.size():
		var en := near[i]
		var big := StrongestFoe.rank(en) >= 2
		var up := Vector2(0.0, -3.4 * en.body_radius * en.size_mult - 10.0 if big else -26.0)
		var side := not big and i % 3 == 1  # 셋에 하나는 옆을 본다
		var fling := []
		for j in PETALS:
			fling.append([TAU * j / PETALS + VfxRng.range_f(-0.4, 0.4), VfxRng.range_f(0.6, 1.25), VfxRng.range_f(0.6, 1.1)])
		n._blooms.append({"ref": weakref(en), "at": en.global_position + up - center, "up": up, "late": float(late.call(en)),
			"size": FLOWER * (BIG if big else SIZES[i % SIZES.size()] * VfxRng.range_f(0.92, 1.08)),
			"turn": VfxRng.range_f(0.0, TAU), "squash": 0.5 if side else VfxRng.range_f(0.8, 1.0), "lean": VfxRng.range_f(0.2, PI), "fling": fling})
	ctx.add_to_world(n, center)
	return n


func life() -> float:
	var last := 0.0
	for f in _blooms:
		last = maxf(last, f["late"])
	return last + OPEN + STAY + BURST


func _process(delta: float) -> void:
	_t += delta
	for f in _blooms:  # 벌어지는 동안은 적을 따라가고, 터진 자리에 남는다
		var en := (f["ref"] as WeakRef).get_ref() as Enemy
		if en and _t <= float(f["late"]) + OPEN + STAY:
			f["at"] = en.global_position + (f["up"] as Vector2) - global_position
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var b := SaBrushBatch.new()
	for f in _blooms:
		var age := _t - float(f["late"])
		if age <= 0.0:
			continue
		var gone := clampf((age - OPEN - STAY) / BURST, 0.0, 1.0)
		var at: Vector2 = f["at"]
		var size: float = f["size"]
		SaPlumBrush.bloom(b, at, size, f["turn"], f["squash"], clampf(age / OPEN, 0.0, 1.0), minf(gone * 1.6, 1.0), 1.0, f["lean"])
		if gone > 0.0 and gone < 1.0:
			var out := 1.0 - (1.0 - gone) * (1.0 - gone)
			for p: Array in f["fling"]:
				b.piece(at + Vector2.from_angle(p[0]) * size * (0.3 + 0.95 * float(p[1]) * out), Vector2(0.42, 0.3) * size * float(p[2]), float(p[0]) + gone * 3.0, Color(SaPlumBrush.PINK, 1.0 - gone * gone))
	b.flush(self, SaPlumBrush.PETAL)
