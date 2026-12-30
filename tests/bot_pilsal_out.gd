class_name BotPilsalOut
extends RefCounted
## 손 봇 9판 (12-23): 필살 마지막 타의 '그려진 범위'를 보고 살 곳으로 나간다.
## 빌드 25에서 필살 범위가 원에서 대장마다 다른 모양으로 바뀌었다 (PilsalShape: 반쪽·띠·한 자리·부채·골목…). 8판까지의 봇은 범위를 읽지 않고
## 마지막 타의 제 예고에서 '멀어지는 쪽'으로만 내달았다 — 원일 때는 그것이 곧 밖이었지만, 새 모양에서는 살 곳이 정해진 쪽에만 있어 거의 다 맞았다
## (소다 부채: 세 손 모두 필살 피해 판당 40~50, 빌드 24에서는 0~19). 사람은 바닥에 그려진 살 곳을 보고 그리로 내닫는다.
## 쓰는 것은 화면에 보이는 것뿐: 굳은 범위 그림 (PilsalRangeView와 같은 PilsalShape 다각형) · 굳는 때 (북 + 테 번쩍).
##  - 굳기 전: 범위가 영웅을 따라다니니 나갈 수 없다 → 평소대로 친다. 마지막 타의 제 예고에는 내닫지 않는다 (내닫기를 굳은 뒤로 아낌).
##  - 굳은 뒤: 그 손의 react 뒤에, 가장 가까운 살 곳으로 내닫는다 (방향 오차 = 그 손의 aim_err). 내닫기가 없으면 걷는다. 아직 안이면 이어서 걷는다.
##  - 밖에 섰으면 칠 때까지 들어가지 않는다 (서서 닿는 적만 침).
##  - 두 번 떨어지는 모양 (오시와케): 살 곳 쪽에 먼저 떨어진 뒤에 건너간다.
##  - 필살마다 한 번 굴려 그 손의 miss 확률로 범위를 못 본다 → 8판처럼 제 예고만 보고 피한다.
## 옛 모양 (원·돌진 띠·쓸기 띠)과 빌드 24 이하는 건드리지 않는다 (8판까지와 같은 행동 — 표를 견줄 수 있게). 클래스가 없는 빌드에서도 읽히게 이름 대신 경로로 부른다.

const SHAPE_PATH := "res://scripts/combat/pilsal_shape.gd"
const RANGE_PATH := "res://scripts/combat/pilsal_range.gd"
const LOCKED := &"pilsal_range_locked"
const FELL := &"pilsal_range_fell"
const OUTS := &"pilsal_range_outs"
const DODGED := &"pilsal_range_dodged"
const ATTACK_MUST := &"pilsal_must_strike"
const TWICE := 11  ## PilsalRange.Kind.TWICE (빌드 25)
const PAST := 40.0  ## 살 곳 줄을 넘어 이만큼 더 (PilsalShape.PAST와 같은 값)

static var _shape: Variant = null
static var _range: Variant = null
static var _tried := false
static var _on := false
static var _serial := 0
static var _miss := false
static var _go_at := INF
static var c := {}


static func reset() -> void:
	c = {"n": 0, "miss": 0, "dash": 0, "walk_s": 0.0, "wait_s": 0.0, "dodged": 0}
	_on = false
	_serial = 0
	_miss = false
	_go_at = INF


## 이 빌드에 새 모양이 있는가.
static func has() -> bool:
	if not _tried:
		_tried = true
		if ResourceLoader.exists(SHAPE_PATH):
			_shape = load(SHAPE_PATH)
			_range = load(RANGE_PATH)
	return _shape != null


## 순수: 가운데 c에서 살 곳 끝까지의 벡터들 가운데, 지금 자리 pos에서 가장 가까운 살 자리 (줄을 past만큼 넘은 곳). 없으면 INF.
static func spot(pos: Vector2, center: Vector2, outs: PackedVector2Array, past: float) -> Vector2:
	var best := Vector2.INF
	var bd := INF
	for o in outs:
		var at := center + o + o.normalized() * past
		var d := pos.distance_squared_to(at)
		if d < bd:
			bd = d
			best = at
	return best


## 지금 이 대장의 새 모양 범위가 떠 있고, 이 손이 그것을 봤는가.
static func reading(boss: Enemy) -> bool:
	return _on and not _miss and boss != null and is_instance_valid(boss) and PilsalRange.active(boss)


## 알아챈 예고에서 마지막 타의 제 예고를 뺀다 (범위를 읽는 동안: 그 예고에 내닫지 않는다).
static func keep(seen: Array, boss: Enemy) -> Array:
	if not reading(boss):
		return seen
	return seen.filter(func(inf: Dictionary) -> bool: return not (inf["a"] as EnemyAttack).has_meta(ATTACK_MUST))


## 매 틱 (BotDecision, 피하는 손만): "dash" 이 틱 내닫음 · "walk" 살 곳으로 걷는 중 · "hold" 밖에 서서 기다림 · "" 할 일 없음.
static func tick(bot: StageSim, boss: Enemy, now: float) -> String:
	if c.is_empty():
		reset()
	if boss == null or not is_instance_valid(boss) or not has() or not PilsalRange.active(boss) or not bool(_shape.made(PilsalRange.kind_of(boss))):
		_on = false
		return ""
	c["dodged"] = int(boss.get_meta(DODGED, 0))
	if not _on:
		_on = true
		_serial += 1
		_go_at = INF
		_miss = BotRng.f(&"po_miss", [_serial]) < BotHands.f("miss") or BotFirstSight.wrong(BotFirstSight.SHAPE, [_serial], BotHints.prior(boss))  # 11판: 처음 보는 모양은 살 곳을 잘못 짚기 쉽다
		c["n"] += 1
		c["miss"] += 1 if _miss else 0
	if _miss or not boss.has_meta(LOCKED):
		return ""
	if _go_at == INF:
		var re: Array = BotHands.P["react"]
		_go_at = now + BotRng.range_f(&"po_react", [_serial], float(re[0]), float(re[1]))
	if now < _go_at:
		return ""
	var p := bot.player
	var kind := PilsalRange.kind_of(boss)
	var center: Vector2 = boss.get_meta(PilsalRange.CENTER)
	var dir: Vector2 = boss.get_meta(PilsalRange.DIR)
	var exit := float(_range.exit_of(boss))
	if kind == TWICE and not boss.has_meta(FELL):  # 살 곳 쪽에 먼저 떨어진다: 그때까지는 이쪽에 선다
		c["wait_s"] += BotDecision.DT
		return "hold"
	if not bool(_shape.inside(kind, center, dir, exit, p.global_position, float(_range.size_of(boss)))):
		c["wait_s"] += BotDecision.DT
		return "hold"
	var outs: PackedVector2Array = boss.get_meta(OUTS, PackedVector2Array())  # 트인 길만 (전장 끝·소품에 막힌 쪽은 사람도 본다)
	if outs.is_empty():
		outs = _shape.outs(kind, dir, exit)
	var to := spot(p.global_position, center, outs, PAST)
	if to == Vector2.INF:
		return ""
	var d := (to - p.global_position).normalized()
	if BotLift.dash(p, d.rotated(deg_to_rad(BotRng.range_f(&"po_aim", [_serial, int(c["dash"])], -BotHands.f("aim_err"), BotHands.f("aim_err"))))):
		c["dash"] += 1
		return "dash"
	p.set_move_input(d)
	c["walk_s"] += BotDecision.DT
	return "walk"
