extends SceneTree
## 기술마다 일부러 넣은 멈춤(GameTime.stop) 길이 재기 (끊김 원인 가르기, 2026-12-01): 영웅 넷의 기술 슬롯(탭·내닫기·모으기·반격)을 하나씩 내고,
## 낸 뒤 2.5초 동안 GameTime의 멈춤 시작(남은 시간·배율)과 멈춰 있던 시간 합을 찍는다. 적 8마리를 둘레에 세워 두고 영웅은 무적.
## 헤드리스 가능: godot --headless --path . -s res://tools/perf/skill_stop_probe.gd
## 결과 줄: SKILLSTOP <영웅> <슬롯> <기술 이름> starts=<n> stopped_ms=<합> min_scale=<가장 센 배율> first=<처음 멈춤 ms 뒤>

const HEROES := [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]
const ENEMY := "res://data/enemies/waegun_soldier.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	for hero in HEROES:
		var main: Node = await ShotStage.open(self, &"hansan_1592", hero)
		await _wait(0.5)
		var player := main.get_node("Player") as Player
		player.grant_invulnerability(99999.0)
		var caster := player.get_node("SkillCaster") as SkillCaster
		var spawner := main.get_node("EnemySpawner") as EnemySpawner
		var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
		ShotStage.move_hero(main, spot)
		for slot in SLOTS:
			for i in 8:
				var e := spawner.spawn_at(load(ENEMY), spot + Vector2.RIGHT.rotated(TAU * float(i) / 8.0) * 150.0)
				e.health.max = 99999
				e.health.current = 99999
				e.attack = null
				e.target = null
			await _wait(0.3)
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.COUNTER:
				caster.on_evade()  # 반격 기회를 연다
			var name := caster.display_name(slot)
			var run := caster.cast(slot, 1.0)
			var t0 := Time.get_ticks_msec()
			var starts := 0
			var stopped_ms := 0
			var min_scale := 1.0
			var first := -1
			var was := false
			var last := t0
			while Time.get_ticks_msec() - t0 < 2500:
				await process_frame
				var now := Time.get_ticks_msec()
				var s := GameTime.is_stopped()
				if s:
					stopped_ms += now - last
					min_scale = minf(min_scale, minf(GameTime._stop_scale, GameTime._inner_scale if Time.get_ticks_msec() < GameTime._inner_until_ms else 1.0))
					if not was:
						starts += 1
						if first < 0:
							first = now - t0
				was = s
				last = now
			print("SKILLSTOP %s %s %s run=%s starts=%d stopped_ms=%d min_scale=%.2f first=%d" % [hero, SkillCaster.Slot.keys()[slot], name, str(run != null), starts, stopped_ms, min_scale, first])
			GameTime.reset()
			for c in spawner.get_children():
				if c is Enemy:
					c.queue_free()
			await _wait(0.2)
		main.queue_free()
		await _wait(0.3)
	quit()


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
