extends GdUnitTestSuite
## 4번 기 모으기 넷 비교 (조사용, 메인 12-07 "광개토도 모으기 스킬이 짧고 범위가 좁은 느낌"): 해일검기·낙뢰·성좌진·화폭을
## 다 모아(charge 1) 판 안 단계 0/2/4(vfx_level 0·3·9)에서 한 번 쏘고, 영웅 둘레 격자(48px 칸, 영웅 둘레 90px 빼고) 허수아비에
## 맞은 칸 수(덮는 넓이)·맞은 사건 수·총 피해·마지막 맞은 시각·진행이 끝난 시각을 [charge4] 줄로. 단언 없음 (HH_C4=1일 때만).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const CELL := 48.0
const HALF := 624.0
const VIEW := Vector2(660.5, 1174.3)  # 세로 폰에 보이는 세계 (autopilot view half 330×587)


func after_test() -> void:
	BossSim.reset_globals()
	SkillGrowthData.top_open = false
	SkillGrowthData.mode = -1


func test_charge4_report(timeout := 1800000) -> void:
	if OS.get_environment("HH_C4") != "1":
		assert_bool(true).is_true()
		return
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	for id in HEROES:
		for lv in [0, 3, 9]:
			await _one(id, lv)
	assert_bool(true).is_true()


func _one(id: String, lv: int) -> void:
	BossSim.reset_globals()
	SkillGrowthData.top_open = true
	var hero := ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	hero.kit.charge.vfx_level = lv
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 1000000
	var list: Array = []
	var x := -HALF
	while x <= HALF:
		var y := -HALF
		while y <= HALF:
			if Vector2(x, y).length() >= 90.0:
				var e: Enemy = ENEMY_SCENE.instantiate()
				e.data = d
				e.target = p
				add_child(e)
				e.set_physics_process(false)
				e.global_position = Vector2(x, y)
				list.append(e)
			y += CELL
		x += CELL
	var caster := SkillCaster.new()
	caster.player = p
	caster.kit = hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return list
	add_child(caster)
	var last := {}
	for e in list:
		last[e] = e.health.current
	var cells := {}
	var events := 0
	var total := 0
	var last_hit := 0.0
	var done_at := -1.0
	var t := 0.0
	caster.cast(SkillCaster.Slot.CHARGE, 1.0)
	while t < 6.0:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		for e in list:
			if not is_instance_valid(e):
				continue
			var cur: int = e.health.current
			if cur < int(last[e]):
				total += int(last[e]) - cur
				events += 1
				cells[e] = true
				last_hit = t
				last[e] = cur
		if done_at < 0.0 and caster.runs.size() == 0:
			done_at = t
	var area := cells.size() * CELL * CELL
	print("[charge4] %s %s lv %d stage %d: cells %d area %.0f px2 (%.1f%% screen) events %d dmg %d last_hit %.2fs run_end %.2fs" % [id,
		hero.kit.charge.id, lv, SkillGrowthData.get_default().stage_of(lv), cells.size(), area, 100.0 * area / (VIEW.x * VIEW.y),
		events, total, last_hit, done_at])
	for n in get_children():
		n.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
