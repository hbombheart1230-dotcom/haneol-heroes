extends SceneTree
## 4타 자동 그리기 비용 (규칙 12-02: 켰을 때·껐을 때 그리기 호출·도형 수 — 4타가 자주 터지니 평균과 최대).
## 영웅 자기 1장 판에서 영웅을 다치지 않게 두고 자동 평타로 싸우는 동안 끔 90프레임 ↔ 켬 90프레임을 번갈아 잰다.
## godot --path . --resolution 720x1280 -s res://tools/perf/auto_finish_cost.gd -- <영웅> [블록 수=6]
## 결과 줄: AUTOFINISHCOST <영웅> off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> finishers <n>

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}
const BLOCK := 90


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero := String(a[0] if a.size() > 0 else "yi_sun_sin")
	var blocks := int(a[1]) if a.size() > 1 else 6
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var fin := {false: 0, true: 0}
	var af := AutoFinishData.get_default()
	var keep := af.on
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void:
		if s == SkillCaster.Slot.TAP:
			fin[AutoFinishData.get_default().on] += 1)  # 람다는 지역 변수를 복사하므로 자원 값을 읽는다
	for i in 300:  # 물결 알림이 지나고 적이 붙을 때까지
		await process_frame
	var acc := {false: [0.0, 0, 0.0, 0, 0], true: [0.0, 0, 0.0, 0, 0]}
	for b in blocks * 2:
		var on := b % 2 == 1
		af.on = on
		for i in BLOCK:
			await process_frame
			var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			var r: Array = acc[on]
			r[0] += d
			r[1] = maxi(r[1], d)
			r[2] += p
			r[3] = maxi(r[3], p)
			r[4] += 1
	af.on = keep
	for k in [false, true]:
		var r: Array = acc[k]
		print("AUTOFINISHCOST %s %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d finishers %d" % [hero, "on" if k else "off", r[4],
			roundi(r[0] / r[4]), r[1], roundi(r[2] / r[4]), r[3], fin[k]])
	quit()
