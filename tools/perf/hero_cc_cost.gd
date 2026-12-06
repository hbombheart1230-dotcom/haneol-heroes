extends SceneTree
## 영웅 제어 B0 '보이게' 그리기 비용 (규칙 12-02: 새 연출은 켰을 때·껐을 때 그리기 호출·도형 수).
## 영웅 자기 1장 판에서 싸우는 동안 끔 60프레임 ↔ 켬 60프레임을 번갈아 잰다. 두 쪽 모두 같은 박자로 제어를 건다
## (20프레임마다 밀림, 40프레임마다 0.5초 묶기) — 다른 것은 움찔·소리·먹 그물뿐.
## godot --path . --resolution 720x1280 -s res://tools/perf/hero_cc_cost.gd -- <yi_sun_sin|gwanggaeto|sejong|shin_saimdang> [블록 수=4]
## 결과 줄: HEROCCCOST <영웅> off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}
const BLOCK := 60


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero := String(a[0] if a.size() > 0 else "yi_sun_sin")
	var blocks := int(a[1]) if a.size() > 1 else 4
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 300:  # 물결 알림이 지나고 적이 붙을 때까지
		await process_frame
	var c := HeroCcFeelData.get_default()
	var keep := c.show
	var acc := {false: [0.0, 0, 0.0, 0, 0], true: [0.0, 0, 0.0, 0, 0]}
	for b in blocks * 2:
		var on := b % 2 == 1
		c.show = on
		for i in BLOCK:
			if i % 20 == 0:
				player.cc_guard.tick(9.0)  # 버팀을 지워 같은 박자로 걸리게
				player.apply_control(self, Vector2(60, 0).rotated(i * 0.7), 0.25, true)
			if i % 40 == 10:
				player.cc_guard.tick(9.0)
				player.cc_guard.root(self, 0.5, 0.0)
			await process_frame
			var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			var r: Array = acc[on]
			r[0] += d
			r[1] = maxi(r[1], d)
			r[2] += p
			r[3] = maxi(r[3], p)
			r[4] += 1
	c.show = keep
	for on in [false, true]:
		var r: Array = acc[on]
		print("HEROCCCOST %s %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % [hero, "on" if on else "off", r[4],
			roundi(r[0] / r[4]), r[1], roundi(r[2] / r[4]), r[3]])
	quit()
