extends GdUnitTestSuite
## 정예·중장 예비동작 박자 (36, WindupBeat·WindupBeatData): 빨리 젖히고, 가장 젖힌 칸에서 머물다, 짧게 내려치고, 맞는 순간 내려온 칸.


func _d() -> WindupBeatData:
	return WindupBeatData.get_default()


func test_windup_raises_fast_holds_then_snaps() -> void:
	var d := _d()
	var total := 1.0
	var held := 0
	var last := -1
	for i in 61:
		var f := WindupBeat.windup_frame(total - i / 60.0, total, 3, 5, d)
		assert_int(f).is_greater_equal(last)  # 되돌아가지 않는다
		assert_int(f).is_less(5)  # 내려온 칸은 맞는 순간부터
		last = f
		held += 1 if f == 3 else 0
	assert_int(WindupBeat.windup_frame(total * (1.0 - d.raise_share), total, 3, 5, d)).is_equal(3)
	assert_int(WindupBeat.windup_frame(0.01, total, 3, 5, d)).is_equal(4)
	assert_float(held / 60.0).is_greater(0.6)  # 예고의 6할 넘게 젖힌 자세


func test_short_windup_still_reaches_the_raised_frame() -> void:
	var seen := {}
	for i in 27:
		seen[WindupBeat.windup_frame(0.45 - i / 60.0, 0.45, 2, 5, _d())] = true
	assert_array(seen.keys()).contains([0, 2, 3, 4])


func test_hit_shows_the_landed_frame() -> void:
	assert_int(WindupBeat.recover_frame(0.0, 5, 6)).is_equal(5)
	assert_int(WindupBeat.recover_frame(1.0, 4, 6)).is_equal(5)


func test_written_frames_exist_in_their_sheets() -> void:
	for name: String in _d().sheets:
		var s := load("res://assets/sprites/%s/%s.tres" % [name, name]) as SpriteSheetSet
		assert_object(s).override_failure_message(name).is_not_null()
		var b := WindupBeat.beat(s, "attack")
		assert_int(b.size()).override_failure_message(name).is_equal(2)
		assert_int(b[0]).override_failure_message(name).is_less(b[1])
		assert_int(b[1]).override_failure_message(name).is_less(s.frame_count("attack"))
		assert_int(WindupBeat.beat(s, "run").size()).is_equal(0)


## 3D: 내려치는 초를 적은 동작은 맞는 순간 맞닿는 시각, 그 swing_sec 앞까지는 젖힌 자세를 지나지 않는다.
func test_swing_sec_keeps_the_hit_on_time() -> void:
	var found := 0
	for f in DirAccess.get_files_at("res://data/live3d"):
		var l := load("res://data/live3d/" + f.trim_suffix(".remap")) as Live3DHeroData
		if l == null:
			continue
		for c: Dictionary in l.clips:
			if not c.has("swing_sec"):
				continue
			found += 1
			var t: Array = c["times"]
			var s := int(c["strike_i"])
			for i in range(1, t.size()):
				assert_float(t[i]).override_failure_message(f).is_greater(t[i - 1])
			assert_float(t[0]).override_failure_message(f).is_greater_equal(float(c["start"]))
			assert_float(t[-1]).override_failure_message(f).is_less_equal(float(c["end"]))
			var mult := (float(t[s]) - float(t[s - 1])) / float(c["swing_sec"])
			assert_float(LiveAttackMotion.time_at(t, LiveAttackMotion.windup_index(t, s, 1.0, 0.85, 0.7, mult))).override_failure_message(f).is_equal_approx(t[s], 0.001)
			var before := 1.0 - (float(c["swing_sec"]) + 0.01) / 0.85
			assert_float(LiveAttackMotion.time_at(t, LiveAttackMotion.windup_index(t, s, before, 0.85, 0.7, mult))).override_failure_message(f).is_less_equal(t[s - 1])
			assert_float(LiveAttackMotion.time_at(t, LiveAttackMotion.windup_index(t, s, 0.5, 0.85, 0.7, mult))).override_failure_message(f).is_greater(t[s - 1] - 0.12)
	assert_int(found).is_greater(0)


func _charger(boss: bool = false) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = (load("res://data/enemies/waegun_heavy.tres") as EnemyData).duplicate() as EnemyData
	e.data.is_boss = boss
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.CHARGE
	a.anim = &"run"
	a.windup = 0.8
	e.attack = EnemyAttack.new(a)
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._windup_total = 0.8
	e.attack._timer = 0.4
	return e


