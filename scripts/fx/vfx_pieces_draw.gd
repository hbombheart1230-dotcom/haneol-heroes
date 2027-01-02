class_name VfxPiecesDraw
extends RefCounted
## VfxPieces 조각 묶음 그리기 (VfxPieces._draw 안에서 부른다, 같은 캔버스 v): 부채꼴 조각 (가운데에서 펼친 삼각형),
## 띠 두께 고정 조각 (BandFan), 두루마리 펼침. 그리기 버퍼를 이 객체가 한 번 만들어 채워 쓴다 (그릴 때 새 배열 없음).
## vfx_pieces.gd에서 나눔 (400줄, 동작 같음). 바늘·빛·베인 자국·모이는 기운은 VfxPieces에.

const WIDE_PUSH := 0.12  ## 넓게 몫이 튀어 나가는 초 (wide_push)

var _pts := PackedVector2Array()
## 조각을 가운데에서 펼친 부채꼴 삼각형으로 그리는 순서 (0, j+1, j+2). draw_polygon은 제멋대로 삼각형을 나눠서
## 양 끝의 투명한 꼭짓점이 안쪽 띠까지 번져, 고리 모양 그림(가운데가 빈 용)이 통째로 갉혔다.
var _fan := PackedInt32Array()
## 띠 두께 고정 판 (BandFan): 바깥 테 + 안쪽 테 점, 그 삼각형 차례.
var _band := PackedInt32Array()
var _open := PackedInt32Array()  # 가운데를 비운 띠 (SkillVfxData.band_open)
var _bpts := PackedVector2Array()
var _buvs := PackedVector2Array()
var _bcols := PackedColorArray()
var _none_i := PackedInt32Array()
var _none_f := PackedFloat32Array()
var _uvs := PackedVector2Array()
var _cols := PackedColorArray()
## 두루마리 띠 하나 (네모 4점) 버퍼.
var _qpts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _quvs := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _qcols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])


## arc_steps: SkillStageFeel.piece_arc_steps (조각 하나 바깥 호의 점 수).
func _init(arc_steps: int) -> void:
	var n := maxi(arc_steps, 1) + 2
	_pts.resize(n)
	for j in n - 2:
		_fan.append(0)
		_fan.append(j + 1)
		_fan.append(j + 2)
	_uvs.resize(n)
	_cols.resize(n)
	_band = BandFan.indices(n - 1)
	_open = BandFan.indices(n - 1, true)
	_bpts.resize(2 * n - 1)
	_buvs.resize(2 * n - 1)
	_bcols.resize(2 * n - 1)


## 넓게로 더 튀는 px: 깨지는 한 방 전에는 0, 그 순간부터 WIDE_PUSH초에 확 튀어 나가 멎는다.
static func wide_push(d: SkillVfxData, far: float, t: float) -> float:
	var x := clampf((t - d.piece_sweep - d.wide_scatter_after) / WIDE_PUSH, 0.0, 1.0)
	return far * (1.0 - pow(1.0 - x, 3.0))


