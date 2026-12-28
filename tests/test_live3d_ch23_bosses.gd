extends GdUnitTestSuite
## 2·3장 우두머리 실시간 3D (시범: 요동 모용희). 1장 우두머리와 같은 방식에 더해 공격마다 3D 동작
## (EnemyAttackData.live_anim → 설정의 live_clips): 그림만 바뀌고 판정·시간은 시트(anim) 그대로.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
## 고해상 render_scale (크기 기준표 12-13, 네 영웅 평균 키 기준) — 구현 식을 다시 셈하지 않고 고정 값으로.
const HIRES := {
	"res://data/enemies/yodong_murongxi.tres": 5.4,  # 12-20 거인 키 ≈410 맞춤(사용자 승인)으로 5.0→5.4 (12-16 얼음 거인: 커진 뒤 늘림 ≈1)
	"res://data/enemies/four_garrisons_chief.tres": 3.5,
	"res://data/enemies/tsushima_pirate_chief.tres": 5.0,  # 12-16 거인 255
	"res://data/enemies/silla_relief_chief.tres": 3.25,
	"res://data/enemies/noryang_shimazu.tres": 3.40625,
	"res://data/enemies/chochungdo2_mantis.tres": 3.5,
	"res://data/enemies/mukpodo_squirrel.tres": 3.40625,
	"res://data/enemies/myeongnyang_kurushima.tres": 4.6,  # 12-20 거인 키 맞춤 3.5→4.6
}
## 4기술로 줄인 대장의 서로 다른 3D 동작 수 (12-13 북방2: 오시와케 = 베기·돌진·외침·찌르기, 구루시마 = 칼·화포·갈고리, 필살 물때 포격은 화포와 같은 동작).
const NEED := {"res://data/enemies/silla_relief_chief.tres": 4, "res://data/enemies/myeongnyang_kurushima.tres": 3}

const BOSSES := {
	"res://data/enemies/yodong_murongxi.tres": "murongxi",
	"res://data/enemies/four_garrisons_chief.tres": "four_garrisons_chief",
	"res://data/enemies/tsushima_pirate_chief.tres": "tsushima_chief",
	"res://data/enemies/silla_relief_chief.tres": "silla_great_chief",
	"res://data/enemies/noryang_shimazu.tres": "noryang_shimazu",
	"res://data/enemies/chochungdo2_mantis.tres": "cc2_mantis",
	"res://data/enemies/mukpodo_squirrel.tres": "mukpodo_squirrel",
	"res://data/enemies/myeongnyang_kurushima.tres": "myeong_kurushima",
}


func _job(n: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))


## 설정 = 굽기 작업 (적 id 이름, 우두머리 화질 2배, 몸 돌림 상한), 3D만의 동작도 다 들어 있고 파일이 있다.
func test_data_matches_job_with_live_clips() -> void:
	for path: String in BOSSES:
		var e: EnemyData = load(path)
		var job := _job(BOSSES[path])
		assert_str(String(job.get("live3d_id", job["name"]))).is_equal(String(e.id))
		var d := EnemySprite3D.live_data(e)
		assert_object(d).override_failure_message(path).is_not_null()
		assert_bool(d.model_path.begins_with("res://assets/live3d/%s/" % BOSSES[path])).is_true()
		assert_float(d.render_scale).override_failure_message(path).is_equal(HIRES[path])  # 고해상 (12-13, 기본 지금+고해상): S20 늘림 1.25 이하로 고정 값
		assert_float(d.turn_speed).is_equal(float(job["live3d_turn"]))
		assert_float(d.turn_speed).is_less(20.0)  # 나: 몸 돌림에 무게 (1장 기본 20rad/s보다 느리게)
		for a in job["anims"] + job["live_clips"]:
			var c := d.clip(String(a["key"]))
			assert_bool(c.is_empty()).override_failure_message("%s %s" % [path, a["key"]]).is_false()
			assert_bool(ResourceLoader.exists(String(c["file"]))).override_failure_message(String(c["file"])).is_true()
			if a.has("times"):
				assert_array(c["times"]).override_failure_message("%s %s" % [path, a["key"]]).is_equal(a["times"])
			if a.has("strike_i"):  # JSON 숫자는 float
				assert_int(int(c["strike_i"])).override_failure_message("%s %s" % [path, a["key"]]).is_equal(int(a["strike_i"]))


const FOUR_SKILLS := ["res://data/enemies/chochungdo2_mantis.tres", "res://data/enemies/mukpodo_squirrel.tres"]


