class_name BossLiveCap
extends RefCounted
## 우두머리전 살아 있는 적 상한 (BossFeelData.live_cap, 메인 결정 2026-12-02): 전장 우두머리가 살아 있는 동안
## 장면의 적(우두머리·깃발 빼고) + 나타나는 중인 자리가 상한에 닿으면 새 등장을 버린다. 모든 등장이 지나는
## EnemySpawner.spawn_at과 예고(SpawnWaves.warn)에서 본다 — 부르는 쪽(부하·광폭 부르기·광폭 정예·대형)을 따로 고치지 않는다.


## 지금 상한에 닿았는지. 우두머리가 없거나 죽었거나 상한이 0이면 false.
static func full(sp: EnemySpawner) -> bool:
	var boss := sp.live_cap_boss
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead():
		return false
	var cap := boss.data.boss_feel.live_cap if boss.data and boss.data.boss_feel else 0
	return cap > 0 and count(sp, boss) + sp._warnings >= cap


## 우두머리·깃발(움직이지 않는 기운 적)을 뺀 살아 있는 적 수 (시험 BossSim의 max_minions와 같은 셈).
static func count(sp: EnemySpawner, boss: Enemy) -> int:
	var n := 0
	for c in sp.get_children():
		if c is Enemy and c != boss and not c.is_queued_for_deletion() and not EnemyDeathPose.of(c):
			var e := c as Enemy
			if e.data and e.data.aura and e.data.move_speed <= 0.0:
				continue
			n += 1
	return n