## paint_k ≥ 0: 조각·두루마리 그림을 칠하는 중 (StrokeReveal 화가 차례, 사임당) — canvas(칠함 층)에 꼭짓점 알파 = 칠함 진행으로.
func draw_set(v: VfxPieces, st: Dictionary, canvas: CanvasItem = null, paint_k: float = -1.0) -> void:
	var d: SkillVfxData = st["data"]
	var t := float(st["t"])
	var k := t / float(st["life"])
	var n := d.piece_count
	var settle := v.stage.piece_settle
	var all_in := clampf(t / maxf(d.piece_sweep + settle, 0.001), 0.0, 1.0)
	var rot := float(st["rot"]) - d.piece_dir * d.piece_spin_in * pow(1.0 - all_in, 3.0)
	var size := float(st["size"]) * lerpf(1.0, float(st["grow"]), 1.0 - pow(1.0 - k, 2.0))
	var scatter := d.piece_scatter * maxf((k - 0.55) / 0.45, 0.0) + wide_push(d, float(st.get("scatter", 0.0)), t)
	var b := float(st["bright"])
	var center: Vector2 = st["pos"]
	var radius := size * 0.53
	var tex := d.decal_at(t)
	if tex == null:
		return
	if d.piece_mode == SkillVfxData.PieceMode.SCROLL:
		_draw_scroll(canvas if canvas else v, st, d, tex, t, k, size, settle, paint_k)
		return
	var steps := _pts.size() - 2
	var wedge := TAU / float(n)
	var ci := canvas.get_canvas_item() if canvas else v.get_canvas_item()
	var share := float(st.get("share", 1.0))
	for i in n:
		if i >= ceili(n * share):
			continue  # 단계 모양: 낮은 단계는 앞쪽 조각만 이어서 (해시계 반쪽 판, piece_share_by_stage)
		var p := 1.0 if BossBrush.sweeps(d) else VfxPieces.piece_progress(t, i, n, d.piece_sweep, settle)  # 붓: 결로 다 그은 뒤라 조각 펼침 없음
		if p <= 0.0:
			continue
		var ease := 1.0 - pow(1.0 - p, 3.0)
		var a0 := float(st["start"]) + d.piece_dir * wedge * i
		var mid := Vector2.from_angle(a0 + d.piece_dir * wedge * 0.5)
		var shift := mid * (d.piece_push * (1.0 - ease) + scatter)
		var grow := 1.0 + d.piece_pop * (1.0 - ease)
		var col := d.ink_color(b, (1.0 - k) * minf(p * 2.0, 1.0) if paint_k < 0.0 else paint_k)  # 칠하는 중: 알파 = 칠함 진행
		_pts[0] = center + shift
		_uvs[0] = Vector2(0.5, 0.5)
		_cols[0] = Color(col.r, col.g, col.b, col.a * float(st["core"]))  # 가운데 수명을 줄이면 가운데부터 번져 비워짐
		# 양옆 조각 쪽으로 겹쳐 뻗고 양 끝은 투명 → 곧은 칼선 대신 셰이더가 붓 자국처럼 갉는다
		var f := maxf(v.stage.piece_feather, 0.001)
		for j in steps + 1:
			var s := -f + (1.0 + 2.0 * f) * float(j) / float(steps)
			var a := a0 + d.piece_dir * wedge * s
			var off := Vector2.from_angle(a) * radius
			_pts[j + 1] = center + shift + off * grow
			_uvs[j + 1] = off.rotated(-rot) / size + Vector2(0.5, 0.5)
			var edge := clampf(minf(s + f, 1.0 + f - s) / f, 0.0, 1.0)
			_cols[j + 1] = Color(col.r, col.g, col.b, col.a * edge)
		var bk := float(st["band_k"])
		# 기술 모습 성장 꾸밈: 같은 그림·uv라 고리 그림의 빈 가운데는 꾸밈도 비어 있다 (덩어리 없음)
		LookDecor.piece(d, _fan, _pts, _cols, _uvs, center + shift, mid.rotated(d.piece_dir * PI * 0.5))
		if d.band_inner_uv > 0.0 and (bk < 0.999 or d.band_hollow):  # 키운 그림의 띠를 예전 두께로 (안쪽 테를 바깥 테 쪽으로 당긴다), 또는 가운데 비움
			_draw_band(ci, center + shift, radius * grow, (radius - d.band_inner_uv * size) * bk * grow, d.band_inner_uv, rot, tex, d.band_open)
			continue
		RenderingServer.canvas_item_add_triangle_array(ci, _fan, _pts, _cols, _uvs, _none_i, _none_f, tex.get_rid())
	LookDecor.flush(v.decor.get_canvas_item(), tex)  # 기술 모습 성장 조각 꾸밈: 이 묶음 한 번에


