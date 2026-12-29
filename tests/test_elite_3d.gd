extends GdUnitTestSuite
## 정예 실시간 3D (사용자 12-13 "응", 12-14 모든 전장): 이마이(waegun_captain)는 와타나베와 같은 모델, 나머지는 자기 굽기 작업 모델로 live3d 길,
## 공격은 3D 휘두름(l1_attack, strike_i), 화면 늘림 1.25 이하의 고해상. (12-14 '정예 그림' 스위치 접음: 늘 3D)

## 적 → 고해상 render_scale (정예 조금 크게 1.07 포함). 12-13 한산 이마이, 12-14 전장 차례로 (순신 → 광개토 → 세종 → 사임당, sejong, saimdang).
const ELITES := {
	"res://data/enemies/waegun_captain.tres": 2.78125,
	"res://data/enemies/gu_khitan_centurion.tres": 2.65625,
	"res://data/enemies/elite_warrior_captain.tres": 2.65625,
	"res://data/enemies/gu_jurchen_bow.tres": 3.09375,
	"res://data/enemies/my_gun_leader.tres": 1.65625,
	"res://data/enemies/my_raid_warrior.tres": 1.875,
	"res://data/enemies/my_ronin_elite.tres": 1.53125,
	"res://data/enemies/gu_khitan_shaman.tres": 1.75,
	"res://data/enemies/ny_drum_signal.tres": 1.6875,
	"res://data/enemies/hs_drum_signal.tres": 1.6875,
	"res://data/enemies/ny_fire_warrior.tres": 1.96875,
	"res://data/enemies/ny_ironclad_elite.tres": 2.96875,
	"res://data/enemies/ny_twin_blade.tres": 1.6875,
	"res://data/enemies/fg_horn_driver.tres": 1.5625,
	"res://data/enemies/gu_yan_wall_archer.tres": 2.125,
	"res://data/enemies/gu_jurchen_horn.tres": 1.78125,
	"res://data/enemies/yodong_elite_captain.tres": 1.90625,
	"res://data/enemies/silla_elite_captain.tres": 2.03125,
	"res://data/enemies/gu_khitan_bow.tres": 1.78125,
	"res://data/enemies/jurchen_elite_captain.tres": 2.8125,
	"res://data/enemies/fg_driver_elite.tres": 2.28125,
	"res://data/enemies/fg_forest_brave.tres": 2.09375,
	"res://data/enemies/fg_hunt_bowman.tres": 1.75,
	"res://data/enemies/tsushima_elite_captain.tres": 2.0,
	"res://data/enemies/cc_mantis_captain.tres": 2.78125,
	"res://data/enemies/cc2_bamboo_mantis.tres": 2.96875,
	"res://data/enemies/cc2_frog_elite.tres": 2.34375,
	"res://data/enemies/cc2_hopper_leader.tres": 2.53125,
	"res://data/enemies/mk_ink_mantis.tres": 2.0,
	"res://data/enemies/mk_squirrel_elite.tres": 2.75,
	"res://data/enemies/mk_beetle_drummer.tres": 1.71875,
	"res://data/enemies/gu_ink_beast.tres": 3.1875,
}
const S20 := 1.09 * 2.0  # 세계 px → S20 화면 px (크기 기준표와 같은 셈)


func test_elites_are_live3d_at_hires() -> void:
	for path: String in ELITES:
		var e: EnemyData = load(path)
		assert_bool(EliteArt.is_plain_elite(e)).override_failure_message(path).is_true()
		var d := EnemySprite3D.live_data(e)
		assert_object(d).override_failure_message(path).is_not_null()
		assert_bool(ResourceLoader.exists(d.model_path)).is_true()
		assert_float(d.render_scale).override_failure_message(path).is_equal(ELITES[path])
		var stretch := e.sprite_scale * CommanderSize.look(e) * S20 / d.render_scale  # 정예는 몸 배율 1
		assert_float(stretch).override_failure_message(path).is_between(1.15, 1.25)


## 돌진 하나뿐인 정예 (4군 올라쿠, 묵포도 묵갑, 초충도2 흑산이: 단계 패턴은 연결 안 됨).
const CHARGE_ONLY := [
	"res://data/enemies/fg_forest_brave.tres",
	"res://data/enemies/mk_ink_mantis.tres",
	"res://data/enemies/gu_ink_beast.tres",
]


