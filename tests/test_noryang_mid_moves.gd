extends GdUnitTestSuite
## 노량 중간 우두머리 셋 '한 수' (noryang_mid_moves.md): 계기는 순신 기술 이름이 아니라 기술 꼴 태그 (SkillDef.counter_tags) —
## 원정 영웅(광개토·세종·사임당)도 같은 규칙. 등불 무사 말리기 · 그림자 닌자 줄 따라 띠 · 무쇠 무사 남는 영역 발 구르기.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const IRONCLAD := "res://data/enemies/noryang_ironclad.tres"
const NINJA := "res://data/enemies/noryang_ninja.tres"
const LANTERN := "res://data/enemies/noryang_lantern.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 문서 표와 같아야 한다 (영웅 → 기술 칸 → 태그).
const TABLE := {
	"yi_sun_sin": {"tap": ["linger"], "dash": ["line"]},
	"gwanggaeto": {"dash": ["line", "linger"], "counter": ["linger"]},
	"sejong": {},
	"shin_saimdang": {"dash": ["line", "linger"], "charge": ["linger"], "counter": ["linger"]},  # charge: 발묵 꽃(17)이 영역을 남긴다
}

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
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


func _spawn(path: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load(path) as EnemyData, at)
	e.set_physics_process(false)
	return e


static func _def(kit: SkillKit, slot: String) -> SkillDef:
	return kit.get(slot) as SkillDef


## 네 영웅 기술 태그가 문서 표와 같다 (세종은 줄·남는 영역이 없다).
func test_hero_tags_match_table() -> void:
	for h in HEROES:
		var kit := (load("res://data/heroes/%s.tres" % h) as HeroData).kit
		for slot in ["tap", "dash", "charge", "counter"]:
			var want: Array = TABLE[h].get(slot, [])
			var got := Array(_def(kit, slot).counter_tags).filter(func(t: String) -> bool: return t == "line" or t == "linger")  # 노량 태그만
			got.sort()
			want = want.duplicate()
			want.sort()
			assert_array(got).override_failure_message("%s %s" % [h, slot]).is_equal(want)


## 남는 영역(DamageZone)을 만드는 기술 스크립트를 쓰는 기술은 모두 "linger" 태그 — 새 영웅·기술이 태그를 빠뜨리지 않게.
func test_zone_makers_are_tagged_linger() -> void:
	for h in HEROES:
		var kit := (load("res://data/heroes/%s.tres" % h) as HeroData).kit
		for slot in ["tap", "dash", "charge", "counter"]:
			var d := _def(kit, slot)
			var src := (d.get_script() as Script).source_code
			if "DamageZone.new" in src:
				assert_bool("linger" in d.counter_tags).override_failure_message("%s %s" % [h, slot]).is_true()


## 줄 기술만 줄을 적는다.
func test_hero_line_only_for_line_tag() -> void:
	var kit := player.hero.kit
	HeroLine.note(player, _def(kit, "tap"), Vector2.ZERO, Vector2(300, 0))
	assert_array(HeroLine.last(player)).is_empty()
	HeroLine.note(player, _def(kit, "dash"), Vector2.ZERO, Vector2(300, 0))
	var ln := HeroLine.last(player)
	assert_int(ln.size()).is_equal(3)
	assert_vector(ln[1]).is_equal(Vector2(300, 0))


## 남는 영역은 "linger" 기술 것만 무리에 든다.
func test_zone_group_only_for_linger() -> void:
	for tagged in [true, false]:
		var ctx := SkillContext.new()
		ctx.skill = _def(player.hero.kit, "tap" if tagged else "charge")
		var z := DamageZone.new()
		z.ctx = ctx
		z.duration = 5.0
		add_child(z)
		z.set_physics_process(false)
		assert_bool(z.is_in_group(DamageZone.GROUP)).is_equal(tagged)
		z.free()


func test_want_pure() -> void:
	var beh := (load(NINJA) as EnemyData).behaviour
	assert_int(MidAnswers.want_line(10.0, 10.5, beh, 0.0, true)).is_equal(1)
	assert_int(MidAnswers.want_line(10.0, 10.5, beh, 0.0, false)).is_equal(0)  # 준비 기다림
	assert_int(MidAnswers.want_line(10.0, 13.0, beh, 0.0, true)).is_equal(-1)  # 늦음
	assert_int(MidAnswers.want_line(10.0, 10.5, beh, 12.0, true)).is_equal(-1)  # 쉬는 간격
	var ib := (load(IRONCLAD) as EnemyData).behaviour
	assert_bool(MidAnswers.want_stomp(0.2, 10.0, ib, 0.0, true)).is_false()
	assert_bool(MidAnswers.want_stomp(0.35, 10.0, ib, 0.0, true)).is_true()
	assert_bool(MidAnswers.want_stomp(0.35, 10.0, ib, 11.0, true)).is_false()
	assert_bool(MidAnswers.want_stomp(0.35, 10.0, ib, 0.0, false)).is_false()


