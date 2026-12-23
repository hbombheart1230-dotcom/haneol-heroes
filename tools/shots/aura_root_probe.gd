extends "res://tools/shots/frenzy_turn_movie.gd"
## 광폭 기운이 몸에서 뜨는지 재기 (12-23 사용자 "살짝 뜬다"): 진짜 싸움에서 광폭 뒤 서 있기·걷기·휘두르기마다 PER번,
## 같은 틀을 기운 켬/끔으로 두 번 그려 기운 자리를 얻고, 3D 몸 그림의 알파로 몸 자리를 얻는다 (화면 720 px).
##  gap = 몸 윗윤곽에서 기운까지 위로 빈 px (가운데값, 안 닿으면 80) · side = 옆윤곽에서 옆으로 · front% = 기운 가운데 몸 앞에 그려진 몫
##  rooted% = 기운 가운데 바로 아래(옆 14px, 300px 안)에 몸이 있는 몫 — 낮으면 몸과 상관없는 자리에 서 있는 판 ("살짝 뜬다")
##  foot% = 몸 발치 너비 가운데 기운이 닿은 몫 · lag = 기운이 몸(골반)을 늦게 따라오는 틀 수 (기록을 밀어 가장 잘 맞는 자리)
## 줄: [aura-root] 대장 자세 n gap side front foot | [aura-lag] 대장 틀 수. 낱장 <출력>/root_<자세>_<번>.png

const PER := 5
const NEAR := 80
const DIFF := 0.04

var _got := {"stand": [], "walk": [], "swing": []}
var _hip: PackedFloat32Array = []
var _aur: PackedFloat32Array = []
var _next_at := 0
var _busy := false


func _grab() -> void:
	if _mode != "turn" or (_lit < 0 and _n >= PRE) or _busy:
		return
	_n += 1
	if not is_instance_valid(_boss) or _calm < 0 or _n < _calm + 20:
		if _n > 6000:
			_finish()
		return
	_track()
	var pose := _pose()
	if pose != "" and _n >= _next_at and (_got[pose] as Array).size() < PER:
		_busy = true
		await _measure(pose)
		_next_at = _n + 14
		_busy = false
	if _got.values().all(func(a: Array) -> bool: return a.size() >= PER) or _n > _calm + 3000:
		_finish()


func _pose() -> String:
	if _boss.sprite == null or not _boss.sprite.visible or BossBigBeat.active(_boss):
		return ""
	var st: int = _boss.attack.state if _boss.attack else 0
	if st == EnemyAttack.State.WINDUP or st == EnemyAttack.State.RECOVER:
		return "swing"
	return "walk" if _boss.velocity.length() > 40.0 else "stand"


func _aura_nodes() -> Array:
	var out := []
	for n in _boss.get_tree().get_nodes_in_group(StageHazards.GROUP):
		for c in n.get_children():
			if c is FrenzyAuraFx and (c as FrenzyAuraFx).enemy == _boss:
				out.append(c)
				out.append_array((c as FrenzyAuraFx).parts())
	return out


func _track() -> void:
	for n in _aura_nodes():
		if n is FrenzyAuraFx:
			var f := n as FrenzyAuraFx
			_hip.append(_boss.global_position.x + f._hip_x())
			_aur.append(f.root_x())
			return


func _frame() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _measure(pose: String) -> void:
	paused = true
	var layers := root.find_children("*", "CanvasLayer", true, false).filter(func(n: CanvasLayer) -> bool: return n.visible)
	for n: CanvasLayer in layers:  # HUD·번쩍임이 몸을 덮으면 틈으로 잘못 센다
		n.visible = false
	await process_frame
	var on := await _frame()
	var parts := _aura_nodes()
	var was := parts.map(func(n: CanvasItem) -> bool: return n.visible)
	for n: CanvasItem in parts:
		n.visible = false
	await process_frame
	var off := await _frame()
	for i in parts.size():
		(parts[i] as CanvasItem).visible = was[i]
	for n: CanvasLayer in layers:
		n.visible = true
	var body := _body_mask(on.get_size())
	paused = false
	if body.is_empty():
		return
	var w := on.get_width()
	var h := on.get_height()
	var aura := PackedByteArray()
	aura.resize(w * h)
	var total := 0
	var front := 0
	for y in h:
		for x in w:
			var a := on.get_pixel(x, y)
			var b := off.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > DIFF * 3.0:
				aura[y * w + x] = 1
				total += 1
				front += body[y * w + x]
	var box := _box(body, w, h)
	if box.size.x < 20 or total < 50:
		return
	var ups := []
	var x0 := box.position.x + int(box.size.x * 0.15)
	var x1 := box.end.x - int(box.size.x * 0.15)
	for x in range(x0, x1, 3):
		for y in range(box.position.y, box.end.y):
			if body[y * w + x] == 1:
				if y > 40:  # 화면 위로 나간 몸은 뺀다
					ups.append(_reach(aura, w, h, Vector2i(x, y), Vector2i(0, -1)))
				break
	var sides := []
	for y in range(box.position.y + int(box.size.y * 0.25), box.end.y - int(box.size.y * 0.15), 4):
		for dir in [1, -1]:
			var x: int = box.position.x if dir == 1 else box.end.x - 1
			while x >= box.position.x and x < box.end.x and body[y * w + x] == 0:
				x += dir
			if x > 40 and x < w - 40 and x >= box.position.x and x < box.end.x:
				sides.append(_reach(aura, w, h, Vector2i(x, y), Vector2i(-dir, 0)))
	var foot := 0
	var fn := 0
	for x in range(x0, x1, 3):
		fn += 1
		for y in range(maxi(box.end.y - 14, 0), mini(box.end.y + 14, h)):
			if aura[y * w + x] == 1:
				foot += 1
				break
	(_got[pose] as Array).append([_mid(ups), _mid(sides), 100.0 * front / total, 100.0 * foot / maxi(fn, 1), _rooted(aura, body, w, h)])
	var pad := 60
	var r := Rect2i(box.position - Vector2i(pad, pad * 3), box.size + Vector2i(pad * 2, pad * 4)).intersection(Rect2i(0, 0, w, h))
	on.get_region(r).save_png("%s/root_%s_%d.png" % [_out, pose, _got[pose].size()])