## 공격 (돌진 말고) 모두 3D 휘두름 동작, 그 동작은 맞닿는 칸(strike_i)이 있다.
func test_attacks_use_live_swing() -> void:
	for path: String in ELITES:
		var e: EnemyData = load(path)
		var c := EnemySprite3D.live_data(e).clip("l1_attack")
		assert_bool(c.is_empty()).override_failure_message(path).is_false()
		var s := int(c.get("strike_i", -1))  # 맞닿는 칸: 꼭대기(s-1)가 있고 times 안
		assert_int(s).override_failure_message(path).is_between(1, (c["times"] as Array).size() - 1)
		var n := 0
		var all: Array = e.patterns if not e.patterns.is_empty() else [e.attack]
		for a: EnemyAttackData in all:
			if a.kind != EnemyAttackData.Kind.CHARGE:
				assert_str(String(a.live_anim)).override_failure_message(path).is_equal("l1_attack")
				n += 1
		if path not in CHARGE_ONLY:  # 돌진만 하는 정예는 휘두름이 없다 (그래도 l1_attack은 있어 둔다)
			assert_int(n).override_failure_message(path).is_greater(0)


## 설정의 모든 동작이 실제 파일을 가리킨다 (빈 file이면 그 동작이 3D로 안 나온다).
func test_every_clip_file_exists() -> void:
	for path: String in ELITES:
		for c: Dictionary in EnemySprite3D.live_data(load(path)).clips:
			var f := String(c.get("file", ""))
			assert_str(f).override_failure_message("%s %s" % [path, c["key"]]).is_not_empty()
			assert_bool(ResourceLoader.exists(f)).override_failure_message(f).is_true()



## 모든 3D 설정의 모든 동작이 그 모델 자기 뼈대를 움직인다 (12-15 S20: 명량 정예 my_raid_warrior의 외침이
## waegun_elite 뼈대(Armature)용 동작을 그대로 빌려 웹 뼈대(SmartRigArmature) 몸이 굳고 섞기 경고가 쏟아졌다).
## 뼈대 트랙이 하나라도 있어야 하고, 다른 뼈대 경로를 가리키는 트랙은 없어야 한다.
func test_every_clip_drives_own_skeleton() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://data/live3d"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/live3d/" + f) as Live3DHeroData
		if d == null or d.skeleton_path == "":
			continue
		for c: Dictionary in d.clips:
			var file := String(c.get("file", ""))
			if file == "" or not ResourceLoader.exists(file):
				continue
			n += 1
			var a: Animation = load(file)
			var own := 0
			var other: Array = []
			for i in a.get_track_count():
				var node := String(a.track_get_path(i)).get_slice(":", 0)
				if node == d.skeleton_path:
					own += 1
				elif node.ends_with("Skeleton3D"):
					other.append(node)
			var what := "%s %s %s" % [f, c["key"], file]
			assert_int(own).override_failure_message("자기 뼈대 트랙 없음: " + what).is_greater(0)
			assert_array(other).override_failure_message("다른 뼈대 트랙: " + what).is_empty()
	assert_int(n).is_greater(200)


## 질주뿐인 정예에 붙인 걷기 동작 (814bb17 방식, 12-15): 모델 자기 뼈대를 움직이고 (웹 뼈대는 retarget), 걷기·질주 보정이 둘 다 있다.
func test_walk_clip_drives_own_skeleton() -> void:
	var n := 0
	for path: String in ELITES:
		var d := EnemySprite3D.live_data(load(path))
		var c := d.clip("walk")
		if c.is_empty():
			continue
		n += 1
		var a: Animation = load(String(c["file"]))
		assert_str(String(a.track_get_path(0))).override_failure_message(path).starts_with(d.skeleton_path + ":")
		assert_float(d.walk_px_per_sec).override_failure_message(path).is_greater(0.0)
		assert_float(d.run_px_per_sec).override_failure_message(path).is_greater(d.walk_px_per_sec * 2.0)  # 발에 맞춰 잰 성큼 걷기(12-29)는 2.3~2.8배
	assert_int(n).is_greater_equal(12)