## 공격마다 3D 동작이 있고, 되풀이가 아닌 동작은 칸 시각 + 맞닿는 칸이 있어 예고·회복 진행으로 놓인다.
## 같은 동작을 모든 공격이 나눠 쓰지 않는다 (가: 공격마다 다른 몸짓).
func test_every_attack_has_its_own_frame_driven_clip() -> void:
	for path: String in BOSSES:
		var e: EnemyData = load(path)
		var d := EnemySprite3D.live_data(e)
		var used := {}
		for p: EnemyAttackData in _patterns(e):
			var key := String(p.live_anim)
			assert_str(key).override_failure_message("%s %s" % [path, p.resource_path]).is_not_empty()
			var c := d.clip(key)
			assert_bool(c.is_empty()).override_failure_message("%s %s" % [path, key]).is_false()
			used[key] = true
			if bool(c.get("loop", false)):
				continue
			assert_bool(c.has("times") and c.has("strike_i")).override_failure_message("%s %s" % [path, key]).is_true()
			var times: Array = c["times"]
			assert_int(int(c["strike_i"])).is_between(1, times.size() - 1)
			for i in range(1, times.size()):
				assert_float(float(times[i])).is_greater_equal(float(times[i - 1]))
		# 대장 기술 4개 (메인 12-13 결정 7): NEED에 적힌 대장(오시와케 4)은 그 수, 틀 붙은 대장과 FOUR_SKILLS는 3가지 이상, 나머지는 그대로 5
		var need: int = NEED.get(path, 3 if (e.boss_feel.frame or path in FOUR_SKILLS) else 5)
		assert_int(used.size()).override_failure_message(path).is_greater_equal(need)


## 3D만의 되풀이 동작이 멈춘 시트 동작(되풀이 아님) 위에 있어도 1배로 돈다 (독립 검토: 사마귀 덮치기가 멈춰 있던 것).
func test_loop_live_clip_on_frame_driven_attack_keeps_playing() -> void:
	var e := _enemy("res://data/enemies/chochungdo2_mantis.tres", true)
	var pounce: EnemyAttackData = null
	for p: EnemyAttackData in _patterns(e.data):
		if p.live_anim == &"l_pounce":
			pounce = p
	assert_object(pounce).is_not_null()
	assert_bool(e.data.sprite_sheet.is_loop(String(pounce.anim))).is_false()  # 시트 쪽은 칸을 직접 고름 (속도 0)
	e.attack.data = pounce
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 1.0  # 남은 시간이 넉넉하면 다리가 돈다
	e.sprite.speed_scale = 0.0
	EnemySprite3D.sync(e, String(pounce.anim), Vector2.DOWN, true)
	var rig := EnemySprite3D.rig_of(e)
	assert_str(rig.body_anim()).is_equal("l_pounce")
	assert_float(rig.body_speed()).is_equal(1.0)
	e.attack._timer = SlamBeat.BREATH * 0.5  # 튀어나가기 직전의 숨: 다리가 멎는다 (SlamBeat.still)
	EnemySprite3D.sync(e, String(pounce.anim), Vector2.DOWN, true)
	assert_float(rig.body_speed()).is_equal(0.0)


## 예고 끝(= 피해 순간)은 3D 동작의 맞닿는 칸 시각, 예고 0은 첫 칸.
func test_windup_end_lands_on_live_strike_time() -> void:
	for path: String in BOSSES:
		var d := EnemySprite3D.live_data(load(path))
		for a in _job(BOSSES[path])["live_clips"]:
			if not a.has("times"):
				continue
			var c := d.clip(String(a["key"]))
			var s := int(c["strike_i"])
			assert_float(EnemySprite3D.attack_time(c["times"], s, false, 1.0, 0.0)).is_equal_approx(float(c["times"][s]), 0.0001)
			assert_float(EnemySprite3D.attack_time(c["times"], s, false, 0.0, 0.0)).is_equal_approx(float(c["times"][0]), 0.0001)


## 공격 중에만 3D 동작을 고른다: 쉬는 때·맞음 동작은 시트 이름 그대로, 설정에 없는 동작이면 시트 이름.
func test_live_key_only_while_attacking() -> void:
	var e := _enemy(BOSSES.keys()[0], true)
	var d: Live3DHeroData = EnemySprite3D.rig_of(e).data
	var atk: EnemyAttackData = (e.data as EnemyData).patterns[0]
	e.attack.data = atk
	e.attack.state = EnemyAttack.State.READY
	assert_str(EnemySprite3D.live_key(e, String(atk.anim), d)).is_equal(String(atk.anim))
	e.attack.state = EnemyAttack.State.WINDUP
	assert_str(EnemySprite3D.live_key(e, String(atk.anim), d)).is_equal(String(atk.live_anim))
	assert_str(EnemySprite3D.live_key(e, "hit", d)).is_equal("hit")
	var other := atk.duplicate() as EnemyAttackData
	other.live_anim = &"no_such_clip"
	e.attack.data = other
	assert_str(EnemySprite3D.live_key(e, String(atk.anim), d)).is_equal(String(atk.anim))


