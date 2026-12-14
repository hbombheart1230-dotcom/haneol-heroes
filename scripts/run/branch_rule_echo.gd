class_name BranchRuleEcho
extends BranchRule
## 세종 글자 갈래 규칙 · 되울림 (사용자 12-14 승인): 글자 기술(정음진·해시계 멈춤)에 맞은 자리에서 delay초 뒤 같은 소리가
## 한 번 더 울린다 — radius px 안 적에게 작은 피해(맞은 피해 × frac, 고정), 졸병은 세종 반대쪽으로 push px 밀림.
## 원거리 영웅이 거리를 지키는 소리 (정체성). 지휘관(정예·중장·대장)은 밀리지도 멈추지도 않는다 (피해만).
## 패 꼬임(RuleTwist): 횟수(echoes)·반경·사이(delay)·같은 적 간격(enemy_gap)·미는 거리(push)·멈춤(stop).
## 동작만 — 그림은 look (BranchEchoLook), 그리기·박자는 BranchEchoLayer.

const GATE := &"echo_at"

@export var echoes: int = 1
@export var radius: float = 60.0
@export var delay: float = 0.6
@export var enemy_gap: float = 0.8
@export var push: float = 40.0
@export var stop: float = 0.0
@export var frac: float = 0.3
@export var max_pending: int = 10
@export var look: BranchEchoLook

## 기다리는 울림: {rule, at, pos, dmg, left, player (weakref)}.
static var pending: Array = []
## 그릴 울림: {rule, pos, r, born}.
static var rings: Array = []


static func clear_live() -> void:
	pending.clear()
	rings.clear()


func on_hit(ctx: SkillContext, en: Enemy, dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en) or dmg <= 0 or pending.size() >= max_pending:
		return
	var now := EnemyAttack.now_sec()
	var last := float(en.get_meta(GATE, -1000.0))
	if last <= now and now - last < float(v(&"enemy_gap")):
		return
	en.set_meta(GATE, now)
	var r := float(v(&"radius"))
	for h in pending:  # 한 자리엔 울림 하나 (무리에 맞은 적마다 울려 피해·그리기가 겹치던 것, 독립 검토)
		if float(h["at"]) - now > float(v(&"delay")) - 0.15 and (h["pos"] as Vector2).distance_to(en.global_position) < r * 0.8:
			return
	BranchEchoLayer.ensure(ctx.fx)
	pending.append({"rule": self, "at": now + float(v(&"delay")), "pos": en.global_position, "dmg": maxi(roundi(dmg * frac), 1),
		"left": int(v(&"echoes")), "player": weakref(ctx.player)})


## 박자 (BranchEchoLayer._physics_process).
static func tick(enemies: Array) -> void:
	if pending.is_empty():
		return
	if not UpgradeFormsData.get_default().rules_on:
		pending.clear()
		return
	var now := EnemyAttack.now_sec()
	var due: Array = []
	for i in range(pending.size() - 1, -1, -1):
		var h: Dictionary = pending[i]
		if float(h["at"]) <= now or float(h["at"]) > now + 60.0:
			due.append(h)
			pending.remove_at(i)
	due.reverse()
	for h in due:
		(h["rule"] as BranchRuleEcho)._ring(h, now, enemies)


func _ring(h: Dictionary, now: float, enemies: Array) -> void:
	var at: Vector2 = h["pos"]
	var r := float(v(&"radius"))
	var p := (h["player"] as WeakRef).get_ref() as Player
	rings.append({"rule": self, "pos": at, "r": r, "born": now})
	var away_from := p.global_position if p and is_instance_valid(p) else at + Vector2.DOWN
	var prev := HeroRally.from
	HeroRally.from = p
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or EnemyLeap.is_hidden(en) \
				or (en.data and not en.data.auto_target):
			continue
		if en.global_position.distance_to(at) > r + en.body_radius * en.size_mult:
			continue
		en.health.damage(int(h["dmg"]))
		if not en.health.is_alive() or commander(en) or boss(en):
			continue
		var px := float(v(&"push"))
		if px > 0.0 and en.launch and not en.launch.active():
			var d := en.global_position - away_from
			ComboSteps.launch(en, d.normalized() if d.length_squared() > 0.01 else Vector2.UP, px)
		var s := float(v(&"stop"))
		if s > 0.0:
			en.stun(s)
	HeroRally.from = prev
	if int(h["left"]) > 1 and pending.size() < max_pending:
		var nxt := h.duplicate()
		nxt["left"] = int(h["left"]) - 1
		nxt["at"] = now + float(v(&"delay"))
		pending.append(nxt)
