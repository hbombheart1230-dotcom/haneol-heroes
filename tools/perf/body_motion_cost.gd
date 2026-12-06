extends SceneTree
## 순신 직접 치기(BodyMotion) 그리기 비용 (규칙 12-02: 새 연출은 켰을 때·껐을 때 그리기 호출·도형 수).
## 한산 판에서 적이 붙은 뒤 끔 60프레임 ↔ 켬 60프레임을 번갈아, 블록마다 1번 4타(해룡참)와 반격을 20프레임 간격으로 직접 쓴다.
## 켬 = 비교 스위치 두 칸(순신 4타 몸·순신 반격 몸)의 첫 값, 끔 = 비움 (예전 시전 동작).
## godot --path . --resolution 720x1280 -s res://tools/perf/body_motion_cost.gd -- [블록 수=4]
## 결과 줄: BODYMOTIONCOST off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const IDS := [&"yi_sun_sin_tap_body", &"yi_sun_sin_counter_body"]
const BLOCK := 60


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var blocks := int(a[0]) if a.size() > 0 else 4
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	for i in 300:  # 물결 알림이 지나고 적이 붙을 때까지
		await process_frame
	var slots: Array = []  # [객체, 속성, 켬 값]
	for x in TestToggles.items():
		if x["id"] in IDS:
			var tp := TestToggles._resolve(String(x["res"]), String(x["prop"]))
			slots.append([tp[0], tp[1], (x["values"] as Array)[0]])
	var acc := {false: [0.0, 0, 0.0, 0, 0], true: [0.0, 0, 0.0, 0, 0]}
	for b in blocks * 2:
		var on := b % 2 == 1
		for s: Array in slots:
			(s[0] as Object).set(s[1], s[2] if on else null)
		for i in BLOCK:
			if i % 40 == 0:
				caster.cast(SkillCaster.Slot.TAP, 0.0, 1.0, 0.0)
			elif i % 40 == 20:
				caster.cast(SkillCaster.Slot.COUNTER, 0.0, 1.0, 0.0)
			await process_frame
			var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			var r: Array = acc[on]
			r[0] += d
			r[1] = maxi(r[1], d)
			r[2] += p
			r[3] = maxi(r[3], p)
			r[4] += 1
	for s: Array in slots:
		(s[0] as Object).set(s[1], s[2])
	for on in [false, true]:
		var r: Array = acc[on]
		print("BODYMOTIONCOST %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % ["on" if on else "off", r[4],
			roundi(r[0] / r[4]), r[1], roundi(r[2] / r[4]), r[3]])
	quit()