## 실제 틱을 돌려 예고가 걸릴 때까지 (공격 자신이 모든 문을 거쳐 건다).
func _run_until_windup(e: Enemy, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		e._physics_process(1.0 / 60.0)
		if e.attack.state == EnemyAttack.State.WINDUP:
			return true
		t += 1.0 / 60.0
	return false


## 그림자 닌자: 영웅이 가까이(쏘는 거리 안) 있어도 쉬는 시간 끝에 줄을 따라 띠 예고 (0.9초)를 먼저 건다.
## 끊기면 원래 3연발로 돌아간다 (같은 줄에 두 번 답하지 않음).
func test_ninja_lays_band_on_line() -> void:
	var e := _spawn(NINJA, Vector2(0, -300))
	player.global_position = Vector2(0, 0)  # 쏘는 거리 480 안
	e.attack.set("_cooldown", 1.0)
	e.attack.hold_left = 0.0
	var shot := e.attack.data
	HeroLine.note(player, _def(player.hero.kit, "dash"), Vector2(-200, 0), Vector2(200, 0))
	assert_bool(_run_until_windup(e, 2.0)).is_true()
	assert_int(e.attack.data.marks.place).is_equal(BossMarkData.Place.PATH)
	assert_float(e.attack.data.windup).is_greater_equal(0.8)
	var band: BossMark = null
	for c in sp.get_children():
		if c is BossMark:
			band = c
	assert_object(band).is_not_null()
	assert_bool(band.contains(Vector2(0, 0))).is_true()  # 줄 가운데
	assert_bool(band.contains(Vector2(-260, 0))).is_true()  # 앞뒤로 늘인 끝
	assert_bool(band.contains(Vector2(0, 120))).is_false()  # 줄 옆은 아님
	e.attack.cancel()  # 기절·휘청으로 끊김
	MidAnswers.tick(e, 1.0 / 60.0)
	assert_object(e.attack.data).is_same(shot)  # 원래 공격으로
	e.attack.set("_cooldown", 0.0)
	assert_bool(_run_until_windup(e, 2.0)).is_true()
	assert_object(e.attack.data).is_not_same(e.data.behaviour.line_answer)  # 같은 줄엔 다시 답하지 않음 (① 덮치기·② 표창 어느 쪽이든)
	e.attack.cancel()


## 무쇠 무사: 남는 영역 안에 0.3초 넘게 있으면 제 발밑 발 구르기 (영역 없으면 안 함).
func test_ironclad_stomps_in_zone() -> void:
	var e := _spawn(IRONCLAD, Vector2(0, -300))
	player.global_position = Vector2(0, 1200)  # 제 공격 거리 밖
	e.attack.set("_cooldown", 0.0)
	e.attack.hold_left = 0.0
	e.move_speed = 0.0
	assert_bool(_run_until_windup(e, 0.6)).is_false()  # 영역 없음
	var ctx := SkillContext.new()
	ctx.skill = _def(player.hero.kit, "tap")  # 해룡참 (linger)
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = 120.0
	z.duration = 5.0
	add_child(z)
	z.set_physics_process(false)
	z.global_position = e.global_position + Vector2(20, 0)
	assert_bool(_run_until_windup(e, 1.0)).is_true()
	assert_bool(e.attack.data.strike_at_self).is_true()
	assert_float(e.attack.target_point.distance_to(e.global_position)).is_less(1.0)
	assert_float(e.attack.data.radius).is_equal(140.0)
	e.attack.cancel()
	z.free()


## 등불 무사: 빛 안 적의 짝패 표식·느려짐을 말린다 (밖은 그대로, 기절은 그대로), 등불이 기절이면 멎음.
func test_lantern_dries_marks_in_light() -> void:
	var lan := _spawn(LANTERN, Vector2.ZERO)
	var near := _spawn(SOLDIER, Vector2(150, 0))
	var far := _spawn(SOLDIER, Vector2(600, 0))
	var now := SynergyMark.now()
	for o: Enemy in [near, far]:
		o.set_meta(&"syn_wet", now + 4.0)
		o._slow_left = 2.0
	near._stun_left = 1.0
	lan._stun_left = 1.0
	EnemyAura.dry_around(lan, lan.data.aura.radius)
	assert_float(float(near.get_meta(&"syn_wet"))).is_greater(now)  # 등불 기절: 멎음
	lan._stun_left = 0.0
	EnemyAura.dry_around(lan, lan.data.aura.radius)
	assert_float(float(near.get_meta(&"syn_wet"))).is_less_equal(SynergyMark.now())
	assert_float(near._slow_left).is_equal(0.0)
	assert_float(near._stun_left).is_equal(1.0)  # 기절은 그대로
	assert_float(float(far.get_meta(&"syn_wet"))).is_greater(now)
	assert_float(far._slow_left).is_equal(2.0)


## 데이터: 무리 자리·정예가 노량 셋, 체력·속도는 한산 본, 어려움+ 묶음 (보통 0, 제어는 무리 합쳐 1, 예고 0.8초 이상).
func test_data_and_pools() -> void:
	var st := load("res://data/stages/noryang_1598.tres") as StageTheme
	var ids: Array = []
	for w: WaveData in st.waves.waves:
		for d: EnemyData in w.elite_group:
			ids.append(String(d.id))
	assert_array(ids).contains(["ny_flagship_captain", "noryang_ninja", "noryang_lantern"])  # 12-08 승급: 명량 우두머리 사본 기함 대장이 무쇠 무사 자리 (무쇠 무사는 물결 정예)
	assert_str(String(st.elite.id)).is_equal("ny_flagship_captain")
	assert_bool((load(LANTERN) as EnemyData).aura.dry_marks).is_true()
	assert_int((load(IRONCLAD) as EnemyData).max_hp).is_equal((load("res://data/enemies/waegun_elite.tres") as EnemyData).max_hp)
	var controls := 0
	for path in [IRONCLAD, NINJA, LANTERN]:
		var d := load(path) as EnemyData
		var pool := d.boss_feel.draw_pool
		assert_int(BossDraw.draws_for(pool, 1)).is_equal(0)
		assert_int(BossDraw.draws_for(pool, 2)).is_equal(1)
		for s: EnemyAttackData in pool.skills:
			assert_float(s.windup).is_greater_equal(0.8)
			if "control" in s.draw_tags:
				controls += 1
	assert_int(controls).is_equal(1)
