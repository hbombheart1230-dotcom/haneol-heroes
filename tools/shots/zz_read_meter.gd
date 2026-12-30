extends RefCounted
## 38 점검용 (버릴 가지): 같은 틀을 [그림 켬 · 그림 끔 · 막 걷고 켬 · 막 걷고 끔]으로 다시 그려 날것으로 남긴다. 판에는 손대지 않는다 (RenderingServer에서만 감춤).
## 남김: <이름>_A·B(·C·D).mp4, <이름>.jsonl (틀마다 예고 모양·상태), <이름>_w/k_<틀>.png (흰·검은 바탕에 그림만 = 불투명도)

const BEFORE := 0.22
const AFTER := 0.7
const SKIP_NEW := ["BossMark", "LogRollMark", "PilsalRangeView", "PilsalTell", "BossMoveName", "EnemyNameTag", "HurtCue", "SpawnWarning", "BossStaging", "PathWallTell", "RangedTelegraphLayer", "TelegraphTop", "PilsalWhy", "PilsalResult"]

## 한 번 만들어 두고 다시 쓰는 공격 그림: 장면이 시작될 때 이미 있어도 공격 그림이다 (12-31: 빼고 세서 둘째부터 "그림 없음"이 됐다).
const REUSED := ["BossHitFx", "GroundHitFx", "BladeTrailFx", "ShotTrailLayer"]
static var _ever := {}  # 한 번이라도 공격 그림으로 잡힌 노드 (장면을 넘어)

var tree: SceneTree
var main: Node
var e: Enemy
var p: Player
var out := ""
var id := ""
var n := 0  # 지난 틀 (안 남긴 것도 셈)
var kept := 0
var _base := {}
var _files := {}
var _rows := PackedStringArray()
var _strikes := 0
var _since := 99.0
var _stills := 0
var _cue: CanvasItem
var classes := {}
var spent := 0
var _bones := PackedVector3Array()
var _frame := ""
var _mv: Array = []  # 요즘 몸 움직임 (틀마다 뼈 평균 이동 / 키, 2D는 칸이 바뀌면 1)


func _init(p_tree: SceneTree, p_main: Node, p_e: Enemy, p_p: Player, p_out: String) -> void:
	tree = p_tree
	main = p_main
	e = p_e
	p = p_p
	out = p_out
	FxLayer.numbers_hidden = true


func begin(p_id: String) -> void:
	id = p_id
	n = 0
	kept = 0
	_base.clear()
	var again := {}
	for x in _items(main):
		if REUSED.has(kind(x)):
			continue
		_base[x.get_instance_id()] = true
		if _ever.has(x.get_instance_id()):
			var key := "%s%s<%s" % [kind(x), "" if (x as CanvasItem).is_visible_in_tree() else "(숨음)", kind(x.get_parent())]
			again[key] = int(again.get(key, 0)) + 1
	print("[again] ", p_id, " ", again)
	_rows.clear()
	_files.clear()
	_strikes = e.attack.strikes if e and e.attack else 0
	_since = 99.0
	_stills = 0
	_cue = null
	for c in main.find_children("*", "", true, false):
		if c is HurtCue:
			_cue = c
	FxLayer.numbers_hidden = true
	StrikeLeadData.data().every = OS.get_environment("HH_READ_EVERY") == "1"
	RenderingServer.render_loop_enabled = false


func _items(from: Node) -> Array:
	var list := []
	var todo: Array = [from]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if x is CanvasItem:
			list.append(x)
		todo.append_array(x.get_children(true))
	return list


static func kind(x: Object) -> String:
	var s := x.get_script() as Script
	while s:
		if s.get_global_name() != &"":
			return String(s.get_global_name())
		s = s.get_base_script()
	return x.get_class()


