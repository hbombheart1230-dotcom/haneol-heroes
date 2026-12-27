extends GdUnitTestSuite
## 숏폼 첫 1초 A안 (사용자 2026-12-04): 광개토 먹 그림자·벽력돌파 먹 번개·낙뢰 굵은 벼락·발묵 먹 꽃·정음진 적 위 글자·파도격 물기둥.
## 그림만 바꾸고 판정·피해는 그대로인지와, 새 그림 경로가 실제로 기록을 남기는지 본다.

const GW := "res://data/heroes/gwanggaeto.tres"


func after_test() -> void:
	Feedback.instance = null


func _skill(hero: String, id: StringName) -> SkillDef:
	var h: HeroData = load(hero)
	for d: SkillDef in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
		if d and d.id == id:
			return d
	return null


func test_gwanggaeto_skills_cast_ink_shadow() -> void:
	for f in ["gwanggaeto_quake", "gw_new/thunder_trail_new", "gwanggaeto_lightning"]:
		var v: SkillVfxData = load("res://data/vfx/skill/%s.tres" % f)
		assert_bool(v.has_ink_shadow()).override_failure_message(f).is_true()
		assert_float(v.ink_shadow.r + v.ink_shadow.g + v.ink_shadow.b).is_less(0.5)  # 먹색 (빨강 아님)


func test_decal_and_strip_leave_shadow_records() -> void:
	var dec := VfxDecals.new()
	add_child(auto_free(dec))
	var v: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_lightning.tres")
	dec.burst(v, Vector2.ZERO)
	assert_int(dec.ink_shadow.count()).is_equal(1)
	var t: SkillVfxData = load("res://data/vfx/skill/gw_new/thunder_trail_new.tres")
	dec.strip_for(t, Vector2.ZERO, Vector2(300, 0))
	assert_int(dec.ink_shadow.count()).is_greater_equal(2)  # 띠 + 그을린 길 (StripLight)
	dec.ink_shadow.step(5.0)
	assert_int(dec.ink_shadow.count()).is_equal(0)
	var plain: SkillVfxData = load("res://data/vfx/skill/sejong_meteor.tres")  # 그림자 없는 그림은 그대로
	dec.burst(plain, Vector2.ZERO)
	assert_int(dec.ink_shadow.count()).is_equal(0)


func test_bolt_record_keeps_shadow() -> void:
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	fx.add_bolt(Vector2.ZERO, Vector2(0, 100), 10.0, 0.2, Color.WHITE, 6, 20.0, 1.0, Color(0, 0, 0, 0.5), 2.0)
	assert_int(fx.record_count()).is_equal(1)
	fx.queue_redraw()  # 그리기 경로가 오류 없이 돈다
	await await_idle_frame()


func test_thunder_trail_ink_line_is_art_only() -> void:
	var s := _skill(GW, &"thunder_trail") as ThunderTrailSkill
	assert_float(s.dash_ink_width).is_greater(0.0)
	assert_int(s.damage).is_equal(35)  # 피해 그대로
	var lt := _skill(GW, &"lightning") as LightningSkill
	assert_int(lt.damage).is_equal(40)
	var lv: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_lightning.tres")
	assert_float(lv.bolt_width).is_greater_equal(24.0)
	assert_float(lv.ground_time).is_greater(0.0)  # 그을음


func test_ink_bleed_blooms_scheduled_on_ticks() -> void:
	var s := _skill("res://data/heroes/shin_saimdang.tres", &"ink_bleed") as InkBleedSkill
	assert_object(s.bloom_vfx).is_not_null()
	assert_object(s.end_bloom_vfx).is_not_null()
	var ctx := SkillContext.new()
	assert_int(s.blooms(ctx, Vector2.ZERO, Vector2(300, 0))).is_equal(0)  # 영웅 없으면 아무것도 안 함


