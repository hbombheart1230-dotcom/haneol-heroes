class_name BranchRuleCrack
extends BranchRule
## 광개토 땅 갈래 규칙 · 땅 갈라짐 (사용자 12-14 승인): 땅 기술(뇌진격·정복자의 일격)이 맞힌 쪽으로 갈라진 땅 한 줄이 life초 남고,
## 그 줄에 닿은 졸병은 적마다 한 번 휘청한다 (stagger초 기절). 광개토 앞에 '못 넘어오는 선' — 버티기 축.
## 지휘관(정예·중장·대장)은 휘청하지 않는다 (줄만 보임, 예고 읽기 보호). 패 꼬임(RuleTwist): 길이·다시 솟음·휘청 시간·
## 맞은 졸병 자리 짧은 줄·반격 둘레 고리·유지 시간. 동작만 — 그림은 look (BranchCrackLook), 그리기·박자는 BranchCrackLayer.

const CAST := &"crack_cast"
const DROPS := &"crack_drops"

@export var length: float = 120.0
## 줄 판정 폭 (px, 몸 반경과 더함).
@export var width: float = 26.0
@export var life: float = 3.0
@export var stagger: float = 0.4
## 줄이 끝날 때 다시 솟아 그 위 졸병을 한 번 더 휘청 (횟수, 패 '거듭 울림').
@export var resurge: int = 0
## 맞은 졸병 자리마다 짧은 줄 (px, 0 = 없음, 패 '끌어모음'(quake_finish), 12-15 전 '날려 보냄').
@export var drop_len: float = 0.0
## 반격(ring_skill)은 줄 대신 둘레 고리 (반경 px, 0 = 줄, 패 '거듭 내리찍기').
@export var ring_radius: float = 0.0
@export var ring_skill: StringName = &"conqueror"
## 한꺼번에 남는 갈라짐 상한 (판정·그리기 비용).
@export var max_live: int = 6
## 다시 솟을 때 남는 시간 (초, 그림).
@export var resurge_time: float = 0.35
@export var look: BranchCrackLook

## 살아 있는 갈라짐: {rule, a, b, ring (0 = 줄), end, left (다시 솟음), hit {적 id: true}}. 판 시작에 비움.
static var live: Array = []


static func clear_live() -> void:
	live.clear()


## 피해 뒤 (살아 있든 죽었든): 기술 한 번에 한 줄 (같은 순간 여러 적 명중은 하나로) + quake_finish 패면 맞은 졸병 자리마다 짧은 줄.
func on_hit(ctx: SkillContext, en: Enemy, _dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en):
		return
	BranchCrackLayer.ensure(ctx.fx)
	var now := EnemyAttack.now_sec()
	var from := ctx.player.global_position
	if not ctx.has_meta(CAST):  # 기술 한 번(SkillContext는 시전마다 새로) = 줄 하나 — 여러 박자로 치는 뇌진격·정복자, 남는 장판도 (독립 검토)
		ctx.set_meta(CAST, true)
		var r := float(v(&"ring_radius"))
		if r > 0.0 and ctx.skill.id == ring_skill:
			_add(from, from, r, now)
		else:
			var dir := en.global_position - from
			dir = dir.normalized() if dir.length_squared() > 1.0 else Vector2.UP
			_add(from + dir * 24.0, from + dir * (24.0 + float(v(&"length"))), 0.0, now)
	var dl := float(v(&"drop_len"))
	var dropped: Dictionary = ctx.get_meta(DROPS, {})
	if dl > 0.0 and not commander(en) and not dropped.has(en.get_instance_id()):  # 짧은 줄은 시전마다 적 하나에 한 번
		dropped[en.get_instance_id()] = true
		ctx.set_meta(DROPS, dropped)
		var d := en.global_position - from
		d = d.normalized() if d.length_squared() > 1.0 else Vector2.UP
		_add(en.global_position - d * dl * 0.5, en.global_position + d * dl * 0.5, 0.0, now, true)


## 상한이 차면 짧은 줄부터 빼고 (본 줄이 규칙의 몫), 없으면 가장 오래된 것. 끝난 줄은 tick이 (다시 솟음 포함) 치운다.
func _add(a: Vector2, b: Vector2, ring: float, now: float, drop: bool = false) -> void:
	live = live.filter(func(c: Dictionary) -> bool: return float(c["born"]) <= now)  # 새 판: 시계가 처음부터 (옛 줄 버림)
	while live.size() >= maxi(max_live, 1):
		var at := 0
		for i in live.size():
			if live[i].get("drop", false):
				at = i
				break
		live.remove_at(at)
	live.append({"rule": self, "a": a, "b": b, "ring": ring, "born": now, "end": now + float(v(&"life")),
		"left": int(v(&"resurge")), "hit": {}, "drop": drop})


## 박자 (BranchCrackLayer._physics_process): 줄에 닿은 졸병 휘청, 끝난 줄은 다시 솟거나 사라짐.
static func tick(enemies: Array) -> void:
	if live.is_empty():
		return
	var now := EnemyAttack.now_sec()
	if not UpgradeFormsData.get_default().rules_on:
		live.clear()
		return
	for i in range(live.size() - 1, -1, -1):
		var c: Dictionary = live[i]
		var rule: BranchRuleCrack = c["rule"]
		if now >= float(c["end"]):
			if int(c["left"]) > 0:
				c["left"] = int(c["left"]) - 1
				c["hit"] = {}
				c["end"] = now + rule.resurge_time
				c["surge"] = now
			else:
				live.remove_at(i)
				continue
		for e in enemies:
			var en := e as Enemy
			if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or commander(en) or boss(en) \
					or EnemyLeap.is_hidden(en) or (en.launch and en.launch.active()):  # 날아가는 졸병은 땅에 안 닿음
				continue
			var id := en.get_instance_id()
			if (c["hit"] as Dictionary).has(id) or not rule.touches(c, en):
				continue
			c["hit"][id] = true
			en.stun(float(rule.v(&"stagger")))


## 적 en이 갈라짐 c에 닿았나 (줄: 선분 거리, 고리: 둘레 띠).
func touches(c: Dictionary, en: Enemy) -> bool:
	var p := en.global_position
	var pad := width * 0.5 + en.body_radius * en.size_mult
	var ring := float(c["ring"])
	if ring > 0.0:
		return absf(p.distance_to(c["a"]) - ring) <= pad
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, c["a"], c["b"])) <= pad
