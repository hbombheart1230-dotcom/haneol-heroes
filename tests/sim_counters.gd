class_name SimCounters
extends RefCounted
## B6 재기 칸 (build/plan/b6_plan.md 1절): 시뮬이 틱마다 부르면 판 결과 사전에 더한다. 읽기만 한다 (게임 코드 그대로).
##   cc_t / cc_max   영웅이 적 제어에 잡혀 있던 시간 합·최장 연속 (묶임, 또는 제어 버팀 중 끌림·밀림이 진행 중)
##   nohit_max       우두머리 체력이 줄지 않은 가장 긴 구간 (멈춤 최장: 벽·방패·밀려남으로 아무것도 못 한 시간)
##   kill_gap_max    물결에서 처치와 처치 사이 가장 긴 시간 (성질이 판을 끄는지)
##   boss_cc_t / boss_cc_max  우두머리가 기절·그로기(무력화)로 서 있던 시간 합·최장 연속 (12-10 필살 피하기 그로기 재기)
##   max_melee       동시 근접 수 최대 — 게임 무리 부르기 상한 셈 (BossFrameCalls.melee_alive: 우두머리 포함, 대형 구성원 빼고)에서
##                   목책·깃발 같은 고정물(BossSim._fixture)만 뺀다 (부하가 아니다 — max_minions와 같은 규칙, 사임당 vs 사군 씨앗 11 목책 6)

var cc_t := 0.0
var cc_max := 0.0
var _cc_run := 0.0
var nohit_max := 0.0
var _nohit := 0.0
var _boss_hp := -1
var kill_gap_max := 0.0
var _kill_gap := 0.0
var _kills := -1
var _boss: Enemy
var boss_cc_t := 0.0
var boss_cc_max := 0.0
var _boss_cc_run := 0.0
var max_melee := 0
## 이 판에서 센 것 (부르지 않은 칸은 결과에 넣지 않는다: 우두머리 싸움엔 처치 사이, 물결엔 멈춤 최장이 없다).
var _saw_boss := false
var _saw_kills := false
var moves := BossMoveTally.new()  # 대장 기술별 예고·친 수·연속 (메인 12-14)
var _hero: Player  # tick_hero가 넘긴 영웅 (기술별 맞힘 land, 12-14)


## 영웅이 지금 적에게 제어당하는 중인지 (버팀 시간만 남은 것은 빼고, 실제로 묶이거나 끌리는 동안).
static func controlled(p: Player) -> bool:
	if p == null:
		return false
	return p.cc_guard.rooted() or p.cc_guard.pulling()  # 끌림·밀침은 CcGuard 칸 (영웅 공격 반동과 따로)


func tick_hero(p: Player, dt: float) -> void:
	_hero = p
	if controlled(p):
		cc_t += dt
		_cc_run += dt
		cc_max = maxf(cc_max, _cc_run)
	else:
		_cc_run = 0.0


## 우두머리 체력이 줄면 멈춤 시계를 0으로.
func tick_boss(boss: Enemy, dt: float) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	_saw_boss = true
	moves.tick(boss, _hero)
	var sp := boss.get_parent() as EnemySpawner
	if sp:
		max_melee = maxi(max_melee, melee_now(sp))
	if boss != _boss:  # 무리의 다음 우두머리로 바뀌면 그 체력부터 다시 (다른 우두머리 체력끼리 견주지 않게)
		_boss = boss
		_boss_hp = -1
	if boss.is_stunned():  # 기절·무력화(그로기·휘청) 모두 _stun_left
		boss_cc_t += dt
		_boss_cc_run += dt
		boss_cc_max = maxf(boss_cc_max, _boss_cc_run)
	else:
		_boss_cc_run = 0.0
	var hp := boss.health.current
	if _boss_hp < 0 or hp < _boss_hp:
		_nohit = 0.0
	else:
		_nohit += dt
		nohit_max = maxf(nohit_max, _nohit)
	_boss_hp = hp


## 게임 근접 셈(melee_alive)에서 고정물만 뺀 수.
static func melee_now(sp: EnemySpawner) -> int:
	var n := BossFrameCalls.melee_alive(sp)
	for x in sp.get_children():
		var en := x as Enemy
		if en and en.formation == null and not en.is_queued_for_deletion() and not en.has_meta(EnemyDeathPose.META) and BossSim._fixture(en.data):
			n -= 1
	return n


## 지금까지 처치 수가 늘면 처치 사이 시계를 0으로.
func tick_kills(kills: int, dt: float) -> void:
	_saw_kills = true
	if _kills < 0 or kills > _kills:
		_kill_gap = 0.0
	else:
		_kill_gap += dt
		kill_gap_max = maxf(kill_gap_max, _kill_gap)
	_kills = kills


func write(res: Dictionary) -> void:
	res["cc_t"] = snappedf(cc_t, 0.01)
	res["cc_max"] = snappedf(cc_max, 0.01)
	if _saw_boss:
		res["nohit_max"] = snappedf(nohit_max, 0.1)
		res["boss_cc_t"] = snappedf(boss_cc_t, 0.01)
		res["boss_cc_max"] = snappedf(boss_cc_max, 0.01)
		res["max_melee"] = max_melee
		res["moves"] = moves.moves
		var ml := moves.line("")
		if ml != "":
			print(ml)
	if _saw_kills:
		res["kill_gap_max"] = snappedf(kill_gap_max, 0.1)


## 지금부터 영웅이 맞은 피해를 res["damage"]에 더한다 (2026-12-24). 전엔 끝났을 때 모자란 체력을 적었다: 물결마다 10%씩 회복하는 판은
## (WaveBreath) 늘 0에 가깝고, 물결에서 깎인 채 시작한 대장전(BossSim.start_hp_ratio)은 그 몫까지 '대장전에서 받은 피해'로 부풀었다.
static func count_hurt(p: Player, res: Dictionary) -> Callable:
	res["hurts"] = 0
	res["hp"] = p.health.max
	var c := func(_e: Node, _k: HealthActionType.Enum, _a: int, _i: int, _m: float, applied: int) -> void:
		res["damage"] += applied
		res["hurts"] += 1 if applied > 0 else 0  # 맞은 횟수 (한 번 맞을 때 몫: hit_share)
	p.health.damaged.connect(c)
	return c


## 세기 끝. short = 끝났을 때 모자란 체력 (예전 damage).
static func end_hurt(p: Player, res: Dictionary, counter: Callable) -> void:
	p.health.damaged.disconnect(counter)
	res["short"] = p.health.max - p.health.current


## 적에게 한 번 맞을 때 깎이는 몫 (판마다 그 영웅 체력으로 나눔, 장치 피해는 뺌, 여러 판 합쳐서). 맞은 합은 판마다 크게 흔들려
## 피해가 두 배가 되어도 기준을 안 넘는 일이 있다 — 이 값은 덜 흔들려 그 구멍을 막는다.
static func hit_share(rs: Array) -> float:
	var sum := 0.0
	var n := 0
	for r: Dictionary in rs:
		sum += float(int(r["damage"]) - int(r.get("hz_taken", 0))) / float(r["hp"])
		n += int(r["hurts"]) - int(r.get("hz_ticks", 0))
	return sum / maxf(n, 1)
