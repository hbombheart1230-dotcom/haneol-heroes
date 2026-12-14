class_name BranchRuleCut
extends BranchRule
## 칼 갈래 규칙 · 칼자국 (사용자 12-14 '다'): 칼 기술(해룡참·울돌목)에 맞을 때마다 그 적에게 칼자국이 하나 쌓이고,
## need개가 되면 터져 쌓인 피해의 burst_frac만큼 한 번 더 들어간다. 한 놈을 계속 베는 손이 보상받는다 (대장 잡이).
## 대장 시간을 너무 줄이지 않게: 대장은 boss_frac·boss_need_add·터진 뒤 boss_gap초 쌓임 없음, 정예·중장은 commander_frac.
## 그림은 BranchCutLayer (붓 칼획, 은빛·먹 — 빨강·금 안 씀). 세기: 단계 cards_per_step마다 필요 수 −1 (need_min까지).

const N := &"cut_n"
const SUM := &"cut_sum"
const LAST := &"cut_last"
const BLOCK := &"cut_block"

@export var need: int = 5
@export var need_min: int = 3
@export var cards_per_step: int = 2
## 마지막 벤 뒤 이 시간(판 초)이 지나면 칼자국이 사라진다.
@export var keep_time: float = 4.0
## 같은 적에게 쌓이는 최소 간격 (판 초) — 한 번에 여러 번 닿는 타가 한꺼번에 채우지 않게.
@export var hit_gap: float = 0.1
## 터짐 피해 = 쌓인 피해 × (졸병 burst_frac · 정예·중장 commander_frac · 대장 boss_frac).
@export var burst_frac: float = 0.6
@export var commander_frac: float = 0.45
@export var boss_frac: float = 0.25
@export var boss_need_add: int = 2
@export var boss_gap: float = 3.0
## 기본 칼(근접 평타 1~3타)도 칼자국을 쌓는다 — 해룡참은 4초마다라 기술만으론 잘 안 찬다 ('한 놈을 계속 베기').
@export var count_melee: bool = true
## 터질 때 화면 흔들림.
@export var burst_shake: float = 0.12
@export_group("그림 (붓 그림만, 빨강·금 없음)")
@export var stroke_tex: Texture2D
@export var burst_tex: Texture2D
@export var splat_tex: Texture2D
@export var color: Color = Color(0.86, 0.88, 0.94, 0.95)
@export var shade: Color = Color(0.06, 0.06, 0.09, 0.8)
## 칼자국 한 획 크기 (px)·간격·머리 위 높이 (몸 반경 배수).
@export var stroke_size: Vector2 = Vector2(22, 8)
@export var stroke_gap: float = 10.0
@export var row_rise: float = 3.1
## 터짐: 두 획이 차례로 (second_delay초 뒤), 크기 = 몸 반경 × burst_scale, burst_life초 동안 흐려진다.
@export var burst_scale: float = 2.1
## 터짐 자리 = 몸 가운데에서 몸 반경 × burst_rise 위 (몸·숫자를 덜 가리게, Codex 12-14), 터짐 획 알파 배율, 먹 외곽 배율.
@export var burst_rise: float = 1.4
@export var burst_alpha: float = 0.72
@export var shade_pad: float = 1.03
@export var burst_life: float = 0.32
## 칼자국 줄을 그리는 적 상한 (붐비는 싸움의 그리기 비용, 넘으면 쌓이기는 하되 안 그림).
@export var max_drawn: int = 10
@export var second_delay: float = 0.06


## 이 적에게 필요한 칼자국 수.
func need_of(en: Enemy) -> int:
	var n := maxi(need - level() / maxi(cards_per_step, 1), need_min)
	return n + (boss_need_add if boss(en) else 0)


func frac_of(en: Enemy) -> float:
	return boss_frac if boss(en) else (commander_frac if commander(en) else burst_frac)


## 지금 칼자국 수 (사라졌으면 0).
func count(en: Enemy) -> int:
	if en == null or not is_instance_valid(en):
		return 0
	if EnemyAttack.now_sec() - float(en.get_meta(LAST, -1000.0)) > keep_time:
		return 0
	return int(en.get_meta(N, 0))


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	if not mine(ctx):
		return dmg
	return dmg + add(ctx.fx, en, dmg)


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


## 칼자국 하나 (간격·막힘이면 그대로). 터지면 더할 피해, 아니면 0.
func add(fx: Node, en: Enemy, dmg: int) -> int:
	if en == null or not is_instance_valid(en) or dmg <= 0:
		return 0
	var now := EnemyAttack.now_sec()
	var last := float(en.get_meta(LAST, -1000.0))
	if last > now:  # 새 판: 시계가 처음부터
		last = -1000.0
	if now - last < hit_gap or float(en.get_meta(BLOCK, -1000.0)) > now:
		return 0
	var n := count(en) + 1
	var sum := (int(en.get_meta(SUM, 0)) if n > 1 else 0) + dmg
	en.set_meta(LAST, now)
	if n < need_of(en):
		en.set_meta(N, n)
		en.set_meta(SUM, sum)
		BranchCutLayer.note(fx, en, self)
		return 0
	en.set_meta(N, 0)
	en.set_meta(SUM, 0)
	if boss(en):
		en.set_meta(BLOCK, now + boss_gap)
	BranchCutLayer.burst(fx, en, self)
	if burst_shake > 0.0:
		Feedback.shake(burst_shake)
	return maxi(roundi(sum * frac_of(en)), 1)
