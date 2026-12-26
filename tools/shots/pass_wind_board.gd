extends SceneTree
## 대장마다 필살을 피했을 때 스쳐 가는 바람 (PilsalResult.dodged) 견줌 판 (32): 제 전장에서 진짜 부르는 길로 한 번, AT 틀마다 한 장.
## 영웅 자리는 대장 아래 비스듬히 (바람이 비껴 지나가는 흔한 자리). 출력 <out>/<전장>_<틀>.jpg
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/pass_wind_board.gd -- <out> [전장+전장…]

const AT := [2, 7, 13, 20]
const PLAN := {
	"hansan_1592": "yi_sun_sin", "myeongnyang_1597": "yi_sun_sin", "noryang_1598": "yi_sun_sin",
	"manchuria_395": "gwanggaeto", "silla_relief_400": "gwanggaeto", "yodong_402": "gwanggaeto",
	"gyeongbokgung_1433": "sejong", "four_garrisons_1443": "sejong", "tsushima_1419": "sejong",
	"chochungdo": "shin_saimdang", "chochungdo2_garden": "shin_saimdang", "mukpodo_garden": "shin_saimdang",
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	for id: String in (a[1].split("+") if a.size() > 1 else PLAN.keys()):
		await _stage(id, out)
	quit()


func _stage(id: String, out: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%s.cfg" % [OS.get_process_id(), id]  # 전장마다 새 파일: 두 번째부터 저장된 첫 전장으로 되돌아갔다
	var main: Node = await ShotStage.open(self, StringName(id), StringName(PLAN[id]))
	current_scene = main
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	var aa := p.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	p.grant_invulnerability(9999.0)
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 280:  # 등장 글이 걷힐 때까지
		p.health.current = p.health.max
		await process_frame
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	for i in 30:
		p.global_position = e.global_position + Vector2(90, 220)
		await process_frame
	PilsalResult.dodged(e, p)
	for f in int(AT[-1]) + 1:
		await RenderingServer.frame_post_draw
		if AT.has(f):
			root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [out, id, f], 0.9)
		await process_frame
	print("[pass-wind] ", id, " ", e.data.id)
	main.free()
	for i in 5:
		await process_frame
