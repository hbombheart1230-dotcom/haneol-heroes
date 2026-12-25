class_name MidBossTraits
extends RefCounted
## 중간 우두머리 성질 뽑기·입히기 (어려움 1·지옥 2, 난이도 틀이 count를 넣는다; 0이면 꺼짐 = 보통 그대로).
## 같은 판에선 같은 중간 우두머리(데이터 id)가 늘 같은 성질 (판 고정). 제어 성질은 한 마리에 하나까지.
## 원본 .tres는 건드리지 않고 사본(EnemyData·공격 사슬)을 고친다.

const MAX_CHAIN := 8
const POOL_PATH := "res://data/enemies/traits/mid_boss_traits.tres"

var pool: MidBossTraitPool
var count := 0
var rng := RandomNumberGenerator.new()
var _picked := {}


func _init(p: MidBossTraitPool = null, n: int = 0, seed_value: int = 0) -> void:
	pool = p
	count = n
	rng.seed = seed_value


## 고른 난이도 단계 (난이도 틀 B1의 RunConfig.difficulty_level; 그 칸이 없거나 음수면 0 = 보통). BossDraw.level_of와 같은 읽기.
static func level_of(m: Object) -> int:
	var rc: Object = m.get("run_config") if m else null
	return maxi(int(rc.get("difficulty_level")), 0) if rc and "difficulty_level" in rc else 0


## 판에 쓸 성질 뽑개: 단계의 성질 수가 0이면 null (보통 = 그대로). 같은 수면 있던 것을 그대로 둔다 (판 고정 유지).
## 고른 난이도까지 본 중간 성질 단계: 보통(mode 0)은 0 — 영리한 성질 없음 (메인 12-08). 어려움·지옥은 똑똑함 단계 그대로.
static func level_on(level: int, mode: int) -> int:
	return 0 if mode == 0 else level


static func for_level(level: int, current: MidBossTraits = null, pool: MidBossTraitPool = null) -> MidBossTraits:
	var p := pool if pool else load(POOL_PATH) as MidBossTraitPool
	var n := p.count_at(level) if p else 0
	if n <= 0:
		return null
	if current and current.count == n and current.pool == p:
		return current
	return MidBossTraits.new(p, n, FightRng.i())


## 이 중간 우두머리에 입힐 성질 (판 고정). 꺼져 있거나 묶음이 비면 [].
func pick_for(d: EnemyData) -> Array[MidBossTraitData]:
	var out: Array[MidBossTraitData] = []
	if pool == null or count <= 0 or d == null:
		return out
	if _picked.has(d.id):
		out.assign(_picked[d.id])
		return out
	out = pick(pool.of(role_of(d, pool)), count, rng)
	_picked[d.id] = out
	return out


## 갈래: 묶음의 summoner_ids에 있으면 부르는 쪽, 주 공격이 사격이면 원거리, 아니면 근접.
## (돌격 대장도 단계마다 무리를 부르고 박자 데이터(summon_every)도 함께 쓰므로 데이터 모양으로는 못 가른다.)
static func role_of(d: EnemyData, p: MidBossTraitPool = null) -> StringName:
	if p and p.summoner_ids.has(String(d.id)):
		return &"summoner"
	var main := d.attack if d.attack else (d.patterns[0] if not d.patterns.is_empty() else null)
	if main and main.kind == EnemyAttackData.Kind.SHOOT:
		return &"ranged"
	return &"melee"


## 묶음에서 n개 (겹치지 않게, 제어는 하나까지).
static func pick(list: Array[MidBossTraitData], n: int, r: RandomNumberGenerator) -> Array[MidBossTraitData]:
	var bag := list.duplicate()
	for i in range(bag.size() - 1, 0, -1):  # 섞기 (판 씨앗)
		var j := r.randi_range(0, i)
		var t: Variant = bag[i]
		bag[i] = bag[j]
		bag[j] = t
	var out: Array[MidBossTraitData] = []
	var has_control := false
	for t: MidBossTraitData in bag:
		if out.size() >= n:
			break
		if t.control and has_control:
			continue
		has_control = has_control or t.control
		out.append(t)
	return out


