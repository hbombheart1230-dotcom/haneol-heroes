class_name CommanderBrain
extends RefCounted
## 적장 머리 (메인 12-10, 19.2): 정예·중간 우두머리가 영웅을 읽는다. 값은 CommanderBrainData (data/combat/commander_brain.tres).
##   - 꼴에 맞는 읽기 성질을 보통부터 붙인다 (traits_for → EnemyTraits.active).
##   - 큰 기술 뒤 빈 칸 노리기 (tick, HeroCues.big_at), 앞질러 쏘기 겨눔 오차 (tick, LEAD_ERR).
##   - 공정함 상한: 읽기는 사람 반응(0.25~0.45초) 뒤에만, 예고가 많으면 놓치기도 (sees·react_left).
## 정해진 값만 (randf 없음): 적 ai_seed와 계기 시각·예고 번호로 고른다. 우두머리는 아직 아님 (CommanderKit.tier_of).

## 자료는 처음 쓸 때 읽는다 (preload면 성질 .tres → enemy_trait_data.gd 컴파일 중 되돌아와 순환, 12-10).
const PATH := "res://data/combat/commander_brain.tres"
static var _data: CommanderBrainData = null
## 앞질러 쏘기 겨눔 오차(도): EnemyAttack.begin_windup이 SmartMoves.shot_lead에 넘긴다.
const LEAD_ERR := &"lead_err_deg"
const BIG_USED := &"brain_big_used"
## 계기를 이만큼(초) 넘게 못 봤으면 새 계기 (바빴던 사이).
const SEEN_GAP := 0.1

enum Shape { MELEE, CHARGER, SHOOTER }

static var override: CommanderBrainData = null


static func data() -> CommanderBrainData:
	if override:
		return override
	if _data == null:
		_data = load(PATH) as CommanderBrainData
	return _data


static func is_commander(e: Enemy) -> bool:
	return CommanderKit.tier_of(e) != CommanderKit.Tier.NONE


## EnemyTraits.active가 자료·전장 성질 뒤에 붙일 읽기 성질 (have에 같은 종류가 있으면 빼고).
static func traits_for(e: Enemy, have: Array[EnemyTraitData]) -> Array[EnemyTraitData]:
	var out: Array[EnemyTraitData] = []
	var d := data()
	if not d.reads_on or not is_commander(e):
		return out
	var s := shape_of(e)
	var pool: Array[EnemyTraitData] = d.shooter_traits if s == Shape.SHOOTER else (d.charger_traits if s == Shape.CHARGER else d.melee_traits)
	var chase := e.data.behaviour == null or e.data.behaviour.style == EnemyBehaviourData.Style.CHASE
	for t in pool:
		if t == null or have.any(func(h: EnemyTraitData) -> bool: return h.kind == t.kind):
			continue
		if d.steer_chase_only and not chase and t.kind in [EnemyTraitData.Kind.BACKSTAB, EnemyTraitData.Kind.BLOCK_PATH]:
			continue
		out.append(t)
	return out


## 꼴: 주 공격이 사격이면 쏘는 적장, 공격 목록에 달려들기(CHARGE·THRUST·PULL)가 있으면 달려드는 적장, 아니면 근접.
static func shape_of(e: Enemy) -> Shape:
	var list: Array = e.attack.patterns if e.attack and not e.attack.patterns.is_empty() else [e.data.attack]
	return shape_of_list(list)


static func shape_of_list(list: Array) -> Shape:
	var first := list[0] as EnemyAttackData if not list.is_empty() else null
	if first and first.kind == EnemyAttackData.Kind.SHOOT:
		return Shape.SHOOTER
	for a in list:
		if a is EnemyAttackData and (a as EnemyAttackData).kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.PULL]:
			return Shape.CHARGER
	return Shape.MELEE


## 순수: 0~1 정해진 값 (적 씨앗 + 번호).
static func roll(seed_id: int, n: int) -> float:
	return float(hash([seed_id, n]) & 0xFFFF) / 65535.0