## 나: 걷기 재생 빠르기는 실제 이동 ÷ 1배속 빠르기 (EnemySprite3D.RUN_RATE_MIN~MAX로 묶음). 설정이 없으면 스프라이트 속도.
func test_run_rate_follows_velocity() -> void:
	var e := _enemy(BOSSES.keys()[0], true)
	var d: Live3DHeroData = EnemySprite3D.rig_of(e).data
	assert_float(d.run_px_per_sec).is_greater(0.0)
	e.velocity = Vector2(d.run_px_per_sec * EnemySprite.look(e), 0)  # 보폭은 그려진 크기 따라
	assert_float(EnemySprite3D.run_rate(e, d)).is_equal_approx(1.0, 0.001)
	e.velocity = Vector2(d.run_px_per_sec * EnemySprite.look(e) * 0.05, 0)
	assert_float(EnemySprite3D.run_rate(e, d)).is_equal_approx(EnemySprite3D.RUN_RATE_MIN, 0.001)  # 아주 느린 이동 → 하한 (12-21: 0.15, 초거대 소다·메뚜기 대장 천천히 0.26·0.16배)
	var plain := Live3DHeroData.new()
	assert_float(EnemySprite3D.run_rate(e, plain)).is_equal(e.sprite.speed_scale)


## 사마귀 (달리기가 질주뿐): 따로 받은 걷기 동작 → 느릴 때 걷기(발 맞춘 배율), 빠를 때 달리기 (12-14, 슬로 모션 질주 대신).
func test_mantis_walks_slow_runs_fast() -> void:
	var e := _enemy("res://data/enemies/chochungdo2_mantis.tres", true)
	var d: Live3DHeroData = EnemySprite3D.rig_of(e).data
	var look := EnemySprite.look(e)
	e.velocity = Vector2(d.walk_px_per_sec * look, 0)
	assert_str(EnemySprite3D.move_clip(e, d)).is_equal("walk")
	assert_float(EnemySprite3D.run_rate(e, d, d.walk_px_per_sec)).is_equal_approx(1.0, 0.001)
	e.velocity = Vector2(d.run_px_per_sec * look, 0)
	assert_str(EnemySprite3D.move_clip(e, d)).is_equal("run")
	var plain := _enemy(BOSSES.keys()[0], true)
	assert_str(EnemySprite3D.move_clip(plain, EnemySprite3D.rig_of(plain).data)).is_equal("run")

## 켜면 3D, 끄면 구운 그림 그대로 (3D 동작 필드는 구운 그림에 영향 없음).
func test_boss_gets_3d_when_on_and_sprite_when_off() -> void:
	for path: String in BOSSES:
		assert_object(EnemySprite3D.rig_of(_enemy(path, true))).override_failure_message(path).is_not_null()
		var off := _enemy(path, false)
		assert_object(EnemySprite3D.rig_of(off)).is_null()
		assert_int(off.sprite.sprite_frames.get_frame_count(&"idle_0")).is_greater(1)


