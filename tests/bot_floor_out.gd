class_name BotFloorOut
extends RefCounted
## 봇 14 (12-24): 바닥에 까는 대장 디버프 (WET 젖은 갑판·얼음, GRASS 독풀, STICKY 꿀, BLIND 눈보라·화약 연기). 앞 봇들은 이것을 모르고 그 위에서 싸운다.
##  밟고 선 것을 처음 느낀 때 + 그 손의 react + 알게 되기까지 (BotHints: 안내 글·기억·그림·헤맴) 뒤에야 나온다. 그 전에는 하던 대로 (= 헤맴).
##  나오기: WET·STICKY = 가장 가까운 밖으로 내닫고 (칸이 없으면 걷기), GRASS = 다치지 않는 가장 가까운 곳으로 걷기 (평타가 풀을 베는 것은 저절로).
##  나온 뒤 AGAIN초는 다시 밟아도 그냥 싸운다 (대장이 그 위에 있으면 사람도 다시 들어간다) [짐작].
##  BLIND: 게임이 예고는 늘 보이게 뚫어 두니 (Whiteout.keeps_tell) 피하기는 그대로 두고, 멀리 있는 항아리·탕약만 안 보인다 (sees). 화약 연기는 알면 내달아 걷는다.
const FIELD := &"boss_debuff_field"
const AGAIN := 1.5
const DIRS := 16
const STEP := 30.0
const REACH := 420.0

static var c := {}
static var _id := 0
static var _know := INF
static var _rest := 0.0


static func reset() -> void:
	c = {"n": 0, "in_s": 0.0, "lost_s": 0.0, "out_s": 0.0, "dash": 0, "blind": 0}
	_id = 0
	_know = INF
	_rest = 0.0


static func field_of(boss: Enemy) -> Node2D:
	return MetaRef.live(boss, FIELD) as Node2D if boss != null and is_instance_valid(boss) and boss.has_meta(FIELD) else null


## 순수: 밖으로 나가는 가장 가까운 자리 (covered·walkable = 자리를 받아 참/거짓). 없으면 INF.
static func way_out(from: Vector2, covered: Callable, walkable: Callable) -> Vector2:
	var d := STEP
	while d <= REACH:
		for i in DIRS:
			var q := from + Vector2.RIGHT.rotated(TAU * i / DIRS) * d
			if not covered.call(q) and walkable.call(q):
				return q
		d += STEP
	return Vector2.INF


## 눈보라 속에서 이 자리가 보이나 (눈보라가 없으면 늘).
static func sees(boss: Enemy, from: Vector2, at: Vector2) -> bool:
	var f := field_of(boss)
	return f == null or not (f is Whiteout) or from.distance_to(at) <= float(f.get(&"clear"))


## 이 틱 움직임을 맡았으면 true.
static func tick(boss: Enemy, p: Player, now: float) -> bool:
	if c.is_empty():
		reset()
	var f := field_of(boss)
	if f == null:
		return false
	var data := f.get(&"data") as BossDebuffData
	var at := p.global_position
	if data == null or not (data.kind == BossDebuffData.Kind.BLIND or bool(f.call(&"covers", at))):  # 눈보라는 온 화면이라 covers가 늘 거짓
		return false
	c["in_s"] += BotDecision.DT
	if f.get_instance_id() != _id:
		_id = f.get_instance_id()
		c["n"] += 1
		var re: Array = BotHands.P["react"]
		_know = now + BotRng.range_f(&"floor_react", [int(c["n"])], float(re[0]), float(re[1])) \
			+ BotHints.meet(boss, str(BossDebuffData.Kind.find_key(data.kind)), null, BotProfile.ANSWER_READ, BossDebuffData.at(data.seconds, boss.difficulty_mode))
		_rest = 0.0
	if now < _know:
		c["lost_s"] += BotDecision.DT
		return false
	if now < _rest or p.is_dashing():
		return false
	if data.kind == BossDebuffData.Kind.BLIND:
		if data.dash_clear_px > 0.0 and p.dash.is_full() and BotLift.dash(p, (at - boss.global_position).normalized()):
			c["blind"] += 1
			_rest = now + AGAIN
		return false
	var to: Vector2 = way_out(at, func(q: Vector2) -> bool: return bool(f.call(&"covers", q)), func(q: Vector2) -> bool: return SimFloor.walkable(p, q))
	if to == Vector2.INF:
		return false
	var dir := (to - at).normalized()
	c["out_s"] += BotDecision.DT
	if data.kind != BossDebuffData.Kind.GRASS and p.dash.can_consume() and BotLift.dash(p, dir):
		c["dash"] += 1
		_rest = now + AGAIN
	p.set_move_input(dir)
	if at.distance_to(to) <= STEP:
		_rest = now + AGAIN
	return true
