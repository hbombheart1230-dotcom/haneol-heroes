extends SceneTree
## 4번 모으기 흩어짐(ChargeScatter)·날며 든 고리 깜빡임의 그리기 호출 전후 (12-13 메인 요청, 숫자만 — 그림 없음).
## 장면을 얼리고(모든 노드 처리 끔) 상태를 하나씩 만들어 그리기 호출을 잰다. 영웅 넷.
## godot --path . --resolution 720x1280 -s res://tools/perf/charge_scatter_draws.gd
## 줄: [scatter_draws] <영웅> base=<없음> ring=<모으는 고리> held=<날며 뗀 고리, 깜빡임> scatter=<깨진 조각> scatter_label=<조각+글씨>

const HEROES := [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/scatter_draws.cfg"
	GameSettings.hero_stages = {}
	for hero in HEROES:
		var main: Node = await ShotStage.open(self, &"hansan_1592", hero)
		var player := main.get_node("Player") as Player
		player.grant_invulnerability(99999.0)
		var caster := player.get_node("SkillCaster") as SkillCaster
		await _frames(60)
		for n in main.find_children("*", "Node", true, false):
			n.process_mode = Node.PROCESS_MODE_DISABLED
		var out := {}
		out["base"] = await _measure(caster)
		var now := Time.get_ticks_usec() / 1_000_000.0
		caster.input.press(0, now - 0.9, SkillInput.Source.GESTURE, 0.35)
		caster.input.update(now)
		out["ring"] = await _measure(caster)
		caster.input.reset()
		caster.knock_release.charge = 0.6
		out["held"] = await _measure(caster)
		caster.knock_release.clear()
		caster.scatter.burst(caster)  # 소리·진동·글씨도 (글씨는 FxLayer)
		caster.scatter._left = caster.scatter.data().time * 0.6  # 깨진 조각이 벌어진 순간에 고정
		out["scatter_label"] = await _measure(caster)
		var fx := (Feedback.instance.fx if Feedback.instance else null)
		if fx:
			fx._fx.clear()
			fx.queue_redraw()
		out["scatter"] = await _measure(caster)
		print("[scatter_draws] %s base=%d ring=%d held=%d scatter=%d scatter_label=%d" % [hero, out["base"], out["ring"],
			out["held"], out["scatter"], out["scatter_label"]])
		main.queue_free()
		await _frames(10)
	quit()


func _measure(caster: SkillCaster) -> int:
	caster.queue_redraw()
	await _frames(3)
	caster.queue_redraw()
	await _frames(2)
	return _draws()
