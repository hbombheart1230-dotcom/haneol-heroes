class_name Stampede
extends StrikeField
## 갈로한 필살의 말 떼 (33, StampedeData): 다섯 기마가 저마다의 빠르기·크기·걸음으로 띠를 달려 지나간다. 앞장선 말이 칠 때 정확히 영웅 자리에 닿고,
## 발굽이 디딘 자리마다 흙이 패고 흙덩이가 튀고 먼지가 뒤로 굽이쳐 일어난다 (조각은 그 말이 지나는 때에 맞춰 놓는다).
## 말은 있는 달리는 틀 그대로 (한 장을 미는 것이 아니라 다리가 뛴다). 그리는 차례: 바닥·먼지 → 말 → 튀는 흙덩이.

const SHADER := preload("res://shaders/stampede.gdshader")
const LANE := 178.0  # 말 자리를 잡은 띠의 반 너비
const FAR_PX := 860.0
const SINK := 11.0  # 발굽이 그림자에 닿게 (칸 px)
const FADE := 150.0  # 띠 끝에서 옅어지는 거리

var way := Vector2.RIGHT
var _down := Vector2.DOWN  # 띠의 옆 가운데 화면 아래쪽


func _mesh() -> Mesh:
	return strips([4, 12, 9, 1, 1, 1])  # 팬 자리 · 큰 먼지 · 곁 먼지 · 흙덩이 셋


func _params(m: ShaderMaterial) -> void:
	m.set_shader_parameter("way", way)


func _lay() -> void:
	var a := d as StampedeData
	var boss := _e.get_ref() as Enemy if _e else null
	way = dir * (PilsalShapeFx.ride_side(boss) if boss else 1.0)
	_down = way.orthogonal()
	if _down.y < 0.0 or (is_zero_approx(_down.y) and _down.x < 0.0):
		_down = -_down
	var stride := a.pace * 6.0 / a.fps * 0.36
	var reach := minf(FAR_PX, (area.size * 0.5).length() + center.distance_to(area.get_center()))
	for i in a.riders.size():
		var r := a.riders[i]
		var s := -reach + stride * own(i, 1.0)
		while s < reach:
			var at := center + way * (s + VfxRng.range_f(-16.0, 16.0)) + _down * (r.x + VfxRng.range_f(-15.0, 15.0)) * _tight()
			if area.has_point(at):
				var big := lerpf(a.plume_px.x, a.plume_px.y, clampf((r.z - 0.85) / 0.4, 0.0, 1.0)) * VfxRng.range_f(0.55, 1.2)
				var up := Vector2(0.0, -0.95)
				while big > 40.0 and not (fits(at, up * big) and fits(at, (up - way * 1.1) * big)):
					big *= 0.86
				put(at, (s + r.y) / (a.pace * r.w), big, r.z, Color(1.0, VfxRng.f(), VfxRng.f(), 1.0))
			s += stride * VfxRng.range_f(0.85, 1.15)


static func own(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt) * 43758.5453, 1.0)


## 좁은 자리에서 띠가 좁혀지면 말들도 그만큼 모여 달린다.
func _tight() -> float:
	return minf((exit - EDGE) / LANE, 1.0)


## 말 i의 발 자리 (순수, 시험용): left = 칠 때까지 남은 초. 앞장선 말(뒤처짐 0)은 left 0에 띠 가운데.
func foot(i: int, left: float) -> Vector2:
	var a := d as StampedeData
	var r := a.riders[i]
	return center + way * (-left * a.pace * r.w - r.y) + _down * (r.x + sin(-left * 5.0 + i * 2.1) * 7.0) * _tight()


func _build() -> void:
	super()
	var a := d as StampedeData
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("rider", true)
	if a.rider:
		m.set_shader_parameter("contrast", a.rider.body_contrast)
		m.set_shader_parameter("sat", maxf(a.rider.sat_override, 1.0))
	material = m


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _layer(mm: MultiMesh, air: bool) -> void:
	super(mm, air)
	if not air:
		(get_child(-1) as Node2D).show_behind_parent = true  # 바닥과 먼지 위에 말


func _draw() -> void:
	var a := d as StampedeData
	if a.rider == null or a.rider.sprite_sheet == null:
		return
	var sheet := a.rider.sprite_sheet
	var line := StrideTable.get_default().foot_of(sheet)
	var face := sheet.dir_index(way)
	var frames := sheet.frame_count("run")
	var left := due().y
	var order := range(a.riders.size())
	order.sort_custom(func(p: int, q: int) -> bool: return foot(p, left).y < foot(q, left).y)
	for i: int in order:
		var at := foot(i, left)
		var fade := clampf((FAR_PX - absf((at - center).dot(way))) / FADE, 0.0, 1.0)
		if fade <= 0.0 or not area.grow(160.0).has_point(at):
			continue
		var beat := fposmod(-left * a.fps * lerpf(0.92, 1.1, own(i, 4.0)) + own(i, 2.0) * frames, frames)
		var tex := sheet.frame_texture("run", face, int(beat))
		if tex == null:
			continue
		var big := a.riders[i].z * a.rider.sprite_scale * a.rider.art_scale
		var px := sheet.frame_size * big
		var turn := beat / frames * TAU
		var hop := maxf(sin(turn), 0.0) * a.hop_px * a.riders[i].z
		draw_set_transform(at, 0.0, Vector2(1.0, 0.4) * lerpf(1.0, 0.8, hop / maxf(a.hop_px, 1.0)))
		InkPaint.wash(self, Vector2.ZERO, 62.0 * a.riders[i].z, Color(0.05, 0.03, 0.02, 0.5 * fade))
		draw_set_transform(at + Vector2(0.0, -hop), cos(turn) * a.rock * -signf(way.x), Vector2.ONE)
		var drop := ((line if not is_nan(line) else sheet.frame_size * 0.34) - SINK) * big
		draw_texture_rect(tex, Rect2(Vector2(-px * 0.5, -px * 0.5 - drop), Vector2(px, px)), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)
