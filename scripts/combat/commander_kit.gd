class_name CommanderKit
extends RefCounted
## 적장 공격 꾸러미 (사용자 12-09 승인, 적장 위협 고치기 1·2): 정예·중간 우두머리가 나올 때 (EnemySetup._attack 끝)
## 공격 목록 사본을 두 속도로 다시 짠다 — 원본 .tres·배율 사본은 그대로.
##   두 속도: 가장 센 근접 공격 = 큰 공격 (예고 big_windup_min~max, 영웅 최대 체력 big_frac), 그 앞에 빠른 작은 공격
##     (예고 small_windup, small_frac). 예고가 small_if_under보다 짧은 공격이 이미 있으면 그것을 작은 공격으로 쓴다.
##     사격만 하는 적장: 사격은 큰 쪽 예고로 늦추고, 빠른 한 발(작은 공격)을 앞에 끼운다.
##   피한 자리 이어치기: 큰 공격을 피하면 (맞으면 없음, follow_if_evaded) read_attack이 내닫기 끝을 다시 겨눈다.
##     중간 우두머리는 이어치기 없는 큰 근접 공격 모두, 정예는 큰 공격 하나만.
## 우두머리는 건드리지 않는다 (우두머리 세션 몫). 값은 CommanderThreatData.

const DATA_PATH := "res://data/combat/commander_threat.tres"
## 공격 사본 표시: 영웅 최대 체력 대비 피해 (난이도별 배열). BigHit.damage가 본다.
const FRAC := &"threat_frac"
## 큰 공격 표시 (늦게 치기·졸병 함께 치기가 본다).
const BIG := &"threat_big"
## 피한 자리 이어치기 표시 (CommanderBeat.on_result가 무적 끝에 맞춘다).
const READ := &"threat_read"
## 작은 공격 표시 (적장 행동 B·D가 벌줄 때 고른다, CommanderMovesActs.small_of).
const SMALL := &"threat_small"

## EnemyAttackData.kit_role: 자료가 정한 몫.
enum Role { AUTO, QUICK, OWN_PACE }

enum Tier { NONE, ELITE, MID }

## 시험·측정용으로 갈아 끼울 수 있다 (null = DATA_PATH의 자료).
static var override: CommanderThreatData = null


static func data() -> CommanderThreatData:
	return override if override else _table()


static func tier_of(e: Enemy) -> Tier:
	if e == null or e.data == null or e.data.is_boss:
		return Tier.NONE
	if e.data.boss_feel:
		return Tier.MID
	return Tier.ELITE if e.data.is_elite else Tier.NONE


## EnemySetup._attack 끝: 적장이면 공격 목록을 다시 짠다.
static func apply(e: Enemy) -> void:
	var d := data()
	var t := tier_of(e)
	if t == Tier.NONE or e.attack == null or not (d.two_speed_on or d.read_on):
		return
	var src: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
	if src.any(func(a: Variant) -> bool: return a is EnemyAttackData and (a as EnemyAttackData).has_meta(BIG)):
		return  # 이미 짰다 (단계·성질이 목록을 갈아 끼운 뒤 다시 부를 때만 새로 짠다)
	var out := shape(src, t, d, e.difficulty_mode)
	if out != src:
		e.attack.set_patterns(out)
		e.attack.root_data = out[0]


## 순수 로직: 공격 목록 src를 두 속도·피한 자리 이어치기로 다시 짠 새 목록 (바꿀 것이 없으면 src 그대로).
## level = 난이도 (이어치기 예고 길이, -1 = read_attack 그대로).
static func shape(src: Array, t: Tier, d: CommanderThreatData, level: int = -1) -> Array:
	if src.is_empty() or t == Tier.NONE:
		return src
	src = src.map(untrait)
	var chained := has_chain(src)
	var big_i := _strongest(src, chained)
	if big_i < 0:
		return src.map(retrait)
	var out: Array = src.duplicate()
	var big := out[big_i] as EnemyAttackData
	if d.two_speed_on:
		big = make_big(big, d)
		out[big_i] = big
		for i in out.size():
			if i != big_i and out[i] is EnemyAttackData and (out[i] as EnemyAttackData).kit_role == Role.OWN_PACE:
				out[i] = make_own_pace(out[i], d)
		var small_i := _quick(out, d.small_if_under, big_i)
		var own_i := _picked(out, big_i)
		if own_i >= 0:
			out[own_i] = make_quick(out[own_i], d)
		elif small_i >= 0:
			out[small_i] = mark_small(out[small_i], d)
		elif not chained:
			out.insert(big_i + 1, make_small(big, d))  # 큰 공격 뒤에: 첫 공격·짜 둔 차례 앞머리는 그대로
		else:  # 짜 둔 사슬이 있는 적은 차례를 건드리지 않고, 큰 공격 말고 가장 약한 맨 근접 공격을 제자리에서 빠르게
			var q := _weakest(out, big_i)
			if q >= 0:
				out[q] = make_quick(out[q], d)
	if d.read_on and d.read_attack:
		for i in out.size():
			var a := out[i] as EnemyAttackData
			var mine := i == big_i or (t == Tier.MID and BigHit.is_big(a) and plain(a))
			if mine and not a.kit_no_read and a.kind != EnemyAttackData.Kind.SHOOT and a.follow_up == null:
				out[i] = with_read(a, d, level)
	return out.map(retrait)


