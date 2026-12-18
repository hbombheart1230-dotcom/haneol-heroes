class_name FlipbookFx
extends Sprite2D
## 여러 장 효과 재생기 하나 (FlipbookData): 칸을 게임 시간으로 넘기고(멈춤·느린 시간에 같이 느려짐), hit_frames 칸에서 hit 신호,
## 끝나면 스스로 풀린다. 공용 셰이더(flipbook_ink: 끊어 치기·끓음·칠함·그라디언트 마름·빛)는 쓸 때만 (plain이면 없음 → 그리기 묶음 유지),
## 오버슈트는 노드 크기 곡선. 칸 출처는 상관없다 (Codex 시트·영상에서 뽑은 칸·3D 구운 칸 → tools/vfx/flipbook_sheet.py가 같은 아틀라스로).
## 그리기: 노드 하나 = 그리기 호출 1 (아틀라스 한 장).

signal hit(frame: int)

const SHADER := preload("res://shaders/flipbook_ink.gdshader")

var data: FlipbookData
var _t := 0.0
var _shown := -1
var _mat: ShaderMaterial
var _base := Vector2.ONE


## parent 아래 pos에 dir쪽으로 놓고 재생. fit > 0이면 칸 긴 변 = fit × data.fit_k.
static func spawn(d: FlipbookData, parent: Node, pos: Vector2, dir: Vector2 = Vector2.RIGHT, fit: float = 0.0) -> FlipbookFx:
	if d == null or d.atlas == null or parent == null or not parent.is_inside_tree():
		return null
	var fx := FlipbookFx.new()
	fx.setup(d, dir, fit)
	parent.add_child(fx)
	fx.global_position = pos
	return fx


## 이 단계에서 cue가 나오나 (스위치 새로·그림 있음·단계).
static func cue_on(c: FlipbookCue, stage: int) -> bool:
	return c != null and c.flipbook != null and c.flipbook.atlas != null and stage >= c.from_stage and FlipbookSwitch.is_on()


## 기술 한 순간 (FlipbookCue): 스위치 '여러 장 효과'가 새로일 때만. 늦게 터지는 것도 게임 시간 (FxBeatPlay와 같음).
## extra: 부른 쪽이 더하는 늦춤 (박히는 칸을 뒤 박자에 맞출 때, 음수면 그만큼 일찍 = 바로).
static func cue(c: FlipbookCue, stage: int, pos: Vector2, dir: Vector2, r: float, extra: float = 0.0) -> void:
	if not cue_on(c, stage):
		return
	for more in c.also:  # 겹 (바닥 자국·먼지·튀는 조각을 따로: 깊이)
		if more != c:
			cue(more, stage, pos, dir, r, extra)
	if c.to_stage >= 0 and stage > c.to_stage:
		return  # 이 단계에선 겹 그림이 대신
	var fb := Feedback.instance
	if fb == null or fb.decals == null or not fb.decals.is_inside_tree():
		return
	var parent := fb.decals.get_parent()
	var fwd := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var at := pos + (fwd * c.offset.x + fwd.orthogonal() * c.offset.y) * r
	var fit := r * c.fit_k if c.fit_k > 0.0 else 0.0
	var delay := c.delay + extra
	if delay <= 0.0:
		spawn(c.flipbook, parent, at, fwd, fit * StrikePeak.beat_k(c.flipbook, GameTime.now_ms()))  # 사임당식 울돌목: 뒤 박자일수록 작게
		return
	var ref: WeakRef = weakref(parent)
	parent.get_tree().create_timer(delay, false, true).timeout.connect(func() -> void:
		var p := ref.get_ref() as Node
		if p and p.is_inside_tree():
			spawn(c.flipbook, p, at, fwd, fit * StrikePeak.beat_k(c.flipbook, GameTime.now_ms())))


