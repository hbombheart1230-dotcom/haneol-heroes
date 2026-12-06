extends SceneTree
## 손맛 연구 A 비교 스위치 그리기 비용 (규칙 12-02: 새 연출은 켰을 때·껐을 때 그리기 호출·도형 수).
## 영웅 자기 1장 판에서 평타로 싸우는 동안 끔 60프레임 ↔ 켬 60프레임을 번갈아 (물결 변화가 한쪽에 몰리지 않게) 잰다.
## 켬 = 스위치 마지막 값 (광개토 박힘 0.12초 · 사임당 붓 탁 · 세종 물러서기 28px).
## godot --path . --resolution 720x1280 -s res://tools/perf/feel_switch_cost.gd -- <gwanggaeto|shin_saimdang|sejong> [블록 수=4]
## 결과 줄: FEELSWITCHCOST <영웅> off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const STAGES := {"gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}
const IDS := {"gwanggaeto": &"gwanggaeto_heavy_bite", "shin_saimdang": &"shin_saimdang_brush_tap", "sejong": &"sejong_throw_backstep"}
const BLOCK := 60


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero := String(a[0] if a.size() > 0 else "gwanggaeto")
	var blocks := int(a[1]) if a.size() > 1 else 4
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 300:  # 물결 알림이 지나고 적이 붙을 때까지
		await process_frame
	var it: Dictionary = {}
	for x in TestToggles.items():
		if x["id"] == IDS[hero]:
			it = x
	var tp := TestToggles._resolve(String(it["res"]), String(it["prop"]))
	var obj := tp[0] as Object
	var off: Variant = obj.get(tp[1])
	var on_v: Variant = (it["values"] as Array)[-1]
	var acc := {false: [0.0, 0, 0.0, 0, 0], true: [0.0, 0, 0.0, 0, 0]}
	for b in blocks * 2:
		var on := b % 2 == 1
		obj.set(tp[1], on_v if on else off)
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
	obj.set(tp[1], off)
	for on in [false, true]:
		var r: Array = acc[on]
		print("FEELSWITCHCOST %s %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % [hero, "on" if on else "off", r[4],
			roundi(r[0] / r[4]), r[1], roundi(r[2] / r[4]), r[3]])
	quit()
