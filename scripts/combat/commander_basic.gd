class_name CommanderBasic
extends RefCounted
## 대장 평타 차례 (CommanderBasicData, 사용자 12-22): EnemyAttack이 다음 공격을 고르는 순간(take → after_pick)에 기술 사이로 칼질을 끼운다.
##   기술 → 쉼 → 칼질 → 쉼 → 다음 기술. 광폭은 같은 차례에 쉼만 짧다 (예고는 그대로).
## 칼질은 패턴 목록에 없다: '같은 종류 연속 금지'·다시 쓰기 기다림·단계 넘김·광폭 목록 갈아 끼우기가 칼질을 모른다.
## 정해진 값만 (난수 없음). 영웅이 안 닿으면 give_up초 뒤 그만두고 기술 차례.

const PATH := "res://data/combat/commander_basic.tres"
const MARK := &"commander_basic"

static var _table: CommanderBasicTable = null
## 시험·짝 시뮬용 (null = PATH). HH_CMD_BASIC=0이면 모두 끔 ('지금' 쪽).
static var override: CommanderBasicTable = null
## 적장 모두가 함께 쓰는 다음 칼질이 시작돼도 되는 시각.
static var _free_at: float = -INF

var enemy: Enemy
var data: CommanderBasicData
## 시험·시뮬 셈: 끼움·침·그만둠.
var counts := {"plan": 0, "strike": 0, "give_up": 0, "cap": 0}
var _swings: Array[EnemyAttackData] = []
var _turn := 0
var _left := 0
var _now: EnemyAttackData = null  # 지금 차례로 끼운 칼질 (attack.data와 같을 때만 유효)
var _kind := -1  # 칼질 앞 기술의 꼴 (칼질이 '바로 전 종류'를 덮지 않게 되돌린다)
var _wait_from := 0.0
var _after := false
## 친 때 (공격 시계), 지난 10초만.
var _struck: Array[float] = []


static func table() -> CommanderBasicTable:
	if override:
		return override
	if OS.get_environment("HH_CMD_BASIC") == "0":
		return null
	if _table == null:
		_table = load(PATH) as CommanderBasicTable
	return _table


static func reset() -> void:
	_free_at = -INF


## EnemySetup: 표에 줄이 있는 적장(대장·중장·정예)의 공격에 붙인다. 줄이 없으면 기술만 (예전 그대로).
static func attach(e: Enemy) -> void:
	var t := table()
	if t == null or e.attack == null or e.data == null or not CommanderMoves.handles(e):
		return
	var d := t.row(e.data.id)
	if d == null:
		return
	var b := CommanderBasic.new()
	b.enemy = e
	b.data = d
	for s in d.swings:
		var c := (AttackArea.fit(s, e.attack.area_mult, {}) if not is_equal_approx(e.attack.area_mult, 1.0) else s.duplicate()) as EnemyAttackData  # 줄인 대장은 칼질도 같은 비 (적장 사냥)
		c.damage = d.damage_at(e.difficulty_mode)
		c.set_meta(MARK, true)
		b._swings.append(c)
	e.attack.basic = b


static func is_basic(d: EnemyAttackData) -> bool:
	return d != null and d.has_meta(MARK)


static func of(e: Enemy) -> CommanderBasic:
	return e.attack.basic if is_instance_valid(e) and e.attack else null


func frenzy() -> bool:
	return BossFrenzy.on(enemy)


## 고르기 앞 (EnemyAttack._next_pattern): 칼질 차례면 끼우고 true. chain = 끊긴 공격이 아님, 이어치기가 남으면 그쪽 먼저.
func take(chained: bool, whole: bool = true) -> bool:
	var a := enemy.attack
	_after = false
	var was := is_basic(a.data)
	if was:
		a.last_kind = _kind
		_left -= 1
		counts["strike"] += 1
	elif chained:
		return false  # 기술 사슬이 남았다
	else:
		_left = data.count_after(a.data, frenzy())
		_kind = a.last_kind
	if not whole:  # 끊겼다 (휘청): 이번 차례의 칼질은 없다
		_left = 0
	if _left > 0 and frenzy() and crowded(_struck, a.age, data.frenzy_strike_cap):
		_left = 0  # 천장: 칼질이 먼저 양보
		counts["cap"] += 1
	if _left > 0 and _may() and _plan(a):
		return true
	if was and a.patterns.size() <= 1:
		_now = null  # 기술이 하나뿐인 적장: 고르기가 안 바꾸므로 그 기술의 첫 타로 (그대로 두면 사슬 둘째 타로 넘어간다)
		AttackSwap.basic(a, _skill(-1.0))
		a._cooldown = rest_to(a.data, a.last_hit, _speed())
		return true
	_after = was
	_now = null
	return false


## 칼질 뒤 돌아갈 기술: 고르는 적은 거리로 고르고(dist ≥ 0), 차례대로 쓰는 적은 다음 차례, 하나뿐이면 그것.
func _skill(dist: float) -> EnemyAttackData:
	var a := enemy.attack
	if a.patterns.is_empty():
		return a.root_data
	if dist >= 0.0 and a.pick_by_range:
		return a.pick_next(dist)
	return a.patterns[a._pattern_index % a.patterns.size()]


## 고른 뒤: 바로 전이 칼질이었으면 다음 기술까지의 쉼을 넣는다 (기술의 쿨은 쓰지 않는다 — 칼질이 그 틈을 채웠다).
func after_pick() -> void:
	if not _after:
		return
	_after = false
	var a := enemy.attack
	a._cooldown = rest_to(a.data, a.last_hit, _speed())


