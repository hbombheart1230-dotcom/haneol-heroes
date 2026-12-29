extends GdUnitTestSuite
## 노량 쇠사슬 올가미 (37, ChainSnareFx): 맞는 틀에 닿고, 묶인 동안만 팽팽하고, 고리는 길이와 상관없이 같은 크기.

const DT := 1.0 / 60.0

var player: Player
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	var f := auto_free(Feedback.new()) as Feedback
	f.fx = auto_free(FxLayer.new())
	add_child(f.fx)
	add_child(f)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 300)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	Feedback.instance = _was


func _snare() -> EnemyAttackData:
	for d: EnemyAttackData in (load("res://data/enemies/ny_flagship_captain.tres") as EnemyData).patterns:
		if d.root_time > 0.0:
			return d
	return null


func _open(d: EnemyAttackData, stage := "noryang_1598") -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = (load("res://data/enemies/ny_flagship_captain.tres") as EnemyData).duplicate()
	e.data.attack_fx = e.data.attack_fx.at_home((load("res://data/stages/%s.tres" % stage) as StageTheme).element)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.attack.data = d
	e.attack.state = EnemyAttack.State.READY
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	return e


## 예고 끝까지 흘려 보낸다.
func _wind(e: Enemy, v: ChainSnareFx) -> void:
	v.set_process(false)
	for i in 300:
		if e.attack.strike_left() <= DT:
			break
		e.attack._timer -= DT
		v._process(DT)


func test_only_binding_moves_use_links() -> void:
	var b := (load("res://data/stages/noryang_1598.tres") as StageTheme).element.elite
	assert_bool(EliteBrush.chains(b, _snare())).is_true()
	assert_bool(EliteBrush.chains(b, load("res://data/enemies/draw/noryang_mid/hook_pull.tres"))).is_true()
	assert_bool(EliteBrush.chains((load("res://data/stages/mukpodo_garden.tres") as StageTheme).element.elite, _snare())).is_false()  # 풀벌레 전장은 제 끄는 획
	var stab := _snare().duplicate() as EnemyAttackData
	stab.move_tag = &"창1"
	assert_bool(EliteBrush.chains(b, stab)).is_false()
	assert_bool(EliteBrush.cuts(b, stab)).is_true()


func test_chain_reaches_on_the_hit_and_holds_while_rooted() -> void:
	var d := _snare()
	var e := _open(d)
	assert_object(EliteBrush.of(e)).is_not_null()
	var v := ChainSnareFx.arm(e)
	assert_object(v).is_not_null()
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.WAIT)
	_wind(e, v)
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.FLY)
	assert_float(v._tip.distance_to(v._end)).is_less(v._from.distance_to(v._end) * 0.25)
	assert_bool(StrikeLead.fits(e, d)).is_false()
	e.attack.last_hit = true
	assert_bool(EliteBrush.strike(e, d)).is_true()
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.HOLD)
	assert_vector(v._tip).is_equal_approx(ChainSnareFx.bite(player.global_position, v._side), Vector2.ONE)
	assert_bool(player.cc_guard.root(e, d.root_time, 0.5)).is_true()
	for i in 20:
		v._process(DT)
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.HOLD)
	assert_float(v._links.d.link_px).is_equal((load("res://data/fx/noryang_snare_links.tres") as ChainLinksData).link_px)
	assert_int(v._links.centres().size()).is_greater(7)
	player.cc_guard.free_root()
	v._process(DT)
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.GONE)
	for i in 30:
		if not v.is_queued_for_deletion():
			v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()


func test_a_miss_reels_in_and_a_broken_windup_shows_nothing() -> void:
	var d := _snare()
	var e := _open(d)
	var v := ChainSnareFx.arm(e)
	_wind(e, v)
	e.attack.last_hit = false
	assert_bool(EliteBrush.strike(e, d)).is_true()
	assert_int(v.phase).is_equal(ChainSnareFx.Phase.REACHING)
	for i in 18:
		if not v.is_queued_for_deletion():
			v._process(DT)
	assert_bool(v.is_queued_for_deletion()).is_true()
	var e2 := _open(d)
	var w := ChainSnareFx.arm(e2)
	w.set_process(false)
	e2.attack.cancel()
	w._process(DT)
	assert_bool(w.is_queued_for_deletion()).is_true()


