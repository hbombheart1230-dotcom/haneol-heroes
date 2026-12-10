class_name UnframedBoss
extends RefCounted
## 시험용: 보스 틀(BossFeelData.frame)을 뗀 우두머리 데이터 사본. 와키자카는 보스 틀을 쓰지만(12-09), 공용 규칙
## (35초 큰 박자·3초 무력화·잠금·광폭 채우기 등) 시험은 틀 없는 우두머리로 본다.


static func of(d: EnemyData) -> EnemyData:
	if d == null or d.boss_feel == null or d.boss_feel.frame == null:
		return d
	var c := d.duplicate() as EnemyData
	c.boss_feel = d.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = null
	return c


## 우두머리 예고 바닥 (시험 규칙): 틀 없는 우두머리는 모든 예고 0.8초 이상 (지금 그대로). 보스 틀 우두머리는 두 박자 —
## 큰 수(큰 한 방 BigHit.is_big)만 0.8초 이상, 빠른 작은 수는 0.45초 이상 (12-09 적장 위협 2번).
## 맞서는 장수(BossDuelData)의 내닫아 들어오기(duel_dash, 짧은 붉은 줄)는 0.3초 이상 (12-10 맞서는 와키자카).
static func min_windup(d: EnemyData, a: EnemyAttackData) -> float:
	var framed := d != null and d.boss_feel != null and d.boss_feel.frame != null
	if framed and d.boss_feel.duel != null and a.resource_name == "duel_dash":
		return 0.3
	return 0.8 if not framed or BigHit.is_big(a) else 0.45


## 싸움 리듬 '막힘' 한도 (시험 규칙): 보스 틀 우두머리는 광폭 무적(frenzy_invuln초, 부하를 피하며 시간 버는 순간 — 공격 없음이 설계)만큼 더.
## 기준 변경: 메인 12-10 (보스 틀 사용자 승인 12-09·12-10, 광폭 = 피하면서 잡몹 잡고 시간 벌기).
static func stall_limit(d: EnemyData, base: float) -> float:
	var f := d.boss_feel.frame if d and d.boss_feel else null
	return base + (f.frenzy_invuln if f else 0.0)


## 보스가 이기고 끝났을 때 단계 번호 (보통): 우두머리 데이터의 단계 수 (틀 우두머리 와키자카는 50% 하나, 다른 보스는 66·33% 둘).
static func final_phase(d: EnemyData) -> int:
	return d.phases.size() if d else 0
