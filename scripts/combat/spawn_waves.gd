class_name SpawnWaves
extends RefCounted
## 물결 모드 등장 (무대 데이터 StageTheme.waves, WaveRunner): 물결 알림·깬 뒤 숨 고르기·회복, 다음 등장 뽑기
## (대형 묶음·중간 우두머리 무리·잡몹), 예고 뒤 등장 (SpawnWarning, 보스 부하·대형도 이 길).
## 상태(waves·_warnings·_announced)는 EnemySpawner에. enemy_spawner.gd에서 나눔 (400줄, 동작 같음).


static func tick(sp: EnemySpawner, delta: float) -> void:
	var waves := sp.waves
	var hold := sp.hold_check.is_valid() and bool(sp.hold_check.call())
	if waves.phase == WaveRunner.Phase.GAP and not hold:
		var nxt := waves.index + 1
		if nxt != sp._announced and nxt < waves.data.waves.size():
			sp._announced = nxt
			sp.wave_announce.emit(nxt, WaveTrack.kinds(waves.data)[nxt] == WaveTrack.Kind.ELITE)
	StageGuests.tick(sp)  # 어려움·지옥 객귀 정예 (그 물결이 돌 때 한 번)
	var more := 1 if sp.finale_playing() or sp.split_wait else 0
	sp.split_wait = false
	match waves.tick(delta, sp.alive_count() + sp._warnings + more, hold):
		WaveRunner.Event.CLEARED:
			var healed := WaveBreath.on_cleared(waves, MetaRef.valid(sp.target.get("health") if is_instance_valid(sp.target) else null) as Health)
			if healed > 0:
				sp.wave_healed.emit(healed)
			sp.breather.emit(true)
		WaveRunner.Event.BOSS:
			sp.spawn_boss()
	while true:
		var r := waves.next_spawn(sp.alive_count() + sp._warnings, sp.max_alive)
		if r.is_empty():
			break
		if r[0] is FormationData:  # 대형 한 묶음 (WaveData.formations)
			sp.formation_counts["wave" if FormationSpawn.spawn(sp, r[0]) else "dropped"] += 1
			continue
		var d: EnemyData = r[0]
		var group := StageGuests.group(sp, waves.elite_group()) if d == null else []  # 지옥 객귀 중간이 한 자리를 바꿔 낌
		var w: WaveData = waves.data.waves[waves.index]
		var center := sp.target.global_position
		var spots := MidEntrance.places(sp, center, group)  # 막이 앞·몰이 옆·쏘기 뒤 (12-25)
		for gi in group.size():  # 중간 우두머리 무리: 한꺼번에 (각자 다른 자리), 만드는 순간은 group_spread씩 나눠 한 프레임에 몰리지 않게
			var at := spots[gi] if spots[gi] != Vector2.INF else sp.near_point(center, waves.data.spawn_min, waves.data.spawn_max)
			if w.first_rise:  # 솟아오름 (SpawnEntry), 한 프레임에 몰리지 않게 group_spread씩 나눠서
				SpawnEntry.rise_later(sp, group[gi], at, true, w, gi * sp.group_spread)
			else:
				warn(sp, group[gi], at, true, gi * sp.group_spread)
		if group.is_empty():
			var dd := d if d else sp.elite_data
			if w.first_rise and (d == null or waves.in_first_group()):  # 첫 무리·정예: 먹 번짐에서 솟아오름
				SpawnEntry.rise(sp, dd, sp.near_point(center, waves.data.spawn_min, waves.data.spawn_max), d == null, w)
			elif w.rest_walk_in and d != null:  # 이어 나오는 잡몹: 화면 밖에서 걸어 들어옴 (예고 박자 없이 바로)
				walk_in(sp, w, d)
			else:
				warn(sp, dd, sp.near_point(center, waves.data.spawn_min, waves.data.spawn_max), d == null)
			if d:
				WavePartner.follow(sp, w, d)  # 어려움·지옥: 이 물결의 적장 뒤에 둘째 적장


## 화면 밖에서 걸어 들어온다 (이어 나오는 잡몹·둘째 적장).
static func walk_in(sp: EnemySpawner, w: WaveData, d: EnemyData) -> void:
	var ws := sp.waves.data
	var center := sp.target.global_position
	var at := SpawnEntry.walk_in_point(sp, center, w, ws, d)
	if at == Vector2.INF:  # 화면 밖 자리가 없음 (벽에 붙은 영웅): 예전처럼 예고 뒤 등장
		warn(sp, d, sp.near_point(center, ws.spawn_min, ws.spawn_max), false)
	else:
		sp.spawn_at(sp.data_scaler.call(d) if sp.data_scaler.is_valid() else d, at)


## 예고 뒤 등장 (물결·보스 부하·대형). 예고 중에도 화면 최대에 센다. extra: 예고를 이만큼(초) 더 길게 (group_spread).
static func warn(sp: EnemySpawner, d: EnemyData, at: Vector2, elite: bool = false, extra: float = 0.0, configure: Callable = Callable()) -> void:
	if d == null:
		return
	var w := SpawnWarning.new()
	w.time = (sp.waves.data.warn_time if sp.waves else 0.6) + maxf(extra, 0.0)
	w.position = at - sp.global_position
	sp._warnings += 1
	w.done = func() -> void:
		sp._warnings = maxi(sp._warnings - 1, 0)
		if not sp.active:
			return
		var dd: EnemyData = sp.data_scaler.call(d) if sp.data_scaler.is_valid() else d
		if elite:
			sp.spawn_elite(at, null if d == sp.elite_data else (sp.elite_scaler.call(d) if sp.elite_scaler.is_valid() else dd))
		else:
			sp.spawn_at(dd, at, configure)
	var front := 0  # 바닥 예고: 무대 바닥(z 0) 위, 적 몸 아래 = 앞쪽 자식 (예고끼리는 만든 순서)
	while front < sp.get_child_count() and sp.get_child(front) is SpawnWarning:
		front += 1
	sp.add_child(w)
	sp.move_child(w, front)
