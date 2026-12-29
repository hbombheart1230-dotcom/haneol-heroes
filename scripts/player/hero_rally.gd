class_name HeroRally
extends RefCounted
## 되찾기 상태 (RallyData, 광개토 G안 12-13): 맞은 피해 일부를 옅은 몫(pool)으로 들고 있다가, 영웅이 적을 때리면 체력으로 돌려준다.
## 순수 로직 — Player가 들고, PlayerHurt.take가 on_hurt, EnemyDamage가 on_enemy_damaged, Player.compute_velocity가 tick을 부른다.
## data는 늘 부르는 쪽이 넘긴다 (시험 스위치가 판 시작에 HeroData.rally를 끄고 켤 수 있게).

## 되찾을 수 있는 체력 (소수 — 띠 그림은 이 값).
var pool: float = 0.0
## 되찾을 수 있는 남은 시간(초). 0이 되면 pool이 사라지기 시작한다.
var left: float = 0.0
var _fade_rate: float = 0.0
## 정수로 못 돌려준 끝수 (다음 때림에 더함).
var _carry: float = 0.0

## 지금 적에게 들어가는 피해를 준 영웅 (MeleeStrike·SkillContext.hit·DashDirection이 피해 직전에 넣고 바로 비운다).
## 비어 있으면 영웅이 준 피해가 아님 (함정·장판·적끼리·날린 졸병 등) → 되찾지 않는다.
## 투사체(RangedShot·Projectile)·지속 장판 피해는 표시하지 않는다: 되찾기는 근접 전용 광개토만 쓰므로 (원거리 영웅에 붙이면 그 길도 표시할 것).
static var from: Player = null


func reset() -> void:
	pool = 0.0
	left = 0.0
	_fade_rate = 0.0
	_carry = 0.0


## 늦은 회피 봐주기 (LateDodge): 맞기 전 상태를 적어 두고 되돌린다.
func snap() -> Array:
	return [pool, left, _fade_rate, _carry]


func restore(s: Array) -> void:
	pool = s[0]
	left = s[1]
	_fade_rate = s[2]
	_carry = s[3]


func active() -> bool:
	return pool > 0.0


## 맞음: amount 중 ratio를 남긴다 (missing = 지금 비어 있는 체력, 그보다 많이 남기지 않는다).
func on_hurt(d: RallyData, amount: int, missing: int, cause: StringName = &"") -> void:
	if d == null or amount <= 0 or d.skip_causes.has(cause):
		return
	pool = minf(pool + amount * d.ratio, float(maxi(missing, 0)))  # 앞 몫까지 합쳐 비어 있는 체력 안
	left = d.window
	_fade_rate = 0.0


## 때림: 준 피해 dealt에서 되찾을 체력 (정수, pool에서 뺀다). boss = 우두머리급을 때림.
func on_dealt(d: RallyData, dealt: int, boss: bool = false) -> int:
	if d == null or dealt <= 0 or pool <= 0.0 or left <= 0.0:
		return 0
	var gain := minf(pool, dealt * d.per_hit * (d.boss_mult if boss else 1.0))
	pool -= gain
	_carry += gain
	var whole := floori(_carry + 0.0001)
	_carry -= whole
	if pool <= 0.0001:
		pool = 0.0
	return whole


func tick(d: RallyData, delta: float) -> void:
	if pool <= 0.0:
		return
	if d == null:
		reset()
		return
	if left > 0.0:
		left = maxf(left - delta, 0.0)
		if left <= 0.0:
			_fade_rate = pool / maxf(d.fade, 0.01)
		return
	pool = maxf(pool - _fade_rate * delta, 0.0)
	if pool <= 0.0:
		reset()


## 적이 피해를 받은 순간 (EnemyDamage.on_damaged): 그 피해를 준 영웅(from)이 되찾기를 쥐고 있으면 체력을 돌려준다.
static func on_enemy_damaged(e: Enemy, applied: int) -> void:
	if applied <= 0:
		return
	var p := MetaRef.valid(from) as Player
	if p == null or p.hero == null or p.hero.rally == null or p.health == null or p.is_dead() or not p.rally.active():
		return
	var boss := CritterSwat.is_boss_tier(e)  # 우두머리·중간 우두머리 (boss_feel)
	var n := p.rally.on_dealt(p.hero.rally, applied, boss)
	n = mini(n, p.health.max - p.health.current)
	if n > 0:
		p.health.heal(n)
