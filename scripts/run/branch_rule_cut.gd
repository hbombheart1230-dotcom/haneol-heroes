class_name BranchRuleCut
extends BranchRule
## 칼 갈래 규칙 · 칼자국 (사용자 12-14 '다'): 칼 기술(해룡참·울돌목)과 기본 칼에 맞을 때마다 그 적에게 칼자국이 쌓이고,
## need개가 되면 터져 쌓인 피해의 burst_frac만큼 한 번 더 들어간다. 한 놈을 계속 베는 손이 보상받는다 (대장 잡이).
## 대장 시간을 너무 줄이지 않게: 대장은 boss_frac·boss_need_add·터진 뒤 boss_gap초 쌓임 없음, 정예·중장은 commander_frac.
## 세기: 단계 cards_per_step마다 필요 수 −1 (need_min까지). 패가 규칙을 키움 (RuleTwist, v()): 쌓임 빨라짐(extra_marks),
## 옮겨붙음(spread_marks), 큰 터짐(burst_bonus·burst_size), 대장 깎기(break_per_mark), 유지(keep_time).
## 동작·판정만 — 그림 수치는 look (BranchCutLook), 그리기는 BranchCutLayer.

const N := &"cut_n"
const SUM := &"cut_sum"
const LAST := &"cut_last"
const BLOCK := &"cut_block"
## 직접 벤 시각 (hit_gap용) — 옮겨붙은 칼자국은 이걸 안 건드려, 같은 휘두름의 그 적 직접 명중을 막지 않는다.
const GAP := &"cut_gap"

@export var need: int = 5
@export var need_min: int = 3
@export var cards_per_step: int = 2
## 마지막 벤 뒤 이 시간(판 초)이 지나면 칼자국이 사라진다.
@export var keep_time: float = 4.0
## 같은 적에게 쌓이는 최소 간격 (판 초) — 한 번에 여러 번 닿는 타가 한꺼번에 채우지 않게.
@export var hit_gap: float = 0.1
## 터짐 피해 = 쌓인 피해 × (졸병 burst_frac · 정예·중장 commander_frac · 대장 boss_frac + burst_bonus).
@export var burst_frac: float = 0.6
@export var commander_frac: float = 0.45
@export var boss_frac: float = 0.25
@export var burst_bonus: float = 0.0
@export var boss_need_add: int = 2
@export var boss_gap: float = 3.0
## 기본 칼(근접 평타 1~3타)도 칼자국을 쌓는다 — 해룡참은 4초마다라 기술만으론 잘 안 찬다 ('한 놈을 계속 베기').
@export var count_melee: bool = true
## marks_skill(기본 해룡참) 한 번이 더 쌓는 칼자국 수 (패 '겹물결'이 1로).
@export var marks_skill: StringName = &"haeryong"
@export var extra_marks: int = 0
## 터질 때 spread_radius 안 가장 가까운 다른 적에게 칼자국 spread_marks개 (패 '넓은 물결'이 2로). 옮겨붙어 터진 것은 다시 안 옮김.
@export var spread_marks: int = 0
@export var spread_radius: float = 120.0
## 대장에서 터지면 무력화 막대를 필요 수 × break_per_mark × 막대 크기만큼 깎는다 (패 '칼물결'이 켬; BossBreak.chip이 우두머리 막대 배율·창·잠금을 그대로 적용).
@export var break_per_mark: float = 0.0
## 터짐 획 굵기 배율 (패 '날려 보냄'이 키움 — 길이는 그대로, 크기 ≤ 본체 1.1배).
@export var burst_size: float = 1.0
## 터질 때 화면 흔들림 (기본 0: 흔들림은 4번·반격만, 메인 12-14).
@export var burst_shake: float = 0.0
@export var look: BranchCutLook


## 이 적에게 필요한 칼자국 수.
func need_of(en: Enemy) -> int:
	var n := maxi(need - level() / maxi(cards_per_step, 1), need_min)
	return n + (boss_need_add if boss(en) else 0)


func frac_of(en: Enemy) -> float:
	var f := boss_frac if boss(en) else (commander_frac if commander(en) else burst_frac)
	return f + float(v(&"burst_bonus"))


