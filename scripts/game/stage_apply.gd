class_name StageApply
extends RefCounted
## 무대 입히기 (main.gd에서 나눔): 바닥·조명·장애물·부서지는 것·적 구성, 그리고 영웅 난이도 단계. 상태는 main에 그대로
## (main.gd에는 class_name이 없어 m은 타입 없이 받는다).


## 부서지는 물건 놓기: 자리와 탕약 뽑기는 판마다 다르다 (12-24, 고정한 시뮬·시험은 그대로).
static func jars(field: BreakableField, st: StageTheme, rect: Rect2) -> void:
	field.setup(st.breakable, rect.grow(-maxf(st.prop_inset, 160.0)), FightRng.fork(BreakableField.SEED_SALT))


## 무대 바꾸기: 바닥·소품, 적 구성. 고르기 화면과 시작 때 부른다.
static func stage(m, st: StageTheme) -> void:
	RangedTelegraphData.floor_shadow_mult = st.ranged_shadow_mult if st else 1.0  # 밝은 바닥은 조준선 그림자 진하게 (없으면 되돌림)
	StageSmarts.current = st.smarts if st else null  # 전장 똑똑함 (없으면 공통 값으로 되돌림)
	EnemyFxSet.stage_now = st.element if st else null  # 무대 원소 (원소 없는 정예·중장 벌이 빌려 씀)
	if st == null:
		return
	if m.run_config:
		m.run_config.stage = st
	BossDraw.new_seed(m)  # 우두머리 무작위 기술: 판마다 새로 뽑고 그 판엔 고정
	if m.player:  # 걸을 수 있는 곳 (배 갑판 안·지붕 밖 등, WalkArea)
		m.player.walk_area = st.walk_area
		var gfx := m.get_node_or_null("PlayerGroundFx") as PlayerGroundFx  # 발밑 흔적 (걸음 먼지·내닫기 획, 한 번만 붙인다)
		if gfx and gfx.player != m.player:  # 영웅이 바뀌었으면 새로 붙인다
			m.remove_child(gfx)
			gfx.queue_free()
			gfx = null
		if gfx == null:
			gfx = PlayerGroundFx.attach(m, m.player, st.step_fx)
			gfx.name = "PlayerGroundFx"
		gfx.step = st.step_fx
	if m.spawner:
		m.spawner.walk_area = st.walk_area
	var arena := m.get_node_or_null("Arena") as Arena
	if arena:
		arena.apply_theme(st)
		arena.clamp_camera(m.get_node_or_null("Player/Camera2D") as Camera2D)
		if arena.lights:
			arena.lights.follow(m.get_node_or_null("Player") as Node2D)
		if m.spawner and arena.obstacles:
			m.spawner.blocked_check = arena.obstacles.blocks
			m.spawner.pockets.obstacles = arena.obstacles
		if arena.hazards:
			_wire_hazards(m, arena.hazards)
		if m.breakables:
			m.breakables.obstacles = arena.obstacles
			jars(m.breakables, st, arena.rect)
	if m.spawner and not st.spawn_table.is_empty():
		m.spawner.spawn_table = st.spawn_table
		m.spawner.spawn_weights = st.spawn_weights
		m.spawner.unlock_times = st.unlock_times
	if m.spawner:
		m.spawner.stage_traits = st.grunt_traits  # 전장 성질 (빈 목록이면 지금 그대로)
	if m.spawner and st.elite:
		m.spawner.elite_data = BossHpScale.for_hero(st.elite, _hero(m))  # 중간 보스면 영웅 배율
	if m.spawner and st.boss:
		m.spawner.boss_data = BossHpScale.for_hero(st.boss, _hero(m))  # 영웅 화력만큼 보스 체력
	if m.spawner:
		m.spawner.set_waves(st.waves)  # 하데스 슬라이스: 물결 모드 (데이터가 없으면 지금 방식)
	difficulty(m, st)
	SurvivalSpawn.setup(m.spawner, st.survival, BossDraw.seed_of(m))  # 끝없는 싸움 (없으면 끔 = 지금 그대로)
	CardFree.on = SideMode.of(m) != &""  # 곁 모드 판만 패 가림 없음 (보통 전장은 늘 끔)
	CardFree.cap_all = SkillGrowthData.get_default().cap_normal  # 보통 전장도 맞는 범위 끝은 화면까지 (패 규칙은 그대로)
	StripTip.px = SkillGrowthData.get_default().free_tip_fade if CardFree.range_capped() else 0.0
	_levels(m, st)
	EnemySprite3D.warm(_live_candidates(st))  # 3D 적 모델은 판 시작에 뒤에서 읽어 둔다 (우두머리 등장 멈칫 없게)
	if m.spawner:
		m.spawner.mid_traits = MidBossTraits.for_level(MidBossTraits.level_on(SmartsLadder.level_of(m), BossDraw.level_of(m)))  # 중간 우두머리 성질: 똑똑함 단계 (난이도 + 지도 덤). 판마다 새로 뽑음 (stage는 판 시작 때, 적이 나오기 전)
	if m.hud:
		m.hud.stage = st