## 성질이 끝에 붙인 고리를 뗀 사본 (홑공격일 때만): 큰 공격을 고르고 다시 치기를 다는 셈이 성질 때문에 막히지 않게. 끝에서 도로 단다.
static func untrait(a: Variant) -> Variant:
	var x := a as EnemyAttackData
	if x == null or x.follow_up == null or not x.follow_up.has_meta(TraitLink.META):
		return a
	var c := x.duplicate() as EnemyAttackData
	c.set_meta(TraitLink.KEPT, [x.follow_up, x.follow_gap])
	c.follow_up = null
	return c


## 큰 공격에는 다시 치기가 달렸으니 그대로 두고, 거기서 나온 작은 공격이 고리를 이어받는다.
static func retrait(a: Variant) -> Variant:
	var x := a as EnemyAttackData
	if x == null or not x.has_meta(TraitLink.KEPT):
		return a
	var kept: Array = x.get_meta(TraitLink.KEPT)
	x.remove_meta(TraitLink.KEPT)
	if x.follow_up == null and not x.kit_no_read:  # 숨을 고르는 공격 뒤에는 성질의 고리도 없다
		x.follow_up = kept[0]
		x.follow_gap = kept[1]
	return x


## 큰 공격 자리: 맨 공격(plain) 가운데 사격이 아니고 피해가 가장 큰 것, 그런 것이 없고 사슬도 없으면 첫 맨 사격. 없으면 -1.
static func _strongest(src: Array, chained: bool) -> int:
	var best := -1
	for i in src.size():
		var a := src[i] as EnemyAttackData
		if a == null or a.kind == EnemyAttackData.Kind.SHOOT or not plain(a):
			continue
		if best < 0 or _base(a) > _base(src[best]):
			best = i
	if best >= 0 or chained:
		return best
	for i in src.size():
		if src[i] is EnemyAttackData and plain(src[i]):
			return i
	return -1


## 순수 로직: 피해만 주는 맨 공격인가 (방패 세우기·장판·당기기·밀기·장막·깨우기 같은 독자 기술은 건드리지 않는다).
static func plain(a: EnemyAttackData) -> bool:
	return a != null and not a.kit_keep and a.damage > 0 and a.spawn_on_strike == null and a.patch == null and a.pull_distance <= 0.0 			and a.push_distance <= 0.0 and a.curtain_px <= 0.0 and a.wake_stun_mult >= 1.0 and a.path_walls == null


## 순수 로직: 목록에 짜 둔 사슬(이어치기·사슬 처음으로)이 있나.
static func has_chain(src: Array) -> bool:
	return src.any(func(x: Variant) -> bool:
		return x is EnemyAttackData and ((x as EnemyAttackData).follow_up != null or (x as EnemyAttackData).chain_restart))


## 큰 공격(skip)이 아닌 맨 근접 공격 가운데 피해가 가장 작은 자리. 없으면 -1.
static func _weakest(src: Array, skip: int) -> int:
	var best := -1
	for i in src.size():
		var a := src[i] as EnemyAttackData
		if i == skip or a == null or a.kind == EnemyAttackData.Kind.SHOOT or not plain(a) or a.kit_role == Role.OWN_PACE:
			continue
		if best < 0 or _base(a) < _base(src[best]):
			best = i
	return best


## 자료가 빠른 공격으로 정한 자리 (kit_role). 없으면 -1.
static func _picked(src: Array, skip: int) -> int:
	for i in src.size():
		var a := src[i] as EnemyAttackData
		if i != skip and a and a.kit_role == Role.QUICK:
			return i
	return -1


