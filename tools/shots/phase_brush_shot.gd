extends SceneTree
## 단계 넘김 전후 (사용자 12-14 '빨간 인장 덩어리'): 실제 전장에서 대장을 띄워 첫 단계로 넘기고, 넘긴 뒤 shot_at초에 찍고
## 1.2초 동안 그리기 호출·도형 수를 잰다. old = 옛 붉은 인장 (그림 벌을 뗀 사본 → BossPhases가 인장으로), new = 제 붓 그림.
## 지옥 방향 틀기 끝(TelegraphPaint.turn_stamp)도 대장 앞에 함께 그린다 (old = 옛 둥근 인장 덩어리를 이 도구 안에서 그대로 재현).
## godot --path . --resolution 330x587 -s res://tools/shots/phase_brush_shot.gd -- <적 id> <old|new> <출력 png> [찍을 시각들, 쉼표 (여럿이면 _0, _1 …)]
## 결과 줄: PHASECOST <적 id> <old|new> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

## 구루시마는 명량에서 제 배 위에 있어 화면 밖 → 같은 왜 수군 갑판(한산)에서 찍는다 (그림·시간 비교만).
const STAGE := {
	"waegun_commander": [&"hansan_1592", &"yi_sun_sin"], "myeongnyang_kurushima": [&"hansan_1592", &"yi_sun_sin"],
	"noryang_shimazu": [&"noryang_1598", &"yi_sun_sin"], "tsushima_pirate_chief": [&"tsushima_1419", &"sejong"],
	"boss_general": [&"manchuria_395", &"gwanggaeto"], "yodong_murongxi": [&"yodong_402", &"gwanggaeto"],
	"four_garrisons_chief": [&"four_garrisons_1443", &"sejong"], "jurchen_chieftain": [&"gyeongbokgung_1433", &"sejong"],
	"silla_relief_chief": [&"silla_relief_400", &"gwanggaeto"], "chochungdo2_mantis": [&"chochungdo2_garden", &"shin_saimdang"],
	"mukpodo_squirrel": [&"mukpodo_garden", &"shin_saimdang"], "cc_frog": [&"chochungdo", &"shin_saimdang"],
}


class TurnMark extends Node2D:
	var old := false
	var dir := Vector2(1, -0.4).normalized()

	func _draw() -> void:
		var px := TelegraphStyleData.default().stamp_px * 4.0  # turn_stamp_scale 기본 4
		if not old:
			TelegraphPaint.turn_stamp(self, Vector2.ZERO, 4.0, dir, 100.0, 0.95)
			return
		var s := TelegraphStyleData.default()  # 20.2 이전 turn_stamp 그대로
		Ink.stroke(self, -dir * 100.0, -dir * px * 0.5, px * 0.32, Color(s.seal_bright, 0.95))
		draw_set_transform(Vector2.ZERO, 0.18, Vector2.ONE)
		Ink.blob(self, Vector2.ZERO, px * 0.62, Color(s.seal_bright, 0.95), 3.0, 0.14)
		Ink.stroke(self, Vector2(-px * 0.28, 0.0), Vector2(px * 0.28, 0.0), px * 0.2, Color(Ink.PAPER, 0.95 * 0.55))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var id: String = a[0]
	var old := a[1] == "old"
	var out: String = a[2]
	var shots := (a[3] if a.size() > 3 else "0.2").split(",")  # 찍을 시각들 (초, 쉼표)
	var st: Array = STAGE[id]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	DirAccess.remove_absolute(GameSettings.settings_path)  # 같은 번호로 남은 옛 설정이 전장을 바꿔 치지 않게 (Windows는 프로세스 번호를 다시 씀)
	seed(5)
	var main: Node = await ShotStage.open(self, st[0], st[1])
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 100000
	player.health.current = 100000
	var bd := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	bd.intro = null  # 소개 그림이 화면을 덮지 않게
	sp.boss_data = bd
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	sp.active = false
	for i in 30:
		await process_frame
	var home := e.global_position  # 무대가 정한 자리 그대로 (명량은 배 위), 영웅을 그 아래로
	ShotStage.move_hero(main, home + Vector2(0, 300))
	for i in 330:  # 적장 출현 띠가 걷힐 때까지
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.health.current = 100000
	if old:
		var d := e.data.duplicate() as EnemyData
		d.attack_fx = null  # 그림 벌 없음 → BossPhases가 옛 인장(seal_art)을 떨어뜨린다
		e.data = d
	var ph: BossPhaseData = null
	for p in e.data.phases:
		if p and p.seal_art:
			ph = p
			break
	var mark := TurnMark.new()
	mark.old = old
	mark.position = home + Vector2(-95, 150)
	mark.z_index = 50
	main.add_child(mark)
	BossPhases.enter(e, ph)
	var rows: Array = []
	var t0 := Time.get_ticks_msec()
	var si := 0
	while Time.get_ticks_msec() - t0 < 1200:
		await RenderingServer.frame_post_draw
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.health.current = 100000
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if si < shots.size() and Time.get_ticks_msec() - t0 >= float(shots[si]) * 1000.0:
			root.get_texture().get_image().save_png(out if shots.size() == 1 else out.replace(".png", "_%d.png" % si))
			si += 1
	var dsum := 0.0
	var psum := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		dsum += r[0]
		psum += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("PHASECOST %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [id, a[1], rows.size(), dsum / n, dm, psum / n, pm])
	quit()
