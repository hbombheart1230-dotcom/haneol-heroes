class_name ShieldLineTally
extends RefCounted
## 방패 벽이 '줄'로 보이나 (메인 12-30: 한 덩어리·세로 행렬로 보임). 게임은 읽기만. 서 있는 방패 (무너지지 않은 것)만 센다.
##   덮임 = 이웃한 두 그림(너비×키 네모)이 겹친 넓이 ÷ 그림 하나. 기울기 = 양 끝 방패를 이은 선이 가로에서 벗어난 각 (0 = 가로줄, 90 = 세로 행렬)
##   줄 = 이웃이 모두 5분의 1 안으로만 덮이고 기울기 35도 안. 혼자 = 살아 있는 방패가 둘 이상인데 벽에 들지 않은 방패 수의 평균

const COVER := 0.2
const TILT := 35.0

var _n := 0
var t := 0.0
var line := 0.0
var cover := 0.0
var tilt := 0.0
var gap := 0.0
var alone := 0.0
var walk := 0.0  # 나아가는 동안
var walk_line := 0.0  # 그 가운데 줄인 초
var first := {}  # 벽 → [생긴 때, 처음 줄이 된 때]
var last := {}  # 방금 잰 것 (영상 도구가 적는다)


func tick(tree: SceneTree, dt: float = 1.0 / 60.0) -> void:
	_n += 1
	if tree.paused or _n % 3 != 0:
		return
	dt *= 3.0
	var now := EnemyAttack.now_sec()
	var up := EnemySteer.peers(tree).filter(func(x: Variant) -> bool:
		return is_instance_valid(x) and x is Enemy and x.data and x.data.behaviour and x.data.behaviour.blocks_dash \
			and not x.health.is_dead() and not ShieldGrunt.is_down(x, now) and not SpawnEntry.rising(x))
	var walls := {}
	for e: Enemy in up:
		var b := ShieldBand.band_of(e)
		if b and b.wall and b.shields.has(e):
			walls[b] = true
	last = {}
	for b: ShieldBand in walls:
		_wall(b, dt, now)
	if up.size() >= 2:
		alone += dt * up.filter(func(e: Enemy) -> bool: return not (ShieldBand.band_of(e) and ShieldBand.band_of(e).wall)).size()


func _wall(b: ShieldBand, dt: float, now: float) -> void:
	if not first.has(b):
		first[b] = [now, -1.0]
	if b.shields.size() < 2:
		return
	var m := measure(b.shields)
	last = m
	t += dt
	cover += m["cover"] * dt
	tilt += m["tilt"] * dt
	gap += m["gap"] * dt
	var ok: bool = m["cover"] <= COVER and m["tilt"] <= TILT
	line += dt if ok else 0.0
	if ok and first[b][1] < 0.0:
		first[b][1] = now
	if b.phase == ShieldMarch.Phase.MARCH:
		walk += dt
		walk_line += dt if ok else 0.0


## 이웃끼리 (가로 차례) 가장 많이 덮인 몫 · 양 끝의 기울기(도) · 이웃 가로 거리의 평균.
static func measure(list: Array[Enemy]) -> Dictionary:
	var row := list.duplicate()
	row.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.x < y.global_position.x)
	var worst := 0.0
	for i in row.size():
		for j in range(i + 1, row.size()):
			var s := CommanderSpacing.drawn(row[i])
			var d: Vector2 = (row[j].global_position - row[i].global_position).abs()
			worst = maxf(worst, maxf(1.0 - d.x / s.x, 0.0) * maxf(1.0 - d.y / s.y, 0.0))
	var a: Vector2 = row[0].global_position
	var z: Vector2 = row[-1].global_position
	return {"cover": worst, "tilt": rad_to_deg(atan2(absf(z.y - a.y), maxf(absf(z.x - a.x), 1.0))), "gap": (z.x - a.x) / (row.size() - 1), "n": row.size()}


func line_text(label: String) -> String:
	var k := maxf(t, 0.01)
	var got := first.values().filter(func(w: Array) -> bool: return w[1] >= 0.0)
	var wait := 0.0
	for w: Array in got:
		wait += w[1] - w[0]
	return "[shield-line] %s | 벽 %d 줄선벽 %d 줄까지 %.2f초 | 벽 %.1f초 줄 %.3f 덮임 %.3f 기울기 %.1f 사이 %.0f | 나아감 %.1f초 줄 %.3f | 혼자 %.1f" % [label, first.size(), got.size(),
		wait / maxf(got.size(), 1.0), t, line / k, cover / k, tilt / k, gap / k, walk, walk_line / maxf(walk, 0.01), alone]