## 띠 두께 고정 조각 (BandFan): 바깥 테는 _pts 그대로, 안쪽 테는 thick(px) 안쪽에 uv 띠 안쪽 끝.
func _draw_band(ci: RID, c: Vector2, rim_r: float, thick: float, band_uv: float, rot: float, tex: Texture2D, open: bool = false) -> void:
	var m := _pts.size() - 1
	_bpts[0] = _pts[0]
	_buvs[0] = _uvs[0]
	_bcols[0] = Color(_cols[0], 0.0)
	for j in m:
		var off := _pts[j + 1] - c
		_bpts[j + 1] = _pts[j + 1]
		_buvs[j + 1] = _uvs[j + 1]
		_bcols[j + 1] = _cols[j + 1]
		var inn: Array = BandFan.inner(c, off, thick, (off / maxf(rim_r, 0.001)).rotated(-rot), band_uv)
		_bpts[m + j + 1] = inn[0]
		_buvs[m + j + 1] = inn[1]
		_bcols[m + j + 1] = _cols[j + 1]
	RenderingServer.canvas_item_add_triangle_array(ci, _open if open else _band, _bpts, _bcols, _buvs, _none_i, _none_f, tex.get_rid())


## 두루마리 펼침: 세로 띠가 가운데부터 양옆으로 차례로 펼쳐진다 (바깥 가장자리는 투명 → 먹으로 갉힘).
func _draw_scroll(v: CanvasItem, st: Dictionary, d: SkillVfxData, tex: Texture2D, t: float, k: float, size: float,
		settle: float, paint_k: float = -1.0) -> void:
	var n := maxi(d.piece_count, 2)
	var center: Vector2 = st["pos"]
	var b := minf(float(st["bright"]), 1.0)  # 강화 밝기로 한지가 하얗게 바래지 않게 (그려진 한지색 그대로)
	var half := (n - 1) * 0.5
	var slice := size / float(n)
	var scatter := d.piece_scatter * maxf((k - 0.55) / 0.45, 0.0)
	for i in n:
		var rank := int(round(absf(i - half)))
		var p := VfxPieces.piece_progress(t, rank, int(ceil(half)) + 1, d.piece_sweep, settle)
		if p <= 0.0:
			continue
		var ease := 1.0 - pow(1.0 - p, 3.0)
		var side := signf(i - half)
		var x0 := -size * 0.5 + slice * i
		var w := slice * (ease if side != 0.0 else 1.0)
		if side < 0.0:
			x0 += slice - w  # 왼쪽은 오른쪽 가장자리에서 펼쳐 나간다
		var lift := Vector2(side * scatter, scatter * 0.3 * sin(i * 1.7))
		var aspect := tex.get_height() / maxf(tex.get_width(), 1.0)  # 가로로 긴 두루마리 띠 그림도 비율대로
		var hh := size * 0.5 * aspect * (1.0 + d.piece_pop * (1.0 - ease) * 0.3)
		var col := d.ink_color(b, (1.0 - k) * minf(p * 2.0, 1.0))  # 가운데 비우기(core) 없음: 두루마리는 가운데가 그림이라 비우면 네모 두 장으로 갈라짐
		var outer := Color(col.r, col.g, col.b, col.a * (0.1 + 0.6 * ease))  # 펼쳐지는 끝은 먹으로 갉힘
		if paint_k >= 0.0:  # 칠하는 중: 알파 = 칠함 진행 (셰이더가 한지 → 먹 선 → 색 차례로)
			col = d.ink_color(b, paint_k)
			outer = col
		_qpts[0] = center + lift + Vector2(x0, -hh)
		_qpts[1] = center + lift + Vector2(x0 + w + 1.0, -hh)
		_qpts[2] = center + lift + Vector2(x0 + w + 1.0, hh)
		_qpts[3] = center + lift + Vector2(x0, hh)
		var u0 := (x0 + size * 0.5) / size
		var u1 := (x0 + w + size * 0.5) / size
		_quvs[0] = Vector2(u0, 0.0)
		_quvs[1] = Vector2(u1, 0.0)
		_quvs[2] = Vector2(u1, 1.0)
		_quvs[3] = Vector2(u0, 1.0)
		var left_outer := side < 0.0
		_qcols[0] = outer if left_outer else col
		_qcols[3] = outer if left_outer else col
		_qcols[1] = col if left_outer or side == 0.0 else outer
		_qcols[2] = col if left_outer or side == 0.0 else outer
		v.draw_polygon(_qpts, _qcols, _quvs, tex)
