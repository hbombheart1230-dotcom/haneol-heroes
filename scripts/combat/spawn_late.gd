class_name SpawnLate
extends RefCounted
## 중간 우두머리 무리의 늦게 오는 쪽 (WaveData.elite_late, 부르는 쪽): 먼저 온 무리의 남은 체력 합이 문턱(elite_late_hp) 이하가
## 되거나 다 쓰러지면 예고 뒤 나온다. 기다리는 동안 물결이 끝나지 않게 SpawnWaves가 그 수를 산 적에 더한다.
## 상태는 EnemySpawner._late·_late_hp (enemy_spawner.gd 줄 수).


## 무리가 나올 때: 이번 물결의 늦은 쪽을 걸어 둔다.
static func arm(sp: EnemySpawner, waves: WaveRunner) -> void:
	if waves.index < 0 or waves.index >= waves.data.waves.size():
		return
	var w: WaveData = waves.data.waves[waves.index]
	sp._late = w.elite_late.duplicate()
	sp._late_hp = w.elite_late_hp


static func tick(sp: EnemySpawner) -> void:
	if sp._late.is_empty() or not sp.waves or sp._warnings > 0:  # 무리 예고가 다 서기 전엔 재지 않는다
		return
	if ratio(sp) > sp._late_hp:
		return
	var list := sp._late
	sp._late = []
	for i in list.size():
		SpawnWaves.warn(sp, list[i], sp.near_point(sp.target.global_position, sp.waves.data.spawn_min, sp.waves.data.spawn_max),
			true, i * sp.group_spread)


## 지금 물결에서 나온 정예들의 남은 체력 합 ÷ 최대 체력 합 (하나도 없으면 0 = 다 쓰러짐).
static func ratio(sp: EnemySpawner) -> float:
	var cur := 0
	var top := 0
	var wave := sp.waves.index + 1
	for c in sp.get_children():
		var e := c as Enemy
		if e == null or not is_instance_valid(e) or e.data == null or not e.data.is_elite or e.wave_number != wave:
			continue
		if e.health.is_dead():
			continue
		cur += e.health.current
		top += e.health.max
	return float(cur) / top if top > 0 else 0.0
