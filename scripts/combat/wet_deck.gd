class_name WetDeck
extends SlipField
## 넓은 미끄러운 바닥 (BossDebuffData.spread_width > 0, 구루시마 광폭 "갑판 덮는 파도" 27): 친 띠에서 물이 양옆으로 번져 갑판이 젖는다.
## 마른 자리 몇이 띠 바로 옆에 남는다 — 파도를 옆으로 비킨 걸음이 그대로 마른 자리에 닿는다. 판정·미끄러짐은 SlipField와 같은 길.
## 그림은 셰이더 하나 (wet_deck.gdshader): 꼭짓점은 처음 한 번, 틀마다 값 둘만.

const SHADER := preload("res://shaders/wet_deck.gdshader")
const SWEEP_TIME := 0.25
const SPREAD_TIME := 0.35
## 마른 자리의 차례: x = 영웅이 있던 자리에서 띠를 따라 떨어진 px, y = 쪽 (1·-1).
const SPOTS: Array[Vector2] = [Vector2(-40.0, 1.0), Vector2(90.0, -1.0), Vector2(290.0, 1.0)]
## 마른 자리는 띠 시작(대장 발)에서 이만큼은 떨어진다 (px).
const NEAR := 230.0

var wide := 660.0
## 마른 자리 (바닥 안 자리: x 띠를 따라, y 옆으로, z 반지름).
var spots: Array[Vector3] = []
var _poly := PackedVector2Array()


func _enter_tree() -> void:
	rotation = dir.angle()


## 마른 자리를 정하고 갑판 밖을 잘라 낸다 (놓인 뒤 한 번).
func settle(area: PackedVector2Array) -> void:
	wide = maxf(data.spread_width, width)
	var at := clampf(to_local(player.global_position).x if is_instance_valid(player) else length * 0.5, NEAR, maxf(length - 200.0, NEAR))
	var off := minf(width * 0.5 + data.dry_radius + 6.0, wide * 0.5 - data.dry_radius * 0.6)
	for i in mini(data.dry_spots, SPOTS.size()):
		var s := Vector2(clampf(at + SPOTS[i].x, NEAR, length - data.dry_radius), SPOTS[i].y * off)
		var world := to_global(s)
		if area.size() >= 3 and not WalkArea.contains(area, world):  # 갑판 끝: 안으로 당긴다
			s = to_local(WalkArea.clamp_point(area, world))
		spots.append(Vector3(s.x, s.y, data.dry_radius))
	_poly = PackedVector2Array([Vector2(-30, -wide * 0.5 - 40), Vector2(length, -wide * 0.5 - 40), Vector2(length, wide * 0.5 + 40), Vector2(-30, wide * 0.5 + 40)])
	if area.size() >= 3:
		var local := PackedVector2Array()
		for v in area:
			local.append(to_local(v))
		var cut := Geometry2D.intersect_polygons(_poly, local)
		if not cut.is_empty():
			cut.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return a.size() > b.size())
			_poly = cut[0]
	if GameTime.clock.is_valid() or data.palette == null:  # 시뮬: 그림 없음
		return
	var m := data.palette.material(SHADER)
	for k: String in ["len", "band", "wide", "sweep", "spread"]:
		m.set_shader_parameter(k, {"len": length, "band": width * 0.5, "wide": wide * 0.5, "sweep": SWEEP_TIME, "spread": SPREAD_TIME}[k])
	for i in spots.size():
		m.set_shader_parameter(["dry_a", "dry_b", "dry_c"][i], spots[i])
	material = m


## 젖은 폭: 물마루가 지난 뒤부터 옆으로 번진다 (그림과 같은 셈).
func half_at(x: float) -> float:
	var age := _t - clampf(x / maxf(length, 1.0), 0.0, 1.0) * SWEEP_TIME
	return lerpf(width, wide, smoothstep(0.0, 1.0, clampf(age / SPREAD_TIME, 0.0, 1.0))) * 0.5 if age > 0.0 else 0.0


func covers(at: Vector2) -> bool:
	var p := to_local(at)
	return p.x >= 0.0 and p.x <= length and absf(p.y) <= half_at(p.x) and not dry(p)


func dry(p: Vector2) -> bool:
	return spots.any(func(s: Vector3) -> bool: return p.distance_to(Vector2(s.x, s.y)) <= s.z)


## 가장 가까운 마른 자리 (세계 자리, 봇이 읽는 값). 없으면 INF.
func nearest_dry(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for s in spots:
		var w := to_global(Vector2(s.x, s.y))
		if best == Vector2.INF or w.distance_squared_to(from) < best.distance_squared_to(from):
			best = w
	return best


func _look() -> void:
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("dry_k", 1.0 - clampf(left / DRY, 0.0, 1.0))


func _draw() -> void:
	if material and _poly.size() >= 3:
		draw_polygon(_poly, PackedColorArray([Color.WHITE]), _poly, InkNoise.texture())