## 순수: 이 계기에 대한 반응 시간.
static func react_time(seed_id: int, n: int, d: CommanderBrainData) -> float:
	return lerpf(d.react_min, d.react_max, roll(seed_id, n))


## 순수: 보이는 예고 수 windups일 때 이 계기를 놓치는지.
static func misses(seed_id: int, n: int, windups: int, d: CommanderBrainData) -> bool:
	var share := minf(d.load_miss * maxf(windups - 1, 0), d.load_miss_cap)
	return roll(seed_id, n + 7919) < share


## 계기 key가 켜진 동안 처음 본 시각을 적고, 반응 시간이 지났으면 true. 적장이 아니면 active 그대로 (예전 동작).
## 처음 볼 때 놓칠지 정한다 (예고 많음): 놓치면 계기가 꺼질 때까지 false.
static func sees(e: Enemy, key: StringName, active: bool) -> bool:
	if not is_commander(e):
		return active
	if not active:
		e.remove_meta(key)
		return false
	return react_left(e, key) == 0.0


## 계기 key를 처음 본 뒤 반응까지 남은 초: 0 = 읽음, -1 = 놓침 (적장 아니면 0). 처음 부르면 지금을 본 시각으로 적는다.
## 보는 사이가 SEEN_GAP초보다 끊겼으면 (적장이 바빴던 사이 새 계기) 새 계기로 다시 본다 — 옛 계기의 반응·놓침을 물려받지 않게 (검토 12-10).
static func react_left(e: Enemy, key: StringName) -> float:
	if not is_commander(e):
		return 0.0
	var now := EnemyAttack.now_sec()
	var d := data()
	if not e.has_meta(key) or now - float((e.get_meta(key) as Array)[3]) > SEEN_GAP:
		var n := int(now * 100.0)
		var skip := misses(e._seed_id(), n, EnemyAttack.active_windups, d)
		e.set_meta(key, [now, react_time(e._seed_id(), n, d), skip, now])
	var m: Array = e.get_meta(key)
	m[3] = now
	if m[2]:
		return -1.0
	return maxf(float(m[0]) + float(m[1]) - now, 0.0)


## 내려앉은 뒤 기다려 줄 덤: 내려앉은 시각 seen에 아직 남아 있던 반응 시간만 (적장 아니면 0, 반응이 내닫기 중에 끝났으면 0).
static func late_by(e: Enemy, key: StringName, seen: float) -> float:
	if not is_commander(e) or not e.has_meta(key):
		return 0.0
	var m: Array = e.get_meta(key)
	return maxf(float(m[0]) + float(m[1]) - seen, 0.0)


## EnemyTraits.adjust 맨 앞 (공격 중이 아닐 때): 큰 기술 뒤 노리기·겨눔 오차·비켜서기. chase를 바꿔 돌려준다.
static func tick(e: Enemy, chase: Vector2) -> Vector2:
	if not is_commander(e) or e.attack == null:
		return chase
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead():
		return chase
	var d := data()
	var a := e.attack
	if a.shot_lead_k > 0.0:
		a.set_meta(LEAD_ERR, (roll(e._seed_id(), a.windup_serial + 1) * 2.0 - 1.0) * d.aim_err_deg)
	if d.reads_on:
		_big_read(e, p, d)
	return CommanderSidestep.steer(e, p, chase, d)


## 큰 기술 뒤 빈 칸: 쓴 뒤 반응 시간이 지났고 big_fresh 안이면 대기를 big_wait로 (기술 한 번에 한 번).
static func _big_read(e: Enemy, p: Player, d: CommanderBrainData) -> void:
	var at := HeroCues.big_at(p)
	if at < 0.0 or float(e.get_meta(BIG_USED, -1.0)) == at:
		return
	var since := EnemyAttack.now_sec() - at
	var n := int(at * 100.0)
	if since > d.big_fresh or since < react_time(e._seed_id(), n, d):
		return
	e.set_meta(BIG_USED, at)
	if not misses(e._seed_id(), n, EnemyAttack.active_windups, d):
		e.attack.hurry(d.big_wait)
