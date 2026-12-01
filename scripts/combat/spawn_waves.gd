class_name SpawnWaves
extends RefCounted
## 물결 모드 등장 (무대 데이터 StageTheme.waves, WaveRunner): 물결 알림·깬 뒤 숨 고르기·회복, 다음 등장 뽑기
## (대형 묶음·중간 우두머리 무리·잡몹), 예고 뒤 등장 (SpawnWarning, 보스 부하·대형도 이 길).
## 상태(waves·_warnings·_announced)는 EnemySpawner에. enemy_spawner.gd에서 나눔 (400줄, 동작 같음).


static func tick(sp: EnemySpawner, delta: float) -> void:
	var t0 := PerfMark.t()
	_tick(sp, delta)
	PerfMark.end("SpawnWaves.tick", t0)


static func _tick(sp: EnemySpawner, delta: float) -> void:
	var waves := sp.waves
	var hold := sp.hold_check.is_valid() and bool(sp.hold_check.call())
	if waves.phase == WaveRunner.Phase.GAP and not hold:
		var nxt := waves.index + 1
		if nxt != sp._announced and nxt < waves.data.waves.size():
			sp._announced = nxt
			var ta := PerfMark.t()
			sp.wave_announce.emit(nxt, WaveTrack.kinds(waves.data)[nxt] == WaveTrack.Kind.ELITE)
			PerfMark.end("wave_announce.emit", ta)
	match waves.tick(delta, sp.alive_count() + sp._warnings + (1 if sp.finale_playing() else 0), hold):
		WaveRunner.Event.CLEARED:
			var healed := WaveBreath.on_cleared(waves, sp.target.get("health") as Health if sp.target else null)
			if healed > 0:
				sp.wave_healed.emit(healed)
			var tb := PerfMark.t()
			sp.breather.emit(true)
			PerfMark.end("breather.emit", tb)
		WaveRunner.Event.BOSS:
			sp.spawn_boss()
	while true:
		var r := waves.next_spawn(sp.alive_count() + sp._warnings, sp.max_alive)
		if r.is_empty():
			break
		if r[0] is FormationData:  # 대형 한 묶음 (WaveData.formations)
			var tf := PerfMark.t()
			sp.formation_counts["wave" if FormationSpawn.spawn(sp, r[0]) else "dropped"] += 1
			PerfMark.end("FormationSpawn.spawn", tf)
			continue
		var d: EnemyData = r[0]
		var group := waves.elite_group() if d == null else []
		for gi in group.size():  # 중간 우두머리 무리: 한꺼번에 (각자 다른 자리), 만드는 순간은 group_spread씩 나눠 한 프레임에 몰리지 않게
			warn(sp, group[gi], sp.near_point(sp.target.global_position, waves.data.spawn_min, waves.data.spawn_max), true, gi * sp.group_spread)
		if group.is_empty():
			warn(sp, d if d else sp.elite_data, sp.near_point(sp.target.global_position, waves.data.spawn_min, waves.data.spawn_max),
				d == null)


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