func test_charge_windup_holds_the_raised_pose_until_the_dash() -> void:
	var e := _charger()
	assert_bool(WindupBeat.charge_wait(e)).is_true()
	assert_int(WindupBeat.frame(e, "attack")).is_equal(_d().sheets["waegun_heavy"][0])
	e.attack._timer = 0.01  # 뛰쳐나가기 바로 앞에도 내려치지 않는다
	assert_int(WindupBeat.frame(e, "attack")).is_equal(_d().sheets["waegun_heavy"][0])
	e.attack.state = EnemyAttack.State.RECOVER
	assert_bool(WindupBeat.charge_wait(e)).is_false()


func test_walking_or_own_motion_or_boss_keeps_the_old_path() -> void:
	var e := _charger()
	e.velocity = Vector2(80, 0)
	assert_bool(WindupBeat.charge_wait(e)).is_false()
	e.velocity = Vector2.ZERO
	e.attack.data.live_anim = &"l1_attack2"
	assert_bool(WindupBeat.charge_wait(e)).is_false()
	assert_bool(WindupBeat.charge_wait(_charger(true))).is_false()


const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


## 진짜 3D 정예의 돌진: 예고 = 젖힌 자세, 다른 동작이 앞서면 (띄워짐) 예전 길, 뛰쳐나가면 곧바로 달리기로 바뀐다.
func test_live_elite_winds_up_then_runs_in_the_dash() -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/waegun_elite.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	var rig := EnemySprite3D.rig_of(e)
	assert_object(rig).is_not_null()
	var list: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
	e.attack.data = list.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0]
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._windup_total = 0.8
	e.attack._timer = 0.2
	e.velocity = Vector2.ZERO
	assert_bool(WindupBeat.charge_wait(e)).is_true()
	EnemySprite.update(e, true)
	assert_str(rig.body_anim()).is_equal("l1_attack")
	e.knockback = Vector2(30, 0)
	e.velocity = e.knockback  # 맞아 밀림: 자세가 깜빡이지 않는다
	assert_bool(WindupBeat.charge_wait(e)).is_true()
	EnemySprite3D.sync(e, "fly", Vector2.DOWN, false)  # 띄워짐이 앞선다: 젖힌 점을 묻지 않는다
	assert_str(rig.body_anim()).is_not_equal("l1_attack")
	e.knockback = Vector2.ZERO
	e.velocity = Vector2.ZERO
	EnemySprite.update(e, true)
	e.attack.state = EnemyAttack.State.RECOVER
	e._charge_tw = e.create_tween()
	e._charge_tw.tween_property(e, "global_position", Vector2(200, 0), 0.2)
	EnemySprite.update(e, true)
	assert_str(rig.body_anim()).is_equal("run")
	assert_float(rig.body_speed()).is_greater_equal(1.0)  # 느린 재생이면 섞기도 늘어진다


## 굽기 작업의 시각도 같다 (다시 맞출 때 되돌아가지 않게): swing_sec을 적은 동작 가운데 굽기 작업이 있는 것 모두.
func test_bake_jobs_carry_the_same_times() -> void:
	var found := 0
	for f in DirAccess.get_files_at("res://tools/bake/jobs"):
		if not f.ends_with(".json"):
			continue
		var job: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/" + f))
		if not job is Dictionary:
			continue
		var path := "res://data/live3d/%s.tres" % String((job as Dictionary).get("live3d_id", f.get_basename()))
		if not ResourceLoader.exists(path):
			continue
		var live := (load(path) as Live3DHeroData).clip("l1_attack")
		if not live.has("swing_sec"):
			continue
		var fresh := Live3DHeroData.from_job(job).clip("l1_attack")
		if fresh.is_empty():
			continue  # 구운 시트만 만드는 작업 (cc_mantis): 3D 동작은 손으로 둔다
		found += 1
		for k in ["times", "strike_i", "swing_sec", "start", "end"]:
			assert_str(str(fresh.get(k))).override_failure_message("%s %s" % [f, k]).is_equal(str(live.get(k)))
	assert_int(found).is_greater(25)


