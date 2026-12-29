extends GdUnitTestSuite
## 광개토 2·3장 중간 우두머리 여섯 '한 수' (gwanggaeto_2_3_mid_moves.md): 요동 돌격 기병 끌림·성벽 명궁 동료·뿔나팔 깨우기,
## 신라 창 장 큰 기술·궁수 장 나무 방패·무당 넋 일으키기. 계기는 기술 꼴 태그(gather·auto·big)·기절·쓰러짐·동료.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const DT := 1.0 / 60.0
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 문서 §4 표 (gather·auto·big 태그만).
const TABLE := {
	"yi_sun_sin": {"tap": ["gather"], "charge": ["big"], "counter": ["big"]},
	"gwanggaeto": {"dash": ["gather"], "charge": ["auto", "big"], "counter": ["big"]},
	"sejong": {"tap": ["auto"], "dash": ["auto"], "charge": ["big"], "counter": ["big"]},
	"shin_saimdang": {"tap": ["auto"], "charge": ["big"], "counter": ["big"]},
}

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100
	player.health.current = 100
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2  # 지옥: 영웅 읽기·아군과 합 모두 켜짐 (보통 압박 판은 test_move_tier)
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.active_windups = 0


func _spawn(id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _ready_now(e: Enemy) -> void:
	e.attack.set("_cooldown", 0.0)
	e.attack.hold_left = 0.0


func _run_until_windup(e: Enemy, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		e._physics_process(DT)
		if e.attack.state == EnemyAttack.State.WINDUP:
			return true
		t += DT
	return false


func test_hero_tags_match_table() -> void:
	for h in HEROES:
		var kit := (load("res://data/heroes/%s.tres" % h) as HeroData).kit
		for slot in ["tap", "dash", "charge", "counter"]:
			var want: Array = (TABLE[h].get(slot, []) as Array).duplicate()
			var got := Array((kit.get(slot) as SkillDef).counter_tags).filter(func(t: String) -> bool: return t in ["gather", "auto", "big"])
			want.sort()
			got.sort()
			assert_array(got).override_failure_message("%s %s" % [h, slot]).is_equal(want)


func test_hero_cues() -> void:
	var kit := player.hero.kit
	HeroCues.note_cast(player, kit.tap)  # 뇌진격: big 아님
	assert_float(HeroCues.big_at(player)).is_equal(-1.0)
	HeroCues.note_cast(player, kit.charge)  # 낙뢰
	assert_float(HeroCues.big_at(player)).is_greater_equal(0.0)
	var ally: Player = auto_free(Player.new())
	ally.set_meta(&"ally_hero", true)
	HeroCues.note_cast(ally, kit.charge)  # 동료 몸은 안 적음
	assert_float(HeroCues.big_at(ally)).is_equal(-1.0)
	var s := _spawn("waegun_soldier", Vector2(0, -300))
	HeroCues.note_pull(s, kit.tap)
	assert_float(HeroCues.pulled_at(s)).is_equal(-1.0)
	HeroCues.note_pull(s, kit.dash)  # 벽력돌파 (gather)
	assert_float(HeroCues.pulled_at(s)).is_greater_equal(0.0)


## 요동 돌격 기병: 끌기에 든 직후 쉬는 시간을 당겨 돌진.
func test_rider_charges_after_pull() -> void:
	var e := _spawn("yodong_rider", Vector2(0, -300))
	player.global_position = Vector2(0, 100)
	e.attack.set("_cooldown", 1.5)
	HeroCues.note_pull(e, player.hero.kit.dash)
	assert_bool(_run_until_windup(e, 0.8)).is_true()
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	assert_bool(e.attack.data.chain_restart).is_true()
	e.attack.cancel()


## 신라 창 장: 큰 기술 직후 긴 찌르기.
func test_spear_thrusts_after_big_skill() -> void:
	var e := _spawn("silla_spear", Vector2(0, -250))
	player.global_position = Vector2(0, 0)
	e.attack.set("_cooldown", 1.5)
	HeroCues.note_cast(player, player.hero.kit.counter)
	assert_bool(_run_until_windup(e, 0.8)).is_true()
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.THRUST)
	assert_float(e.attack.data.windup).is_greater_equal(0.8)
	e.attack.cancel()


## 요동 성벽 명궁: 동료가 있으면 영웅을 지나는 띠 저격, 없으면 원래 사격.
func test_wall_archer_snipes_while_ally_here() -> void:
	var e := _spawn("yodong_archer", Vector2(0, -400))
	player.global_position = Vector2(0, 0)
	_ready_now(e)
	assert_bool(_run_until_windup(e, 2.0)).is_true()
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.SHOOT)  # 동료 없음
	e.attack.cancel()
	var ally: Node2D = auto_free(Node2D.new())
	ally.add_to_group(AllyHero.GROUP)
	add_child(ally)
	_ready_now(e)
	assert_bool(_run_until_windup(e, 2.0)).is_true()
	assert_int(e.attack.data.marks.place).is_equal(BossMarkData.Place.ACROSS)
	var band: BossMark = null
	for c in sp.get_children():
		if c is BossMark:
			band = c
	assert_bool(band != null and band.contains(player.global_position)).is_true()
	e.attack.cancel()


