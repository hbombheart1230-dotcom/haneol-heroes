class_name MainWiring
extends RefCounted
## Main._ready 뒤쪽: 판 부품끼리 신호를 잇는다 (강화 고르기·판 끝·영웅 쓰러짐·생성기 처치·숨 고르기·물결 회복·구역 넘기,
## HUD에 판 상태·성능·진행·전장·생성기). 판 상태(GameState)를 만든 뒤에 부른다.
## main.gd에서 나눔 (400줄, 동작 같음).


static func connect_run(m: Node) -> void:
	var player: Player = m.player
	var spawner: EnemySpawner = m.spawner
	var hud: Hud = m.hud
	if m.seal_choice:
		m.seal_choice.chosen.connect(Callable(m, &"_on_upgrade_chosen"))
	m.state = GameState.new(m.survive_time)
	m.state.ended.connect(Callable(m, &"_on_ended"))
	if hud:
		m.hero_lines = HeroLineView.attach(m)  # 영웅 머리 위 한 줄 대사
		HomeSummonButton.attach(m)  # 원정 전장: 주인 영웅 부르기 단추
		SynergyBanner.attach(hud)  # 강화 패 짝이 맞은 순간 위쪽 띠
	if player and player.health:
		player.health.died.connect(func(_e: Node) -> void: m.state.player_died())
	if spawner:
		spawner.enemy_killed.connect(Callable(m, &"_on_enemy_killed"))
		spawner.boss_spawned.connect(func(_b: Enemy) -> void: m.music_cue(&"boss"))
		spawner.hold_check = Callable(m, &"is_choosing")  # 물결 모드: 강화 고르는 동안 다음 물결을 기다린다
		spawner.breather.connect(Callable(m, &"_on_breather"))
		spawner.wave_healed.connect(Callable(m, &"_on_wave_healed"))
		ZoneHop.attach(m)  # 구역 건너뛰기 (무대 zones가 둘 이상일 때만, hold_check를 이어 받는다)
	if hud:
		hud.state = m.state
		hud.perf = m.perf
		hud.progress = m.progress
		m.progress.leveled_up.connect(hud.on_level_up)
		m.progress.scored.connect(hud.on_scored)
		hud.stage = m.run_config.stage if m.run_config else null
		hud.spawner = spawner
		if spawner:
			spawner.wave_announce.connect(hud.on_wave_announce)
