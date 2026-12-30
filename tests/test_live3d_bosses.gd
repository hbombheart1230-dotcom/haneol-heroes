extends GdUnitTestSuite
## 만주·경복궁·초충도 우두머리 실시간 3D (한산 대장과 같은 방식, EnemySprite3D): 설정 = 굽기 작업,
## 공격은 칸 시각(times)으로 놓아 예고 끝 = 구운 그림의 맞닿는 칸 시각 (예고 시점·맞는 판정 그대로), 끄면 구운 그림.

const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
## 적 데이터 → 굽기 작업 이름 (시트 이름).
const BOSSES := {
	"res://data/enemies/boss_general.tres": "biryeo_chieftain",
	"res://data/enemies/jurchen_chieftain.tres": "jurchen_chieftain",
	"res://data/enemies/cc_frog.tres": "cc_frog",
}


func _job(n: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))


## 설정은 적 id 이름으로 있고 (만주는 시트 이름이 달라 live3d_id), 칸 크기·시야·칸 시각이 굽기 작업과 같다.
func test_boss_data_matches_bake_job() -> void:
	for path: String in BOSSES:
		var e: EnemyData = load(path)
		var job := _job(BOSSES[path])
		assert_str(String(job.get("live3d_id", job["name"]))).override_failure_message(path).is_equal(String(e.id))
		var d := EnemySprite3D.live_data(e)
		assert_object(d).override_failure_message(path).is_not_null()
		assert_bool(d.model_path.begins_with("res://assets/live3d/%s/" % BOSSES[path])).is_true()
		assert_int(d.frame).is_equal(int(job["frame"]))
		assert_float(d.ortho_size).is_equal(float(job["ortho_size"]))
		assert_float(d.render_scale).is_equal(e.hires_render_scale if e.hires_render_scale > 0.0 else 2.0)  # 고해상 (12-13, 기본): S20 늘림 1.25 이하
		var giant: bool = e.boss_feel != null and e.boss_feel.fixed_giant != null
		assert_float(d.render_scale).override_failure_message(path).is_less_equal(5.0 if giant else 3.5)  # 초거대 (250+, 12-14)는 5.0까지
		assert_int(d.upper_bones.size()).is_greater(0)
		for a in job["anims"]:
			var c := d.clip(String(a["key"]))
			assert_bool(c.is_empty()).override_failure_message("%s %s" % [path, a["key"]]).is_false()
			assert_bool(ResourceLoader.exists(String(c["file"]))).override_failure_message(String(c["file"])).is_true()
			if a.has("times"):
				assert_array(c["times"]).is_equal(a["times"])


## 그 우두머리가 쓰는 공격 동작은 모두 칸 시각이 있다 → 예고·회복 진행으로 직접 놓인다 (원본 길이로 흘러가지 않음).
func test_every_attack_anim_the_boss_uses_is_frame_driven() -> void:
	for path: String in BOSSES:
		var e: EnemyData = load(path)
		var d := EnemySprite3D.live_data(e)
		var used := {}
		for p in _patterns(e):
			used[String(p.anim)] = true
		for k: String in used:
			if k == "run":
				continue
			var c := d.clip(k)
			assert_bool(c.has("times")).override_failure_message("%s %s" % [path, k]).is_true()
			assert_bool(EnemySprite3D.durations(e.sprite_sheet, d).has(k)).is_false()


## 예고 끝(= 피해 순간)의 3D 시각 = 구운 그림이 맞닿는 칸으로 굽은 시각. 굽기 작업의 strike가 있으면 그 칸이 그 순간에 가장 가깝다.
func test_windup_end_lands_on_the_baked_strike_frame() -> void:
	for path: String in BOSSES:
		var e: EnemyData = load(path)
		var d := EnemySprite3D.live_data(e)
		for a in _job(BOSSES[path])["anims"]:
			if not a.has("times"):
				continue
			var times: Array = a["times"]
			var sf := e.sprite_sheet.strike_frame(String(a["key"]))
			var t := EnemySprite3D.attack_time(d.clip(String(a["key"]))["times"], sf, false, 1.0, 0.0)
			assert_float(t).override_failure_message("%s %s" % [path, a["key"]]).is_equal_approx(float(times[sf]), 0.0001)
			assert_float(EnemySprite3D.attack_time(times, sf, false, 0.0, 0.0)).is_equal_approx(float(times[0]), 0.0001)
			if a.has("strike"):
				var best := 0
				for i in times.size():
					if absf(float(times[i]) - float(a["strike"])) < absf(float(times[best]) - float(a["strike"])):
						best = i
				assert_int(sf).override_failure_message("%s %s" % [path, a["key"]]).is_equal(best)


