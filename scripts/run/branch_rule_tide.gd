class_name BranchRuleTide
extends BranchRule
## 물결 갈래 규칙 · 물살 (사용자 12-14 '다'): 물결 기술(파도격·칼바람)에 맞은 졸병이 맞은 방향으로 미끄러지고,
## 미끄러지는 길의 다른 적을 치며(부딪힘) 전장 끝에 닿으면 박혀 잠깐 비틀거린다. 미끄러짐·부딪힘·벽은 기존 EnemyFling(날림)을
## 물살 데이터(fling: 뜨지 않음·짧게·흰 거품 자취)로 그대로 쓴다. 지휘관(정예·중장·대장)은 밀리지 않는다 (예고 읽기 보호).
## 세기: 단계마다 미끄러지는 거리 +dist_per_card (dist_max_mult까지), 패 꼬임(RuleTwist)은 거리 dist_mult·연쇄·비틀거림·동시 수.
## 동작만 — 그림(자취·거품)은 fling(EnemyFlingData)에 있다.

const KEY := &"tide_until"

## 미끄러짐 곡선·길의 적·벽·자취 (EnemyFlingData, 비면 졸병 날림 기본값).
@export var fling: EnemyFlingData
@export var dist_mult: float = 1.0
@export var dist_per_card: float = 0.15
@export var dist_max_mult: float = 1.6
## 같은 적은 이 시간(판 초) 안에 다시 밀리지 않는다 (칼바람 잔 칼이 계속 밀지 않게).
@export var cooldown: float = 1.2
## 한꺼번에 미끄러지는 적 상한 (그리기·길 치기 비용, 패 '넓은 바람'이 +2).
@export var max_live: int = 4
## 미끄러지는 적에 부딪힌 졸병이 이 배율만큼 짧게 한 번 밀린다 (0 = 없음, 패 '연파'). 연쇄로 밀린 적은 다시 안 번진다.
@export var chain_mult: float = 0.0
## 미끄러지는 적에 부딪힌 졸병 비틀거림 (초, 0 = 없음, 패 '빠른 충전').
@export var bump_stun: float = 0.0
## 이만큼 미만 피해 명중은 밀지 않는다.
@export var min_damage: int = 1
## 대장·중장 정예가 이 규칙의 기술에 맞는 몫 배 (밀리지 않는 대신 변형 '물살'은 떼 몫으로 센 변형이라 대장 몫을 낮춘다, 1 = 같게).
@export var commander_k: float = 1.0
## 졸병이 이 규칙의 기술에 맞는 몫 배 (1 = 같게).
@export var crowd_k: float = 1.0

## 지금 미끄러지는 적들이 멈출 판 시각.
static var _ends: Array[float] = []


static func clear_live() -> void:
	_ends.clear()


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	if not mine(ctx):
		return dmg
	var k := commander_k if boss(en) or commander(en) else crowd_k
	return maxi(roundi(dmg * k), 1) if k != 1.0 else dmg


## 피해가 들어간 뒤 (살아남은 적만 — 죽은 몸은 처치 날림 몫). 밀었으면 이 기술의 날림 주사위는 쉰다 (한 기술 한 날림).
func on_hit(ctx: SkillContext, en: Enemy, dmg: int) -> void:
	if mine(ctx) and not ctx.has_meta(PadoSkill.HOLD_PUSH) and push(ctx, en, dmg):  # 파도격은 마지막 벰에만 민다 (먼저 밀려나면 남은 벰이 헛친다)
		ctx.set_meta(EnemyFling.META_CAST, true)


## 탄 피해는 이미 들어갔다 (Projectile → SkillContext.on_projectile_hit).
func on_projectile_hit(ctx: SkillContext, p: Projectile, en: Enemy) -> void:
	if mine(ctx) and p and not ctx.has_meta(PadoSkill.HOLD_PUSH) and push(ctx, en, p.damage):
		ctx.set_meta(EnemyFling.META_CAST, true)


## 밀 수 있는 적인지: 살아 있는 졸병, 날아가는 중 아님.
func can_push(en: Enemy) -> bool:
	if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive():
		return false
	if boss(en) or commander(en) or en.launch == null or en.launch.active() or EnemyLeap.is_hidden(en) or not StrongestFoe.in_view(en):  # 화면 안만 민다
		return false
	return true


## 이번 명중으로 밀었으면 true.
func push(ctx: SkillContext, en: Enemy, dmg: int) -> bool:
	if dmg < min_damage:
		return false
	var m := float(v(&"dist_mult")) * minf(1.0 + dist_per_card * level(), dist_max_mult)
	return slide(en, ctx.from_pos(), dmg, ctx.player, m, false)


## en을 from에서 바깥으로 미끄러뜨린다 (간격·동시 상한 지킴). chained = 연쇄로 밀린 것 (다시 안 번짐).
func slide(en: Enemy, from: Vector2, dmg: int, p: Player, m: float, chained: bool) -> bool:
	if not can_push(en):  # 피해 뒤에 부르므로 죽은 적은 여기서 빠진다 (처치 날림 몫)
		return false
	var now := EnemyAttack.now_sec()
	if float(en.get_meta(KEY, -1000.0)) > now:
		return false
	_ends = _ends.filter(func(t: float) -> bool: return t > now and t < now + 30.0)  # 새 판이면 시계가 처음부터 (옛 끝 시각은 버림)
	if _ends.size() >= int(v(&"max_live")):
		return false
	var d := fling if fling else EnemyFlingData.get_default()
	if not EnemyFling.blast(en, from, dmg, p, m, d):
		return false
	en.set_meta(KEY, now + cooldown)
	_ends.append(now + d.fling_hold + d.fling_time)
	if EnemyFling.last and (float(v(&"bump_stun")) > 0.0 or (not chained and float(v(&"chain_mult")) > 0.0)):
		EnemyFling.last.on_bump = _bump.bind(dmg, p, chained)
	return true


## 미끄러지는 적에 부딪힌 적 o: 비틀거림(bump_stun, 패 '빠른 충전')·짧게 밀림 한 번(chain_mult, 패 '연파'). 졸병만.
func _bump(o: Enemy, dir: Vector2, dmg: int, p: Player, chained: bool) -> void:
	if o == null or not is_instance_valid(o) or o.health == null \
			or not o.health.is_alive() or boss(o) or commander(o):
		return
	var s := float(v(&"bump_stun"))
	if s > 0.0:
		o.stun(s)
	var c := float(v(&"chain_mult"))
	if c > 0.0 and not chained:
		slide(o, o.global_position - dir * 10.0, dmg, p, c, true)
