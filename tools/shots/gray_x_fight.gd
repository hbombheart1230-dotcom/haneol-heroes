extends "res://tools/sim/game_autopilot.gd"
## 회색 X 찾기 (12-20 사용자 '회색 x 자 아직도 남아있자나'): 진짜 게임 판(game_autopilot 봇)을 화면 있게 x1로 돌리며
## 틱마다 살아 있는 곧은 획(FxLayer slash·bolt·brush·ribbon, VfxDecals 띠, SwingTrail 호의 현, Line2D)을 모아
## 옅은 색(채도 낮음)·40px 넘는 두 획이 35~145도로 엇갈리면 [gx] X 줄 + 그 프레임 png. 30틱마다 [gx] 새 노드 갈래.
## env: HH_AP_STAGE, HH_AP_HERO, HH_AP_SEEDS, HH_AP_LIMIT, HH_GX_OUT (프레임 폴더), HH_GX_EVERY (기본 30틱마다 한 장)
## godot --path . --resolution 330x587 -s res://tools/shots/gray_x_fight.gd

var _out := ""
var _n := 0
var _seen := {}
var _last_x := -100
var _every := 30


func plan() -> Dictionary:
	return {"speed": 1, "miss": [0.2]}


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if _out == "":
		_out = OS.get_environment("HH_GX_OUT")
		_every = int(OS.get_environment("HH_GX_EVERY")) if OS.get_environment("HH_GX_EVERY") != "" else 30
		DirAccess.make_dir_recursive_absolute(_out)
	_n += 1
	var t: float = m.state.elapsed
	var segs := _segments(m)
	var hit := ""
	for i in segs.size():
		for j in range(i + 1, segs.size()):
			var a: Dictionary = segs[i]
			var b: Dictionary = segs[j]
			if not (_pale(a["c"]) and _pale(b["c"])):
				continue
			var ang := rad_to_deg(absf(((a["b"] - a["a"]) as Vector2).angle_to(b["b"] - b["a"])))
			if ang < 35.0 or ang > 145.0:
				continue
			if Geometry2D.segment_intersects_segment(a["a"], a["b"], b["a"], b["b"]) == null:
				continue
			hit += " | %s x %s ang %.0f" % [_desc(a), _desc(b), ang]
	if hit != "" and _n - _last_x >= 6:
		_last_x = _n
		var fn := "%s/x_%05d.png" % [_out, _n]
		root.get_viewport().get_texture().get_image().save_png(fn)
		print("[gx] X t=%.2f tick %d%s" % [t, _n, hit])
	if _n % _every == 0:
		root.get_viewport().get_texture().get_image().save_png("%s/f_%05d.png" % [_out, _n])
		var kinds := {}
		for nd in m.find_children("*", "", true, false):
			if not _seen.has(nd.get_instance_id()):
				_seen[nd.get_instance_id()] = true
				var s: Script = nd.get_script()
				var k := (s.get_global_name() if s and s.get_global_name() != &"" else nd.get_class()) as String
				kinds[k] = int(kinds.get(k, 0)) + 1
		if not kinds.is_empty():
			print("[gx] t=%.2f tick %d new %s" % [t, _n, kinds])


static func _pale(c: Color) -> bool:
	return c.s < 0.3 and c.a > 0.15


static func _desc(s: Dictionary) -> String:
	var c: Color = s["c"]
	return "%s len %d w %.0f col(%.2f,%.2f,%.2f,%.2f) age %.2f/%.2f" % [s["src"], int((s["a"] as Vector2).distance_to(s["b"])), s["w"], c.r, c.g, c.b, c.a, s["t"], s["life"]]


func _segments(m: Node) -> Array:
	var out: Array = []
	var fb := Feedback.instance
	if fb and fb.fx:
		for f in fb.fx.get("_fx"):
			var k: String = f["kind"]
			var c: Color = f.get("color", Color.WHITE)
			if k == "slash":
				_add(out, "FxLayer.slash", f["a"], f["b"], f["w"], c, f["t"], f["dur"])
			elif k == "bolt" or k == "ribbon":
				var p: PackedVector2Array = f["pts"]
				if p.size() > 1:
					_add(out, "FxLayer." + k, p[0], p[-1], f["w"], c, f["t"], f["dur"])
			elif k == "brush":
				var d := Vector2.from_angle(float(f["rot"])) * float(f["len"]) * 0.5
				_add(out, "FxLayer.brush", f["pos"] - d, f["pos"] + d, f["w"], f.get("tint", c), f["t"], f["dur"])
	for dn in m.find_children("*", "VfxDecals", true, false):
		for s in dn.get("_strips"):
			var tx: Texture2D = s["tex"]
			var sd: Resource = s.get("data")
			_add(out, "VfxDecals(%s).strip[%s|%s]" % [dn.get_parent().name, _tex_name(tx), sd.resource_path.get_file() if sd else "-"], s["a"], s["b"], s["w"], Color(1, 1, 1, 1) * float(s.get("bright", 1.0)), s["t"], s["life"])
	for tn in m.find_children("*", "SwingTrail", true, false):
		var o: PackedVector2Array = tn.get("_outer")
		if o.size() > 1 and (tn as CanvasItem).visible:
			var g := (tn as Node2D).global_transform
			_add(out, "SwingTrail(%s)" % tn.get_parent().name, g * o[0], g * o[-1], 30.0, tn.get("color"), 0.0, 0.0)
	for ln in m.find_children("*", "Line2D", true, false):
		var l := ln as Line2D
		if l.visible and l.points.size() > 1:
			_add(out, "Line2D(%s)" % l.get_path(), l.global_transform * l.points[0], l.global_transform * l.points[-1], l.width, l.default_color * l.modulate, 0.0, 0.0)
	return out


static func _tex_name(tx: Texture2D) -> String:
	if tx is AtlasTexture and (tx as AtlasTexture).atlas:
		return "atlas:" + (tx as AtlasTexture).atlas.resource_path.get_file()
	return tx.resource_path.get_file() if tx else "-"


static func _add(out: Array, src: String, a: Vector2, b: Vector2, w: float, c: Color, t: float, life: float) -> void:
	if a.distance_to(b) >= 40.0:
		out.append({"src": src, "a": a, "b": b, "w": w, "c": c, "t": t, "life": life})