## 제 예고 공격: 피해만 작은 공격 몫 (큰 한 방 문턱 밑). 예고·회복·이어치기는 자료 그대로, 벌줄 때 고르는 작은 공격도 아니다.
static func make_own_pace(a: EnemyAttackData, d: CommanderThreatData) -> EnemyAttackData:
	var c := mark_small(a, d)
	c.remove_meta(SMALL)
	c.set_meta(&"damage_base", 0)
	return c


## 이미 있는 근접 공격을 제자리에서 작은 공격으로: 꼴·넓이·이어치기 그대로, 예고 small_windup·피해 small_frac.
static func make_quick(a: EnemyAttackData, d: CommanderThreatData) -> EnemyAttackData:
	var c := mark_small(a, d)
	c.windup = minf(a.windup, d.small_windup)
	c.recovery = minf(a.recovery, d.small_recovery)
	c.set_meta(&"damage_base", 0)  # 큰 한 방 문턱 밑
	return c


## 큰 공격이 아닌 것 가운데 예고가 under초보다 짧은 첫 공격 자리. 없으면 -1.
static func _quick(src: Array, under: float, skip: int) -> int:
	for i in src.size():
		var a := src[i] as EnemyAttackData
		if i != skip and a and a.windup < under and plain(a):
			return i
	return -1


static func _base(a: EnemyAttackData) -> int:
	return int(a.get_meta(&"damage_base", a.damage))


## 큰 공격 사본: 예고를 big_windup_min~max로, 사격이 아니면 영웅 최대 체력 big_frac.
static func make_big(a: EnemyAttackData, d: CommanderThreatData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	c.windup = clampf(a.windup, d.big_windup_min, d.big_windup_max)
	c.set_meta(BIG, true)
	if a.kind != EnemyAttackData.Kind.SHOOT:
		c.set_meta(FRAC, d.big_frac_by_level)
	return c


## 이미 빠른 공격을 작은 공격으로: 예고는 그대로, 피해만 small_frac (사격은 그대로).
static func mark_small(a: EnemyAttackData, d: CommanderThreatData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	c.set_meta(SMALL, true)
	if a.kind != EnemyAttackData.Kind.SHOOT:
		c.set_meta(FRAC, d.small_frac_by_level)
	return c


## 큰 공격에서 빠른 작은 공격을 만든다: 같은 꼴·그림, 예고 small_windup, 넓이 × small_area, 피해 small_frac (사격은 한 발).
static func make_small(big: EnemyAttackData, d: CommanderThreatData) -> EnemyAttackData:
	var c := big.duplicate() as EnemyAttackData
	c.remove_meta(BIG)
	c.windup = d.small_windup
	c.recovery = d.small_recovery
	c.cooldown = minf(big.cooldown, d.small_cooldown)
	c.radius = big.radius * d.small_area
	c.length = big.length * d.small_area
	c.width = big.width * d.small_area
	c.angle_degrees = big.angle_degrees * d.small_area
	c.follow_up = null
	c.draw_name = ""
	c.leap = false
	c.drop_weight = null
	c.spawn_on_strike = null
	c.patch = null
	c.miss_recovery = 0.0
	c.shot_count = 1
	c.set_meta(SMALL, true)
	if big.kind != EnemyAttackData.Kind.SHOOT:
		c.set_meta(FRAC, d.small_frac_by_level)
		c.set_meta(&"damage_base", 0)  # 큰 한 방 문턱 밑 (BigHit.is_big = false)
	return c


## 피한 자리 이어치기를 붙인 사본: 큰 공격을 피하면 read_gap 뒤 read_attack (내닫기 끝을 겨눈 작은 원).
static func with_read(a: EnemyAttackData, d: CommanderThreatData, level: int = -1) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	var r := d.read_attack.duplicate() as EnemyAttackData
	r.anim = a.anim
	if level >= 0 and not d.read_windup_by_level.is_empty():
		r.windup = CommanderThreatData.frac_at(d.read_windup_by_level, level)
	r.cooldown = a.cooldown
	r.set_meta(FRAC, d.small_frac_by_level)
	r.set_meta(READ, true)
	c.follow_up = r
	c.follow_if_evaded = true
	c.follow_gap = d.read_gap
	c.recovery = minf(a.recovery, d.read_base_recovery)
	return c


## 처음 쓸 때 읽는다 (preload면 자료 → 그 스크립트 → … → 여기로 도는 읽기 고리: 편집기 가져오기 오류 133줄, 12-24. tools/ci/preload_cycles.py)
static var _kept: CommanderThreatData


static func _table() -> CommanderThreatData:
	if _kept == null:
		_kept = load(DATA_PATH)
	return _kept
