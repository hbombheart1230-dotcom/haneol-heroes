class_name BranchRuleStars
extends BranchRule
## 세종 별 갈래 규칙 · 별 잇기 (사용자 12-14 승인): 별 기술(유성·성좌진)이 떨어진 자리(시전마다 첫 명중 자리)에 작은 별이
## life초 남고, 별이 둘 이상이면 난 차례대로 가는 별빛 선으로 이어진다. 선에 닿은 적은 적마다 tick_gap초에 한 번 line_damage
## (고정, 패로 안 커짐). 원거리에서 판을 나눈다. 대장도 맞지만 멈춤·밀림은 없다 (피해만).
## 패 꼬임(RuleTwist): 유지(life)·선 폭(width)·최대 별(max_stars)·맞는 사이(tick_gap)·세종까지 잇기(link_self).
## 동작만 — 그림은 look (BranchStarsLook: 가늘고 옅은 먹 선, 메인 12-14), 그리기·박자는 BranchStarsLayer.

const CAST := &"stars_cast"
const LINE_AT := &"stars_line_at"

@export var life: float = 3.0
@export var width: float = 14.0
@export var max_stars: int = 3
@export var tick_gap: float = 1.0
@export var line_damage: int = 6
## 1 이상이면 세종 자신도 별 하나 (가장 새 별과 선으로 이어짐, 패 '빠른 관측').
@export var link_self: int = 0
@export var look: BranchStarsLook

## 살아 있는 별: {rule, pos, born, end}. 난 차례.
static var stars: Array = []
static var owner_ref: WeakRef


static func clear_live() -> void:
	stars.clear()
	owner_ref = null


func on_hit(ctx: SkillContext, en: Enemy, _dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en) or ctx.has_meta(CAST):
		return
	ctx.set_meta(CAST, true)  # 기술 한 번 = 별 하나 (SkillContext는 시전마다 새로)
	BranchStarsLayer.ensure(ctx.fx)
	var now := EnemyAttack.now_sec()
	owner_ref = weakref(ctx.player)
	stars = stars.filter(func(s: Dictionary) -> bool: return float(s["born"]) <= now and float(s["end"]) > now)
	while stars.size() >= maxi(int(v(&"max_stars")), 1):
		stars.pop_front()
	stars.append({"rule": self, "pos": en.global_position, "born": now, "end": now + float(v(&"life"))})


## 지금 이어진 선들 [a, b] (별 난 차례 + 세종까지).
static func segments() -> Array:
	var out: Array = []
	for i in range(1, stars.size()):
		out.append([stars[i - 1]["pos"], stars[i]["pos"], stars[i]["rule"]])
	if not stars.is_empty():
		var rule: BranchRuleStars = stars[-1]["rule"]
		var p: Player = owner_ref.get_ref() as Player if owner_ref else null
		if p and is_instance_valid(p) and int(rule.v(&"link_self")) > 0:
			out.append([p.global_position, stars[-1]["pos"], rule])
	return out


## 박자 (BranchStarsLayer._physics_process): 끝난 별 치우고, 선에 닿은 적을 친다.
static func tick(enemies: Array) -> void:
	if stars.is_empty():
		return
	if not UpgradeFormsData.get_default().rules_on:
		clear_live()
		return
	var now := EnemyAttack.now_sec()
	stars = stars.filter(func(s: Dictionary) -> bool: return float(s["end"]) > now and float(s["born"]) <= now)
	var segs := segments()
	if segs.is_empty():
		return
	var p: Player = owner_ref.get_ref() as Player if owner_ref else null
	var prev := HeroRally.from
	HeroRally.from = p
	for e in enemies:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or EnemyLeap.is_hidden(en) \
				or (en.data and not en.data.auto_target):
			continue
		for sg in segs:
			var rule: BranchRuleStars = sg[2]
			var pad := float(rule.v(&"width")) * 0.5 + en.body_radius * en.size_mult
			var q := Geometry2D.get_closest_point_to_segment(en.global_position, sg[0], sg[1])
			if en.global_position.distance_to(q) > pad:
				continue
			var last := float(en.get_meta(LINE_AT, -1000.0))
			if last <= now and now - last < float(rule.v(&"tick_gap")):
				break
			en.set_meta(LINE_AT, now)
			en.health.damage(rule.line_damage)
			break
	HeroRally.from = prev
