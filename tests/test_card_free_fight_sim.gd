extends GdUnitTestSuite
## 곁 모드에서 처음 함께 켜지는 조합 (사용자 12-23 "둘다 다 끝까지"): 네 영웅이 모든 패를 끝까지 익힌 채 (두 갈래·두 갈래 규칙·모든 큰 변형·순신은 형 여덟)
## 대장 하나와 졸병 떼에 30초씩 싸운다. 패 적용이 모두 되고 (없는 칸 없음), 기술 네 칸이 다 나가고, 판이 끝까지 돈다.
## 결과는 [card-free] 줄: 맞는 범위가 곁 모드 끝(반지름 340·길이 700)에 걸려 줄어든 칸을 "앞→뒤"로 적는다 (메인 12-23, 보고용).

const HEROES := {
	"yi_sun_sin": [90.0, 170.0],
	"gwanggaeto": [110.0, 200.0],
	"sejong": [280.0, 520.0],
	"shin_saimdang": [150.0, 240.0],
}
const BOSS := "res://data/enemies/waegun_commander.tres"
const SECONDS := 30.0
const SLOTS := AllSkills.SLOTS


## 기술 네 칸을 준비되는 대로 다 쓰는 봇 (BossSim은 1번·4번만 쓴다) + 졸병 떼를 CROWD로 채운다.
class AllSkills extends BossSim:
	const CROWD := 14
	const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
	const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
	var casts := {}

	func _tick_extra(_res: Dictionary) -> void:
		if not is_instance_valid(aim) or player.is_dead():
			return
		for k: StringName in SLOTS:
			var slot: int = SLOTS[k]
			if slot != SkillCaster.Slot.TAP and caster.is_ready(slot):
				player.facing = (aim.global_position - player.global_position).normalized()
				if caster.cast(slot, 1.0) != null:
					casts[k] = int(casts.get(k, 0)) + 1
		if enemies().size() < CROWD + 1:
			var at := player.global_position + Vector2.from_angle(FightRng.f() * TAU) * 260.0
			spawner.spawn_at(SOLDIER, at)


func after_test() -> void:
	CardFree.on = false
	BossSim.reset_globals()


## 모든 패를 끝까지 (일반 패는 BranchLock.top, 큰 변형은 max_stacks). 적용 못 한 패 수를 돌려준다.
## 한 기술의 변형 두 갈래(sweep·focus)는 실제 판에서 함께 못 가지므로 side 갈래만 넣고, 갈래마다 따로 돈다 (메인 12-27).
func _learn_all(build: RunBuild, side: StringName) -> int:
	var bad := 0
	for pool: UpgradePool in [build.hero.upgrade_pool, build.hero.major_pool]:
		if pool == null:
			continue
		for u in pool.upgrades:
			if u == null or (u.form_of != &"" and u.side != &"" and u.side != side):
				continue
			var top := BranchLock.top(build.hero.upgrade_pool, u, build.picked) if pool == build.hero.upgrade_pool else u.max_stacks
			for i in top:
				assert_bool(build.card_capped(u, 1)).override_failure_message("%s 상한" % u.id).is_false()
				if not build.apply(u):
					bad += 1
	return bad


## 맞는 범위 (단계 배율 뒤, 영웅에서 닿는 끝): 곁 모드 끝(SkillGrowthData.free_cap) 앞 → 뒤. "칸.속성 앞→뒤" 줄들, 끝을 넘는 것이 남으면 실패.
func _reach(hero: HeroData) -> PackedStringArray:
	var out := PackedStringArray()
	var g := SkillGrowthData.get_default()
	for k: StringName in SLOTS:
		var sk := hero.kit.get(k) as SkillDef
		if sk == null:
			continue
		CardFree.on = false
		var before := g.scaled_def(sk)
		CardFree.on = true
		var after := g.scaled_def(sk)
		var rs := float(after.call(&"reach_scale")) if after.has_method(&"reach_scale") else 1.0
		for n in g.free_radius_props + g.free_length_props:
			if not (n in sk) or typeof(sk.get(n)) != TYPE_FLOAT or float(sk.get(n)) <= 0.0:
				continue
			var m := rs if n in g.free_radius_props else 1.0
			var narrow: bool = n in g.free_radius_props and g.narrow_cone_deg > 0.0 and "cone_deg" in after and float(after.get("cone_deg")) <= g.narrow_cone_deg  # 곧게 뻗는 좁은 부채 = 긴 것의 끝 (12-24 외줄기)
			var lim := (sk.range_end if sk.range_end > 0.0 else g.free_radius_cap) if n in g.free_radius_props and not narrow else g.free_length_cap
			if narrow and "reach_add" in sk and sk.range_end > 0.0:  # 긴 칼바람 같은 변형은 표의 끝(range_end) 위에 reach_add를 얹는다 (메인 12-29)
				lim = maxf(lim, sk.range_end + float(sk.get("reach_add")))
			assert_float(float(after.get(n)) * m).override_failure_message("%s %s.%s = %.1f (끝 %.1f)" % [hero.id, k, n, float(after.get(n)) * m, lim]).is_less_equal(lim + 0.01)
			if not is_equal_approx(float(before.get(n)), float(after.get(n))):
				out.append("%s.%s %d→%d" % [k, n, roundi(float(before.get(n)) * m), roundi(float(after.get(n)) * m)])
	return out


