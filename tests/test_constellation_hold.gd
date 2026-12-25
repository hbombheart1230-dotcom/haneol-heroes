extends GdUnitTestSuite
## 세종 성좌진 남는 별자리 (사용자 2026-12-07 "성좌진 더 시간 늘려줘, 비루해", ConstellationHold):
## 별이 다 박힌 뒤 모은 만큼 더 남아 hold_pulse초마다 선 위 적에게 별빛 한 타 (한 타 피해 그대로), 화면에 남는 시간 1.5~2배.

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


## [run, 적 목록, 스킬]. hold = false면 남는 시간을 비운 사본.
func _rig(charge: float, at: Array[Vector2], hold := true) -> Array:
	BossSim.reset_globals()
	var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = hero
	add_child(p)
	p.set_physics_process(false)
	p.facing = Vector2.RIGHT
	var d := (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate() as EnemyData
	d.max_hp = 100000
	var list: Array = []
	for pos in at:
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = d
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = pos
		list.append(e)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return list
	var sk := SkillGrowthData.get_default().scaled_def(hero.kit.charge).duplicate() as ConstellationSkill
	if not hold:
		sk.hold_by_stage = PackedFloat32Array()
	ctx.skill = sk
	return [sk.cast(ctx, charge), list, sk]


## 끝날 때까지 (초).
func _run_out(run: SkillRun) -> float:
	var t := 0.0
	while not run.finished and t < 6.0:
		run.tick(DT)
		for n in get_children():
			if n is WaveRake:
				(n as WaveRake)._physics_process(DT)
		t += DT
	return t


func test_hold_is_data_and_grows_with_charge() -> void:
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_int(sk.hold_by_stage.size()).is_equal(4)
	for i in range(1, sk.hold_by_stage.size()):
		assert_float(sk.hold_by_stage[i]).is_greater(sk.hold_by_stage[i - 1])
	assert_float(sk.hold_for(1.0)).is_equal_approx(sk.hold_by_stage[3], 0.001)
	assert_float(sk.hold_for(0.0)).is_equal_approx(sk.hold_by_stage[0], 0.001)
	assert_float(sk.hold_hit_ratio * sk.damage).is_equal_approx(float(sk.damage) / sk.twinkle_hits, 0.6)  # 한 타 = 별빛 한 타 몫


## 별이 다 박히고 유성이 끝난 뒤 모은 만큼(hold_for) 더 남는다 (화면에 남는 시간은 보고서: 다 모음 약 0.9 → 1.7초).
func test_lasts_longer_by_hold() -> void:
	for c in [0.0, 1.0]:
		var a := _rig(c, [] as Array[Vector2], false)
		var old_t := _run_out(a[0])
		var b := _rig(c, [] as Array[Vector2], true)
		var new_t := _run_out(b[0])
		var sk: ConstellationSkill = b[2]
		print("[hold] charge %.1f old %.2fs new %.2fs (+여운 %.1f)" % [c, old_t, new_t, sk.hold_fade])
		assert_float(new_t - old_t).override_failure_message("charge %.1f %.2f→%.2f" % [c, old_t, new_t]).is_equal_approx(sk.hold_for(c), 3.0 * DT)
		await get_tree().process_frame


## 선 위 적은 별빛이 흐를 때마다 한 타씩 (펄스마다 한 번), 선 밖 적은 안 맞음.
func test_pulses_hit_line_enemies_once_each() -> void:
	var r := _rig(1.0, [Vector2(150, 0), Vector2(150, 2000)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	var sk: ConstellationSkill = r[2]
	var on: Enemy = (r[1] as Array)[0]
	var off: Enemy = (r[1] as Array)[1]
	_run_out(run)
	assert_object(run.hold).is_not_null()
	assert_int(run.hold.pulses).is_equal(run.hold.total)  # 프레임과 무관 (12-08)
	var lost_with := on.health.max - on.health.current
	var r2 := _rig(1.0, [Vector2(150, 0)] as Array[Vector2], false)
	_run_out(r2[0])
	var e2: Enemy = (r2[1] as Array)[0]
	var lost_without := e2.health.max - e2.health.current
	assert_int(lost_with - lost_without).is_equal(run.hold.pulses * roundi(sk.damage * sk.hold_hit_ratio))
	assert_int(off.health.max - off.health.current).is_equal(0)
	await get_tree().process_frame


## 남는 시간이 비면 예전처럼 별이 다 박히고 유성이 끝나면 바로 끝 (펄스 없음).
func test_empty_hold_is_old() -> void:
	var r := _rig(1.0, [Vector2(150, 0)] as Array[Vector2], false)
	var run := r[0] as ConstellationSkill.StarChainRun
	_run_out(run)
	assert_bool(run.finished).is_true()
	assert_int(run.hold.pulses).is_equal(0)
	await get_tree().process_frame


## 남아 있는 동안 그만두면 (구역 넘기) 더 치지 않는다.
func test_cancel_during_hold() -> void:
	var r := _rig(1.0, [Vector2(150, 0)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	var t := 0.0
	while run.hold == null and t < 5.0:  # 12-08 가득 별 내림 약 3초 뒤에 남는 별자리
		run.tick(DT)
		t += DT
	assert_object(run.hold).is_not_null()
	var e: Enemy = (r[1] as Array)[0]
	var before := e.health.current
	assert_bool(run.cancel()).is_true()
	for i in 60:
		run.tick(DT)
	assert_int(e.health.current).is_equal(before)
	await get_tree().process_frame


## 발동 알림(소리·점수)은 별이 다 박히고 남기 시작할 때 한 번 (남는 동안 끝나지 않아도, 끝에 다시 없음 — 검토).
func test_announce_once_when_hold_starts() -> void:
	var r := _rig(1.0, [Vector2(150, 0)] as Array[Vector2])
	var run := r[0] as ConstellationSkill.StarChainRun
	var runs := SkillRuns.new()
	runs.add(0, run)
	var calls := [0]
	var early := [false]
	var on_done := func(_slot: int, _hits: int) -> void:
		calls[0] += 1
		early[0] = not run.finished
	var t := 0.0
	while runs.size() > 0 and t < 4.0:
		runs.tick(DT, on_done)
		t += DT
	assert_int(calls[0]).is_equal(1)
	assert_bool(early[0]).is_true()
	await get_tree().process_frame


## 피해 배율(TapCombo.scaled_def)은 damage에만 한 번: 남는 별자리 한 타 비율 칸은 그대로 (검토 — 이름에 damage가 들어 두 번 곱해지던 것).
func test_hold_ratio_not_scaled_twice() -> void:
	var base := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	var s := TapCombo.scaled_def(base, 2.0) as ConstellationSkill
	assert_float(s.hold_hit_ratio).is_equal_approx(base.hold_hit_ratio, 0.0001)


## 펄스 수는 프레임에 묶이지 않는다 (12-08 고침: 60fps에서 0.9초가 2번, 240fps 3번이던 것). 남는 시간 ÷ hold_pulse 번.
func test_pulse_count_is_frame_independent() -> void:
	var sk := (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).kit.charge as ConstellationSkill
	for hold: float in [0.55, 0.7, 0.9, 2.4]:
		var want := floori(hold / sk.hold_pulse + 0.001)
		for dt: float in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 120.0, 1.0 / 240.0]:
			var ctx := SkillContext.new()
			ctx.enemy_source = func() -> Array: return []
			var h := ConstellationHold.new(sk, ctx, PackedVector2Array([Vector2.ZERO, Vector2(300, 0)]), hold)
			var guard := 0
			while not h.done() and guard < 5000:
				h.tick(dt)
				guard += 1
			assert_int(h.pulses).override_failure_message("hold %.2f dt %.4f" % [hold, dt]).is_equal(want)


## 가득(0.9초) = 3번: 60fps 고정 틱에서도.
## 가득 버티기 ÷ 펄스 간격만큼 (18.2 가득 0.9초 = 3번, 12-08 사용자 '나' 2.4초 = 8번) — 60fps에서 하나도 빠지지 않는다.
func test_full_hold_pulses_every_step_at_60fps() -> void:
	var sk := (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).kit.charge as ConstellationSkill
	var ctx := SkillContext.new()
	ctx.enemy_source = func() -> Array: return []
	var h := ConstellationHold.new(sk, ctx, PackedVector2Array([Vector2.ZERO, Vector2(300, 0)]), sk.hold_for(1.0))
	while not h.done():
		h.tick(DT)
	assert_int(h.pulses).is_equal(floori(sk.hold_for(1.0) / sk.hold_pulse + 0.001))
	assert_int(h.pulses).is_greater_equal(3)


## 새 그림 (hold_look.seam, 30): 고동마다(마지막도) 빛이 번지고, 끝나면 아물어 스스로 사라진다. 맞는 수와 고동 수는 그대로, 구역을 넘으면 바로 없어진다.
func test_seam_closes_and_leaves_nothing() -> void:
	var sk := (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).kit.charge as ConstellationSkill
	sk.hold_look.seam = true
	var ctx := SkillContext.new()
	ctx.enemy_source = func() -> Array: return []
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	ctx.fx = fx
	var pts := PackedVector2Array([Vector2(50, 20), Vector2(50, 20), Vector2(300, 0), Vector2(200, 200)])
	var h := ConstellationHold.new(sk, ctx, pts, 0.9)
	var art := _seam_in(fx)
	assert_object(art).is_not_null()
	assert_float(art.width).is_equal_approx(sk.line_width + sk.line_edge_px * 2.0, 0.01)
	assert_int((art.material as ShaderMaterial).get_shader_parameter("count")).is_equal(3)  # 겹친 점은 빠진다
	assert_vector(art.position).is_equal(pts[0])
	while not h.done():
		h.tick(DT)
		art._process(DT)
	assert_int(h.pulses).is_equal(3)
	assert_bool(art.shutting).is_true()
	assert_float(art._beat).is_less(0.05)  # 마지막 고동도 번쩍인 뒤 아문다
	for i in 60:
		art._process(DT)
	assert_bool(art.is_queued_for_deletion()).is_true()
	var h2 := ConstellationHold.new(sk, ctx, pts, 0.9)
	await get_tree().process_frame
	var art2 := _seam_in(fx)
	h2.cancel()
	assert_bool(art2.is_queued_for_deletion()).is_true()


func _seam_in(fx: Node) -> ConstellationSeam:
	for n in fx.get_children():
		if n is ConstellationSeam and not n.is_queued_for_deletion():
			return n
	return null


## 켜면 판 시작에 미리 데운다 (첫 성좌진에 셰이더를 짜느라 멈칫하지 않게).
func test_seam_shader_is_warmed_only_when_on() -> void:
	var look := ConstellationHoldLook.new()
	assert_object(FxWarmup.flow_shader(look)).is_null()
	look.seam = true
	assert_object(FxWarmup.flow_shader(look)).is_same(ConstellationSeam.SHADER)


## 켜도 싸움은 그대로: 같은 자리 · 같은 적에게 준 피해, 맞은 수, 고동 수, 끝나는 틱이 끈 것과 같다. 끄면 새 그림이 안 생긴다.
func test_seam_changes_no_damage_hits_or_time() -> void:
	var got := []
	for on: bool in [false, true]:
		var row := _rig(1.0, [Vector2(60, 0), Vector2(150, 30), Vector2(260, -40), Vector2(330, 60)] as Array[Vector2])
		var sk: ConstellationSkill = row[2]
		sk.hold_look = sk.hold_look.duplicate()
		sk.hold_look.seam = on
		var foes: Array = row[1]
		var fx: FxLayer = auto_free(FxLayer.new())
		add_child(fx)
		var ctx := SkillContext.new()
		ctx.fx = fx
		ctx.hit_stop_enabled = false
		ctx.enemy_source = func() -> Array: return foes
		ctx.skill = sk
		var h := ConstellationHold.new(sk, ctx, PackedVector2Array([Vector2.ZERO, Vector2(180, 20), Vector2(340, -10)]), sk.hold_for(1.0))
		assert_bool(_seam_in(fx) != null).is_equal(on)
		var ticks := 0
		var hits := 0
		while not h.done():
			hits += h.tick(DT)
			ticks += 1
		got.append([foes.map(func(e: Enemy) -> int: return e.health.current), hits, h.pulses, ticks])
	assert_int(got[0][1]).is_greater(0)
	assert_array(got[1]).is_equal(got[0])


## 진행이 도중에 사라져 close가 안 와도 스스로 아물어 없어진다. 점이 넘치면 앞 점들만 (오류 없이).
func test_seam_heals_by_itself_and_caps_points() -> void:
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var many := PackedVector2Array()
	for i in 40:
		many.append(Vector2(i * 20.0, 0.0))
	var art := ConstellationSeam.open(fx, many, 100.0, 0.5)
	assert_int(art._pts.size()).is_equal(ConstellationSeam.CAP)
	for i in 120:
		art._process(DT)
	assert_bool(art.shutting).is_true()
	assert_bool(art.is_queued_for_deletion()).is_true()