## 진짜 예고 길로 걸리고, 끌기는 끄는 시간만, 내닫기로 풀면 끊겨 튕긴다.
func test_pull_holds_for_the_drag_and_a_dash_snaps_it() -> void:
	var d: EnemyAttackData = load("res://data/enemies/draw/noryang_mid/hook_pull.tres")
	for dash in [false, true]:
		var e := _open(d)
		EliteBrush.windup(e)
		var v := MetaRef.live(e, ChainSnareFx.META) as ChainSnareFx
		assert_object(v).is_not_null()
		_wind(e, v)
		e.attack.last_hit = true
		assert_bool(EliteBrush.strike(e, d)).is_true()
		for i in 6:
			v._process(DT)
		assert_int(v.phase).is_equal(ChainSnareFx.Phase.HOLD)
		if dash:
			player._dash_time_left = 0.1
			v._process(DT)
			assert_int(v._links.mode).is_equal(ChainLinks.Mode.SNAP)
			player._dash_time_left = 0.0
		else:
			for i in int(d.pull_time / DT):
				v._process(DT)
			assert_int(v._links.mode).is_equal(ChainLinks.Mode.LEFT)
		assert_int(v.phase).is_equal(ChainSnareFx.Phase.GONE)


## 처음 던질 때 멈칫하지 않게: 사슬이 나오는 판만 고리·밧줄 그리는 길을 데운다.
func test_noryang_warms_the_links() -> void:
	assert_array(FxWarmup.collect([load("res://data/stages/noryang_1598.tres")])["flow"]).contains([ChainLinks.SHADER])
	assert_array(FxWarmup.collect([load("res://data/stages/chochungdo.tres")])["flow"]).not_contains([ChainLinks.SHADER])
	for id: String in ["manchuria_395", "silla_relief_400", "four_garrisons_1443"]:  # 쇠도 밧줄도 나오는 전장
		assert_array(FxWarmup.collect([load("res://data/stages/%s.tres" % id)])["flow"]).override_failure_message(id).contains([ChainLinks.SHADER, RopeStrand.SHADER])
	assert_array(FxWarmup.collect([FoeHuntIndex.get_default().element(&"myeongnyang_1597").elite])["flow"]).contains([ChainLinks.SHADER])  # 적장 사냥 싸움 사이
	assert_array(FxWarmup.collect([load("res://data/enemies/draw/sejong_saimdang_mid/fg_lasso.tres")])["flow"]).contains([RopeStrand.SHADER])
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	ChainLinks.warm(host)
	assert_int((host.get_child(0) as ChainLinks).centres().size()).is_greater(1)


## 옛 사슬 그림(창2)은 어느 전장에서도 안 쓴다: 쇠사슬·밧줄이거나 제 원소의 획. 한산은 이 서랍을 쓰는 적이 없어 뺐다 (생기면 chain을 넣는다).
func test_no_stage_falls_back_to_the_old_picture() -> void:
	var pull := (load("res://data/enemies/draw/noryang_mid/hook_pull.tres") as EnemyAttackData)
	for id: String in ["myeongnyang_1597", "noryang_1598", "silla_relief_400", "tsushima_1419", "manchuria_395", "yodong_402",
			"four_garrisons_1443", "gyeongbokgung_1433", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]:
		var b := (load("res://data/stages/%s.tres" % id) as StageTheme).element.elite
		for d: EnemyAttackData in [_snare(), pull]:
			assert_bool(EliteBrush.chains(b, d) or EliteBrush.cuts(b, d) or (d.kind == EnemyAttackData.Kind.PULL and b.pull != null)).override_failure_message(id).is_true()


## 밧줄·덩굴 기술은 쇠 고리가 아니라 꼰 줄로 (갈고리 없이 끝 고리), 고리 셈은 비어 있다.
func test_rope_moves_draw_a_strand() -> void:
	for f: String in ["sejong_saimdang_mid/fg_lasso", "manchuria_mid/bow_snare", "gwanggaeto_mid/vine_snare"]:
		var d: EnemyAttackData = load("res://data/enemies/draw/%s.tres" % f)
		assert_object(d.bind_look).override_failure_message(f).is_not_null()
		var v := ChainSnareFx.arm(_open(d))
		assert_object(v._look).is_same(d.bind_look)
		v.set_process(false)
		v._see(MetaRef.valid(v._boss.get_ref()) as Enemy)
		v._throw()
		for i in 5:
			v._links.tick(DT, v._from, v._end, 1.0)
		assert_object(v._links._rope).is_not_null()
		assert_int(v._links.centres().size()).is_equal(0)
		assert_int(v._links.ropes().size()).is_equal(1)
		assert_int(v._links._soft.size()).is_equal(1)
	var bent := PackedVector2Array([Vector2.ZERO, Vector2(30, 10), Vector2(0, 20), Vector2(0, 60), Vector2(0, 100)])
	var soft := ChainLinks.eased(bent)
	assert_vector(soft[0]).is_equal(bent[0])
	assert_vector(soft[4]).is_equal(bent[4])
	assert_float(absf(soft[1].x - soft[2].x)).is_less(8.0)
	for f: String in ["sejong_saimdang_mid/ts_chain", "gwanggaeto_mid/iron_hook", "manchuria_mid/warrior_hook"]:
		assert_object((load("res://data/enemies/draw/%s.tres" % f) as EnemyAttackData).bind_look).is_null()


