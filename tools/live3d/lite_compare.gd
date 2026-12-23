extends SceneTree
## 세모를 줄인 3D 몸과 원래 몸을 게임과 같은 리그로, 모든 동작에서 나란히 (12-23 독립 확인). 원래 몸: res://assets/live3d_full/<모델>.scn
## (시험 가지에만 놓는다: git show 73c462b1:assets/live3d/<모델>/model.scn. 그림도 바뀐 몸은 <모델>.png와 그것을 쓰는 재질 <모델>.tres도)
## -- <out> <몇째 조각> <조각 수> [모델+모델…] . 줄: CMP <모델> 세모 전 후 worst avg (동작). 판: 위 원래·아래 줄인 것, 가장 다른 다섯 자세 + 서기
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
## 눈에 띄는 점: 색·투명도 어느 하나가 이만큼 넘게 다름 (0~1).
const SEEN := 0.14


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var tool := Maker.new(root)
	var users := {}
	for f in DirAccess.get_files_at("res://data/live3d"):
		var id := f.trim_suffix(".tres")
		var d := load("res://data/live3d/" + f) as Live3DHeroData
		if d == null:
			continue
		var ed := load("res://data/enemies/%s.tres" % id) as EnemyData if ResourceLoader.exists("res://data/enemies/%s.tres" % id) else null
		var l := EnemySprite3D.live_data(ed) if ed else null
		d = l if l else d
		if not users.has(d.model_path) or res(d) > res(users[d.model_path]):
			users[d.model_path] = d
	var i := -1
	for p: String in users:
		var n := p.get_base_dir().get_file()
		var full := "res://assets/live3d_full/%s.scn" % n
		if a.size() > 3 and not n in a[3].split("+"):
			continue
		if not ResourceLoader.exists(full):
			continue
		i += 1
		if i % int(a[2]) != int(a[1]):
			continue
		var d: Live3DHeroData = users[p]
		var poses: Array = tool.poses(d)
		var m0: Node3D = (load(full) as PackedScene).instantiate()
		var m1: Node3D = (load(p) as PackedScene).instantiate()
		var skin := full.get_basename() + ".tres"  # 그림을 다시 구운 몸: 원래 그림은 여기에
		if ResourceLoader.exists(skin):
			for mi: MeshInstance3D in m0.find_children("*", "MeshInstance3D", true, false):
				mi.set_surface_override_material(0, load(skin))
		var c0 := count(m0)
		var c1 := count(m1)
		var s0: Array = await tool.shots(d, m0, poses)
		var s1: Array = await tool.shots(d, m1, poses)
		var rows: Array = []
		for k in poses.size():
			rows.append([differ(s0[k], s1[k]), k])
		var sum: float = rows.reduce(func(s: float, r: Array) -> float: return s + r[0], 0.0)
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		print("CMP %s tris %d %d verts %d %d worst %.4f avg %.4f pose %s" % [n, c0.x, c1.x, c0.y, c1.y, rows[0][0], sum / rows.size(), poses[rows[0][1]]])
		var pick: Array = [0] + rows.slice(0, 5).map(func(r: Array) -> int: return r[1])
		sheet(pick.map(func(k: int) -> Image: return s0[k]), pick.map(func(k: int) -> Image: return s1[k])).save_png("%s/%s.png" % [a[0], n])
	quit()


static func res(d: Live3DHeroData) -> float:
	return d.frame * d.render_scale / d.ortho_size


static func count(model: Node) -> Vector2i:
	var out := Vector2i.ZERO
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh
		for s in (m.get_surface_count() if m else 0):
			var arr := m.surface_get_arrays(s)
			var v := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			out += Vector2i((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] else v) / 3, v)
	return out


## 몸이 있는 점 가운데 눈에 띄게 달라진 몫.
static func differ(a: Image, b: Image) -> float:
	var box := a.get_used_rect().merge(b.get_used_rect())
	var x := a.get_region(box).get_data()
	var y := b.get_region(box).get_data()
	var body := 0
	var bad := 0
	for i in range(0, x.size(), 4):
		var aa := x[i + 3]
		var ba := y[i + 3]
		if aa < 8 and ba < 8:
			continue
		body += 1
		var m := absi(aa - ba)
		if m < SEEN * 255:
			for c in 3:
				m = maxi(m, absi(x[i + c] * aa / 255 - y[i + c] * ba / 255))
		if m > SEEN * 255:
			bad += 1
	return float(bad) / maxi(body, 1)


## 위 원본, 아래 줄인 것: 자세마다 한 칸 (몸 있는 데만 잘라).
static func sheet(a: Array, b: Array) -> Image:
	var box := Rect2i()
	for img in a:
		var u: Rect2i = img.get_used_rect()
		box = u if box.size == Vector2i.ZERO else box.merge(u)
	var n := mini(a.size(), 8)
	var out := Image.create(box.size.x * n, box.size.y * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0.55, 0.52, 0.46))
	for i in n:
		var at := i * a.size() / n
		out.blend_rect(a[at], box, Vector2i(i * box.size.x, 0))
		out.blend_rect(b[at], box, Vector2i(i * box.size.x, box.size.y))
	return out


## 같은 자세를 게임 리그로 찍는 손 (다른 도구도 쓴다).
class Maker:
	var _at: Node

	func _init(at: Node) -> void:
		_at = at

	## 볼 자세: 서기, 달리기, 휘두름마다 셋(치켜듦·맞닿음·끝), 맞음, 쓰러짐 셋. [동작, 시각 비율, 보는 쪽]
	func poses(d: Live3DHeroData) -> Array:
		var out: Array = [["idle", 0.2, 0.0], ["idle", 0.7, 1.6]]
		var yaw := 0.5
		for c in d.clips:
			var k := String(c["key"])
			if k == "idle":
				continue
			var parts := [0.25, 0.55, 0.85] if "attack" in k or "death" in k or "dead" in k else [0.4]
			for t in parts:
				out.append([k, t, yaw])
				yaw += 1.3
		return out


	func shots(d: Live3DHeroData, model: Node3D, poses: Array) -> Array:
		var r := Rig.new()
		_at.add_child(r)
		r.setup(d, {}, model)
		r.widen(d.wide_view)
		r.process_mode = Node.PROCESS_MODE_ALWAYS
		var out: Array = []
		for p in poses:
			var lib_len := _length(r, p[0])
			r._yaw = p[2]
			r._place()
			r.play_body(p[0], true, p[1] * lib_len, 0.0)
			for i in 3:
				await RenderingServer.frame_post_draw
			var img: Image = r.viewport.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			out.append(img)
		r.free()
		return out


	func _length(r: Node, key: String) -> float:
		var ap: AnimationMixer = r.tree
		for n in ap.get_animation_list():
			if String(n).get_file() == key or String(n) == key:
				return ap.get_animation(n).length
		return 1.0