## 무대 적 구성에 난이도를 입힌다 (적 데이터 사본, 나오는 간격·최대 수). 여러 번 불러도 겹치지 않게 원래 값에서.
static func difficulty(m, st: StageTheme) -> void:
	if m.spawner == null or m.difficulty == null:
		return
	if m._base_spawn.is_empty():
		m._base_spawn = {"start": m.spawner.interval_start, "min": m.spawner.interval_min, "alive": m.spawner.max_alive}
	var tier: int = m.difficulty_tier()
	var sid: StringName = st.id if st else &""
	var more := FoeHunt.round_mult()  # 적장 사냥 끝없는 구간 (그 밖엔 빈 값)
	var dif := maxi(BossDraw.level_of(m), 0)  # 고른 난이도: 능력치 배율 표 (StatBands, 곡선 뒤에 곱)
	var table: Array[EnemyData] = []
	for e in (st.spawn_table if not st.spawn_table.is_empty() else m.spawner.spawn_table):
		table.append(StatBands.scaled(m.difficulty.scaled(e, tier), sid, dif, false, more))
	m.spawner.spawn_table = table
	var elite: EnemyData = st.elite if st.elite else m.spawner.elite_data
	m.spawner.elite_data = StatBands.scaled(m.difficulty.scaled(BossHpScale.for_hero(elite, _hero(m)) if st.elite else elite, tier), sid, dif, false, more)  # 중간 보스면 영웅 배율 × 단계
	var boss: EnemyData = st.boss if st.boss else m.spawner.boss_data
	if st.boss:  # 무작위 기술 뽑기 (난이도 단계별 뽑을 수, 보통 0 = 그대로). 단계 배율 전에 더해 같이 오른다
		boss = boss_kit(m, boss)
	m.spawner.boss_data = StatBands.scaled(m.difficulty.scaled(boss, tier), sid, dif, false, more)  # 영웅 배율 × 단계 × 능력치 배율
	_difficulty_level(m)
	m.spawner.interval_start = m._base_spawn["start"] * m.difficulty.interval(tier)
	m.spawner.interval_min = m._base_spawn["min"] * m.difficulty.interval(tier)
	m.spawner.max_alive = (st.waves.max_alive if st.waves else m._base_spawn["alive"]) + m.difficulty.alive_add(tier)
	m.spawner.data_scaler = func(e: EnemyData) -> EnemyData: return StatBands.scaled(m.difficulty.scaled(e, tier), sid, dif, false, more)
	m.spawner.band_scaler = func(e: EnemyData, only_new: bool) -> EnemyData: return StatBands.scaled(e, sid, dif, only_new, more)
	m.spawner.elite_scaler = func(e: EnemyData) -> EnemyData: return StatBands.scaled(m.difficulty.scaled(BossHpScale.for_hero(e, _hero(m)), tier), sid, dif, false, more)


