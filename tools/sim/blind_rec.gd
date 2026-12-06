class_name BlindRec
extends RefCounted
## 졸병 '모르게 맞기' 장면 (probe/blind-hits): 자동 조작 판을 그리며 화면을 계속 들고 있다가, 고른 까닭으로 맞으면 앞 BEFORE초·뒤 AFTER초를
## <out>/clip_<n>_<까닭>_<적>/f_###.png + times.txt 로 쓴다 (capture.yml이 mp4·gif로). 사용: capture.yml script=game_autopilot,
## args = {OUT}, hh_env HH_AP_REC=offscreen-hidden-contact (까닭 '-'로), HH_AP_REC_MAX=8, HH_AP_SPEED=1.

const BEFORE := 1.5
const AFTER := 0.5
const W := 360

static var REASONS: PackedStringArray = OS.get_environment("HH_AP_REC").split("-", false)
static var ON: bool = not REASONS.is_empty()

var out := ""
var max_clips := int(OS.get_environment("HH_AP_REC_MAX")) if OS.get_environment("HH_AP_REC_MAX") != "" else 8
var _ring: Array = []  # [시각, Image]
var _pend: Array = []  # [끝 시각, 이름, 줄]
var _n := 0
var _tree: SceneTree
var _tally: VsTally


func start(tree: SceneTree, tally: VsTally, p_out: String) -> void:
	_tree = tree
	_tally = tally
	out = p_out
	tally.blind.on_line = _on_line
	if not RenderingServer.frame_post_draw.is_connected(_grab):
		RenderingServer.frame_post_draw.connect(_grab)


func stop() -> void:
	if RenderingServer.frame_post_draw.is_connected(_grab):
		RenderingServer.frame_post_draw.disconnect(_grab)
	_ring.clear()
	_pend.clear()


func _on_line(reason: String, rank: String, line: String, now: float) -> void:
	if _n + _pend.size() >= max_clips or rank == "boss" or not REASONS.has(reason):
		return
	for q in _pend:
		if now - (float(q[0]) - AFTER) < BEFORE:  # 같은 장면이면 하나만
			return
	var id := line.split(" ")[4] if line.split(" ").size() > 4 else "-"
	_pend.append([now + AFTER, "clip_%02d_%s_%s" % [_n + _pend.size(), reason, id], line])


func _grab() -> void:
	if _tree == null or _tree.root == null:
		return
	var now := _tally.now
	var img := _tree.root.get_texture().get_image()
	if img == null:
		return
	img.resize(W, roundi(W * float(img.get_height()) / float(img.get_width())), Image.INTERPOLATE_BILINEAR)
	_ring.append([now, img])
	while _ring.size() > 2 and float(_ring[0][0]) < now - BEFORE - AFTER - 0.2:
		_ring.pop_front()
	var i := _pend.size() - 1
	while i >= 0:
		if now >= float(_pend[i][0]):
			_write(_pend[i])
			_pend.remove_at(i)
		i -= 1


func _write(q: Array) -> void:
	var end := float(q[0])
	var dir := "%s/%s" % [out, q[1]]
	DirAccess.make_dir_recursive_absolute(dir)
	var lines := PackedStringArray()
	var k := 0
	var t0 := -1.0
	for fr in _ring:
		var t := float(fr[0])
		if t < end - AFTER - BEFORE or t > end:
			continue
		if t0 < 0.0:
			t0 = t
		(fr[1] as Image).save_png("%s/f_%03d.png" % [dir, k])
		lines.append("%d" % roundi((t - t0) * 1000.0))
		k += 1
	FileAccess.open(dir + "/times.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	FileAccess.open(dir + "/hit.txt", FileAccess.WRITE).store_string(str(q[2]) + "\n")
	_n += 1
	print("[vs-blind-clip] %s frames %d | %s" % [q[1], k, q[2]])
