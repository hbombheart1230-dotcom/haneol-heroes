class_name CcResist
extends RefCounted
## 무력화 줄어듦 (사용자 2026-12-01 업계 기준, WoW·PoE·디아블로 3 정예식): 같은 적에게 기절·붙잡기가
## EnemyAIData.cc_dr_reset초 안에 거듭 걸리면 배수가 cc_dr_step씩 곱해져 짧아지고, 그만큼 쉬면 처음으로.
## 우두머리·중간 우두머리·정예만 (잡몹은 그대로). 순수 로직, 적마다 하나 (Enemy 메타에 둔다).

const META := &"cc_resist"

## 지금까지 이어 걸린 수 (0 = 처음).
var chain: int = 0
## 마지막으로 걸린 시각 (EnemyAttack.now_sec).
var last_at: float = -INF


static func applies(e: Enemy) -> bool:
	return e != null and e.data != null and (e.data.is_boss or e.data.is_elite or e.data.boss_feel != null)


static func of(e: Enemy) -> CcResist:
	if e.has_meta(META):  # get_meta(이름, null)은 없을 때 오류를 찍는다
		return e.get_meta(META) as CcResist
	var r := CcResist.new()
	e.set_meta(META, r)
	return r


## 이번에 걸리는 배수 (1, step, step², …)를 돌려주고 기록한다.
func take(now: float, ai: EnemyAIData) -> float:
	if now - last_at > ai.cc_dr_reset:
		chain = 0
	var k := pow(ai.cc_dr_step, chain)
	chain += 1
	last_at = now
	return k
