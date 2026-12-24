extends GdUnitTestSuite
## 열두 전장 × 세 난이도의 물결 자료 훑기 (12-24): 빈 물결·빈 칸·부를 수 없는 적·끝나지 않는 물결이 없나,
## 구역마다 물결이 있고 대장 자리가 걸을 곳 안·장애물 밖인가. 물결은 진짜 진행기(WaveRunner)로 끝까지 돌려 본다.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func test_every_wave_has_whole_entries() -> void:
	var bad := PackedStringArray()
	for id in STAGES:
		var st := _stage(id)
		for i in st.waves.waves.size():
			var w: WaveData = st.waves.waves[i]
			var at := "%s 물결 %d" % [id, i + 1]
			if w.enemies.is_empty() and w.formations.is_empty() and not w.elite_last:
				bad.append(at + ": 빈 물결")
			if w.enemies.has(null) or w.elite_group.has(null) or w.formations.has(null) or w.smarts_formations.has(null):
				bad.append(at + ": 빈 칸")
			if not w.elite_group.is_empty() and not w.elite_last:
				bad.append(at + ": 중장 무리가 있는데 정예 차례가 꺼져 안 나옴")
			for f in w.formations + w.smarts_formations:
				if f and (f.member == null or f.count <= 0):
					bad.append(at + ": 대형에 구성원 없음")
			for d in w.enemies + w.elite_group:
				if d and (d.max_hp <= 0 or (d.move_speed <= 0.0 and d.lifetime <= 0.0)):
					bad.append("%s: %s 움직이지 않는 적" % [at, d.id])
	assert_str("\n".join(bad)).is_empty()


## 나온 적이 셋씩 쓰러진다고 치고 끝까지: 모든 적이 나오고 물결마다 끝나 대장까지 간다.
func test_waves_run_out_on_every_difficulty() -> void:
	var bad := PackedStringArray()
	for id in STAGES:
		var st := _stage(id)
		for smart in [0, 1, 2, 3, 4]:
			var want := 0
			for w: WaveData in st.waves.waves:
				want += WaveSwarm.expand(w.enemies, st.waves.melee_count_mult if w.swarm else 1.0).size() + w.formations_at(smart).size() + (1 if w.elite_last else 0)
			var r := WaveRunner.new(st.waves, 0.0)
			r.smarts = smart
			var alive := 0
			var got := 0
			var boss := false
			for t in 40000:
				if r.tick(0.05, alive, false) == WaveRunner.Event.BOSS:
					boss = true
					break
				while true:
					var x := r.next_spawn(alive, st.waves.max_alive)
					if x.is_empty():
						break
					got += 1
					alive += (x[0] as FormationData).count if x[0] is FormationData else (st.waves.waves[r.index].elite_group.size() if x[0] == null else 1)
				if t % 6 == 0:
					alive = maxi(alive - 3, 0)
			if not boss or got != want:
				bad.append("%s 똑똑함 %d: 대장 %s, 나온 차례 %d / %d (물결 %d)" % [id, smart, boss, got, want, r.index + 1])
	assert_str("\n".join(bad)).is_empty()


func test_zones_cover_the_waves_and_the_boss_place_is_open() -> void:
	var bad := PackedStringArray()
	for id in STAGES:
		var st := _stage(id)
		var n := 0
		for i in st.zones.size():
			var z: ZoneData = st.zones[i]
			var last := i == st.zones.size() - 1
			n += z.waves
			if z.waves <= 0 and not last:
				bad.append("%s 구역 %d: 물결 없음" % [id, i + 1])
			var area := z.walk_area if z.walk_area.size() >= 3 else st.walk_area
			if i > 0 and not WalkArea.contains(area, z.entry):
				bad.append("%s 구역 %d: 내려앉는 자리가 걸을 곳 밖 %s" % [id, i + 1, z.entry])
			if last:
				if not z.has_boss_at:
					bad.append(id + ": 대장 자리 없음")
				var at := WalkArea.clamp_point(area, z.boss_at)  # 게임이 실제로 세우는 자리 (EnemySpawner.bounded)
				if at.distance_to(z.boss_at) > 220.0:  # 노량 67·요동 111·4군 111·신라 154·대마도 209px는 가장자리로 당겨 선다 (12-24 잼)
					bad.append("%s: 대장 자리가 걸을 곳에서 멀다 %s → %s" % [id, z.boss_at, at])
				for c in z.blockers:
					if at.distance_to(Vector2(c.x, c.y)) < c.z + 30.0:
						bad.append("%s: 대장 자리가 막는 것 속 %s (%s)" % [id, at, c])
					if z.entry.distance_to(Vector2(c.x, c.y)) < c.z + 26.0:
						bad.append("%s: 내려앉는 자리가 막는 것 속 %s (%s)" % [id, z.entry, c])
		if not st.zones.is_empty() and n > st.waves.waves.size():
			bad.append("%s: 구역 물결 합 %d > 물결 %d" % [id, n, st.waves.waves.size()])
	assert_str("\n".join(bad)).is_empty()