## 내려침은 떠나면서부터 움직이고 (젖힌 채 미끄러지지 않게), 닿는 때에 딱 끝난다.
func test_the_cut_lands_when_the_body_arrives() -> void:
	assert_float(ChargeCut.progress(0.0, 0.3, 0.14)).is_equal(0.0)
	assert_float(ChargeCut.progress(0.3, 0.3, 0.14)).is_equal(1.0)
	assert_float(ChargeCut.progress(0.1, 0.3, 0.14)).is_between(0.05, 0.3)
	assert_float(ChargeCut.progress(0.05, 0.1, 0.14)).is_equal_approx(0.5, 0.001)
	assert_float(ChargeCut.progress(0.0, 0.0, 0.14)).is_equal(1.0)


## 진짜 달리기: 영웅이 길에 있으면 내려치고 맞는 칸에서 맞으며, 없으면 달려 지나간다.
func test_dash_cuts_only_when_the_hero_is_in_the_way() -> void:
	for ahead: float in [120.0, -400.0]:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = load("res://data/enemies/waegun_elite.tres")
		add_child(auto_free(e))
		e.set_physics_process(false)
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		add_child(p)
		p.set_physics_process(false)
		p.global_position = e.global_position + Vector2(ahead, 0)
		e.target = p
		var a := e.attack
		var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
		a.data = list.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0]
		a.set_meta(ChargeRun.ON, true)
		a.aim_origin = e.global_position
		a.aim_dir = Vector2.RIGHT
		a.state = EnemyAttack.State.RECOVER
		a._recover_total = 1.0
		a._timer = 1.0
		var r := ChargeRun.new()
		r.d = a.data
		r.from = e.global_position
		r.base = r.from + Vector2(300, 0)
		r.time = 0.2
		e.charge_run = r
		var l := EnemySprite3D.rig_of(e).data as Live3DHeroData
		assert_str(ChargeCut.key(e, l)).is_equal("l1_attack")
		var clip := l.clip("l1_attack")
		var s := int(clip["strike_i"])
		if ahead < 0.0:
			assert_float(ChargeCut.index(e, clip)).is_equal(-1.0)
			continue
		var left := ChargeCut.touch_in(e, r)
		assert_float(left).is_between(0.0, 0.2)
		assert_float(ChargeCut.index(e, clip)).is_equal_approx(s - 1.0, 0.01)
		r.elapsed = left
		assert_float(ChargeCut.index(e, clip)).is_equal_approx(float(s), 0.01)
		e.remove_meta(ChargeCut.CUT)  # 달리는 사이 길에서 비켜섰다: 내려온 채 굳지 않고 길 끝까지 이어 휘두른다
		r.elapsed = 0.0
		ChargeCut.index(e, clip)
		p.global_position.y += 400.0
		r.elapsed = left
		assert_float(ChargeCut.index(e, clip)).is_between(s - 1.0, s - 0.05)
		p.global_position.y -= 400.0
		e.remove_meta(ChargeCut.CUT)
		r.elapsed = left * 0.5  # 그림은 닿기 전 틱까지만 봤다
		ChargeCut.index(e, clip)
		e.charge_run = null
		a.last_hit = true  # 맞은 틱에는 무기가 내려와 있다
		assert_float(ChargeCut.index(e, clip)).is_equal_approx(float(s), 0.01)
		a._timer = 0.02
		assert_float(ChargeCut.index(e, clip)).is_greater(s + 0.5)
		e.remove_meta(ChargeCut.CUT)  # 코앞: 떠나는 틱에 맞아 달리기를 못 봤다 → 그래도 내려온 자세
		a._timer = 1.0
		assert_float(ChargeCut.index(e, clip)).is_equal_approx(float(s), 0.01)
		e.remove_meta(ChargeCut.CUT)
		a.last_hit = false  # 떠나기 전에 피했다: 달려 지나간다
		assert_float(ChargeCut.index(e, clip)).is_equal(-1.0)


## 말은 달린다 (내려치는 동작에 멎지 않는다), 도도 다카토라의 돌진은 제 동작으로 이 길을 탄다.
func test_who_takes_the_cut() -> void:
	for x: Array in [["yodong_rider", ""], ["my_vice_admiral", "l1_attack2"]]:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = load("res://data/enemies/%s.tres" % x[0])
		add_child(auto_free(e))
		e.set_physics_process(false)
		var d := EnemyAttackData.new()
		d.kind = EnemyAttackData.Kind.CHARGE
		d.anim = &"run" if x[1] == "" else &"charge"
		d.live_anim = StringName(x[1])
		e.attack.data = d
		e.attack.set_meta(ChargeRun.ON, true)
		assert_str(ChargeCut.key(e, EnemySprite3D.rig_of(e).data)).is_equal(x[1])
