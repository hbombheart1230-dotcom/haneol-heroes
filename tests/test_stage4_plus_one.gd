extends GdUnitTestSuite
## 4단계 '하나 더' (사용자 2026-12-07, 메인 승인 표 — 노트 stage4_plus_one_12-07.md): 맨 위 단계에서 기술마다 개수 칸 +1,
## 한 번 치는 피해 숫자는 그대로. 3단계·보통(상한 3단계)에서는 그대로. 해시계는 바늘 한 바퀴 더 (총 피해 나눔).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 영웅 → [탭, 내닫기, 모으기, 반격]의 '하나 더' 칸 (표와 같게).
const TABLE := {
	"yi_sun_sin": [["beats"], ["hit_count"], ["extra_cuts"], ["cuts"]],
	"gwanggaeto": [["beats"], ["beats"], ["max_bolts"], ["beats"]],
	"sejong": [["glyphs"], ["extra_stars"], ["max_stars"], ["sweeps"]],
	"shin_saimdang": [["count", "max_alive"], ["bloom_count"], ["hits_by_stage"], ["beats"]],
}
const DAMAGE_PROPS := ["damage", "damage_per_hit", "min_damage", "max_damage", "blade_damage", "finale_damage"]

var _old_open: bool
var _old_mode: int


func before_test() -> void:
	_old_open = SkillGrowthData.top_open
	_old_mode = SkillGrowthData.mode
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = 1  # 어려움 (맨 위 4단계까지)


func after_test() -> void:
	SkillGrowthData.top_open = _old_open
	SkillGrowthData.mode = _old_mode


func _g() -> SkillGrowthData:
	return SkillGrowthData.get_default()


func _at(d: SkillDef, level: int) -> SkillDef:
	var c := d.duplicate() as SkillDef
	c.vfx_level = level
	return _g().scaled_def(c)


func _kit(id: String) -> Array:
	var h: HeroData = load("res://data/heroes/%s.tres" % id)
	return [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]


## 열여섯 기술 모두 표의 칸을 데이터로 갖고, 4단계에서 그 칸이 하나 늘고 3단계에서는 그대로.
func test_every_skill_adds_one_at_top() -> void:
	assert_int(_g().stage_of(9)).is_equal(4)
	for id in HEROES:
		var kit := _kit(id)
		for s in 4:
			var d: SkillDef = kit[s]
			var props: Array = TABLE[id][s]
			assert_array(Array(d.top_plus_props)).override_failure_message("%s %s" % [id, d.id]).is_equal(props)
			var lo := _at(d, 6)
			var hi := _at(d, 9)
			for p in props:
				var v0: Variant = lo.get(p)
				var v1: Variant = hi.get(p)
				match typeof(v0):
					TYPE_INT:
						assert_int(int(v1)).override_failure_message("%s %s %s" % [id, d.id, p]).is_equal(int(v0) + d.top_plus)
					TYPE_PACKED_INT32_ARRAY:
						var a0: PackedInt32Array = v0
						var a1: PackedInt32Array = v1
						assert_int(a1[a1.size() - 1]).is_equal(a0[a0.size() - 1] + d.top_plus)
						assert_int(a1[0]).is_equal(a0[0])  # 끝 칸만
					TYPE_STRING:
						assert_int(str(v1).length()).override_failure_message("%s %s" % [id, d.id]).is_equal(str(v0).length() + 1)
					_:
						assert_bool(false).override_failure_message("%s %s %s: 개수 칸 아님" % [id, d.id, p]).is_true()
			for p in DAMAGE_PROPS:  # 한 번 치는 피해 숫자는 그대로
				if p in d:
					if d is BladeStormSkill and p in ["min_damage", "max_damage"]:  # 32 한 붓: 칼바람은 넓게 장 수마다 칼 피해 몫이 표(stage_dmg_k, 완성은 done_dmg_k)로 오른다 — 4단계 '하나 더'가 바꾸는 게 아니라 단계표 몫이라, 표의 값과 같은지로 본다 (표와 게임이 어긋나면 여기서 잡힌다)
						var want := [roundi(float(d.get(p)) * (d as BladeStormSkill).done_dmg_k), roundi(float(d.get(p)) * (d as BladeStormSkill).stage_dmg_k[-1])]  # 맨 위 단계 몫: 완성(done_dmg_k) 또는 단계표 끝
						assert_bool(int(hi.get(p)) in want).override_failure_message("%s %s %s: %s 가 표의 값 %s 와 다름" % [id, d.id, p, hi.get(p), want]).is_true()
						continue
					assert_int(int(hi.get(p))).override_failure_message("%s %s %s" % [id, d.id, p]).is_equal(int(d.get(p)))


