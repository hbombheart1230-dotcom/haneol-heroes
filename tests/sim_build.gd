class_name SimBuild
extends RefCounted
## BossSim 판 꾸리기 (BossSim.setup에서 나눔, 동작 같음): 판 시각 시계, 영웅·평타·기술·생성기, 우두머리.
## 상태는 BossSim에 그대로 둔다 (시험·하위 시뮬이 읽는다).


static func build(s: BossSim, boss_data: EnemyData, sd: int, boss_at: Vector2) -> void:
	seed(sd)
	s._t = 0.0
	s._spawned = 0
	EnemyAttack.clock = func() -> float: return s._t
	GameTime.clock = func() -> int: return int(s._t * 1000.0)  # 멈춤도 판 시각으로 (실제 시각이면 같은 씨앗이 다른 판)
	DashStyleRunner.clock = func() -> float: return s._t
	s._proj_hits.clear()
	s._kept.clear()
	for c in s.suite.get_children():
		s._kept[c] = true
	var yi := s.hero_override if s.hero_override else ResourceLoader.load(s.hero_path, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	SimBuild.probe_hero(yi)  # 탐침 (probe/c13-16h만, 합치지 않음)
	s.player = Player.new()
	var h := Health.new()
	h.name = "Health"
	s.player.add_child(h)
	s.player.hero = yi
	s.suite.add_child(s.player)
	SimWorld.attach_camera(s.player)  # 게임처럼 영웅을 따라가는 카메라 (화면 밖 공격 막기·등장 자리·탄 화면 끝, 시뮬 점검 2026-12-02)
	s.player.global_position = Vector2.ZERO
	if s.hero_override:  # 판 안에서 자란 영웅 (GrownHeroes): 게임처럼 막기 마디(RunBuild.begin → PlayerGuard)와 물결에서 깎인 체력 — 시뮬 맞추기 #6
		PlayerGuard.attach(s.player)
		if s.start_hp_ratio < 1.0:
			h.current = maxi(1, roundi(h.max * s.start_hp_ratio))
	s.player.set_physics_process(false)
	s.atk = AutoAttack.new()
	s.atk.name = "AutoAttack"
	s.atk.player = s.player
	s.atk.data = yi.attack
	s.atk.projectile_scene = BossSim.PROJECTILE_SCENE
	s.atk.projectile_parent = s.suite
	s.player.add_child(s.atk)
	s.atk.set_physics_process(false)
	s.caster = SkillCaster.new()
	s.caster.player = s.player
	s.caster.kit = yi.kit
	s.caster.projectile_scene = BossSim.PROJECTILE_SCENE
	s.caster.world = s.suite
	s.caster.hit_stop_enabled = false  # 실제 시간으로 풀리는 멈춤은 끈다
	s.caster.enemy_source = func() -> Array: return s.enemies()
	s.caster.name = "SkillCaster"  # 게임처럼 영웅 아래 (흩어짐 성질이 영웅의 SkillCaster에서 마무리 고리를 찾는다, 2026-12-01)
	s.player.add_child(s.caster)
	s.caster.set_physics_process(false)
	s.spawner = EnemySpawner.new()
	s.spawner.enemy_scene = BossSim.ENEMY_SCENE
	s.spawner.target = s.player
	s.spawner.horde_enabled = false
	s.spawner.rng.seed = sd
	s.spawner.child_entered_tree.connect(s._on_spawned)  # _ready 전에 버릇 씨앗
	s.spawner.enemy_killed.connect(split_now.bind(s.spawner))  # 분열 조각 (게임은 call_deferred — 한 프레임 안에서 도는 시뮬엔 안 나왔다)
	s.suite.add_child(s.spawner)
	s.spawner.set_physics_process(false)
	s.spawner.difficulty_mode = maxi(s.level, 0)
	s.spawner.difficulty_level = s.smarts()
	s.spawner.mid_traits = MidBossTraits.for_level(s.smarts())
	if boss_data:
		boss_data = BossDraw.apply(boss_data, sd, -1, s.smarts(), s.level)  # 보통은 그대로 (뽑기 0)
		boss_data = BossLevels.apply(boss_data, maxi(s.level, 0))  # 간판 기술 난이도판 (게임 StageApply와 같게)
		boss_data = with_frenzy(boss_data, OS.get_environment("HH_FRENZY"))
		if OS.get_environment("HH_FLANKS") == "0" and boss_data.boss_feel and boss_data.boss_feel.lane_flanks:  # 빠질 길 막기 끄고 견주기
			boss_data = boss_data.duplicate() as EnemyData
			boss_data.boss_feel = boss_data.boss_feel.duplicate() as BossFeelData
			boss_data.boss_feel.lane_flanks = null
	s.spawner.boss_data = boss_data
	if boss_data == null:  # 물결 무대 (StageSim): 보스는 마지막 물결 뒤
		return
	s.boss = s.spawner.spawn_boss()  # 박자·연출(BossStaging)도 붙는다
	if s.spawner.waves == null and boss_data.boss_feel and boss_data.boss_feel.frenzy:  # 광폭 중 부르기: 그 우두머리 무대의 물결에서 뽑는다
		var st := stage_of(boss_data)
		if st:
			s.spawner.set_meta(FrenzySummons.POOL, st.waves)
			s.spawner.elite_data = BossHpScale.for_hero(st.elite, yi) if st.elite else null  # 광폭 채우기 뒤 부르는 그 전장 정예 (난이도 성질은 spawn_elite가 mid_traits로)
			s.spawner.elite_scaler = func(e: EnemyData) -> EnemyData: return BossHpScale.for_hero(e, yi)  # 게임 StageApply처럼 영웅 배율 (시뮬 맞추기 #4)
	s.boss.global_position = boss_at


## 분열 변종 조각을 바로 만든다 (EnemySpawner._on_killed와 같은 조건·자리, 시뮬 점검 2026-12-02). 게임은 한 프레임 뒤.
## 생성기가 미뤄 둔 부름은 판 노드를 지운 뒤라 버려진다 (같은 프로세스의 다음 프레임에 생성기가 없음).
static func split_now(en: Enemy, sp: EnemySpawner) -> void:
	var over := not sp.active or (sp.target is Player and (sp.target as Player).is_dead())
	if over or en.affix == null or en.affix.split_count <= 0:
		return
	for i in en.affix.split_count:
		sp._split_later(en.data, en.global_position + Vector2.from_angle(TAU * i / en.affix.split_count) * en.body_radius * 2.0, en.affix)


## 광폭 안 견주기 (HH_FRENZY=a|b → data/combat/boss_frenzy_<안>.tres, c = boss_frenzy.tres (고른 안), none이면 끔): 사본에만 건다. 비면 데이터 그대로.
static func with_frenzy(boss: EnemyData, pick: String) -> EnemyData:
	if boss == null or boss.boss_feel == null or pick == "":
		return boss
	var c := boss.duplicate() as EnemyData
	c.boss_feel = boss.boss_feel.duplicate() as BossFeelData
	var path := "res://data/combat/boss_frenzy.tres" if pick == "c" else "res://data/combat/boss_frenzy_%s.tres" % pick  # c = 고른 안 (우두머리 넷 데이터)
	c.boss_feel.frenzy = null if pick == "none" else load(path) as BossFrenzyData
	return c


## 이 우두머리(id)가 나오는 무대 (data/stages). 없으면 null.
static func stage_of(boss: EnemyData) -> StageTheme:
	var dir := DirAccess.open("res://data/stages")
	if dir == null:
		return null
	for f in dir.get_files():
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st and st.boss and st.boss.id == boss.id:
			return st
	return null


## 탐침 (probe/c13-16h만): HH_HERO_HP=체력 · HH_SWING_GUARD=0 휘두를 때 버팀 끔 · HH_NO_HEAL=1 기술 회복 0 · HH_SKILL_RANGE=k 기술 범위 칸 k배.
static func probe_hero(h: HeroData) -> void:
	if h == null:
		return
	if OS.get_environment("HH_HERO_HP") != "":
		h.max_hp = int(OS.get_environment("HH_HERO_HP"))
	if OS.get_environment("HH_SWING_GUARD") == "0":
		h.swing_guard = null
	if OS.get_environment("HH_SWING_GUARD_MULT") != "":  # 휘두를 때 받는 피해 배율 (없던 영웅이면 새로 붙임)
		var g := h.swing_guard.duplicate() as SwingGuardData if h.swing_guard else SwingGuardData.new()
		g.damage_taken_mult = float(OS.get_environment("HH_SWING_GUARD_MULT"))
		h.swing_guard = g
	if h.kit == null:
		return
	var k := float(OS.get_environment("HH_SKILL_RANGE")) if OS.get_environment("HH_SKILL_RANGE") != "" else 1.0
	for slot in ["tap", "dash", "charge", "counter"]:
		var sk: Resource = h.kit.get(slot)
		if sk == null:
			continue
		if OS.get_environment("HH_NO_HEAL") == "1" and "heal" in sk:
			sk.set("heal", 0)
		if k != 1.0:
			for prop in ["radius", "width", "length", "max_radius", "reach", "splash_radius", "critter_size"]:
				if prop in sk and (sk.get(prop) is float or sk.get(prop) is int):
					sk.set(prop, sk.get(prop) * k)