## 켜면 셋 다 3D (적 3D 셰이더, 한 칸), 끄면 구운 그림 그대로.
func test_bosses_get_3d_when_on_and_sprites_when_off() -> void:
	for path: String in BOSSES:
		var on := _enemy(path, true)
		assert_object(EnemySprite3D.rig_of(on)).override_failure_message(path).is_not_null()
		assert_str((on.sprite.material as ShaderMaterial).shader.resource_path).is_equal(EnemySprite3D.SHADER)
		var rig := EnemySprite3D.rig_of(on)
		assert_int(rig.viewport.size.x).is_equal(roundi(rig.data.frame * rig.data.render_scale * rig.data.room))  # 치켜든 무기 몫만큼 넓힌 칸 (37)
		var off := _enemy(path, false)
		assert_object(EnemySprite3D.rig_of(off)).is_null()
		assert_int(off.sprite.sprite_frames.get_frame_count(&"idle_0")).is_greater(1)
		assert_float(on.sprite.scale.x * rig.viewport.size.x / rig.data.room).is_equal_approx(off.sprite.scale.x * rig.data.frame, 0.7)  # 화면 크기 같음


## 그 적의 모든 공격 (기본·패턴·단계별·이어치기 뒤 고리). 지옥 단계(boss_feel.extra_phase)가 있는 가지면 그것도.
func _patterns(e: EnemyData) -> Array:
	var out: Array = [e.attack]
	out.append_array(e.patterns)
	for ph in e.phases:
		out.append_array(ph.patterns)
	var extra = e.boss_feel.get("extra_phase") if e.boss_feel else null
	if extra:
		out.append_array(extra.patterns)
	out = out.filter(func(p: Variant) -> bool: return p != null)
	var chained: Array = []
	for p in out:
		var f = p.follow_up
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



## 12-13 '칼질이 안 보임': 1장 우두머리 넷과 그 몸을 빌린 중간 넷은 모든 공격(돌진 포함)이 3D 휘두름 동작(strike_i)을 쓴다
## (칸 시각 길은 피해 순간이 실제 휘두름보다 앞이었고, 돌진 예고는 제자리 걷기였다).
## 범위: _patterns(e)(이 파일 92~108줄) = 기본 공격 + patterns + phases[*].patterns + 지옥 단계(boss_feel.extra_phase)
## + 모든 follow_up 고리. live_anim이 빈 공격은 d.clip("")가 빈 사전이라 strike_i 검사에서 깨진다.
func test_chapter1_bosses_swing_on_the_strike_clip() -> void:
	for id in ["waegun_commander", "my_vice_admiral", "jurchen_chieftain", "fg_clan_chief",
			"boss_general", "gu_khitan_chief", "cc_frog", "cc2_old_frog"]:
		var e: EnemyData = load("res://data/enemies/%s.tres" % id)
		var d := EnemySprite3D.live_data(e)
		for a: EnemyAttackData in _patterns(e):
			var c := d.clip(String(a.live_anim))
			assert_bool(c.has("strike_i")).override_failure_message("%s %s %s" % [id, a.anim, a.live_anim]).is_true()
			assert_int((c["times"] as Array).size()).is_greater(int(c.get("strike_i", 99)))