## 공격 그림의 뿌리들: 효과 층 전체 + 시작한 뒤 새로 생긴 것 (예고·글·막·영웅·새 몸은 뺌) + 칼 자취.
func _art() -> Array:
	var got: Array = []
	var todo: Array = [main]
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if x is CanvasLayer or x is Player or x is Control:
			continue
		var k := kind(x)
		if x is FxLayer:
			got.append(x)
			continue
		if x is EnemyBladeTrail:  # 그림이 아닌 묶음: 속의 그림들
			for c in _items(x):
				got.append(c)
			continue
		if x is CanvasItem and not _base.has(x.get_instance_id()):
			if x is Enemy or SKIP_NEW.has(k) or k.contains("Tell") or k.contains("Telegraph") or k.contains("Name"):
				classes["뺌 " + k] = true
				continue
			got.append(x)
			_ever[x.get_instance_id()] = k
			classes[k] = true
			continue
		todo.append_array(x.get_children(true))
	return got


func _hide(list: Array, on: bool) -> void:
	for x in list:
		if is_instance_valid(x) and x is CanvasItem:
			RenderingServer.canvas_item_set_visible(x.get_canvas_item(), x.visible and not on)


func _draw_now() -> Image:
	RenderingServer.force_draw(false, 0.0)
	var i := tree.root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i


func _move() -> float:
	var rig := EnemySprite3D.rig_of(e)
	var sk: Skeleton3D = null
	if rig:
		for x in rig.find_children("*", "Skeleton3D", true, false):
			sk = x
			break
	if sk == null:
		var key := ""
		for x in e.find_children("*", "AnimatedSprite2D", true, false):
			key += "%s/%d" % [(x as AnimatedSprite2D).animation, (x as AnimatedSprite2D).frame]
		var ch := key != _frame
		_frame = key
		return 1.0 if ch else 0.0
	var now := PackedVector3Array()
	var lo := INF
	var hi := -INF
	for i in sk.get_bone_count():
		var o := sk.get_bone_global_pose(i).origin
		now.append(o)
		lo = minf(lo, o.y)
		hi = maxf(hi, o.y)
	var sum := 0.0
	if _bones.size() == now.size():
		for i in now.size():
			sum += now[i].distance_to(_bones[i])
	_bones = now
	return snappedf(sum / maxi(now.size(), 1) / maxf(hi - lo, 0.001) * 1000.0, 0.01)


func _put(k: String, i: Image) -> void:
	if not _files.has(k):
		_files[k] = FileAccess.open("%s/%s_%s.raw" % [out, id, k], FileAccess.WRITE)
	(_files[k] as FileAccess).store_buffer(i.get_data())


func _views(on: bool) -> void:
	for v in tree.root.find_children("*", "SubViewport", true, false):
		RenderingServer.viewport_set_update_mode((v as SubViewport).get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_DISABLED if on else ((v as SubViewport).render_target_update_mode as RenderingServer.ViewportUpdateMode))


## 틀 하나. force = 공격 상태와 상관없이 남긴다.
func shoot(force := false) -> void:
	var t0 := Time.get_ticks_msec()
	_shoot(force)
	spent += Time.get_ticks_msec() - t0


func _shoot(force: bool) -> void:
	n += 1
	if OS.get_environment("HH_READ_MISS") == "1":
		p.grant_invulnerability(0.5)
	var a := e.attack if is_instance_valid(e) else null
	if a == null:
		return
	_since += 1.0 / 60.0
	_mv.append(_move())
	if _mv.size() > 45:
		_mv.pop_front()
	var hit := a.strikes != _strikes
	if hit:
		_strikes = a.strikes
		_since = 0.0
		_stills = 3
	var near := a.state == EnemyAttack.State.WINDUP and a.strike_left() < BEFORE
	if not (force or near or _since < AFTER):
		return
	if _since > 0.25 and not near and n % 3 != 0:  # 마르는 뒤쪽은 셋에 하나
		return
	var art := _art()
	var row := _row(a, hit)
	row["f"] = kept
	if hit:
		row["mv"] = _mv.duplicate()
		row["live"] = EnemySprite3D.rig_of(e) != null
	var veil := is_instance_valid(_cue) and _cue.visible and _cue.self_modulate.a > 0.01
	row["veil"] = snappedf(_cue.self_modulate.a, 0.001) if veil else 0.0
	row["miss"] = OS.get_environment("HH_READ_MISS") == "1"
	row["every"] = StrikeLeadData.data().every
	var names := {}
	for x in art:
		if x is FxLayer:
			for c in x.get_children():
				if c is CanvasItem and c.visible:
					names[kind(c)] = int(names.get(kind(c), 0)) + 1
		else:
			names[kind(x)] = int(names.get(kind(x), 0)) + 1
	row["art"] = names
	_put("A", _draw_now())
	_views(true)
	if veil or hit:
		RenderingServer.force_draw(false, 0.0)
		row["dcA"] = _calls()
	_hide(art, true)
	_put("B", _draw_now())
	row["dcB"] = _calls()
	if veil:
		_hide(art, false)
		var up := _lift(art, true)
		_put("E", _draw_now())
		row["dcE"] = _calls()
		row["up"] = up
		_lift(art, false)
		_hide(art, true)
		RenderingServer.canvas_item_set_visible(_cue.get_canvas_item(), false)
		_put("D", _draw_now())
		_hide(art, false)
		_put("C", _draw_now())
		RenderingServer.canvas_item_set_visible(_cue.get_canvas_item(), true)
	else:
		_hide(art, false)
	if _stills > 0:
		_stills -= 1
		row["still"] = true
		_alone(art, kept)
	_views(false)
	_rows.append(JSON.stringify(row))
	kept += 1


