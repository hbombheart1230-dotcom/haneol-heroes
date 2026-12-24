extends SceneTree
## 대장이 부르는 중장 표 (메인 12-24 "자료 주석과 게임의 차례가 정말 다른지"): 열두 전장마다 게임의 고르는 함수를 그대로 불러
## 체력 문턱에 오는 중장 · 광폭 때 중장을 적는다. 읽기만 한다.
## godot --headless --path . -s res://tools/probe/mid_call_table.gd


func _initialize() -> void:
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null or st.boss == null or st.waves == null:
			continue
		var sp := EnemySpawner.new()
		sp.elite_data = st.elite
		sp.waves = WaveRunner.new(st.waves, 0.0)
		var group := PackedStringArray()
		for w in st.waves.waves:
			for m in w.elite_group:
				group.append("%s%s" % [m.id, "" if m.boss_feel else "(중장 아님)"])
		var pool := BossFrenzyRoar.mid_pool(sp)
		var boss := BossModePick.apply(st.boss)
		var frame: BossFrameData = boss.boss_feel.frame if boss.boss_feel else null
		var c: BossFrameCallsData = frame.calls if frame else null
		var enter := BossFrameCalls.entrance_mid(sp, c) if c and c.entrance_hp > 0.0 else null
		var off := c.frenzy_mid_slot if c else 0
		var frenzy: EnemyData = pool[off % pool.size()] if not pool.is_empty() else null
		print("[mid-table] %s | boss %s | group %s | elite %s | pool %s | enter_hp %.2f slot %d -> %s | frenzy slot %d -> %s" % [st.id, boss.id,
			",".join(group), st.elite.id if st.elite else &"-", ",".join(pool.map(func(m: EnemyData) -> String: return String(m.id))),
			c.entrance_hp if c else -1.0, c.entrance_mid_slot if c else -1, enter.id if enter else &"-", off, frenzy.id if frenzy else &"-"])
		sp.free()
	quit()