func test_orbit_glyphs_over_enemies_and_write_ticks() -> void:
	var s := _skill("res://data/heroes/sejong.tres", &"jeongeum") as JeongeumSkill
	assert_int(s.over_z).is_greater_equal(0)
	var o := OrbitGlyphs.new()
	o.over_z = s.over_z
	o.glyphs = "ㄱㄴㄷ"
	o.duration = 100.0
	add_child(auto_free(o))
	assert_bool(o.z_as_relative).is_false()
	assert_int(o.z_index).is_equal(s.over_z)
	o._age = 10.0
	assert_int(o._write_sounds()).is_equal(3)
	assert_int(o._write_sounds()).is_equal(3)  # 한 글자 한 번씩


func test_pado_pillar_art_only() -> void:
	var s := _skill("res://data/heroes/yi_sun_sin.tres", &"pado") as PadoSkill
	assert_object(s.pillar_vfx).is_null()  # 12-18 '칼질 우선': 물기둥 그림 지움, 흔들림은 남음
	assert_float(s.pillar_shake).is_greater(0.0)
	assert_int(s.damage_per_hit).is_equal(10)
	var bare := PadoSkill.new()
	assert_bool(bare.pillar(SkillContext.new(), Vector2.ZERO)).is_false()


## 성좌진 (사용자 2026-12-04): 별 1.4배, 꼬리 별비로 내리는 시간 길게 (맞는 때는 그대로), 별빛 선 굵게.
func test_constellation_bigger_longer_thicker_art_only() -> void:
	var s := _skill("res://data/heroes/sejong.tres", &"constellation") as ConstellationSkill
	assert_float(s.rain_sizes[0]).is_greater_equal(220.0)
	assert_float(s.rain_linger).is_greater(0.0)
	assert_float(s.fall_delay).is_equal_approx(0.35, 0.001)  # 12-08 사용자 '별 내리는 게 길어져야 돼': 가득 별 내림 3초 이상
	assert_float(s.star_step).is_equal_approx(0.28, 0.001)
	assert_float(s.star_step * (s.max_stars - 1) + s.fall_delay + s.core_delay).is_greater_equal(3.0)
	assert_float(s.line_core).is_greater(6.0)
	assert_float(s.line_width).is_equal_approx(62.0, 0.001)  # 판정 폭 그대로


## v3 (사용자 2026-12-04 "딜은 그대로 두고 범위·시간·속도로", 영웅마다 자기 축): 한 타 피해 그대로, 1초 타 수 순서 순신 > 세종 ≈ 사임당 > 광개토.
func test_v3_rhythm_keeps_damage_and_order() -> void:
	var yi: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var gw: HeroData = load(GW)
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var sa: HeroData = load("res://data/heroes/shin_saimdang.tres")
	assert_int(gw.attack.melee_damage).is_equal(21)
	assert_int(sj.attack.ranged_damage).is_equal(12)
	assert_int(sa.attack.melee_damage).is_equal(11)
	var per_sec := func(interval: float, d: BasicAttackData) -> float:  # 쓰는 동작만 (광개토 12-15: 2·3타)
		var m := d.step_gap_mults.slice(d.chain_first_step - 1)
		var sum := 0.0
		for v in m:
			sum += v
		return m.size() / (interval * sum)
	var y: float = per_sec.call(yi.attack.melee_interval, yi.attack)
	var g: float = per_sec.call(gw.attack.melee_interval, gw.attack)
	var s: float = per_sec.call(sj.attack.ranged_interval, sj.attack)
	var a: float = per_sec.call(sa.attack.melee_interval, sa.attack)
	assert_float(y).is_greater(s)
	assert_float(s).is_greater_equal(a - 0.5)
	assert_float(a).is_greater(g)


func test_hard_hit_only_on_hard_enemies_and_gwanggaeto() -> void:
	var gw: HeroData = load(GW)
	assert_object(gw.hard_hit).is_not_null()
	assert_float(gw.hard_hit.mid_freeze_scale).is_greater(0.5)
	assert_object((load("res://data/heroes/shin_saimdang.tres") as HeroData).hard_hit).is_null()
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres")
	assert_bool(HardHit.is_hard(e)).is_false()
	e.data = load("res://data/enemies/waegun_elite.tres")
	assert_bool(HardHit.is_hard(e)).is_true()
	assert_float(HardHit.mid_freeze_of(null)).is_equal(-1.0)


