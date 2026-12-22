extends RefCounted
## 영웅이 우두머리를 쓰러뜨리는 시간 (보고용, 결정적): 실제 우두머리 데이터를 게임 차례대로 세우고 (BossHpScale.for_hero → curve 단계 0 →
## StatBands 보통, 이어서 SimBuild가 BossModePick·BossDraw·BossLevels·BossSpeed — StageApply.difficulty와 같은 것들),
## 생성기로 낸다 (틀 갑옷·무력화·광폭·부르기·기절 감쇠가 다 붙는다). 우두머리는 생각·공격·부르기를 다 하되 자리는 매 틱 제자리 (서 있음).
## 영웅: 무적, 대장 바로 표 상태(원정은 경지만, BossRushTable.row), 우두머리와 bot 거리(test_boss_balance_sim HEROES)에 서서
## tests/hero_dps_rig.gd 손 (탭·평타·2·3·4번, 반격 창 gap초마다). 부하도 나오면 그대로 (평타는 가까운 적, 기술은 판 적 전부).
## 쓰러질 때까지 (LIMIT초 넘으면 그때까지 준 피해로 늘려 잡음). [hero-ttk] 줄.

const Rig := preload("res://tests/hero_dps_rig.gd")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
## 전장 → 주인 영웅 (차례 = 보고 표).
const STAGES := [["hansan_1592", "yi_sun_sin"], ["myeongnyang_1597", "yi_sun_sin"], ["noryang_1598", "yi_sun_sin"],
	["manchuria_395", "gwanggaeto"], ["yodong_402", "gwanggaeto"], ["silla_relief_400", "gwanggaeto"],
	["gyeongbokgung_1433", "sejong"], ["tsushima_1419", "sejong"], ["four_garrisons_1443", "sejong"],
	["chochungdo", "shin_saimdang"], ["chochungdo2_garden", "shin_saimdang"], ["mukpodo_garden", "shin_saimdang"]]
## 영웅이 붙는 거리·탭 거리 (tests/test_boss_balance_sim.gd HEROES와 같은 값).
const WANT := {"yi_sun_sin": [90.0, 170.0], "gwanggaeto": [110.0, 200.0], "sejong": [280.0, 520.0], "shin_saimdang": [150.0, 240.0]}
const SEEDS := [11, 23, 37]
const LIMIT := 300.0


## 주인 영웅이 home인 전장 셋 × 영웅 넷 × 씨앗. 반환: 판 수.
static func table(suite: Node, gap: float, home: String) -> int:
	var n := 0
	for pair in STAGES:
		if pair[1] != home:
			continue
		for hero_id: String in HEROES:
			var sum := 0.0
			for sd: int in SEEDS:
				var r: Dictionary = await fight(suite, pair[0], hero_id, sd, gap)
				sum += float(r["time"]) / SEEDS.size()
				n += 1
			print("[hero-ttk-mean] gap=%d stage=%s home=%s hero=%s time=%.1f" % [int(gap), pair[0], home, hero_id, sum])
	return n


static func boss_for(stage_id: String, hero: HeroData) -> EnemyData:
	var st := ResourceLoader.load("res://data/stages/%s.tres" % stage_id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as StageTheme
	var curve := ResourceLoader.load("res://data/difficulty/curve.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as DifficultyCurve
	return StatBands.scaled(curve.scaled(BossHpScale.for_hero(st.boss, hero), 0), st.id, 0)


## 한 판: {time, dead, hp, dealt, share}.
static func fight(suite: Node, stage_id: String, hero_id: String, sd: int, gap: float) -> Dictionary:
	var path := "res://data/heroes/%s.tres" % hero_id
	var hero := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var boss_data := boss_for(stage_id, hero)
	var w: Array = WANT[hero_id]
	var sim := BossSim.new(suite)
	sim.level = 0
	sim.on_stage(stage_id, hero)
	sim.use_hero(path, w[0], w[1])
	var at := Vector2(0, -float(w[0]))
	await sim.setup(boss_data, sd, at)
	var skip: Dictionary = sim._kept.duplicate()
	skip[sim.spawner] = true
	var rig = Rig.new(suite)
	rig.counter_gap = gap
	rig.adopt(sim.player, sim.atk, sim.caster, skip, BossRush.table().row(StringName(hero_id), StringName(stage_id)))
	var boss := sim.boss
	rig.watch(boss)
	var hp0: int = boss.health.max
	var res := {"by": {}}
	rig.refresh = func() -> void:
		sim._t = rig.t  # 판 시계 (EnemyAttack·GameTime·DashStyleRunner가 sim._t를 본다)
		rig.list.clear()
		rig.list.append_array(sim.enemies())
	rig.enemy_tick = func() -> void:
		rig.src = "적 차례"
		for c in sim.spawner.get_children():
			c.set_physics_process(false)
		sim._tick_world(rig.list, res)  # 적·예고·화살·TickDelay (SimWorld.tick_world)
		FormationSpawn.tick_all(sim.spawner, Rig.DT)
		SpawnGrace.tick(sim.spawner, Rig.DT)
		if sim.spawner.call_queue:
			sim.spawner.call_queue.tick(Rig.DT)
		if is_instance_valid(boss):
			boss.global_position = at  # 서 있는 우두머리
			boss.velocity = Vector2.ZERO
		SimWorld.flush(sim)  # 지운 노드·트윈
	rig.stop = func() -> bool: return not is_instance_valid(boss) or boss.health.is_dead()
	rig.run(LIMIT)
	var dead: bool = not is_instance_valid(boss) or boss.health.is_dead()
	var dealt: int = rig.total()
	var left: int = boss.health.current if is_instance_valid(boss) else 0
	var time: float = rig.t if dead else rig.t * float(dealt + left) / maxf(float(dealt), 1.0)
	var out := {"time": time, "dead": dead, "hp": hp0, "dealt": dealt, "share": rig.tally.duplicate()}
	print("[hero-ttk] gap=%d stage=%s boss=%s hero=%s seed=%d time=%.1f dead=%s hp=%d dealt=%d dps=%.1f share=%s" % [int(gap),
		stage_id, String(boss_data.id), hero_id, sd, time, str(dead), hp0, dealt, dealt / maxf(rig.t, 0.01), share_text(out["share"])])
	rig.detach()
	sim.free_all()
	return out


## 출처별 몫 (%): {이름: 몫}, 큰 것부터.
static func share_text(t: Dictionary) -> String:
	var total := 0.0
	for k in t:
		total += float(t[k])
	var keys := t.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(t[a]) > float(t[b]))
	var parts: PackedStringArray = []
	for k in keys:
		if float(t[k]) > 0.0:
			parts.append("%s:%.1f" % [k, 100.0 * float(t[k]) / maxf(total, 1.0)])
	return "{" + ", ".join(parts) + "}"