## 순수: 칼질 뒤 다음 기술 예고까지 쉼 (초).
func rest_to(next: EnemyAttackData, hit: bool, speed: float) -> float:
	var r := data.rest(frenzy(), false)
	if CommanderBasicData.walk_margin(next, speed, data.react) < data.tight_margin:
		r = maxf(r, data.tight_rest)
	if hit:
		r = maxf(r, data.after_hit - next.windup)
	return RulerProbe.rest(r)


func _plan(a: EnemyAttack) -> bool:
	var s := _swings[_turn % _swings.size()]
	if not AttackSwap.basic(a, s):
		return false  # 큰 박자를 끼운 동안
	_now = s
	_turn += 1
	counts["plan"] += 1
	var now := FightSense.now()
	var r := RulerProbe.rest(data.rest(frenzy(), true))
	if a.last_hit:
		r = maxf(r, data.after_hit - _now.windup)
	if _free_at - now < 5.0:  # 판이 바뀌어 시계가 되감겼으면 버린다
		r = maxf(r, _free_at - now)
	a._cooldown = r
	_wait_from = a.age + r
	_free_at = now + r + _now.windup + data.shared_gap
	return true


## 칼질해도 되는 때: 무력화·필살 체크·큰 박자·물러섰다 뛰어듦이 아니고, 외침도 아니다.
func _may() -> bool:
	return not CommanderMoves.quiet(enemy) and not BossFrenzyRoar.roaring(enemy)


## 순수: 지난 10초에 cap번 이상 쳤나.
static func crowded(struck: Array[float], now: float, cap: int) -> bool:
	return cap > 0 and struck.filter(func(t: float) -> bool: return now - t <= 10.0).size() >= cap


## 한 번 쳤다 (EnemyAttackPhase.land).
func on_strike(now: float) -> void:
	_struck.append(now)
	while now - _struck[0] > 10.0:
		_struck.pop_front()


## 대기 틱 (EnemyAttack.tick READY): 칼질을 기다리는데 영웅이 안 닿은 지 오래거나 할 때가 아니면 기술 차례로.
func wait_tick(dist: float) -> void:
	if not waiting():
		return
	var a := enemy.attack
	var late := a.age - _wait_from > (data.frenzy_give_up if frenzy() else data.give_up)
	if not late and _may():
		return
	counts["give_up"] += 1
	_left = 0
	_now = null
	a.last_kind = _kind
	AttackSwap.basic(a, _skill(dist))


## 지금 끼운 칼질을 기다리는 중인가 (다른 곳이 공격을 바꿨으면 아님).
func waiting() -> bool:
	var a := enemy.attack
	return _now != null and a.data == _now and a.state == EnemyAttack.State.READY


## CommanderEngage: 물러나지도 돌지도 않고 붙어 있을 때.
func stays() -> bool:
	if frenzy():
		return data.frenzy_stay and not BossFrenzyRoar.roaring(enemy)
	return data.stay_for_swing and waiting()


## 광폭에서도 화면 밖이면 따라붙나 (OffscreenCatchup.eligible). 12-10에 꺼진 까닭은 '광폭은 틀 속도만'(겹쳐 곱해지지 않게)이라, 여기선 곱하지 않고 켠다.
static func catches_up(e: Enemy) -> bool:
	var b := of(e)
	return b != null and b.data.frenzy_catchup


## 광폭 대장은 끝 무렵 피하기를 안 한다 (CommanderMovesActs._a).
static func no_dodge(e: Enemy) -> bool:
	var b := of(e)
	return b != null and b.data.frenzy_no_dodge and b.frenzy()


## 광폭 대장 b의 큰 기술 동안 졸병은 숨죽이지 않는다 (BossHush.holds). 필살(큰 박자) 동안은 그대로 숨죽임.
static func frees_trash(b: Enemy, e: Enemy) -> bool:
	var c := of(b)
	if c == null or not c.data.frenzy_trash_free or not c.frenzy() or e.data == null:
		return false
	return e.data.boss_feel == null and not e.data.is_elite and not BossBigBeat.active(b) and not BossFrenzySkill.quiet(b)  # 포효 뒤 첫 광폭 기술도 혼자 (12-23)


## 풀린 졸병의 동시 예고 상한: 지금 예고 중인 졸병이 상한이면 true (새로 시작하지 않는다).
static func trash_full(b: Enemy, e: Enemy) -> bool:
	var c := of(b)
	if c == null or c.data.frenzy_trash_cap <= 0:
		return false
	var n := 0
	for x in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := x as Enemy
		if o == null or o == e or o.attack == null or o.data == null or o.data.is_boss or o.data.is_elite or o.data.boss_feel:
			continue
		n += int(o.attack.state == EnemyAttack.State.WINDUP)
	return n >= c.data.frenzy_trash_cap


func _speed() -> float:
	var p := MetaRef.valid(enemy.target) as Player
	return p.move_speed if p else 350.0


## 몸 동작 (그림만): 광폭 대장의 3D 휘두름을 줄어든 예고와 같은 비율로 빠르게 (LiveAttackMotion·칼붓이 읽는다). 맞닿는 때는 늘 예고 끝 그대로 —
## 휘두름이 짧아진 만큼 늦게 시작한다. 예고가 안 줄어든 공격(평타)은 swing_basic.
static func swing_speed(e: Enemy) -> float:
	var b := of(e)
	if b == null or not b.frenzy() or e.attack.data == null:
		return 1.0
	var k := float(e.attack.data.get_meta(BossSpeedAfter.TELL_CUT, 1.0))
	return clampf(k if k > 1.001 else b.data.frenzy_swing_basic, 1.0, b.data.frenzy_swing_max)
