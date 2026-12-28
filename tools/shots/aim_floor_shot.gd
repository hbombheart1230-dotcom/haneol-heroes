extends SceneTree
## 모으기 조준이 바닥에서 보이는지 (35, 노량 '조준 선이 아예 안 보여'): 진짜 main에서 전장 구역마다 적 없이 멈춰 세우고
## 같은 자리에 네 조준(칼바람 부채·물결 길·낙뢰 원·성좌진 별자리)을 맨바닥 / 전(먹 획만, aim_rim 알파 0) / 후로 찍는다.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/aim_floor_shot.gd -- <출력 폴더> <무대:구역들>… (예: noryang_1598:123)
## → <무대>_z<n>_floor.png, <무대>_z<n>_<조준>_<0전|1후>.png. 줄: AIMFLOOR <무대> z<n> <조준> draws <맨바닥> <전> <후>
## 밝기 차는 tools/shots/aim_floor_measure.py.

const KINDS := ["fan", "path", "circle", "stars", "wait"]
const HERO_OF := {"fan": "yi_sun_sin", "path": "yi_sun_sin", "circle": "gwanggaeto", "stars": "sejong", "wait": "yi_sun_sin"}
const CHARGE := 0.6


class Pane extends Node2D:
	var kind := ""
	var on := false
	var defs := {}
	var datas := {}

	func _draw() -> void:
		if kind == "":
			return
		var d := datas[kind] as ChargeMarkerData
		d = d.duplicate() as ChargeMarkerData
		ChargeAim.base().aim_rim.a = ChargeMarkerData.new().aim_rim.a if on else 0.0
		if not on:
			d.aim_rim.a = 0.0
		if kind == "wait":
			d = ChargeView._dimmed(d)
		var def := defs[kind] as SkillDef
		var dir := Vector2(0.45, -1.0).normalized() if kind in ["path", "stars"] else Vector2.UP
		if not def.draw_aim(self, CHARGE, dir, d, 0.35):
			var aim := ChargeAim.new()
			aim.active = true
			aim.dir = dir
			aim.draw(self, minf(def.aim_length(CHARGE), 380.0), def.aim_width(CHARGE), CHARGE, d)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	for s in a.slice(1):
		await _stage(a[0], StringName(s.get_slice(":", 0)), s.get_slice(":", 1))
	quit()


func _stage(out: String, id: StringName, zones: String) -> void:
	var main: Node = await ShotStage.open(self, id, &"yi_sun_sin")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	for i in 200:  # 무대 이름·알림이 지나가게
		await process_frame
		_clear(sp)
	var pane := Pane.new()
	for k: String in KINDS:
		var h := load("res://data/heroes/%s.tres" % HERO_OF[k]) as HeroData
		var def := load("res://data/heroes/yi_sun_sin_haeil_wave.tres") as SkillDef if k == "path" else h.kit.charge
		pane.defs[k] = SkillGrowthData.get_default().scaled_def(def)
		pane.datas[k] = h.charge_marker
	p.get_node("SkillCaster").add_child(pane)
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	for ch in zones:
		var zi := int(ch) - 1
		ZoneLook.apply(main.get_node("Arena") as Arena, st.zones[zi], st)
		ShotStage.move_hero(main, Vector2(0.0, st.zones[zi].entry.y))
		pane.kind = ""
		pane.queue_redraw()
		for i in 60:
			await process_frame
			_clear(sp)
		paused = true
		Engine.time_scale = 0.0  # 바닥 물결·불빛도 멈춰 세 그림이 조준만 다르게
		var name := "%s/%s_z%d" % [out, id, zi + 1]
		var bare := await _snap(pane, "", false, name + "_floor.png")
		for k: String in KINDS:
			var off := await _snap(pane, k, false, "%s_%s_0.png" % [name, k])
			var now := await _snap(pane, k, true, "%s_%s_1.png" % [name, k])
			print("AIMFLOOR %s z%d %s draws %d %d %d" % [id, zi + 1, k, bare, off, now])
		Engine.time_scale = 1.0
		paused = false
	main.queue_free()
	for i in 5:
		await process_frame


func _snap(pane: Pane, kind: String, on: bool, path: String) -> int:
	pane.kind = kind
	pane.on = on
	pane.queue_redraw()
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _clear(sp: Node) -> void:
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