## 신라 궁수 장: 쏘기 전 제 자리와 영웅 사이에 나무 방패 둘.
func test_archer_plants_shields_between() -> void:
	var e := _spawn("silla_archer", Vector2(0, -400))
	player.global_position = Vector2(0, 0)
	_ready_now(e)
	assert_bool(_run_until_windup(e, 2.0)).is_true()
	assert_object(e.attack.data.spawn_on_strike).is_not_null()
	assert_float(e.attack.target_point.y).is_between(-260.0, -140.0)  # 둘 사이 (0.45)
	var t := 0.0
	while t < 1.2 and e.attack.data.spawn_on_strike != null:
		e._physics_process(DT)
		t += DT
	var shields := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data.id == &"silla_wood_shield":
			shields += 1
			assert_float((c as Enemy).global_position.y).is_between(-260.0, -140.0)
	assert_int(shields).is_equal(2)
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.SHOOT)  # 이어 3연발


## 요동 뿔나팔수: 기절한 아군 둘이면 외침 → 칠 때 남은 기절 절반. 하나면 안 분다.
func test_horn_wakes_stunned() -> void:
	var horn := _spawn("yodong_horn", Vector2.ZERO)
	var a := _spawn("waegun_soldier", Vector2(100, 0))
	var b := _spawn("waegun_soldier", Vector2(-100, 0))
	player.global_position = Vector2(0, 600)
	_ready_now(horn)
	a._stun_left = 2.0
	EnemyAura.tick(horn)
	assert_object(horn.attack.data).is_not_same(horn.data.aura.wake_attack)  # 하나뿐
	b._stun_left = 2.0
	EnemyAura.tick(horn)
	assert_object(horn.attack.data).is_same(horn.data.aura.wake_attack)
	EnemyActions.on_attack_result(horn, EnemyAttack.Result.MISSED)  # 칠 때
	assert_float(a._stun_left).is_less(1.01)
	assert_float(b._stun_left).is_less(1.01)