func _rooted(aura: PackedByteArray, body: PackedByteArray, w: int, h: int) -> float:
	var low := PackedInt32Array()  # 기둥마다 아래에서 올라가며 본 가장 가까운 몸 y (옆 14px까지)
	low.resize(w)
	low.fill(1 << 20)
	var yes := 0
	var all := 0
	for y in range(h - 1, -1, -1):
		for x in range(0, w, 2):
			if body[y * w + x] == 1:
				for k in range(maxi(x - 14, 0), mini(x + 15, w)):
					low[k] = y
		for x in range(0, w, 2):
			if aura[y * w + x] == 1 and body[y * w + x] == 0:
				all += 1
				yes += int(low[x] - y < 300)
	return 100.0 * yes / maxi(all, 1)


## 빈 px (NEAR 넘으면 NEAR).
func _reach(aura: PackedByteArray, w: int, h: int, at: Vector2i, dir: Vector2i) -> int:
	for k in range(1, NEAR):
		var p := at + dir * k
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			return NEAR
		if aura[p.y * w + p.x] == 1:
			return k - 1
	return NEAR


func _box(m: PackedByteArray, w: int, h: int) -> Rect2i:
	var a := Vector2i(w, h)
	var b := Vector2i(-1, -1)
	for y in h:
		for x in w:
			if m[y * w + x] == 1:
				a = Vector2i(mini(a.x, x), mini(a.y, y))
				b = Vector2i(maxi(b.x, x + 1), maxi(b.y, y + 1))
	return Rect2i(a, b - a) if b.x >= 0 else Rect2i()


## 화면에서 몸이 덮는 자리 (3D 화면 알파).
func _body_mask(size: Vector2i) -> PackedByteArray:
	var sp := _boss.sprite
	var tex := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame) if sp.sprite_frames else null
	if tex == null:
		return PackedByteArray()
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	var inv := (root.get_canvas_transform() * sp.global_transform).affine_inverse()
	var half := Vector2(img.get_size()) * 0.5
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var l := inv * Vector2(x + 0.5, y + 0.5) - sp.offset
			if sp.flip_h:
				l.x = -l.x
			var p := Vector2i(l + half)
			if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height() and img.get_pixelv(p).a > 0.5:
				out[y * size.x + x] = 1
	return out


func _mid(a: Array) -> float:
	if a.is_empty():
		return NEAR
	a.sort()
	return a[a.size() / 2]


func _lag() -> int:
	var best := 0
	var err := INF
	for k in 25:
		var s := 0.0
		var n := 0
		for i in range(k, _aur.size()):
			s += absf(_aur[i] - _hip[i - k])
			n += 1
		if n > 60 and s / n < err:
			err = s / n
			best = k
	return best


func _finish() -> void:
	var who: StringName = _boss.data.id if is_instance_valid(_boss) else &"-"
	for pose: String in _got:
		var a: Array = _got[pose]
		var m := [0.0, 0.0, 0.0, 0.0, 0.0]
		for k in 5:
			m[k] = _mid(a.map(func(r: Array) -> float: return r[k]))
		print("[aura-root] %s %s n %d gap %.0f side %.0f front %.0f%% foot %.0f%% rooted %.0f%%" % [who, pose, a.size(), m[0], m[1], m[2], m[3], m[4]])
	print("[aura-lag] %s %d" % [who, _lag()])
	_mode = "done"
	BossSim.reset_globals()
	quit()
