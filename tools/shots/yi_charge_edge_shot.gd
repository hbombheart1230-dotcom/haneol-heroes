extends SceneTree
## 순신 모으기 표시 전후 (12-19 '완전한 원은 순신 안 씀'): 왼쪽 = 예전 도는 고리, 오른쪽 = 부채 끝 칼빛.
## 줄: 충전 0.2 / 0.5 / 0.8 / 다 모임 번쩍(1.0, 0.5). 겨눔 = 위쪽.
## godot --path . --resolution 720x1280 -s res://tools/shots/yi_charge_edge_shot.gd -- <출력 png>

const CS := [[0.2, 0.0], [0.5, 0.0], [0.8, 0.0], [1.0, 1.0], [1.0, 0.5]]


class Pane extends Node2D:
	var marker: ChargeMarker
	var def: SkillDef
	var charge: float = 0.0
	var flash: float = 0.0

	func _draw() -> void:
		marker.draw(self, flash <= 0.0, charge)
		if marker.data.edge_light:
			ChargeEdgeLight.draw(self, def, Vector2.UP, charge, flash, marker.data, flash <= 0.0)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var bg := ColorRect.new()
	bg.color = Color(0.3, 0.36, 0.38)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var h: HeroData = load("res://data/heroes/yi_sun_sin.tres")
	var old := h.charge_marker.duplicate() as ChargeMarkerData
	old.edge_light = false
	var def := SkillGrowthData.get_default().scaled_def(h.kit.charge)
	for row in 2:
		for i in CS.size():
			var p := Pane.new()
			p.marker = ChargeMarker.new(h.charge_marker if row == 1 else old)
			p.def = def
			p.charge = CS[i][0]
			p.flash = CS[i][1]
			if p.flash > 0.0:
				p.marker._flash_left = p.marker.data.full_flash_time * p.flash
			p.position = Vector2(180 + row * 360, 200 + i * 250)
			p.scale = Vector2.ONE * 0.5
			root.add_child(p)
	for i in 4:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