func test_sejong_ring_then_forks_outside() -> void:
	var sj: HeroData = load("res://data/heroes/sejong.tres")
	var d := sj.attack.duplicate() as BasicAttackData
	d.ranged_splash_fork_gap = 0.0
	assert_float(d.ranged_splash_ring).is_greater(0.0)
	var mk := func(pos: Vector2) -> Enemy:
		var en: Enemy = load("res://scenes/enemy.tscn").instantiate()
		en.data = load("res://data/enemies/jurchen_soldier.tres")
		add_child(auto_free(en))
		en.set_physics_process(false)
		en.global_position = pos
		return en
	var hit: Enemy = mk.call(Vector2.ZERO)
	var r1: Enemy = mk.call(Vector2(30, 0))
	var r2: Enemy = mk.call(Vector2(-35, 10))
	var f1: Enemy = mk.call(Vector2(100, 0))
	var f2: Enemy = mk.call(Vector2(0, 110))
	var hp := [r1.health.current, r2.health.current, f1.health.current, f2.health.current]
	var pr: Projectile = load("res://scenes/projectile.tscn").instantiate()
	pr.splash_radius = d.ranged_splash_radius
	pr.splash_damage = 6
	pr.splash_fork = d
	add_child(auto_free(pr))
	assert_int(pr.splash(hit)).is_equal(4)  # 둘레 둘 + 갈래 둘 (둘레 적은 갈래가 다시 안 때림)
	assert_int(r1.health.current).is_equal(hp[0] - 6)
	assert_int(r2.health.current).is_equal(hp[1] - 6)
	assert_int(f1.health.current).is_equal(hp[2] - 6)
	assert_int(f2.health.current).is_equal(hp[3] - 6)


func test_saimdang_heavy_pool_slow_only() -> void:
	var sa: HeroData = load("res://data/heroes/shin_saimdang.tres")
	assert_float(sa.attack.heavy_pool_time).is_greater(0.0)
	assert_float(sa.attack.heavy_pool_slow).is_less(1.0)
	assert_float(sa.attack.heavy_launch_px).is_less_equal(70.0)
	var bare := BasicAttackData.new()
	assert_bool(MeleeStrike.ink_pool(auto_free(AutoAttack.new()), Vector2.ZERO, bare)).is_false()


## 묵직함 간격: gap 안 한 번, 시계가 뒤로 가면(새 판·다음 시뮬 씨앗) 새로 셈 (검토: 정적 _last_ms가 씨앗 사이로 넘어오던 것).
func test_hard_hit_gap_once_and_resets_on_new_clock() -> void:
	HardHit.reset()
	assert_bool(HardHit.fires(1000, 0.25)).is_true()
	assert_bool(HardHit.fires(1100, 0.25)).is_false()
	assert_bool(HardHit.fires(1260, 0.25)).is_true()
	assert_bool(HardHit.fires(40, 0.25)).is_true()  # 새 판 (시계 0부터)
	HardHit.reset()
	assert_bool(HardHit.fires(0, 0.25)).is_true()
	var src := FileAccess.get_file_as_string("res://tests/boss_sim.gd")
	assert_bool(src.contains("SimGlobals.reset()")).is_true()
	src = FileAccess.get_file_as_string("res://tests/sim_globals.gd")
	assert_bool(src.contains("HardHit.reset()")).is_true()  # 시뮬 전역 비우기에 들어 있음
	var hh := FileAccess.get_file_as_string("res://scripts/combat/hard_hit.gd")
	assert_bool(hh.contains("launch.active()")).is_true()  # 큰 기술의 크게 날리기를 덮지 않음
	HardHit.reset()
