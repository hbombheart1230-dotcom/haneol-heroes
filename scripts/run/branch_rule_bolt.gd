class_name BranchRuleBolt
extends BranchRule
## 광개토 벼락 갈래 규칙 · 번개 튐 (사용자 12-14 승인): 벼락 기술(벽력돌파·낙뢰)에 맞은 적에서 번개가 reach px 안 가장 가까운
## 다른 적으로 튄다 (같은 사슬에서 같은 적 두 번 X). 튄 피해 = 맞은 피해 × frac (고정, 패로 안 커짐). 대장에게도 튀지만 피해만.
## 패 꼬임(RuleTwist): 튀는 수(jumps)·거리(reach)·갈래(forks)·튄 자리 묶임(shock_root, 졸병만)·튀는 사이(gap).
## 동작만 — 그림은 look (BranchBoltLook), 그리기·박자는 BranchBoltLayer.

@export var jumps: int = 1
@export var reach: float = 140.0
@export var forks: int = 1
@export var frac: float = 0.5
@export var gap: float = 0.15
@export var shock_root: float = 0.0
## 같은 적에서 새 사슬이 시작되는 최소 간격 (판 초, 낙뢰 여러 갈래가 한 적에서 사슬을 겹쳐 내지 않게).
@export var start_gap: float = 0.4
## 한꺼번에 기다리는 튐 상한 (비용).
@export var max_pending: int = 12
@export var look: BranchBoltLook

const START := &"bolt_start"
## 튄 번개를 마지막으로 맞은 판 시각 — 여러 사슬이 한 이웃에 한꺼번에 몰리지 않게 (start_gap 안 한 번).
const ZAP := &"bolt_zap"

## 기다리는 튐: {rule, from (자리), to (weakref), dmg, left, seen {id: true}, at, player (weakref)}.
static var pending: Array = []
## 그릴 번개 선: {rule, a, b, born} (BranchBoltLayer가 읽고 지움).
static var strokes: Array = []


static func clear_live() -> void:
	pending.clear()
	strokes.clear()


func on_hit(ctx: SkillContext, en: Enemy, dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en) or dmg <= 0:
		return
	var now := EnemyAttack.now_sec()
	var last := float(en.get_meta(START, -1000.0))
	if last <= now and now - last < start_gap:
		return
	en.set_meta(START, now)
	BranchBoltLayer.ensure(ctx.fx)
	var seen := {en.get_instance_id(): true}
	_branch(en.global_position, en, maxi(roundi(dmg * frac), 1), int(v(&"jumps")), seen, ctx.player, now, int(v(&"forks")))


## from_en 둘레에서 가장 가까운 n(갈래)명에게 튐을 건다.
func _branch(from: Vector2, from_en: Enemy, dmg: int, left: int, seen: Dictionary, p: Player, now: float, n: int) -> void:
	if left <= 0 or from_en == null or not from_en.is_inside_tree():
		return
	for to in nearest(from_en, from, n, seen):
		if pending.size() >= max_pending:
			return
		seen[to.get_instance_id()] = true
		pending.append({"rule": self, "from": from, "to": weakref(to), "dmg": dmg, "left": left - 1, "seen": seen,
			"at": now + float(v(&"gap")), "player": weakref(p)})


## 가까운 살아 있는 적 n명 (seen 빼고, reach 안).
func nearest(from_en: Enemy, from: Vector2, n: int, seen: Dictionary) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var r := float(v(&"reach"))
	var cands: Array = []
	for e in from_en.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := e as Enemy
		if o == null or not is_instance_valid(o) or seen.has(o.get_instance_id()) or o.health == null or not o.health.is_alive() \
				or EnemyLeap.is_hidden(o) or (o.data and not o.data.auto_target):
			continue
		var d := o.global_position.distance_to(from)
		if d <= r:
			cands.append([d, o.get_instance_id(), o])
	cands.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	for k in mini(n, cands.size()):
		out.append(cands[k][2])
	return out


## 박자 (BranchBoltLayer._physics_process): 때가 된 튐을 넣고, 남았으면 다음으로 건다.
static func tick() -> void:
	if pending.is_empty():
		return
	if not UpgradeFormsData.get_default().rules_on:
		pending.clear()
		return
	var now := EnemyAttack.now_sec()
	var due: Array = []
	for i in range(pending.size() - 1, -1, -1):
		var h: Dictionary = pending[i]
		if float(h["at"]) > now + 60.0 or float(h["at"]) <= now:  # 옛 판 시계면 바로
			due.append(h)
			pending.remove_at(i)
	due.reverse()
	for h in due:
		(h["rule"] as BranchRuleBolt)._fire(h, now)


func _fire(h: Dictionary, now: float) -> void:
	var to := (h["to"] as WeakRef).get_ref() as Enemy
	if to == null or not is_instance_valid(to) or to.health == null or not to.health.is_alive():
		return
	var last := float(to.get_meta(ZAP, -1000.0))
	if last <= now and now - last < start_gap:  # 다른 사슬이 방금 이 적을 쳤다 (독립 검토: 무리에서 한 이웃에 몰림)
		return
	to.set_meta(ZAP, now)
	var p := (h["player"] as WeakRef).get_ref() as Player
	strokes.append({"rule": self, "a": h["from"], "b": to.global_position, "born": now})
	var prev := HeroRally.from
	HeroRally.from = p
	to.health.damage(int(h["dmg"]))
	HeroRally.from = prev
	var root := float(v(&"shock_root"))
	if root > 0.0 and to.health.is_alive() and not commander(to) and not boss(to):
		to.stun(root)
	_branch(to.global_position, to, int(h["dmg"]), int(h["left"]), h["seen"], p, now, 1)