## 성질을 입힌 데이터 사본 (성질이 없으면 그대로).
static func apply(d: EnemyData, traits: Array[MidBossTraitData]) -> EnemyData:
	if traits.is_empty():
		return d
	var nd := d.duplicate() as EnemyData
	if nd.attack:
		nd.attack = _dup_chain(nd.attack)
	var pats: Array[EnemyAttackData] = []
	for a in nd.patterns:
		pats.append(_dup_chain(a))
	nd.patterns = pats
	var links: Array[MidBossTraitData] = []
	for t in traits:
		if t.follow_up:
			links.append(t)
		if nd.attack:
			_apply_attack(nd.attack, t)
		for a in nd.patterns:
			_apply_attack(a, t)
	if nd.attack:
		_link(nd.attack, links, 0)
	for i in nd.patterns.size():  # 고리는 공격 하나에 하나, 여럿이면 돌아가며 (둘을 한 사슬에 잇지 않는다 — TraitLink)
		_link(nd.patterns[i], links, i)
	for t in traits:
		if t.summon_every_mult != 1.0 and nd.boss_feel and nd.boss_feel.summon_every > 0.0:
			nd.boss_feel = nd.boss_feel.duplicate()
			nd.boss_feel.summon_every *= t.summon_every_mult
	return nd


## 나온 뒤: 비틀거림 막대, 북 박자 (자식 노드 = 북잡이와 함께 지워짐), 머리 위 성질 이름 (EnemyNameTag).
static func after_spawn(e: Enemy, traits: Array[MidBossTraitData]) -> void:
	var names := PackedStringArray()
	for t in traits:
		names.append(t.label)
		if t.drum_volley:  # 보통에서 이미 치는 북(EnemyData.drum_volley)이 있으면 성질의 박자로 바꾼다 (잡몹도 함께 덤빔)
			var dv := e.get_node_or_null("DrumVolley") as DrumVolley
			if dv:
				dv.data = t.drum_volley
			else:
				DrumVolley.attach(e, t.drum_volley)
		if t.poise_mult != 1.0 and e.poise:  # 버티기: 정예는 갑옷, 우두머리 급은 휘청 막대 (EnemyPoise가 등급에 따라 하나만 쓴다)
			e.poise.armor_max *= t.poise_mult
			e.poise.armor *= t.poise_mult
			e.poise.gauge_max *= t.poise_mult
	e.set_meta(&"trait_label", " · ".join(names))


## 성질의 이어치기를 사슬 끝에 (낼지는 그때그때 TraitLink가 정한다).
static func _link(first: EnemyAttackData, list: Array[MidBossTraitData], i: int) -> void:
	if first == null or list.is_empty():
		return
	var last: EnemyAttackData = _links(first).back()
	if last.follow_up != null:
		return
	var t := list[i % list.size()]
	last.follow_up = t.follow_up.duplicate()  # 사본: 성질 자원 자체는 그대로
	last.follow_up.set_meta(TraitLink.META, true)
	last.follow_up.chain_restart = true  # 끝나면 제 기술로 (공격이 하나뿐인 적이 고리를 계속 되풀이하지 않게)
	last.follow_gap = t.follow_gap


static func _apply_attack(first: EnemyAttackData, t: MidBossTraitData) -> void:
	var links := _links(first)
	var last_shot: EnemyAttackData = null
	for a in links:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			last_shot = a
			a.volley = a.volley or t.volley
			if t.kite_while_aiming > 0.0:
				a.kite_while_aiming = t.kite_while_aiming
	if last_shot and t.hit_slow < 1.0:
		last_shot.hit_slow = t.hit_slow
		last_shot.hit_slow_time = t.hit_slow_time


## 이어치기 사슬 (첫 공격부터 끝까지, 고리면 MAX_CHAIN에서 멈춤).
static func _links(first: EnemyAttackData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var a := first
	while a and out.size() < MAX_CHAIN and not out.has(a):
		out.append(a)
		a = a.follow_up
	return out


## 사슬 사본 (각 고리를 복사해 이어 붙인다: 원본 공격 자원은 그대로).
static func _dup_chain(first: EnemyAttackData) -> EnemyAttackData:
	var src := _links(first)
	var copies: Array[EnemyAttackData] = []
	for a in src:
		copies.append(a.duplicate() as EnemyAttackData)
	for i in copies.size() - 1:
		copies[i].follow_up = copies[i + 1]
	return copies[0]