## 모두 +1 (30 시제품부터).
func test_top_plus_amounts() -> void:
	for id in HEROES:
		for d in _kit(id):
			var want := 1
			assert_int((d as SkillDef).top_plus).override_failure_message("%s %s" % [id, (d as SkillDef).id]).is_equal(want)


## 보통은 맨 위가 3단계라 '하나 더'가 없다 (max_stage_by_mode).
func test_normal_mode_never_adds() -> void:
	SkillGrowthData.mode = 0
	for id in HEROES:
		for d in _kit(id):
			assert_bool(_g().is_top(_at(d, 20))).override_failure_message("%s %s" % [id, (d as SkillDef).id]).is_false()


## 맨 위가 닫힌 판(top_open 꺼짐)도 없다.
## 해시계: 두 바퀴면 같은 적을 바퀴마다 한 번 (첫 바퀴 시각 + sweep에 둘째), 눈금도 두 바퀴.
func test_sweep_two_turns() -> void:
	var en: Enemy = load("res://scenes/enemy.tscn").instantiate()
	en.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(en))
	en.set_physics_process(false)
	en.global_position = Vector2(0, 100)  # 시작 방향(오른쪽)에서 시계 방향 90도 → 0.25 × sweep
	var got := [0]
	var targets: Array[Enemy] = [en]
	var ticks := [0]
	var strike := func(_e: Enemy) -> bool:
		got[0] += 1
		return true
	var on_tick := func(_i: int) -> void: ticks[0] += 1
	var run := SweepRun.new(strike, Vector2.ZERO, targets, 0.0, 1.0, 1.0, 12, on_tick, Callable(), 2)
	assert_int(got[0]).is_equal(0)
	run.tick(0.3)
	assert_int(got[0]).is_equal(1)
	run.tick(0.8)
	assert_int(got[0]).is_equal(1)
	assert_bool(run.finished).is_false()
	run.tick(0.2)  # 1.3초 > 0.25 + 1.0
	assert_int(got[0]).is_equal(2)
	run.tick(0.8)
	assert_bool(run.finished).is_true()
	assert_int(ticks[0]).is_equal(24)
	assert_int(run.hits).is_equal(2)


## 한 바퀴면 예전 그대로 (눈금 12, 한 번).
func test_sweep_one_turn_unchanged() -> void:
	var targets: Array[Enemy] = []
	var ticks := [0]
	var strike := func(_e: Enemy) -> bool: return true
	var on_tick := func(_i: int) -> void: ticks[0] += 1
	var run := SweepRun.new(strike, Vector2.ZERO, targets, 0.0, 1.0, 1.0, 12, on_tick)
	run.tick(1.1)
	assert_bool(run.finished).is_true()
	assert_int(ticks[0]).is_equal(12)


## 바퀴 시간 0 (그림 조각 없음): 만들자마자 두 바퀴 모두 맞는다 (예전엔 첫 바퀴에서 끝나 반만 들어갈 뻔, 검토).
func test_sweep_zero_time_hits_all_turns() -> void:
	var en: Enemy = load("res://scenes/enemy.tscn").instantiate()
	en.data = load("res://data/enemies/chaser.tres")
	add_child(auto_free(en))
	en.set_physics_process(false)
	var got := [0]
	var strike := func(_e: Enemy) -> bool:
		got[0] += 1
		return true
	var targets: Array[Enemy] = [en]
	var run := SweepRun.new(strike, Vector2.ZERO, targets, 0.0, 1.0, 0.0, 0, Callable(), Callable(), 2)
	assert_int(got[0]).is_equal(2)
	assert_bool(run.finished).is_true()


## 바퀴마다 나눈 몫: 31을 둘로 → 15 + 16, 한 바퀴면 그대로, 합은 늘 그대로.
func test_turn_damage_split() -> void:
	assert_int(SundialSkill.turn_damage(31, 2, 0)).is_equal(15)
	var cv: CanvasSkill = _kit("shin_saimdang")[2]  # 끝 칸 더하기는 사본에만 (묶음 배열 참조로 원본이 늘던 것, 검토 시험 6≠5)
	var before := cv.hits_by_stage[cv.hits_by_stage.size() - 1]
	_at(cv, 9)
	_at(cv, 9)
	assert_int(cv.hits_by_stage[cv.hits_by_stage.size() - 1]).is_equal(before)
	assert_int(SundialSkill.turn_damage(31, 2, 1)).is_equal(16)
	assert_int(SundialSkill.turn_damage(30, 1, 0)).is_equal(30)
	for t in [1, 2, 3]:
		var sum := 0
		for k in t:
			sum += SundialSkill.turn_damage(30, t, k)
		assert_int(sum).is_equal(30)
	var s: SundialSkill = _kit("sejong")[3]
	assert_int(s.sweeps).is_equal(1)  # 데이터 기본 한 바퀴, 4단계에 둘
	assert_int(int(_at(s, 9).get("sweeps"))).is_equal(2)
