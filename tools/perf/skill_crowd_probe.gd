extends SceneTree
## 몹이 많을 때 기술을 쓰는 순간의 끊김 재기 (2026-12-01, 사용자: "번개·정음진·풀벌레 칠 때 끊긴다"): 영웅 둘레에 적 N마리를 세우고(체력 큼 = hi, 작음 = lo: 처치가 겹침),
## 기술 슬롯을 하나 낸 뒤 3초 동안 프레임마다 실제 간격·그리기 호출·노드 수·멈춤 여부를 적고 [skillcrowd] 줄로 요약한다. 낸 것 없는 같은 시간(base)도 잰다.
## godot --path . --resolution 720x1280 -s res://tools/perf/skill_crowd_probe.gd -- [적 수=28] [영웅 id들 쉼표=gwanggaeto,sejong,shin_saimdang,yi_sun_sin]
## 줄: [skillcrowd] <영웅> <슬롯> <기술> <hi|lo|base> n=<적> frames=<n> avg_ms p95_ms max_ms >50ms=<수> draws_base=<기준 그리기> draws_max nodes_max stopped_ms stop_starts

const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]
const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/jurchen_soldier.tres", "res://data/enemies/waegun_gunner.tres"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if a.size() > 0 else 28
	var heroes := (a[1] if a.size() > 1 else "gwanggaeto,sejong,shin_saimdang,yi_sun_sin").split(",")
	for hero in heroes:
		GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()  # 저장된 설정(마지막 영웅)에 덮이지 않게
		GameSettings.hero_stages = {}  # 무대별 저장된 영웅(순신)에 덮이지 않게
		var stage: StringName = {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433", "shin_saimdang": &"chochungdo"}[hero]  # 영웅은 자기 무대에서만 바뀐다
		ShotStage.skip_menus(stage, StringName(hero))
		GameSettings.save_settings(GameSettings.settings_path)
		var main: Node = await ShotStage.open(self, stage, StringName(hero))
		await _wait(1.0)
		var player := main.get_node("Player") as Player
		player.grant_invulnerability(99999.0)
		var caster := player.get_node("SkillCaster") as SkillCaster
		var spawner := main.get_node("EnemySpawner") as EnemySpawner
		spawner.max_alive = 999
		var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
		ShotStage.move_hero(main, spot)
		for slot in SLOTS:
			for mode in ["base", "hi", "hi2"]:  # hi = 처음 냄, hi2 = 같은 영웅·같은 기술 두 번째 (첫 사용 비용과 가르기)
				await _crowd(spawner, spot, n, mode)
				await _wait(0.6)
				caster.reset_cooldown(slot)
				if slot == SkillCaster.Slot.COUNTER:
					caster.on_evade()
				var name := caster.display_name(slot)
				if mode != "base":
					caster.cast(slot, 1.0)
				_measure_report(hero, SkillCaster.Slot.keys()[slot], name, mode, n, await _window(3.0))
				GameTime.reset()
				_clear(spawner)
				await _wait(0.4)
			if slot == SkillCaster.Slot.TAP and false:
				pass
		main.queue_free()
		await _wait(0.5)
	quit()


func _crowd(spawner: EnemySpawner, spot: Vector2, n: int, mode: String) -> void:
	for i in n:
		var r := 110.0 + float(i % 4) * 55.0
		var e := spawner.spawn_at(load(ENEMIES[i % ENEMIES.size()]), spot + Vector2.RIGHT.rotated(TAU * float(i) / float(n) + float(i % 3) * 0.2) * r)
		if e == null:
			continue
		e.target = null
		e.attack = null
		var hp := 30 if mode == "lo" else 999999  # hi·hi2: 처치 안 겹침
		e.health.max = hp
		e.health.current = hp


func _clear(spawner: EnemySpawner) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()


## 3초 동안 [dts(ms), draws, nodes, stopped_ms, stop_starts]
func _window(sec: float) -> Array:
	var dts: Array[float] = []
	var draws_max := 0
	var nodes_max := 0
	var stopped := 0
	var starts := 0
	var was := false
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var draws0 := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := float(now - last) / 1000.0
		last = now
		dts.append(dt)
		draws_max = maxi(draws_max, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		nodes_max = maxi(nodes_max, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		var s := GameTime.is_stopped()
		if s:
			stopped += int(dt)
			if not was:
				starts += 1
		was = s
	return [dts, draws0, draws_max, nodes_max, stopped, starts]


func _measure_report(hero: String, slot: String, name: String, mode: String, n: int, w: Array) -> void:
	var dts: Array = w[0]
	var s := dts.duplicate()
	s.sort()
	var avg := 0.0
	var over := 0
	for d in dts:
		avg += d
		if d > 50.0:
			over += 1
	avg /= maxf(dts.size(), 1)
	print("[skillcrowd] %s %s %s %s n=%d frames=%d avg_ms=%.1f p95_ms=%.1f max_ms=%.1f >50ms=%d draws_base=%d draws_max=%d nodes_max=%d stopped_ms=%d stop_starts=%d" % [
		hero, slot, name, mode, n, dts.size(), avg, s[int(s.size() * 0.95)], s[s.size() - 1], over, w[1], w[2], w[3], w[4], w[5]])


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
