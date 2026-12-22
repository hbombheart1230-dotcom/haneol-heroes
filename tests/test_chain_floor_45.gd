extends GdUnitTestSuite
## 대장 이어치기 뒤 타의 예고 바닥 .45 (main 12-23: .40이면 내닫기를 읽힌 뒤 무적 없이는 못 피하는 이어치기가 일곱 대장에 있었음).
## 틀의 바닥과, 대장마다 뒤 타가 가장 짧아지는 길(읽힘: BossFrameRead의 바닥, 광폭: BossFrenzy.tuned_for)을 본다.

const FLOOR := 0.45


func after_test() -> void:
	BossSim.reset_globals()


func test_every_frame_floor() -> void:
	var n := 0
	for p in DirAccess.get_files_at("res://data/combat"):
		if not p.ends_with(".tres") or not (p.begins_with("boss_frame") or p.begins_with("frame_")):
			continue
		var f := load("res://data/combat/" + p) as BossFrameData
		if f == null:
			continue
		n += 1
		assert_float(f.read_min_windup).override_failure_message(p).is_greater_equal(FLOOR)
		assert_float(f.chain_min_tell).override_failure_message(p).is_greater_equal(FLOOR)
	assert_int(n).is_greater_equal(15)
	assert_float(BossSpeedData.new().read_floor).is_greater_equal(FLOOR)


func _follow_ups(list: Array, out: Array) -> void:
	for a: EnemyAttackData in list:
		var x: EnemyAttackData = a.follow_up if a else null
		var seen := {}
		while x and not seen.has(x):
			seen[x] = true
			out.append(x)
			x = x.follow_up


## 읽혔을 때 가장 짧은 예고 (BossFrameRead: [min(바닥, 원래), 원래]).
func _shortest(d: EnemyAttackData, f: BossFrameData) -> float:
	var lo := maxf(f.read_min_windup, f.chain_min_tell) if d.frame_hp_frac > 0.0 else f.read_min_windup
	return minf(lo, d.windup)


func test_every_boss_follow_up_stays_above_floor() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var short := PackedStringArray()
	var seen_any := 0
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var data := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0)
		var f := data.boss_feel.frame
		if f == null:
			continue
		var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
		e.set_physics_process(false)
		var lists: Array = [data.patterns]
		for ph in data.phases:
			if ph:
				lists.append(ph.patterns)
		for list: Array in lists:
			for frenzy in [false, true]:
				var tails: Array = []
				_follow_ups(BossFrenzy.tuned_for(e, list) if frenzy else list, tails)
				for d: EnemyAttackData in tails:
					seen_any += 1
					var w := _shortest(d, f)
					if w < FLOOR - 0.001:
						var line := "%s %s%s %.3f (원래 %.3f)" % [sid, d.move_name, " 광폭" if frenzy else "", w, d.windup]
						if not short.has(line):
							short.append(line)
		e.free()
	for s in short:
		print("[chain-floor] ", s)
	assert_int(seen_any).is_greater(0)
	assert_array(Array(short)).is_empty()