## 등장 끊김 (S20 72ms): 판 시작 warm_rigs가 모델을 읽은 뒤 동작 묶음을 프레임마다 나눠 만들고, 리그를 몇 프레임 그린 뒤
## 숨겨(그리기·동작 트리·처리 끔 = 평소 비용 0) 둔다. 등장하면 그 리그를 그대로 쓰고, 같은 설정 둘째는 새로 만든다.
func test_warm_rig_parks_and_spawn_takes_it() -> void:
	const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
	const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var path: String = BOSSES.keys()[0]
	var e: EnemyData = load(path)
	var d := EnemySprite3D.live_data(e)
	Lib._cache.clear()
	Lib._partial.clear()
	EnemySprite3D.warm([e])
	var holder := auto_free(Node.new()) as Node
	add_child(holder)
	EnemySprite3D.warm_rigs(holder)
	var warm := holder.get_child(0)
	var t0 := Time.get_ticks_msec()
	var steps := 0
	while not Warm.pooled().has(Warm.key(d)) and Time.get_ticks_msec() - t0 < 8000:  # 모델 뒤 읽기가 끝나야 시작
		await get_tree().process_frame
		steps += 1
	assert_bool(Lib.has_built(d)).is_true()
	assert_int(steps).is_greater(d.clips.size())  # 한 프레임에 다 만들지 않았다
	await get_tree().process_frame
	var parked := warm.get_node("Live3DWarm")
	assert_bool(parked.parked()).is_true()  # 그리기 끔
	assert_bool(parked.can_process()).is_false()  # 처리 끔 (동작 트리도 이것으로 멈춤)
	assert_bool(warm.is_processing()).is_false()  # 일이 끝난 예열 노드도 처리 끔
	var first := _enemy(path, true)  # 등장: 숨긴 리그를 그대로
	assert_object(EnemySprite3D.rig_of(first)).is_same(parked)
	assert_bool(parked.parked()).is_false()
	assert_bool(parked.can_process()).is_true()
	assert_bool(Warm.pooled().has(Warm.key(d))).is_false()
	var second := _enemy(path, true)  # 같은 설정 둘째·다시 나옴: 새로 만든다
	assert_object(EnemySprite3D.rig_of(second)).is_not_null()
	assert_object(EnemySprite3D.rig_of(second)).is_not_same(parked)
	EnemySprite3D.warm([])  # 다음 판에 3D 우두머리가 없어도 지난 예열 노드는 지워진다
	EnemySprite3D.warm_rigs(holder)
	await get_tree().process_frame
	assert_bool(is_instance_valid(warm)).is_false()
	assert_bool(Warm.pooled().is_empty()).is_true()
	ProjectSettings.set_setting(Switch.SETTING, was)
	EnemySprite3D.warm([])


## 묶음을 나눠 만드는 동안 모델은 트리 안 숨긴 곳에 (고아 노드 0 — 18.8 튜토리얼 시험 고아 4개), 판을 내리면 함께 지워진다.
func test_warm_rig_keeps_model_in_tree_while_building() -> void:
	const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
	const Warm := preload("res://scripts/art/live3d/live3d_warm_rig.gd")
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var e: EnemyData = load(BOSSES.keys()[0])
	Lib._cache.clear()
	Lib._partial.clear()
	EnemySprite3D.warm([e])
	var orphans := Node.get_orphan_node_ids().size()
	var holder := Node.new()
	add_child(holder)
	EnemySprite3D.warm_rigs(holder)
	var warm := holder.get_child(0)
	var t0 := Time.get_ticks_msec()
	while warm._model == null and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	var model: Node3D = warm._model
	if model == null:  # 모델을 못 읽음: 노드·설정을 되돌리고 실패 (뒤 시험에 남기지 않게, 독립 검토)
		holder.free()
		ProjectSettings.set_setting(Switch.SETTING, was)
		EnemySprite3D.warm([])
		fail("8초 안에 모델을 읽지 못함")
		return
	assert_bool(model.is_inside_tree()).is_true()
	assert_bool(model.is_visible_in_tree()).is_false()  # 부모 화면 세계에 그려지지 않는다
	assert_bool(model.can_process()).is_false()
	assert_int(Node.get_orphan_node_ids().size()).is_equal(orphans)
	holder.free()  # 만드는 중 판이 끝남
	assert_bool(is_instance_valid(model)).is_false()
	assert_bool(Warm.pooled().is_empty()).is_true()
	assert_int(Node.get_orphan_node_ids().size()).is_equal(orphans)
	Lib._partial.clear()
	ProjectSettings.set_setting(Switch.SETTING, was)
	EnemySprite3D.warm([])


## 나눠 만드는 중에 등장하면 get_or_build가 남은 것을 마저 만든다 (같은 묶음, 빠진 동작 없음).
func test_get_or_build_finishes_partial_library() -> void:
	const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
	var d := EnemySprite3D.live_data(load(BOSSES.keys()[0]))
	var m: Node = (load(d.model_path) as PackedScene).instantiate()
	Lib._cache.clear()
	Lib._partial.clear()
	assert_bool(Lib.step(d, m, {}, 2)).is_false()
	var lib := Lib.get_or_build(d, m, {})
	assert_int(lib.get_animation_list().size()).is_equal(d.clips.size())
	assert_bool(Lib._partial.is_empty()).is_true()
	m.free()
	Lib._cache.clear()


func _patterns(e: EnemyData) -> Array:
	var out: Array = [e.attack]
	out.append_array(e.patterns)
	for ph in e.phases:
		out.append_array(ph.patterns)
	var extra = e.boss_feel.get("extra_phase") if e.boss_feel else null
	if extra:
		out.append_array(extra.patterns)
	var chained: Array = []
	for p in out:
		var f = p.follow_up if p else null
		while f:
			chained.append(f)
			f = f.follow_up
	out.append_array(chained)
	return out.filter(func(p: Variant) -> bool: return p != null)


func _enemy(path: String, live: bool) -> Enemy:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, live)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	return e