## 줄은 판정이 닿는 데까지 간다 (37): 겨눈 뒤 뒤로 걸어도 맞는 틀에 줄 끝이 몸에 있고, 순간이동하지 않는다.
func test_the_line_is_on_the_body_when_it_binds() -> void:
	for f: String in ["manchuria_mid/bow_snare", "noryang_mid/hook_pull", "sejong_saimdang_mid/ts_chain"]:
		var d: EnemyAttackData = load("res://data/enemies/draw/%s.tres" % f)
		player.global_position = Vector2(0, 170)
		var e := _open(d)
		var v := ChainSnareFx.arm(e)
		player.global_position = Vector2(0, minf(d.length - 20.0, 340.0))  # 예고 동안 뒤로
		assert_bool(e.attack.contains(player.global_position)).override_failure_message(f).is_true()
		_wind(e, v)
		var before := v._tip
		e.attack.last_hit = true
		EliteBrush.strike(e, d)
		assert_int(v.phase).is_equal(ChainSnareFx.Phase.HOLD)
		assert_float(before.distance_to(v._tip)).override_failure_message(f).is_less(80.0)  # 한 틀에 날아가는 거리
		v.free()


## 빗나간 줄은 판정 끝까지 마저 날아갔다가 거둔다.
func test_a_missed_line_reaches_the_end_of_the_lane() -> void:
	var d: EnemyAttackData = load("res://data/enemies/draw/manchuria_mid/bow_snare.tres")
	var e := _open(d)
	var v := ChainSnareFx.arm(e)
	_wind(e, v)
	player.global_position += Vector2(300, 0)
	e.attack.last_hit = false
	EliteBrush.strike(e, d)
	var far := 0.0
	for i in 8:
		v._process(DT)
		far = maxf(far, v._tip.y - e.global_position.y)
	assert_float(far).is_greater(d.length * 0.9)
	assert_float(far).is_less_equal(d.length + 1.0)


## 가장자리 빛은 노량(불)·요동(서리)만. 구루시마·이만주 사슬은 그대로.
func test_only_two_stages_have_a_lit_rim() -> void:
	for f: String in ["kur_chain_links", "trap_chain_links", "iron_snare_links"]:
		assert_float((load("res://data/fx/%s.tres" % f) as ChainLinksData).rim.a).is_equal(0.0)
	assert_float((load("res://data/fx/noryang_snare_links.tres") as ChainLinksData).rim.a).is_greater(0.0)


## 경복궁·4군 찌르기: 신라와 같은 꽉 찬 붓 획 (먹이 판정 폭의 3할 넘게), 먹 끝은 판정 폭 밖 15%까지.
func test_thrust_ink_is_thick_and_inside_the_limit() -> void:
	for id: String in ["gyeongbokgung_1433", "four_garrisons_1443", "silla_relief_400", "yodong_402", "manchuria_395", "tsushima_1419", "noryang_1598"]:
		var b := (load("res://data/stages/%s.tres" % id) as StageTheme).element.elite
		var img := b.cut.body_tex.get_image()
		if img.is_compressed():
			img.decompress()
		var size := img.get_size()
		var far := 0.0
		var ink := 0
		for x in range(0, int(size.x * b.cut.tex_end), 8):
			for y in range(0, size.y, 2):
				if img.get_pixel(x, y).a > 0.3:
					ink += 1
					far = maxf(far, absf((y + 0.5) / size.y - 0.5) * 2.0)
		assert_float(far * b.cut_wide).override_failure_message(id).is_less_equal(1.15)
		assert_float(float(ink) / (ceilf(size.x * b.cut.tex_end / 8.0) * size.y / 2.0) * b.cut_wide).override_failure_message(id).is_greater(0.3)