func setup(d: FlipbookData, dir: Vector2, fit: float) -> void:
	data = d
	texture = d.atlas
	hframes = maxi(d.hframes, 1)
	vframes = maxi(d.vframes, 1)
	centered = false
	var cell := Vector2(d.atlas.get_width() / float(hframes), d.atlas.get_height() / float(vframes))
	offset = -cell * d.pivot
	var px := fit * d.fit_k if fit > 0.0 else d.size_px
	var k := px / maxf(maxf(cell.x, cell.y), 1.0)
	scale = Vector2(k, k)
	if d.rotate_with_dir and dir.length_squared() > 0.0001:
		rotation = dir.angle()
		if d.flip_when_left and dir.x < 0.0:
			scale.y = -k
	_base = scale
	scale = _base * d.pop_k(0.0)
	modulate = d.modulate
	z_index = d.z_index
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if d.wants_shader():
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.set_shader_parameter("noise_tex", InkNoise.texture())
		_mat.set_shader_parameter("axis", d.reveal_axis)
		_mat.set_shader_parameter("cell_px", maxf(cell.x, cell.y))
		_mat.set_shader_parameter("step_fps", d.step_fps)
		_mat.set_shader_parameter("boil_px", d.boil_px)
		_mat.set_shader_parameter("burn_width", d.burn_width)
		_mat.set_shader_parameter("use_ramp", d.burn_ramp != null)
		if d.burn_ramp:
			_mat.set_shader_parameter("burn_ramp", d.burn_ramp)
		if d.flow:  # 흐름 섞기 (방법 3)
			_mat.set_shader_parameter("use_flow", true)
			_mat.set_shader_parameter("flow_tex", d.flow)
			_mat.set_shader_parameter("flow_scale", d.flow_scale)
		material = _mat
	_show(0)
	_ink()


func _process(delta: float) -> void:
	_t += delta
	if data.loop and data.life > 0.0 and _t >= data.life:
		queue_free()
		return
	var f := data.frame_at(_t)
	if f < 0:
		queue_free()
		return
	_show(f)
	if data.overshoot > 0.0:
		scale = _base * data.pop_k(_t)
	_flow(f)
	_ink()
	if _mat and data.blend > 0.0:  # 장 사이 섞기 (방법 3 가벼운 판)
		var nf := data.cell((f + 1) % data.count())
		var r := data.cell_uv(nf)
		_mat.set_shader_parameter("next_cell", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		_mat.set_shader_parameter("mix_k", data.mix_at(_t, f))
		_mat.set_shader_parameter("flow_push", data.flow_push)


func _show(f: int) -> void:
	if f == _shown:
		return
	if not data.loop or _shown < f:  # 반복에서 처음으로 돌아갈 때는 신호를 다시 내지 않는다
		for i in range(maxi(_shown + 1, 0), f + 1):
			if data.hit_frames.has(i):
				hit.emit(i)
	_shown = f
	frame = data.cell(f)
	if _mat:
		var r := data.cell_uv(data.cell(f))
		_mat.set_shader_parameter("cell", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))


## 칸 사이 흐름 섞기: 이 칸 안에서 지난 몫 (마지막 칸은 0).
func _flow(f: int) -> void:
	if _mat == null or data.flow == null:
		return
	var last := f + 1 >= data.count()
	var start := data.frame_start(f)
	var k := 0.0 if last else clampf((fmod(_t, data.length()) if data.loop else _t) - start, 0.0, 9.0) / maxf(data.hold(f) / maxf(data.fps, 0.001), 0.001)
	var r := data.cell_uv(data.cell(mini(f + 1, data.count() - 1)))
	_mat.set_shader_parameter("next_cell", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	_mat.set_shader_parameter("blend", clampf(k, 0.0, 1.0))


func _ink() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("age", _t)
	_mat.set_shader_parameter("glow", data.glow_at(_t))
	_mat.set_shader_parameter("reveal", clampf(_t / data.reveal_time, 0.0, 1.0) if data.reveal_time > 0.0 else 1.0)
	var span := data.life if data.loop and data.life > 0.0 else data.length()
	var from := span * data.erode_from
	_mat.set_shader_parameter("erode", clampf((_t - from) / maxf(span - from, 0.001), 0.0, 1.0) if data.erode_from < 1.0 else 0.0)
