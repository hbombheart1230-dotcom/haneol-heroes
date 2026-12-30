class_name ShieldRow
extends RefCounted
## 물결의 방패병이 나오는 자리 (SpawnWaves): 넷까지 영웅의 위나 아래 한쪽에 어깨를 나란히 한 줄로. 한 명씩 조금 뒤에 나와도 같은 줄이다. 난수 안 씀.
## 줄 자리는 첫 방패병이 나올 때 넷이 다 설 수 있는 데로 고른다 (막혔으면 옆으로 조금씩, 그래도 안 되면 건너편).

const ROW := &"shield_row"  ## 생성기에: {wave, n, mid, side, gap, at}
const SLOTS := [0, 1, -1, 2, -2, 3, -3]  # 가운데, 오른쪽, 왼쪽 …
const SHIFTS := [0.0, 60.0, -60.0, 120.0, -120.0, 180.0, -180.0]


## at = 원래 뽑은 자리 (방패병이 아니거나 설 데가 없으면 그대로).
static func place(sp: EnemySpawner, d: EnemyData, at: Vector2, hero: Vector2) -> Vector2:
	var dd: ShieldMarchData = ShieldMarch.DATA
	if d == null or d.behaviour == null or not d.behaviour.blocks_dash or dd.wall_from <= 0.0:
		return at
	var wave := sp.waves.index if sp.waves else 0
	var now := EnemyAttack.now_sec()
	var row: Dictionary = sp.get_meta(ROW, {})
	var same: bool = not row.is_empty() and row["wave"] == wave and now - float(row["at"]) <= dd.row_wait
	if not same or int(row["n"]) >= dd.wall_max:  # 넷을 넘으면 다음 벽은 건너편에서
		var side := -1.0 if at.y <= hero.y else 1.0
		row = _pick(sp, d, at, hero, [-float(row["side"])] if same else [side, -side])
		row["wave"] = wave
	row["at"] = now
	sp.set_meta(ROW, row)
	while int(row["slot"]) < SLOTS.size():
		var p := _slot(row, int(row["slot"]))
		row["slot"] = int(row["slot"]) + 1
		if _open(sp, p):
			row["n"] = int(row["n"]) + 1
			return p
	return at


static func _slot(row: Dictionary, k: int) -> Vector2:
	return (row["mid"] as Vector2) + Vector2(SLOTS[k] * float(row["gap"]), 0.0)


static func _open(sp: EnemySpawner, p: Vector2) -> bool:
	return sp.bounded(p) == p and not (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, sp.spawn_clearance))) and sp.pockets.out(p) == p


static func _pick(sp: EnemySpawner, d: EnemyData, at: Vector2, hero: Vector2, sides: Array) -> Dictionary:
	var dd: ShieldMarchData = ShieldMarch.DATA
	var body: Vector4 = CommanderSpacing.data().bodies.get(d.id, CommanderSpacing.data().body_default)
	var screen := _screens(sp)
	var best := {}
	var most := -1
	for s: float in sides:
		for x: float in SHIFTS:
			var row := {"n": 0, "slot": 0, "side": s, "gap": body.x / maxf(body.w, 0.01) * dd.wall_apart,
				"mid": hero + Vector2(clampf(at.x - hero.x, -90.0, 90.0) + x, (ShieldScreen.stop(screen) + dd.screen_lead if screen else dd.wall_from) * s)}
			var open := 0
			for k in dd.wall_max:
				open += int(_open(sp, _slot(row, k)) and (not screen or _open(sp, _slot(row, k) + Vector2(0.0, (dd.wall_back + dd.wall_row) * s))))  # 뒤에 활병이 설 데까지
			if open > most:
				most = open
				best = row
			if open == dd.wall_max:
				return best
	if sides.size() == 1 and most < 2:  # 건너편이 막혔다: 첫 줄 위에 겹치지 않게 원래 뽑은 자리로
		best["slot"] = SLOTS.size()
	return best


## 이번 물결에 벽 뒤로 갈 활·총 줄이 있나.
static func _screens(sp: EnemySpawner) -> FormationData:
	if sp.waves == null or sp.waves.index < 0 or sp.waves.index >= sp.waves.data.waves.size():
		return null
	for f: FormationData in sp.waves.data.waves[sp.waves.index].formations:
		if ShieldScreen.fits(f):
			return f
	return null


## 방금 한 줄로 나온 방패들인가 (아직 벽이 되기 전: 영웅이 가까워도 무리를 짓는다).
static func fresh(sp: EnemySpawner) -> bool:
	var row: Dictionary = sp.get_meta(ROW, {}) if sp else {}
	return not row.is_empty() and int(row["n"]) >= 2 and EnemyAttack.now_sec() - float(row["at"]) <= ShieldMarch.DATA.fresh_time


## 줄을 기다리는 방패들 [가운데, 앞쪽, 사이, 칸 수] (ShieldScreen.behind). 한 줄에 한 번만 내준다.
static func waiting(sp: EnemySpawner) -> Array:
	if not fresh(sp):
		return []
	var row: Dictionary = sp.get_meta(ROW)
	if row.has("used"):
		return []
	row["used"] = true
	var n := int(row["n"])
	var mid := Vector2.ZERO
	for k in n:
		mid += _slot(row, k)
	return [mid / n, Vector2(0.0, -float(row["side"])), row["gap"], n]
