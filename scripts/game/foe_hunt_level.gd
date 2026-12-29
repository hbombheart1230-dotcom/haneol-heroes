class_name FoeHuntLevel
extends RefCounted
## 적장 사냥: 다음 싸움의 난이도와 적 자료를 판에 입히는 한 곳 (12-27). 전에는 장면을 다시 열 때 begin_run이 했다.
## 적은 나올 때 난이도를 제 몸에 베껴 두지만 (EnemySpawner.spawn_at), 생성기의 값을 바로 읽는 곳도 있어 (BigHit·BossPhases·광폭 외침)
## 살아 있는 적장이 하나도 없을 때만 부른다. 지도·음악·영웅은 건드리지 않는다.


static func apply(m: Node, rung: Dictionary) -> void:
	var st := FoeHuntPlan.kit(m.run_config.stage, rung)
	m.run_config.stage = st  # 능력치 배율·지도 칸이 이 id를 읽는다
	m.run_config.difficulty_level = int(rung.get("level", 0))
	EnemyFxSet.stage_now = st.element
	BossDraw.new_seed(m)
	m.spawner.boss_data = null  # 앞 싸움의 것에 배율을 또 입히지 않게
	m.spawner.elite_data = null
	StageApply.difficulty(m, st)
	m.spawner.mid_traits = MidBossTraits.for_level(MidBossTraits.level_on(SmartsLadder.level_of(m), BossDraw.level_of(m)))
	var arena := m.get_node_or_null("Arena") as Arena
	if arena and arena.hazards:
		arena.hazards.level = BossDraw.level_of(m)
	for old: Node in [FoePairs.of(m.spawner), LandingRead.of(m.spawner)]:  # 난이도를 설 때 한 번 읽는다
		if old:
			m.spawner.remove_child(old)
			old.queue_free()
	FoePairs.begin(m)
	LandingRead.begin(m)


## 다음 싸움의 3D 몸과 효과를 미리 한 번 그린다 (패를 고르는 동안 — 판이 멈춰 있어 멈칫이 안 보인다).
## 자료와 그림은 FoeHuntAhead가 앞 싸움 동안 뒤에서 읽어 두었다. 쓰러진 몸이 아직 보일 수 있어 지난 그림은 여기서 놓지 않는다 (SheetPreload.foes).
static func warm(m: Node, rung: Dictionary) -> void:
	var foes := FoeHuntPlan.foes(rung)
	EnemySprite3D.warm(foes)
	var ally: HomeSummonButton = m.hud.summon_button if m.hud else null
	EnemySprite3D.warm_hero(ally.rules.home if ally else null)  # 부를 영웅의 몸도 이어서 쥔다 (warm이 비운다)
	EnemySprite3D.warm_rigs(m)
	var el := FoeHuntIndex.get_default().element(rung.get("host", &""))
	var roots: Array = []
	roots.append_array(foes)
	if el and el.elite:
		roots.append(el.elite)  # 주인 전장이 빌려주는 획·쇠사슬도 (37)
	FxWarmup.more(m, roots)