func _calls() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


## 고침 ㉠ 흉내: 몸 위에 그리는 공격 그림(층 1~15)만 막(16) 바로 위로. 몸 아래 바닥 그림은 그대로 둔다.
func _lift(art: Array, on: bool) -> int:
	var k := 0
	for x in art:
		var list: Array = x.get_children() if x is FxLayer else [x]
		for c in list:
			if not (c is CanvasItem) or not (c as CanvasItem).visible:
				continue
			var z: int = c.z_index + (x.z_index if x is FxLayer and c.z_as_relative else 0)
			if z < 1 or z > 15:
				continue
			k += 1
			RenderingServer.canvas_item_set_z_as_relative_to_parent(c.get_canvas_item(), false if on else c.z_as_relative)
			RenderingServer.canvas_item_set_z_index(c.get_canvas_item(), 17 if on else c.z_index)
	return k


## 그림만 흰·검은 바탕에: 불투명도 = 1 - (흰 - 검)/255.
func _alone(art: Array, f: int) -> void:
	var hid: Array = []
	var keep := {}
	for x: Node in art:
		var q := x.get_parent()
		while q:
			keep[q.get_instance_id()] = true
			q = q.get_parent()
	var todo: Array = tree.root.get_children()
	while not todo.is_empty():
		var x: Node = todo.pop_back()
		if art.has(x):
			continue
		if x is CanvasItem and (not keep.has(x.get_instance_id()) or x is Enemy):
			hid.append(x)
			continue
		if x is Viewport:
			continue
		todo.append_array(x.get_children(true))
	_hide(hid, true)
	var was := RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(Color.WHITE)
	_draw_now().save_png("%s/%s_w_%04d.png" % [out, id, f])
	RenderingServer.set_default_clear_color(Color.BLACK)
	_draw_now().save_png("%s/%s_k_%04d.png" % [out, id, f])
	RenderingServer.set_default_clear_color(was)
	_hide(hid, false)


static func v2(v: Vector2) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]


