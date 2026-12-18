extends SceneTree
## 회색 X 찾기 (12-18 사용자 3번째 '아직도 회색 x자'): 실제 main, 명량 구루시마 광폭 + 순신. 회피 성공 → 반격을 1.2초마다 쓴다
## (사용자는 먼저 내닫고 친다). 프레임마다 FxLayer 붓 획(slash) 새 기록과 둘레 새 노드 갈래를 [x-probe] 줄로 남기고,
## 3프레임마다 <폴더>/f_###.png. 장면 트리·그리기 기록으로 X를 그리는 곳을 가린다 (추측 말고).
## HH_X_MODE=real = 치는 내닫기 → 0.1초 뒤 반격 (1초마다; HH_X_AB=1이면 첫 짝만 줄 켬 = 예전, 뒤는 끔). HH_X_MODE=cross = 우두머리를 가운데 두고 엇갈린 두 내닫기 (1초마다). HH_X_MODE=dash = 반격 대신 0.6초마다 네 방향 번갈아 내닫기 (영웅 자리는 내닫기 직전에만 되돌림). HH_X_EVERY=n = n프레임마다 찍기 (기본 3).
## godot --path . --resolution 405x720 -s res://tools/shots/gray_x_probe.gd -- <출력 폴더> [초=8]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://gray_x"
	var sec := float(a[1]) if a.size() > 1 else 8.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	main = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	print("[x-probe] stage %s hero %s" % [GameSettings.stage_id, GameSettings.hero_id])
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	e.global_position = player.global_position + Vector2(-60, -90)
	e.health.current = int(e.health.max * 0.32)
	e.health.damage(int(e.health.max * 0.08))  # 광폭 줄 아래로
	var fx := Feedback.instance.fx if Feedback.instance else null
	var seen := {}
	for n in main.find_children("*", "", true, false):
		seen[n.get_instance_id()] = true
	var t := 0.0
	var f := 0
	var next_counter := 1.0
	var dashes := 0
	var last_n := fx.record_count() if fx else 0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0
		f += 1
		player.health.current = 99999
		var dash_mode := OS.get_environment("HH_X_MODE") in ["dash", "cross", "real"]
		if OS.get_environment("HH_X_MODE") == "real":  # 치는 내닫기(우두머리로) → 0.1초 뒤 회피 성공 반격 (사용자: 내닫고 친다)
			e.global_position = Vector2(-60, -90)
			if t >= next_counter:
				next_counter += 1.0
				if OS.has_environment("HH_X_AB"):  # 같은 판 전후: 첫 짝은 줄 켬(예전), 그 뒤는 끔(지금)
					var on := t < 2.5  # 첫 짝(1초)은 우두머리 등장 글에 가려 둘째 짝(2초)이 예전
					player.hero.dash_look.strike_line = on
					(player.hero.kit.counter as CounterSlashSkill).cut_lines = on
					print("[x-probe] t=%.2f lines %s" % [t, on])
				player.global_position = e.global_position + Vector2(170, 90)
				print("[x-probe] t=%.2f REAL dash ok=%s" % [t, player.request_dash((e.global_position - player.global_position).normalized())])
				for w in 6:
					await process_frame
				t += 6.0 / 60.0
				f += 6
				caster.on_evade()
				caster.cast(SkillCaster.Slot.COUNTER)
				print("[x-probe] t=%.2f REAL counter" % t)
		elif OS.get_environment("HH_X_MODE") == "cross":  # 우두머리를 가운데 두고 엇갈린 두 내닫기를 0.12초 사이로 (사용자처럼 잇따라)
			e.global_position = Vector2(-60, -90)
			if t >= next_counter:
				next_counter += 1.0
				for k in 2:
					var dd := Vector2(-1, -1).normalized() if k == 0 else Vector2(1, -1).normalized()
					player.global_position = e.global_position - dd * 150.0
					var ok2 := player.request_dash(dd)
					print("[x-probe] t=%.2f CROSS dash %d ok=%s" % [t, k, ok2])
					if k == 0:
						for w in 7:
							await process_frame
						t += 7.0 / 60.0
						f += 7
		elif not dash_mode:
			player.global_position = Vector2.ZERO  # 영웅 자리 고정 (카메라가 따라 X가 화면 가운데)
		elif t >= next_counter:
			next_counter += 0.6
			var dirs := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			player.global_position = Vector2.ZERO
			var ok := player.request_dash((dirs[dashes % 4] as Vector2).normalized())
			dashes += 1
			print("[x-probe] t=%.2f DASH %d ok=%s" % [t, dashes, ok])
		if not dash_mode and t >= next_counter:
			next_counter += 1.2
			caster.on_evade()
			caster.cast(SkillCaster.Slot.COUNTER)
			print("[x-probe] t=%.2f COUNTER cast at %s" % [t, player.global_position])
		if fx:
			var recs: Array = fx.get("_fx")
			var n := recs.size()
			if n > last_n:
				for r in recs.slice(last_n):
					if r.get("kind") == "slash":
						print("[x-probe] t=%.2f slash a=%s b=%s len=%d w=%.0f col=%s" % [t, r["a"], r["b"], int((r["a"] as Vector2).distance_to(r["b"])), r["w"], r["color"]])
			last_n = n
		if f % int(OS.get_environment("HH_X_EVERY") if OS.has_environment("HH_X_EVERY") else "3") == 0:
			var kinds := {}
			for nd in main.find_children("*", "", true, false):
				if not seen.has(nd.get_instance_id()):
					seen[nd.get_instance_id()] = true
					var s: Script = nd.get_script()
					var k := (s.get_global_name() if s and s.get_global_name() != &"" else nd.get_class()) as String
					kinds[k] = int(kinds.get(k, 0)) + 1
			if not kinds.is_empty():
				print("[x-probe] t=%.2f new nodes %s" % [t, kinds])
			root.get_viewport().get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
	print("[x-probe] done frames %d" % (f / 3))
	quit()
