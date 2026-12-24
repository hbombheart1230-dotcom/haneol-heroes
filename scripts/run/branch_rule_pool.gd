class_name BranchRulePool
extends BranchRule
## 사임당 먹 갈래 규칙 · 먹 옮겨 번짐 (사용자 12-14 승인): 먹 기술(발묵·화폭)에 쓰러진 졸병 자리에 작은 먹 웅덩이(radius px)가
## life초 번진다. 웅덩이에 든 적은 발묵과 같은 값으로 느려진다 (slow, 성장 없음 — 지휘관은 적 쪽 규칙대로 덜 느려짐).
## 그림을 그리듯 판이 먹으로 번진다. ink_bleed_skill.gd는 읽기만 (효과 쪽 파일).
## 패 꼬임(RuleTwist): 유지(life)·처음 든 졸병 묶임(root)·반경·화폭에 갇힌 졸병에도(canvas_lay)·최대 수(max_pools)·
## 끝날 때 가까운 졸병에게 옮겨 번짐(hops).
## 동작만 — 그림은 look (BranchPoolLook), 그리기·박자는 BranchPoolLayer.

const LAID := &"pool_laid"
const ROOTED := &"pool_rooted"

@export var radius: float = 50.0
@export var life: float = 2.0
@export var slow_factor: float = 0.5
@export var slow_time: float = 0.3
@export var root: float = 0.0
@export var canvas_lay: int = 0
@export var max_pools: int = 4
@export var hops: int = 1
@export var hop_reach: float = 220.0
@export var look: BranchPoolLook
@export_group("웅덩이 잇기 (12-24 메인: 먹 = 범위)")
## 살아 있는 웅덩이 둘이 link_reach(px) 안이면 둘 사이 길쭉한 띠(폭 link_width의 양쪽)도 웅덩이다 — 졸병이 무리 지어 쓰러지면 먹이 이어져 길이 된다. 0 = 없음.
@export var link_reach: float = 220.0
@export var link_width: float = 28.0

## 웅덩이: {rule, pos, born, end, left (옮길 횟수)}.
static var pools: Array = []


static func clear_live() -> void:
	pools.clear()


func on_hit(ctx: SkillContext, en: Enemy, _dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en) or en.health == null or commander(en) or boss(en) \
			or en.has_meta(LAID):
		return
	var lay := not en.health.is_alive()
	if not lay and ctx.skill and ctx.skill.id == &"canvas" and int(v(&"canvas_lay")) > 0:
		lay = true  # 화폭에 갇힌 졸병 자리에도 (계기 넓힘)
	if not lay:
		return
	en.set_meta(LAID, true)
	BranchPoolLayer.ensure(ctx.fx)
	_add(en.global_position, EnemyAttack.now_sec(), int(v(&"hops")))


func _add(at: Vector2, now: float, left: int) -> void:
	pools = pools.filter(func(p: Dictionary) -> bool: return float(p["born"]) <= now)
	while pools.size() >= maxi(int(v(&"max_pools")), 1):
		pools.pop_front()
	pools.append({"rule": self, "pos": at, "born": now, "end": now + float(v(&"life")), "left": left})


## 박자 (BranchPoolLayer._physics_process): 웅덩이 안 적을 느리게, 끝난 웅덩이는 치우거나 옮긴다.
static func tick(enemies: Array) -> void:
	if pools.is_empty():
		return
	if not UpgradeFormsData.get_default().rules_on:
		pools.clear()
		return
	var now := EnemyAttack.now_sec()
	var done: Array = []
	for i in range(pools.size() - 1, -1, -1):
		var p: Dictionary = pools[i]
		if float(p["end"]) <= now or float(p["born"]) > now:
			pools.remove_at(i)
			if float(p["born"]) <= now and int(p["left"]) > 0:
				done.append(p)
	done.reverse()
	for p in done:  # 옮겨 번짐은 고리 밖에서 (상한이 줄어 앞을 빼도 차례가 안 꼬이게, 독립 검토)
		(p["rule"] as BranchRulePool)._hop(p, now, enemies)
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or EnemyLeap.is_hidden(en) \
				or (en.data and not en.data.auto_target):
			continue
		var inside: BranchRulePool = null
		for p in pools:
			var rule: BranchRulePool = p["rule"]
			if en.global_position.distance_to(p["pos"]) <= float(rule.v(&"radius")) + en.body_radius * en.size_mult * 0.5:
				inside = rule
				break
		if inside == null:
			inside = _linked(en)
		if inside == null:
			continue
		en.slow(inside.slow_factor, inside.slow_time)
		var r := float(inside.v(&"root"))
		if r > 0.0 and not en.has_meta(ROOTED) and not commander(en) and not boss(en):  # 처음 든 졸병만 한 번
			en.set_meta(ROOTED, true)
			en.stun(r)


## 이어진 띠 안이면 그 규칙 (없으면 null): 웅덩이 둘이 link_reach 안이면 선분 위 link_width 안.
static func _linked(en: Enemy) -> BranchRulePool:
	var pos := en.global_position
	for i in pools.size():
		var pa: Dictionary = pools[i]
		var r: BranchRulePool = pa["rule"]
		if r.link_reach <= 0.0:
			continue
		for j in range(i + 1, pools.size()):
			var pb: Dictionary = pools[j]
			var a: Vector2 = pa["pos"]
			var b: Vector2 = pb["pos"]
			if a.distance_to(b) > r.link_reach:
				continue
			if Geometry2D.get_closest_point_to_segment(pos, a, b).distance_to(pos) <= r.link_width + en.body_radius * en.size_mult * 0.5:
				return r
	return null


## 끝난 웅덩이를 가장 가까운 졸병 자리로 옮겨 다시 번지게 (꼬임 '조임', 1번).
func _hop(p: Dictionary, now: float, enemies: Array) -> void:
	var at: Vector2 = p["pos"]
	var best: Enemy = null
	var bd := hop_reach
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or commander(en) or boss(en) \
				or EnemyLeap.is_hidden(en) or (en.data and not en.data.auto_target):
			continue
		var d := en.global_position.distance_to(at)
		if d > 1.0 and (d < bd or (d == bd and best and en.get_instance_id() < best.get_instance_id())):
			bd = d
			best = en
	if best:
		_add(best.global_position, now, int(p["left"]) - 1)