## 신라 무당: 둘레 안 졸병이 쓰러지면 소용돌이 → 한 번 다시 선다. 밟으면 꺼짐. 정예는 안 일어섬.
func test_shaman_revives_once() -> void:
	var sh := _spawn("silla_shaman", Vector2.ZERO)
	player.global_position = Vector2(0, 800)
	var s := _spawn("waegun_soldier", Vector2(120, 0))
	s.health.damage(9999)
	await get_tree().process_frame
	var swirls := get_tree().get_nodes_in_group(ReviveSwirl.GROUP)
	assert_int(swirls.size()).is_equal(1)
	var sw := swirls[0] as ReviveSwirl
	for i in 70:
		sw._physics_process(DT)
	var revived: Enemy = null
	for c in sp.get_children():
		if c is Enemy and c.has_meta(ReviveSwirl.REVIVED):
			revived = c
	assert_object(revived).is_not_null()
	revived.health.damage(9999)  # 두 번은 안 선다
	await get_tree().process_frame
	assert_int(get_tree().get_nodes_in_group(ReviveSwirl.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()).is_equal(0)
	var s2 := _spawn("waegun_soldier", Vector2(-120, 0))
	s2.health.damage(9999)
	await get_tree().process_frame
	var sw2 := get_tree().get_nodes_in_group(ReviveSwirl.GROUP)[0] as ReviveSwirl
	player.global_position = sw2.global_position  # 밟음
	sw2._physics_process(DT)
	assert_bool(sw2.is_queued_for_deletion()).is_true()
	assert_int(sh.get_meta(ReviveSwirl.COUNT)).is_equal(2)


func test_data_and_pools() -> void:
	for st in ["yodong_402", "silla_relief_400"]:
		var theme := load("res://data/stages/%s.tres" % st) as StageTheme
		var controls := 0
		for w: WaveData in theme.waves.waves:
			for d: EnemyData in w.elite_group:
				var pool := d.boss_feel.draw_pool
				assert_int(BossDraw.draws_for(pool, 1)).is_equal(0)
				assert_int(BossDraw.draws_for(pool, 2)).is_equal(1)
				for s: EnemyAttackData in pool.skills:
					assert_float(s.windup).is_greater_equal(0.8)
					if "control" in s.draw_tags:
						controls += 1
		assert_int(controls).override_failure_message(st).is_equal(1)
	for id in ["yodong_archer", "silla_archer", "noryang_ninja"]:  # 3연발 되풀이 (끝 발 chain_restart)
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var a: EnemyAttackData = d.patterns[1] if id == "noryang_ninja" else d.patterns[0]  # 자객 ① 그림자 덮치기 · ② 표창 3연 (중장 설계 12-13)
		while a.follow_up:
			a = a.follow_up
		assert_bool(a.chain_restart).override_failure_message(id).is_true()


## 무리로 함께 (무당 북이 살아 있으면 궁수 장 예고는 북 박자가 건다 — DrumVolley): 방패는 그래도 둘 사이에 선다.
func test_archer_shields_between_on_drum_beat() -> void:
	var sh := _spawn("silla_shaman", Vector2(300, -300))
	var e := _spawn("silla_archer", Vector2(0, -400))
	player.global_position = Vector2(0, 0)
	_ready_now(e)
	var t := 0.0
	while t < 13.0 and e.attack.state != EnemyAttack.State.WINDUP:  # 북 박자 10초 (K5 전 임시, 12-13)
		sh._physics_process(DT)
		e._physics_process(DT)
		t += DT
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_object(e.attack.data.spawn_on_strike).is_not_null()
	# 궁수와 영웅 사이(aim_frac)에 세운다. 세로값으로 재지 않는다: 옆으로 도는 버릇의 씨앗이 노드 번호라 선 자리가 판마다 다르다
	var spot := e.global_position.lerp(player.global_position, e.attack.data.aim_frac)
	assert_float(e.attack.target_point.distance_to(spot)).is_less(6.0)
	assert_float(e.attack.data.aim_frac).is_between(0.35, 0.65)
	e.attack.cancel()


## 요동 성벽 명궁: 보통 기본에 성벽 화살 비 (3연발과 번갈아) — 광개토 본인 판엔 동료 저격이 안 보여서 (메인 결정).
func test_wall_archer_alternates_arrow_rain() -> void:
	var d := load("res://data/enemies/yodong_archer.tres") as EnemyData
	assert_int(d.patterns.size()).is_equal(2)
	assert_int((d.patterns[1] as EnemyAttackData).marks.count).is_equal(3)
	var a := EnemyAttack.new(d.patterns[0])
	a.set_patterns(d.patterns)
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(5000, 0)
	var kinds := []
	var t := 0.0
	while t < 14.0 and kinds.size() < 5:
		if a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and a.begin_windup(Vector2.ZERO, p):
			kinds.append(a.data.marks != null)
		a.tick(DT, Vector2.ZERO, p)
		t += DT
	assert_array(kinds).is_equal([false, false, false, true, false])