func _fight(hero: String, side: StringName) -> void:
	CardFree.on = true
	var boss := ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	boss.max_hp *= 400  # 30초 동안 안 죽게 (싸움이 끝까지 돌아야 한다)
	var sim := AllSkills.new(self)
	sim.level = 1
	sim.use_charge = false
	sim.use_hero("res://data/heroes/%s.tres" % hero, HEROES[hero][0], HEROES[hero][1])
	await sim.setup(boss, 23)
	CardFree.on = true  # setup의 reset_globals 뒤에도
	SkillGrowthData.top_open = true  # 판 안 경지 15부터 열리는 맨 위 단계 (끝없는 판은 넘긴다)
	var build := RunBuild.new()
	build.begin(sim.player, sim.caster, sim.atk)
	var bad := _learn_all(build, side)
	assert_int(bad).override_failure_message("%s: 적용 못 한 패" % hero).is_equal(0)
	var pool := build.hero.upgrade_pool
	for br in pool.branches:
		if br.rule and br.rule.effect:
			assert_bool(SynergyState.active.has(br.rule)).override_failure_message("%s %s 규칙" % [hero, br.id]).is_true()
	var g := SkillGrowthData.get_default()
	var stages := PackedInt32Array()
	for k: StringName in SLOTS:
		var sk := build.hero.kit.get(k) as SkillDef
		stages.append(g.stage_of(sk.vfx_level) if sk else -1)
	sim.player.health.max = 1000000
	sim.player.health.current = 1000000
	var half := SpawnPlace.view_half(sim.spawner)
	var reach := _reach(build.hero)
	var r := sim.run(BossSim.Bot.DODGE, SECONDS)
	print("[card-free] %s %s time %.1f stages %s casts %s rules %d synergies %d max_minions %d reach_capped [%s] half %s" % [hero, side, float(r["time"]),
		str(stages), str(sim.casts), pool.branches.size(), SynergyState.active.size(), int(r["max_minions"]), ", ".join(reach), str(half)])
	assert_float(float(r["time"])).override_failure_message("%s: 판이 일찍 끝남" % hero).is_greater_equal(SECONDS - 0.5)
	for k: StringName in SLOTS:
		if k != &"tap" and build.hero.kit.get(k) != null:
			assert_int(int(sim.casts.get(k, 0))).override_failure_message("%s: %s 칸이 한 번도 안 나감" % [hero, k]).is_greater(0)
	sim.free_all()


func test_yi_sun_sin_all_cards_sweep() -> void:
	await _fight("yi_sun_sin", &"sweep")


func test_yi_sun_sin_all_cards_focus() -> void:
	await _fight("yi_sun_sin", &"focus")


func test_gwanggaeto_all_cards_sweep() -> void:
	await _fight("gwanggaeto", &"sweep")


func test_gwanggaeto_all_cards_focus() -> void:
	await _fight("gwanggaeto", &"focus")


func test_sejong_all_cards_sweep() -> void:
	await _fight("sejong", &"sweep")


func test_sejong_all_cards_focus() -> void:
	await _fight("sejong", &"focus")


func test_shin_saimdang_all_cards_sweep() -> void:
	await _fight("shin_saimdang", &"sweep")


func test_shin_saimdang_all_cards_focus() -> void:
	await _fight("shin_saimdang", &"focus")
