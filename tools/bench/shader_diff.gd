extends SceneTree
## enemy_live 셰이더 앞(31)·뒤 같은 3D 화면을 같은 틀에 그려 화소를 뺀다 (측정 전용, 창 있는 실행).
## godot --path . --rendering-driver opengl3 -s res://tools/bench/shader_diff.gd -- cc_frog
const COMBOS := {
	"기본": {},
	"먹테두리+망령테두리": {"ink_outline_px": 3.0, "ink_outline_alpha": 0.9, "halo_alpha": 0.6, "rim_color": Color(0.4, 0.6, 1.0, 0.9)},
	"망령": {"ghost_color": Color(0.5, 0.8, 1.0, 0.6), "ghost_body_alpha": 0.5, "see_mult": 1.0, "ghost_fade": 0.2},
	"광폭 불빛": {"glow_color": Color(1.0, 0.5, 0.1, 0.8)},
	"광폭 몸빛": {"fz_light": Vector3(1.0, 0.8, 0.5), "fz_px": 6.0, "fz_main": Color(1.0, 0.45, 0.1), "fz_core": Color(1.0, 0.9, 0.5)},
	"흙 가장자리": {"soil_cut": 0.6, "water_uv": 0.7},
	"흙 가장자리 최대+광폭": {"soil_cut": 1.0, "water_uv": 0.55, "fz_light": Vector3(1.0, 0.8, 0.5), "fz_px": 6.0, "fz_main": Color(1.0, 0.45, 0.1)},
	"전부": {"ink_outline_px": 3.0, "ink_outline_alpha": 0.9, "halo_alpha": 0.6, "glow_color": Color(1.0, 0.5, 0.1, 0.8),
		"fz_light": Vector3(1.0, 0.8, 0.5), "fz_px": 6.0, "ghost_color": Color(0.5, 0.8, 1.0, 0.6), "see_mult": 1.0, "tint_mix": 0.5, "army_tint": Color(0.6, 0.7, 1.0)},
}
const MODS := {"그대로": Color(1, 1, 1, 1), "맞은 번쩍": Color(1, 1, 1, 2.6), "치기 직전": Color(1, 1, 1, 4.6)}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var id := String(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else "cc_frog"
	var l := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
	var e := load("res://data/enemies/%s.tres" % id) as EnemyData
	var model := (load("res://scripts/art/live3d/live3d_rig.gd") as GDScript).call("load_model", l.model_path) as Node3D
	var rig := (load("res://scripts/art/live3d/live3d_rig.gd") as GDScript).new() as Node
	root.add_child(rig)
	rig.call("setup", l, EnemySprite3D.durations(e.sprite_sheet, l), model)
	var old_sh := Shader.new()
	old_sh.code = FileAccess.get_file_as_string("res://tools/bench/old/enemy_live_32base.txt")
	var new_sh := load("res://shaders/enemy_live.gdshader") as Shader
	var soil_sh := load("res://shaders/enemy_live_soil.gdshader") as Shader
	var side := 700
	var vps: Array[SubViewport] = []
	var mats: Array[ShaderMaterial] = []
	var sprs: Array[Sprite2D] = []
	for sh in [old_sh, new_sh]:
		var vp := SubViewport.new()
		vp.size = Vector2i(side, side)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sp := Sprite2D.new()
		sp.texture = rig.call("texture")
		sp.centered = false
		sp.scale = Vector2.ONE * (float(side) / sp.texture.get_width())
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("texel_scale", l.render_scale)
		sp.material = m
		vp.add_child(sp)
		vps.append(vp)
		mats.append(m)
		sprs.append(sp)
	var total_diff := 0
	var total_cases := 0
	for c in l.clips:
		var key := String(c["key"])
		rig.call("play_body", key, true, 0.0, 1.0)
		for i in 24:
			await process_frame
		for cn in COMBOS:
			for mn in MODS:
				mats[1].shader = soil_sh if float(COMBOS[cn].get("soil_cut", 0.0)) > 0.0 else new_sh  # 새 쪽: 박힐 때만 땅 셰이더
				for m in mats:
					for k in COMBOS[cn]:
						m.set_shader_parameter(k, COMBOS[cn][k])
				for sp in sprs:
					sp.modulate = MODS[mn]
				await process_frame
				await process_frame
				var a := vps[0].get_texture().get_image()
				var b := vps[1].get_texture().get_image()
				var n := 0
				var maxd := 0
				var da := a.get_data()
				var db := b.get_data()
				for i in da.size():
					var d := absi(int(da[i]) - int(db[i]))
					if d > 0:
						n += 1
						maxd = maxi(maxd, d)
				if total_cases == 0 or (cn == "전부" and mn == "그대로" and total_cases % 18 == 5):
					var cov := 0
					for i in range(3, da.size(), 4):
						cov += int(da[i] > 0)
					print("[sdiff] 확인 %s %s: 채워진 점 %d / %d (밑그림 아님)" % [key, cn, cov, da.size() / 4])
				total_cases += 1
				total_diff += int(n > 0)
				if n > 0:
					print("[sdiff] %s %s %s: 다른 바이트 %d 최대차 %d" % [key, cn, mn, n, maxd])
				for m in mats:  # 다음 조합이 앞 값을 끌고 가지 않게
					for k in COMBOS[cn]:
						m.set_shader_parameter(k, null)
	var tex_img := (rig.call("texture") as Texture2D).get_image()  # 마지막 동작의 3D 화면 알파 분포 (읽기 수 표용)
	var t := tex_img.get_data()
	var full := 0
	var part := 0
	for i in range(3, t.size(), 4):
		if t[i] == 255:
			full += 1
		elif t[i] > 0:
			part += 1
	var all := t.size() / 4
	print("[sdiff] %s 알파 분포(마지막 동작): 꽉 참 %.1f%% 반투명 %.1f%% 빔 %.1f%%" % [id, 100.0 * full / all, 100.0 * part / all, 100.0 * (all - full - part) / all])
	print("[sdiff] %s 경우 %d 중 다른 것 %d" % [id, total_cases, total_diff])
	quit(0)
