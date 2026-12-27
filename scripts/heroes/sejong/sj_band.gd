class_name SjBand
extends MultiMeshInstance2D
## 정음진의 작은 글자 줄 하나 (OrbitGlyphs의 자식, 28): 자리·크기·도는 빠르기는 OrbitGlyphs가 정한 그대로, 붓으로 써지고 박자에 진해지는 그림만 여기서.
## 글자마다 노드 셋(GlyphInk)을 옮기던 것을 줄 하나 = 그리기 한 번으로.

const SHADER := preload("res://shaders/sj_band.gdshader")

## 이 표를 단 줄(패로 커진 글자, GlyphRows)은 영웅 몸 위를 지날 때 글자가 오그라들어 몸을 덮지 않는다 (그림만).
const CLEAR := &"clear_hero"
## 이 표를 단 줄(패를 하나라도 고른 고리, GlyphRows)만 작은 글자의 획을 굵고 진하게. 0장은 표가 없다 = 29 그대로 (메인 12-27).
const BOLD := &"bold_small"
const CLEAR_R := 62.0  ## 영웅 가슴께에서 이만큼 (글자 반 크기는 더한다)
const CHEST := Vector2(0, -44)

var data: SjLetterData
var _px := 24.0
var _letters := ""


static func make(parent: Node2D, d: SjLetterData, chars: String, px: float, stagger: float, write: float, strength: float, use := "") -> SjBand:
	var b := SjBand.new()
	b.data = d
	b._px = px
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	var letters := SjLetterMesh.letters_of(use if use != "" else chars)  # use = 나중에 바꿔 쓸 글자까지 (되울림)
	b._letters = letters
	mm.mesh = SjLetterMesh.mesh(letters)
	mm.instance_count = chars.length()
	for i in chars.length():
		mm.set_instance_custom_data(i, Color(stagger * i, SjLetterMesh.index(chars[i], letters), float(i) / maxi(chars.length() - 1, 1), 0.0))
	b.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for k: String in ["hot", "gold", "deep", "ink"]:
		m.set_shader_parameter(k, d.get(k))
	var small := 1.0 - smoothstep(d.small_px, d.small_px * 1.4, px) if parent.has_meta(BOLD) else 0.0  # 크기는 그대로, 획은 조금 굵게, 옅은 줄도 진하게
	m.set_shader_parameter("thick", d.band_thick * lerpf(1.0, d.small_thick, small))
	m.set_shader_parameter("write", write)
	m.set_shader_parameter("strength", maxf(strength, d.small_show * small))
	b.material = m
	parent.add_child(b)
	return b


## 매 틱: 글자 자리, 나이, 이 줄이 친 뒤 지난 초(음수면 이 줄 차례 아님), 남은 초.
func show_at(points: PackedVector2Array, angles: PackedFloat32Array, age: float, since_beat: float, left: float) -> void:
	var hero := _hero()
	var chest := to_local(hero.global_position + CHEST) if hero else Vector2.ZERO
	for i in points.size():
		var px := _px * (clear_k(points[i].distance_to(chest), _px) if hero else 1.0)
		multimesh.set_instance_transform_2d(i, Transform2D(angles[i] if i < angles.size() else 0.0, Vector2.ONE * px, 0.0, points[i]))
	var m := material as ShaderMaterial
	m.set_shader_parameter("age", age)
	m.set_shader_parameter("heat", exp(-since_beat * data.band_cool) if since_beat >= 0.0 else 0.0)
	m.set_shader_parameter("dry", 1.0 - clampf(left / maxf(data.band_dry, 0.01), 0.0, 1.0))


## 비켜 갈 영웅 (표를 단 줄만).
func _hero() -> Player:
	var o := get_parent() as OrbitGlyphs
	return MetaRef.valid(o.ctx.player) as Player if o and o.ctx and o.has_meta(CLEAR) else null


## 순수: 영웅 가슴께에서 dist만큼 떨어진 글자의 크기 배율. 몸 위 0 → 몸 밖 1.
static func clear_k(dist: float, px: float) -> float:
	return smoothstep(CLEAR_R * 0.55 + px * 0.5, CLEAR_R + px * 0.5, dist)


## 되울림(GlyphEcho): 칸 slot에 글자 하나를 지금(age) 쓰기 시작한다. 마르는 것은 셰이더 life가.
func put(slot: int, ch: String, at: Vector2, age: float) -> void:
	multimesh.set_instance_custom_data(slot, Color(age, SjLetterMesh.index(ch, _letters), 0.0, 0.0))
	multimesh.set_instance_transform_2d(slot, Transform2D(0.0, Vector2.ONE * _px, 0.0, at))


## 순수: 나이 age일 때 이 줄(row / rows)이 마지막으로 진해진 뒤 지난 초. 박자마다 한 줄씩 차례로 (가운데 줄부터). 아직이면 -1.
static func since(age: float, interval: float, row: int, rows: int) -> float:
	if age < 0.0 or interval <= 0.0 or rows <= 0:
		return -1.0
	var beat := floori(age / interval)
	var mine := beat - posmod(beat - row, rows)
	return age - mine * interval if mine >= 0 else -1.0