## 대장의 이 판 차림 (능력치 배율 전): 시험 설정 → 영웅 배율 → 무작위 기술 뽑기 → 난이도판 기술 → 빠르기.
## 적장 사냥에서 같이 오는 다른 전장의 대장도 같은 길로 (FoeHuntRun).
static func boss_kit(m, boss: EnemyData) -> EnemyData:
	boss = BossModePick.apply(boss)  # 와키자카 시험 설정 (지금·빠름·아주 빠름, 12-10) — 뽑기 전에
	boss = BossDraw.apply(BossHpScale.for_hero(boss, _hero(m)), BossDraw.seed_of(m), FoeHunt.draws() if FoeHunt.on() else -1, SmartsLadder.level_of(m), maxi(BossDraw.level_of(m), 0))
	boss = BossLevels.apply(boss, maxi(BossDraw.level_of(m), 0))  # 간판 기술 어려움·지옥판 (AttackLevelData) + 단계별 이어치기 떼기 (follow_min_level, 보통도 사본일 수 있음)
	boss = BossSpeed.apply(boss)  # 대장 빠르기 (보통·빠르게·아주 빠르게 곱하기, 12-17 첫 나눔 → 12-21 되돌림) — 뽑힌 기술·난이도판까지
	return FoeHuntBody.fit(boss, FoeHunt.data()) if FoeHunt.on() else boss  # 적장 사냥: 필살 끔 · 큰 대장 줄임 · 걷기


## 똑똑함 단계(SmartsLadder: 고른 난이도 + 지도 덤)를 스포너에 넘긴다: 적 성질(Enemy.difficulty_level).
## 지도 첫 칸 보통(0)은 지금과 같다. 우두머리 기술 뽑기·지옥 단계도 위에서 같은 단계로 읽는다.
static func _difficulty_level(m) -> void:
	var level := SmartsLadder.level_of(m)
	m.spawner.difficulty_mode = maxi(BossDraw.level_of(m), 0)  # 지옥 전용 성질 (EnemyTraitData.min_mode 2)
	SkillGrowthData.mode = m.spawner.difficulty_mode  # 기술 맨 위 단계 (보통 3단계까지, SkillGrowthData.max_stage_by_mode)
	SynergyState.level = m.spawner.difficulty_mode  # 짝패 여는 난이도 (SynergyDef.min_level, 지금 데이터는 보통부터)
	m.spawner.draw_seed = BossDraw.seed_of(m)  # 중간 우두머리 뽑기도 판 씨앗으로
	m.spawner.boss_level = SmartsLadder.boss_level_of(m)  # 길막 벽·격노 정예 수 (보통에서도 장을 따름)
	m.spawner.difficulty_level = level  # 중간 우두머리 성질은 stage()가 MidBossTraits.for_level로 따로 채운다


## 무대 장치에 영웅·적·박자 조건을 넣는다: 판 진행 중이고 강화 고르기·길잡이(튜토리얼)가 아닐 때만 박자가 흐른다.
static func _wire_hazards(m, hz: StageHazards) -> void:
	hz.player = m.player
	hz.spawner = m.spawner
	hz.level = BossDraw.level_of(m)  # 지옥은 장치 박자가 빨라진다 (StageHazardData.period_mult_by_level)
	hz.running_check = func() -> bool:
		return m.state != null and m.state.is_playing() and not m.is_choosing() 			and (m.tutorial_director == null or not m.tutorial_director.running())


## 경지 규칙: 끝없는 싸움이면 판 기본의 사본에 그 모드 회복 몫, 아니면 판이 처음 가졌던 것으로 되돌림.
static func _levels(m, st: StageTheme) -> void:
	var rc: RunConfig = m.run_config if "run_config" in m else null
	if rc == null or rc.levels == null and not rc.has_meta(&"base_levels"):
		return
	if not rc.has_meta(&"base_levels"):
		rc.set_meta(&"base_levels", rc.levels)
	var base: LevelRules = rc.get_meta(&"base_levels")
	if st.survival:
		var own := base.duplicate() as LevelRules
		own.level_heal = st.survival.level_heal
		rc.levels = own
	else:
		rc.levels = base


static func _hero(m) -> HeroData:
	return m.player.hero if m.player else null


## 이 무대에 나올 수 있는 적 데이터 (우두머리·중간 우두머리·물결 적·정예 무리·나오는 표). 3D 모델 미리 읽기용.
static func _live_candidates(st: StageTheme) -> Array:
	var out: Array = [st.boss, st.elite]
	out.append_array(st.also_warm)
	out.append_array(st.spawn_table)
	if st.survival:
		out.append_array(st.survival.candidates())
	if st.waves:
		for w in st.waves.waves:
			out.append_array(w.enemies)
			out.append_array(w.elite_group)
		out.append_array(StageGuests.candidates(st.waves))
	return out.filter(func(d: EnemyData) -> bool: return d != null)
