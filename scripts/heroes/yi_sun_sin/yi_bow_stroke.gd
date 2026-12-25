class_name YiBowStroke
extends Node2D
## 휜 칼 획 (울돌목 넓게, 32): 벌어진 부채를 따라 앞으로 휜 붓 획 하나. 굵기·그어짐·마름은 순신 칼 띠 값(SwingStripData) 그대로이고
## 길만 휜다. 곧은 띠(VfxDecals.swing)는 부채가 반 바퀴에 가까우면 몸을 가로지른다. 그물 하나 = 그리기 한 번. 그림만, 판정 없음.
## bow 0이면 곧은 줄과 같은 길, 1이면 양 끝이 몸 옆까지 내려온 초승달 (등 뒤로는 안 간다).

const SEGS := 28

var tex: Texture2D
var sw: SwingStripData
var width := 60.0
var dir := Vector2.RIGHT
var side := 1.0  ## 긋는 쪽 (번갈아 왼쪽부터 · 오른쪽부터)
var reach := 260.0
var bow := 0.0
var tilt := 0.0
var _t := 0.0
var _seed := 0


## 이 부채 각이면 얼마나 휘나 (0 = 0장의 곧은 줄, 1 = 180도).
static func bow_of(cone_deg: float, straight_deg: float) -> float:
	return clampf((cone_deg - straight_deg) / maxf(180.0 - straight_deg, 1.0), 0.0, 1.0)


static func spawn(ctx: SkillContext, p_tex: Texture2D, p_sw: SwingStripData, center: Vector2, p_dir: Vector2, p_side: float,
		p_reach: float, p_bow: float, w: float, p_tilt: float = 0.0) -> YiBowStroke:
	if p_tex == null or p_sw == null or ctx == null or ctx.world == null or not ctx.world.is_inside_tree():
		return null
	var decals := Feedback.instance.decals if Feedback.instance else null
	if decals == null or not is_instance_valid(decals) or not decals.is_inside_tree():  # 붓 재질이 없으면 안 그린다 (곧은 띠와 같게)
		return null
	var n := YiBowStroke.new()
	n.tex = p_tex
	n.sw = p_sw
	n.dir = p_dir.normalized()
	n.side = signf(p_side) if p_side != 0.0 else 1.0
	n.reach = p_reach
	n.bow = p_bow
	n.width = w
	n.tilt = p_tilt
	n._seed = int(absf(center.x) * 7.0 + absf(center.y) * 13.0) + int(n.side) * 5 + roundi(rad_to_deg(p_tilt)) * 3  # 벰마다 다르게 마른다
	n.material = decals.material  # 곧은 칼 띠와 같은 층·같은 붓 재질
	n.z_as_relative = decals.z_as_relative
	n.z_index = decals.z_index
	decals.get_parent().add_child(n)
	decals.get_parent().move_child(n, decals.get_index() + 1)
	n.global_position = center
	return n


## 길 위 p(0 = 긋기 시작 → 1 = 끝)의 자리 (몸 기준). 양 끝은 부채 끝, 가운데가 앞으로 나간다. 긋는 쪽은 곧은 칼자국·날림(blow_side)과 같다.
## 기운 획(한 번 더)은 뒤로 처지는 끝만큼 통째로 앞으로 민다 (등 뒤로 안 감).
func point(p: float) -> Vector2:
	var u := (p * 2.0 - 1.0) * side
	var ends := reach * cos(deg_to_rad(70.0 + 20.0 * bow))  # 곧은 줄이 지나던 앞 거리 → 몸 옆
	var mid := lerpf(ends, reach * 0.78, minf(bow * 1.6, 1.0))
	var half := reach * lerpf(1.27, 1.0, bow)
	var across := half * sin(u * PI * 0.5 * maxf(bow, 0.01)) / sin(PI * 0.5 * maxf(bow, 0.01))
	var back := maxf(half * sin(absf(tilt)) - ends * cos(tilt), 0.0)
	return (dir * lerpf(mid, ends, u * u) - dir.orthogonal() * across).rotated(tilt) + dir * back


func _process(delta: float) -> void:
	_t += delta
	if _t >= sw.life():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := sw.shown(_t)
	if k <= 0.001 or tex == null:
		return
	var w := width * sw.volume(_t) * sw.width_k
	var br := sw.ink(_t) * sw.bright_k
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var u := float(i) / SEGS
		var p := u * k
		var alpha := sw.slice_alpha(_t, u, _seed + i / 2)
		var half := w * sw.profile(p) * lerpf(0.45, 1.0, alpha) * sw.head_cap(u) * 0.5
		var n := (point(p + 0.01) - point(p - 0.01)).normalized().orthogonal() * half
		var at := point(p)
		pts.append(at + n)
		pts.append(at - n)
		uvs.append(Vector2(1.0 - k + p, 0.0))
		uvs.append(Vector2(1.0 - k + p, 1.0))
		var c := Color(br, 0.0, 0.0, alpha)
		cols.append(c)
		cols.append(c)
		if i > 0:
			var j := i * 2
			idx.append_array([j - 2, j - 1, j, j - 1, j + 1, j])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
