extends GdUnitTestSuite
## 세종 4번 성좌진 겨눔·넓게·화면 안 (test_star_shower에서 나눔) + 쓰러짐 때 발동 알림 없음.

const HERO := "res://data/heroes/sejong.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const DT := 1.0 / 60.0


func after_test() -> void:
	BossSim.reset_globals()


## 유성우 도중 영웅이 쓰러지면 발동 알림(skill_cast: 점수·소리)이 나지 않는다 (구역 넘기 cancel_runs와 같게). 안 쓰러지면 한 번.
func test_death_mid_shower_emits_no_skill_cast() -> void:
	for die in [false, true]:
		var hero := ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = hero
		add_child(p)
		p.set_physics_process(false)
		p.facing = Vector2.RIGHT
		var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
		e.data = (ResourceLoader.load(SOLDIER, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData).duplicate()
		e.data.max_hp = 100000
		e.target = p
		add_child(e)
		e.set_physics_process(false)
		e.global_position = Vector2(150, 0)
		var caster: SkillCaster = auto_free(SkillCaster.new())
		caster.player = p
		caster.kit = hero.kit
		caster.projectile_scene = PROJECTILE_SCENE
		caster.world = self
		caster.hit_stop_enabled = false
		caster.enemy_source = func() -> Array: return [e]
		add_child(caster)
		caster.set_physics_process(false)
		var casts := [0]
		caster.skill_cast.connect(func(slot: SkillCaster.Slot, _h: int) -> void:
			if slot == SkillCaster.Slot.CHARGE:
				casts[0] += 1)
		caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		assert_int(casts[0]).is_equal(0)  # 유성이 다 떨어져야 끝난다
		for i in 6:
			caster.tick(DT, i * DT)
		if die:
			p.health.kill()
		for i in 200:
			caster.tick(DT, (i + 6) * DT)
		assert_int(casts[0]).override_failure_message("die=%s casts=%d" % [die, casts[0]]).is_equal(0 if die else 1)
	await get_tree().process_frame


## 넓게 (aim_body_reach): 가까운 적을 겨눠도 가운데 별들은 reach까지 퍼지고, 마지막 별은 겨눈 자리 그대로. 0이면 예전 모양.
func test_wide_body_keeps_last_star_on_target() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	assert_float(sk.aim_body_reach).is_greater_equal(1.0)  # 세종 데이터: 넓게
	assert_float(sk.aim_view_margin).is_greater_equal(0.0)
	var near := 240.0
	var wide := sk.star_points(Vector2.ZERO, Vector2.UP, 7, near)
	assert_vector(wide[6]).is_equal_approx(Vector2.UP * near, Vector2.ONE * 0.01)
	sk.aim_body_reach = 0.0
	var old := sk.star_points(Vector2.ZERO, Vector2.UP, 7, near)
	assert_vector(old[6]).is_equal_approx(Vector2.UP * near, Vector2.ONE * 0.01)
	var span := func(pts: PackedVector2Array) -> float:
		var far := 0.0
		for i in pts.size() - 1:
			far = maxf(far, pts[i].length())
		return far
	assert_float(span.call(wide)).is_greater(span.call(old) * 1.8)


## 겨눈 적이 있으면(keep_last) 화면 안으로 당기기는 가운데 별만: 마지막 별(겨눈 적)은 화면 가장자리 밖이어도 그 자리 그대로.
func test_view_clamp_keeps_last_star() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var ctx := SkillContext.new()
	ctx.player = p
	var c := cam.get_screen_center_position()
	var out := c + Vector2(100000, 0)
	var pts := sk.in_view(ctx, PackedVector2Array([out, out]), true)
	assert_float(pts[0].x).is_less(out.x)  # 가운데 별은 화면 안으로
	assert_vector(pts[1]).is_equal(out)  # 마지막 별은 그대로


## 끌어 겨눔·대상 없음(far ≤ 0)이면 마지막 별도 화면 안으로 (큰 별·터짐이 화면 밖에서 나지 않게).
func test_view_clamp_pulls_last_star_when_not_on_target() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var ctx := SkillContext.new()
	ctx.player = p
	var c := cam.get_screen_center_position()
	var pts := sk.star_points(c, Vector2.UP.rotated(1.2), sk.max_stars)  # 끌어 겨눔: far 없음, 옆으로 멀리
	var out := sk.in_view(ctx, pts.duplicate())
	var half := get_viewport().get_visible_rect().size / cam.zoom * 0.5 - Vector2.ONE * sk.aim_view_margin
	for q in out:
		assert_bool(absf(q.x - c.x) <= half.x + 0.01 and absf(q.y - c.y) <= half.y + 0.01) \
			.override_failure_message("화면 밖: %s" % q).is_true()


## 화면 안으로 당길 때 별자리 모양을 지킨다 (사용자 결정 2026-12-02): 세로 화면처럼 좁은 상자에서도 별 사이 간격 비율이 그대로
## (가장자리에 한 점으로 몰리지 않음). 세종 데이터는 끔 (2026-12-02 다시: 줄이면 별이 우두머리 위로 몰려 부르기 몫이 큼 —
## 화면 밖 별은 버림 view_drop_outside, 이 시험은 모양 지키기 길만 본다).
func test_view_pull_keeps_shape_in_narrow_portrait_box() -> void:
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_bool(sk.view_keep_shape).is_true()  # 12-08 실측: 버리면 세로에서 가득 7 → 4별 → 모양째 줄이기로
	var origin := Vector2.ZERO
	var pts := sk.star_points(origin, Vector2.UP.rotated(0.9), sk.max_stars)  # 옆으로 비스듬히, 멀리
	var lo := Vector2(-250, -550)  # 세로 화면 상자 (가로 좁음)
	var hi := Vector2(250, 550)
	var k := ConstellationSkill.fit_scale(origin, pts, lo, hi)
	assert_float(k).is_between(0.05, 1.0)
	var shrunk := PackedVector2Array()
	for p in pts:
		shrunk.append(origin + (p - origin) * k)
	for q in shrunk:
		assert_bool(q.x >= lo.x - 0.01 and q.x <= hi.x + 0.01 and q.y >= lo.y - 0.01 and q.y <= hi.y + 0.01).is_true()
	for i in pts.size() - 1:  # 간격 비율 그대로 = 모양 그대로
		assert_float(shrunk[i].distance_to(shrunk[i + 1])).is_equal_approx(pts[i].distance_to(pts[i + 1]) * k, 0.01)
	var min_gap := func(a: PackedVector2Array) -> float:
		var m := INF
		for i in a.size() - 1:
			m = minf(m, a[i].distance_to(a[i + 1]))
		return m
	assert_float(min_gap.call(shrunk)).is_greater(5.0)  # 한 점으로 몰리지 않음 (줄인 비율만큼 고르게 좁아질 뿐)


func test_fit_scale_is_one_when_already_inside() -> void:
	var pts := PackedVector2Array([Vector2(10, -20), Vector2(-30, -60)])
	assert_float(ConstellationSkill.fit_scale(Vector2.ZERO, pts, Vector2(-100, -100), Vector2(100, 100))).is_equal(1.0)


## 세종이 화면 가장자리(벽 앞)·상자 밖에 서 있어도 별자리가 한 점으로 오그라들지 않는다 (검토 2026-12-02): 별 사이가 벌어져 있다.
func test_view_pull_near_edge_does_not_collapse() -> void:
	var sk := (load(HERO) as HeroData).kit.charge.duplicate() as ConstellationSkill
	sk.view_drop_outside = false  # 모양 지키며 줄이는 길 시험 (세종 데이터는 버림)
	sk.view_keep_shape = true
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var ctx := SkillContext.new()
	ctx.player = p
	var c := cam.get_screen_center_position()
	var half := get_viewport().get_visible_rect().size / cam.zoom * 0.5 - Vector2.ONE * sk.aim_view_margin
	for edge_off in [-20.0, 30.0]:  # 상자 안 20px · 상자 밖 30px
		p.global_position = c + Vector2(half.x + edge_off, 0)
		var pts := sk.star_points(p.global_position, Vector2.RIGHT.rotated(-0.3), sk.max_stars)  # 벽 쪽으로
		var out := sk.in_view(ctx, pts.duplicate())
		var widest := 0.0
		for i in out.size():
			for j in range(i + 1, out.size()):
				widest = maxf(widest, out[i].distance_to(out[j]))
		assert_float(widest).override_failure_message("오그라듦 (off %.0f): %.1f" % [edge_off, widest]).is_greater(100.0)
		for q in out:
			assert_bool(absf(q.x - c.x) <= half.x + 0.01 and absf(q.y - c.y) <= half.y + 0.01).is_true()


## 화면 밖 별은 버림 (메인 결정 2026-12-02): 상자 안 별만 남고, 겨눈 마지막 별은 그대로, 다 밖이면 하나는 가장자리에.
## 12-08 실측: 세로 화면에서 가득 7별이 4별만 남아 별 내림이 짧았다 → 세종 데이터는 모양째 줄이기(view_keep_shape)로 (버림 길은 그대로 시험).
func test_drop_outside_keeps_inside_and_last_star() -> void:
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_bool(sk.view_drop_outside).is_false()
	assert_bool(sk.view_keep_shape).is_true()
	var lo := Vector2(-100, -100)
	var hi := Vector2(100, 100)
	var pts := PackedVector2Array([Vector2(10, 0), Vector2(300, 0), Vector2(-50, 50), Vector2(0, -400), Vector2(500, 500)])
	var out := ConstellationSkill.drop_outside(pts, 4, lo, hi)
	assert_array(Array(out)).is_equal([Vector2(10, 0), Vector2(-50, 50), Vector2(500, 500)])
	var none := ConstellationSkill.drop_outside(PackedVector2Array([Vector2(300, 0), Vector2(0, 400)]), 2, lo, hi)
	assert_array(Array(none)).is_equal([Vector2(100, 0)])


## 끌어 고른 조준만 가로로 화면 밖까지 (사용자 12-10 '조준할 때 가로가 답답해'): 가로 끝 = 화면 반폭 × aim_view_wide, 세로 끝은 그대로.
## 부르기(wide 1)는 예전 화면 상자 그대로 (820px 우두머리 몰림 다시 안 생기게).
func test_drag_aim_reaches_wider_sideways_only() -> void:
	var sk := (load(HERO) as HeroData).kit.charge as ConstellationSkill
	assert_float(sk.aim_view_wide).is_greater(1.0)
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	var c := CameraView.center(cam)
	var half := CameraView.half(get_viewport(), cam) - Vector2.ONE * sk.aim_view_margin
	assert_float(sk.view_reach(cam, c, Vector2.RIGHT)).is_equal_approx(half.x, 0.5)
	assert_float(sk.view_reach(cam, c, Vector2.RIGHT, sk.aim_view_wide)).is_equal_approx(half.x * sk.aim_view_wide, 0.5)
	assert_float(sk.view_reach(cam, c, Vector2.UP, sk.aim_view_wide)).is_equal_approx(half.y, 0.5)