## 지금 칼자국 수 (사라졌으면 0).
func count(en: Enemy) -> int:
	if en == null or not is_instance_valid(en):
		return 0
	if EnemyAttack.now_sec() - float(en.get_meta(LAST, -1000.0)) > float(v(&"keep_time")):
		return 0
	return int(en.get_meta(N, 0))


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	if not mine(ctx):
		return dmg
	var k := 1 + (int(v(&"extra_marks")) if ctx.skill.id == marks_skill else 0)
	return dmg + add(ctx.fx, en, dmg, k)


func on_melee(player: Player, en: Enemy, dmg: int) -> int:
	if not count_melee or not UpgradeFormsData.get_default().rules_on or player == null or player.has_meta(&"ally_hero"):
		return dmg
	return dmg + add(BranchCutLayer.fx_of(player), en, dmg)


## 탄이 직접 넣은 피해 (사방 검기 등): 쌓고, 터지면 바로 넣는다.
func on_projectile_hit(ctx: SkillContext, p: Projectile, en: Enemy) -> void:
	if not mine(ctx) or p == null or en == null or en.health == null or not en.health.is_alive():
		return
	var extra := add(ctx.fx, en, p.damage)
	if extra > 0:
		var prev := HeroRally.from
		HeroRally.from = ctx.player
		en.health.damage(extra)
		HeroRally.from = prev


## 칼자국 k개 (간격·막힘이면 그대로). 터지면 더할 피해, 아니면 0. spread = 옮겨붙은 칼자국 (간격 무시, 다시 안 옮김).
func add(fx: Node, en: Enemy, dmg: int, k: int = 1, spread: bool = false) -> int:
	if en == null or not is_instance_valid(en) or dmg <= 0 or k <= 0:
		return 0
	var now := EnemyAttack.now_sec()
	var last := float(en.get_meta(LAST, -1000.0))
	if last > now:  # 새 판: 시계가 처음부터
		last = -1000.0
	var gap := float(en.get_meta(GAP, -1000.0))
	if (not spread and gap <= now and now - gap < hit_gap) or float(en.get_meta(BLOCK, -1000.0)) > now:
		return 0
	var had := count(en)
	var n := had + k
	var sum := (int(en.get_meta(SUM, 0)) if had > 0 else 0) + dmg
	en.set_meta(LAST, now)
	if not spread:
		en.set_meta(GAP, now)
	var need_n := need_of(en)
	if n < need_n:
		en.set_meta(N, n)
		en.set_meta(SUM, sum)
		BranchCutLayer.note(fx, en, self, spread_delay() if spread else 0.0)
		return 0
	en.set_meta(N, 0)
	en.set_meta(SUM, 0)
	if boss(en):
		en.set_meta(BLOCK, now + boss_gap)
		var per := float(v(&"break_per_mark"))
		if per > 0.0 and en.poise:  # 대장 깎기: 쌓인 수만큼 무력화 막대 (창·잠금·격노 규칙은 BossBreak.chip이 지킨다)
			BossBreak.chip(en, per * need_n * en.poise.gauge_max)
	BranchCutLayer.burst(fx, en, self)
	if burst_shake > 0.0:
		Feedback.shake(burst_shake)
	if not spread:
		_spread(fx, en, sum)
	return maxi(roundi(sum * frac_of(en)), 1)


## 옮겨붙음: 가장 가까운 다른 적 하나에 칼자국 spread_marks개 (한 칸 피해 몫 = 쌓인 피해 / need).
func _spread(fx: Node, en: Enemy, sum: int) -> void:
	var k := int(v(&"spread_marks"))
	if k <= 0 or not en.is_inside_tree():
		return
	var best: Enemy = null
	var best_d := float(v(&"spread_radius"))
	for e in en.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := e as Enemy
		if o == null or o == en or not is_instance_valid(o) or o.health == null or not o.health.is_alive() or EnemyLeap.is_hidden(o):
			continue
		var d := o.global_position.distance_to(en.global_position)
		if d <= best_d:
			best = o
			best_d = d
	if best == null:
		return
	var extra := add(fx, best, maxi(sum / maxi(need_of(best), 1), 1) * k, k, true)
	if extra > 0 and best.health and best.health.is_alive():  # 옮겨붙어 다 차면 그 터짐 피해도 여기서 (부른 쪽은 처음 적 몫만 넣는다)
		var by_was := DealtBy.enter(null, DealtBy.CARD)
		best.health.damage(extra)
		DealtBy.leave(by_was)


## 옮겨붙은 칼자국을 그리기 시작할 때 (터짐 60% 지점).
func spread_delay() -> float:
	return look.burst_total() * look.erode_from if look else 0.0