func _row(a: EnemyAttack, hit: bool) -> Dictionary:
	var d := a.data
	var t := e.get_global_transform_with_canvas() * e.get_global_transform().affine_inverse()
	var fb := Feedback.instance
	var dec := EnemyAttackFx.floor_layer()
	var r := {"n": n, "hit": hit, "st": a.state, "sl": snappedf(a.strike_left(), 0.001), "ser": a.windup_serial, "strikes": a.strikes,
		"name": d.move_name if d.move_name != "" else (d.draw_name if d.draw_name != "" else d.resource_name), "path": d.resource_path.get_file(), "kind": d.kind,
		"r": d.radius, "len": d.length, "w": d.width, "ang": d.angle_degrees, "inner": d.ring_inner, "back": d.back_px(), "tilt": d.band_tilt_deg, "leap": d.leap != null, "delay": 0.0, "wind": a._windup_total,
		"aim": v2(a.aim_dir), "org": v2(a.aim_origin), "tgt": v2(a.target_point), "e": v2(e.global_position), "er": e.body_radius * e.size_mult, "p": v2(p.global_position),
		"xf": [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y], "tr": snappedf(fb.trauma, 0.001) if fb else 0.0, "ts": Engine.time_scale,
		"hurt": p.health.max - p.health.current,
		"cnt": [dec._items.size(), dec._strips.size(), dec.pieces._sets.size(), dec.ground._items.size()] if dec else []}
	if d.kind == EnemyAttackData.Kind.THRUST and d.band_tilt_deg != 0.0 or d.swept():
		r["strips"] = d.strips(a.aim_origin, a.aim_dir).map(func(x: Array) -> Array: return [v2(x[0]), v2(x[1]), x[2]])
	var marks := []
	for c in e.get_parent().get_children():
		if c is BossMark and not c.is_queued_for_deletion():
			var m := c as BossMark
			marks.append([v2(m.global_position), v2(m.dir), m.data.shape, m.data.radius, m.length if m.length > 0.0 else m.data.band_length, m.data.band_width, m.struck, snappedf(m._fire_left, 0.001)])
	if not marks.is_empty():
		r["marks"] = marks
	if e.has_meta(PilsalRange.CENTER) and e.has_meta(PilsalRange.DIR):
		r["pil"] = [PilsalRange.kind_of(e), v2(e.get_meta(PilsalRange.CENTER)), v2(e.get_meta(PilsalRange.DIR)), PilsalRange.exit_of(e), PilsalRange.size_of(e), PilsalRange.active(e)]
	return r


func end(tag: String) -> void:
	var f := FileAccess.open("%s/%s.jsonl" % [out, id], FileAccess.WRITE)
	f.store_string(JSON.stringify({"tag": tag, "id": id, "boss": String(e.data.id) if is_instance_valid(e) else ""}) + "\n" + "\n".join(_rows))
	f.close()
	var size := tree.root.get_texture().get_size()
	for k: String in _files:
		(_files[k] as FileAccess).close()
		var raw := "%s/%s_%s.raw" % [out, id, k]
		var rc := OS.execute("ffmpeg", ["-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % [size.x, size.y], "-r", "60", "-i", raw, "-c:v", "libx264", "-preset", "veryfast", "-crf", "11", "-pix_fmt", "yuv420p", raw.replace(".raw", ".mp4")])
		DirAccess.remove_absolute(raw)
		if rc != 0:
			print("[read] ffmpeg 실패 %s %s" % [id, k])
	_files.clear()
	print("[read] %s|%s|틀 %d|그리기 %.0f초|판 %.0f초" % [id, tag, kept, spent / 1000.0, Time.get_ticks_msec() / 1000.0])


## 영웅 기술: 틀마다 켬·끔.
func shoot_hero() -> void:
	n += 1
	if n % 2 == 1 and n > 40:
		return
	var art := _art()
	for x in _items(p):
		if not _base.has(x.get_instance_id()):
			art.append(x)
	var t := p.get_global_transform_with_canvas() * p.get_global_transform().affine_inverse()
	_put("A", _draw_now())
	_views(true)
	_hide(art, true)
	_put("B", _draw_now())
	_hide(art, false)
	_views(false)
	_rows.append(JSON.stringify({"f": kept, "n": n, "p": v2(p.global_position), "xf": [t.x.x, t.x.y, t.y.x, t.y.y, t.origin.x, t.origin.y]}))
	kept += 1


static func count_here(out: String, hero := false) -> void:
	var o := []
	var rc := OS.execute("python3", ["-m", "pip", "install", "-q", "--break-system-packages", "numpy", "opencv-python-headless"], o, true)
	print("[read] pip rc=%d %s" % [rc, "\n".join(o).right(300)])
	o = []
	DirAccess.make_dir_recursive_absolute(out + "/pic")
	rc = OS.execute("python3", [ProjectSettings.globalize_path("res://tools/shots/zz_anh2.py" if hero else "res://tools/shots/zz_an.py")] + ([out + "/j.json", out, out + "/pic"] if hero else [out, out + "/j.json", out + "/pic"]), o, true)
	print("[read] an rc=%d\n%s" % [rc, "\n".join(o).right(60000)])
	if rc == 0:
		OS.execute("find", [out, "(", "-name", "*.mp4", "-o", "-name", "*.png", ")", "-delete"])