## 돌진(시트는 되풀이 걷기)도 예고 동안 휘두름 동작을 놓아 둔다 (재생 속도 0 = 치켜든 자세 버팀), 걷기를 틀지 않는다.
func test_charge_windup_holds_the_swing_clip_not_the_walk() -> void:
	var boss := _enemy("res://tests/data/galdahap_19_2e.tres", true)
	boss.set_physics_process(false)
	var a := boss.attack
	for p in _patterns(boss.data):
		if p.kind == EnemyAttackData.Kind.CHARGE:
			a.data = p
			break
	assert_int(a.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	a.state = EnemyAttack.State.WINDUP
	a._windup_total = a.data.windup
	a._timer = a.data.windup * 0.5
	EnemySprite3D.sync(boss, String(a.data.anim), Vector2.DOWN, false)
	var rig := EnemySprite3D.rig_of(boss)
	assert_str(rig.body_anim()).is_equal(String(a.data.live_anim))
	assert_float(rig.body_speed()).is_equal(0.0)
	a.state = EnemyAttack.State.READY


## 아다랑가 (39): 깊이 숙인 서기에서 허리 편 쏘기로 0.15초에 걸쳐 이어진다. 그 뒤 자세·예고 길이는 바로 바뀌던 때와 같다.
func test_clan_chief_eases_into_the_shot() -> void:
	var e := _enemy("res://data/enemies/fg_clan_chief.tres", true)
	var ys := _head_heights(e, 0.0, 0.3)
	var from := ys[0]
	var to := ys[-1]
	assert_float(absf(to - from)).is_greater(0.05)  # 서기와 쏘기는 머리 높이가 다르다
	for i in range(1, ys.size()):
		assert_float(absf(ys[i] - ys[i - 1])).override_failure_message("%d틀째 머리가 튐: %s" % [i, ys]).is_less(absf(to - from) * 0.45)
	assert_float(EnemySprite3D.rig_of(e).body_speed()).is_equal(0.0)
	var late := _head_heights(_enemy("res://data/enemies/fg_clan_chief.tres", true), 0.3, 0.02)  # 첫머리를 지나 바뀌면 전처럼 바로
	assert_float(late[-1]).is_equal_approx(to, 0.02)


## 예고 도중에 맞거나 서기가 한 틀 스쳐도 두 자세 사이에 갇히지 않는다 (독립 검토).
func test_an_interrupted_ease_never_sticks() -> void:
	var clean := _head_heights(_enemy("res://data/enemies/fg_clan_chief.tres", true), 0.0, 0.6)
	for row: Array in [["hit", 6], ["hit", 9], ["hit", 12], ["hit", 14], ["idle", 0], ["idle", 5], ["idle", 12]]:
		var got := _head_heights(_enemy("res://data/enemies/fg_clan_chief.tres", true), 0.0, 0.6, row[0], row[1])
		assert_float(got[-1]).override_failure_message("%s: 끝 자세 %.3f, 원래 %.3f" % [row, got[-1], clean[-1]]).is_equal_approx(clean[-1], 0.01)


## 이어 들어가기는 고른 동작만: 값이 없는 동작·다른 적은 전과 같은 (섞지 않음, 멈춘 트리).
func test_only_the_clan_chief_eases_in() -> void:
	var a := _enemy("res://data/enemies/fg_clan_chief.tres", true).attack
	a.state = EnemyAttack.State.WINDUP
	a._windup_total = 1.0
	a._timer = 1.0
	assert_vector(LiveAttackMotion.enter(a, {"enter": 0.15})).is_equal(Vector2(0.15, 1.0))
	assert_vector(LiveAttackMotion.enter(a, {})).is_equal(Vector2.ZERO)
	a._timer = 0.8
	assert_vector(LiveAttackMotion.enter(a, {"enter": 0.15})).is_equal(Vector2(-1.0, 1.0))
	a._timer = 0.6
	assert_vector(LiveAttackMotion.enter(a, {"enter": 0.15})).is_equal(Vector2.ZERO)
	for f in DirAccess.get_files_at("res://data/live3d"):
		var d := load("res://data/live3d/" + f.trim_suffix(".remap")) as Live3DHeroData
		if d and f.get_basename() != "fg_clan_chief":
			for c in d.clips:
				assert_bool(c.has("enter")).override_failure_message(f).is_false()


## 0.4초 서 있다가 쏘기 예고를 gone초 지난 데서 시작해 secs초: 틀마다 머리 높이 (첫 값 = 서 있던 것).
func _head_heights(e: Enemy, gone: float, secs: float, cut := "", cut_at := 0) -> PackedFloat32Array:
	e.set_physics_process(false)
	var rig := EnemySprite3D.rig_of(e)
	var skel := rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head := skel.find_bone("Head")
	var out := PackedFloat32Array()
	rig.play_body("idle", false, -1.0, 1.0)
	for i in 24:
		rig.set_facing(Vector2.DOWN, 1.0 / 60.0)
		rig.tree.advance(1.0 / 60.0)
	out.append(skel.to_global(skel.get_bone_global_pose(head).origin).y)
	var a := e.attack
	for p: EnemyAttackData in e.data.patterns:
		if p.kind == EnemyAttackData.Kind.SHOOT:
			a.data = p
	a.state = EnemyAttack.State.WINDUP
	a._windup_total = a.data.windup
	for i in int(secs * 60.0) + 1:
		a._timer = a.data.windup - gone - i / 60.0
		if cut != "" and i == cut_at:  # 이 틀만 다른 동작이 스친다 (맞음, 이어 쏘기 사이의 서기)
			rig.play_body(cut, false, 0.0, 1.0 if cut == "idle" else 0.0)
			rig.tree.advance(1.0 / 60.0)
			continue
		EnemySprite3D.sync(e, String(a.data.anim), Vector2.DOWN, true)
		rig.tree.advance(1.0 / 60.0)
		out.append(skel.to_global(skel.get_bone_global_pose(head).origin).y)
	a.state = EnemyAttack.State.READY
	return out
