extends SceneTree
## 쓰러짐 → 다시 하기 뒤 경지 오름 패에 기술 패가 나오는지 (시험판 11 사용자: "죽어서 다시 하기 했는데 기술 패가 안 나오네").
## 진짜 main.tscn: 판 시작 → 패 후보 (RunOffers와 같은 뽑기, 쓸모 거르기 포함) → 쓰러짐 → 결과 화면 "다시 하기" → 같은 것.
## 판마다 "[retry-cards]" 줄. test_retry_cards_sim.gd가 따로 띄운 Godot에서 돌린다.
## godot --headless --path . -s res://tests/retry_cards_drive.gd

const ROLLS := 60

var _fails := 0


func _initialize() -> void:
	create_timer(240.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog 240s")
		quit(2))
	_run()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


## 기술(1~4번)이나 영웅 기술 꾸러미를 건드리는 패인지.
static func is_skill(u: UpgradeDef) -> bool:
	for m in u.mods:
		if m.target in [&"tap", &"dash", &"charge", &"counter", &"kit"]:
			return true
	return false


## 이 판에서 나올 수 있는 패: 쓸모 거르기 뒤 남는 기술 패 수 / 전체, ROLLS번 뽑아 나온 기술 패 수.
func _probe(tag: String) -> int:
	var m := current_scene
	var build: RunBuild = m.build
	var pool: UpgradePool = build.hero.upgrade_pool
	var live := 0
	var skill_live := 0
	for u in pool.upgrades:
		if u and u.weight > 0.0 and UpgradeEffect.useful(build, u):
			live += 1
			skill_live += 1 if is_skill(u) else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var seen := 0
	for i in ROLLS:
		for u in pool.roll(rng, m.progress.stacks, 3, func(x: UpgradeDef) -> bool: return UpgradeEffect.useful(build, x)):
			seen += 1 if is_skill(u) else 0
	var tap: SkillDef = build.hero.kit.tap
	print("[retry-cards] %s: pool %d, useful %d, skill useful %d, skill rolled %d/%d, tap cd %.2f dmg %s, cards meta %d" % [tag,
		pool.upgrades.size(), live, skill_live, seen, ROLLS * 3, tap.cooldown, str(tap.get(&"damage")), RunBuild.cards_of(tap)])
	return skill_live


## 실제 고르기 길: 숨 고르기(_on_breather) → 패 화면(SealChoice)에 뜬 후보를 세고 첫 장을 고른다, n번.
func _offers(tag: String, n: int) -> int:
	var m := current_scene
	var shown := 0
	var skill := 0
	var titles := []
	for i in n:
		m.progress.pending = 2
		m._on_breather(false)
		var guard := 0
		while m.is_choosing() and guard < 6:
			guard += 1
			for u: UpgradeDef in m.seal_choice.choices:
				shown += 1
				skill += 1 if is_skill(u) else 0
				titles.append(String(u.id))
			m.seal_choice.pick(m.seal_choice.choices.size() - 1)
			await _wait(2)
	print("[retry-cards] %s offers: shown %d, skill %d, open=%s, waves=%s, ids %s" % [tag, shown, skill, m.is_choosing(),
		m.spawner.waves != null, str(titles)])
	return skill


func _run() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.opening_seen = true
	GameSettings.title_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = StringName(OS.get_environment("HH_RETRY_HERO")) if OS.get_environment("HH_RETRY_HERO") != "" else &"yi_sun_sin"
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.coach_seen = true
	GameSettings.save_settings()
	change_scene_to_file("res://scenes/main.tscn")
	await _wait(120)
	var first := _probe("run 1 start")
	var off1 := await _offers("run 1", 5)
	# 판 1에서 기술 패를 몇 장 고른다 (실제 고르기 길 RunOffers.on_upgrade_chosen).
	var m := current_scene
	var picks := 0
	for u in m.build.hero.upgrade_pool.upgrades:
		if picks < 6 and is_skill(u):
			for k in u.max_stacks:
				m.build.apply(u)
				m.progress.stacks[u.id] = int(m.progress.stacks.get(u.id, 0)) + 1
			picks += 1
	_probe("run 1 after picks")
	m.state.player_died()
	await _wait(90)
	var id0 := m.get_instance_id()
	RunEnd.press(m, &"replay")
	await _wait(120)
	var n := current_scene
	if n == null or n.get_instance_id() == id0:
		print("FAIL replay did not reload")
		quit(1)
		return
	var second := _probe("run 2 start")
	var off2 := await _offers("run 2", 5)
	if off2 == 0 and off1 > 0:
		print("FAIL no skill cards offered after replay (run 1: %d)" % off1)
		_fails += 1
	if second < first:
		print("FAIL skill cards lost after replay: %d -> %d" % [first, second])
		_fails += 1
	print("DRIVE DONE fails=%d" % _fails)
	quit(1 if _fails > 0 else 0)
