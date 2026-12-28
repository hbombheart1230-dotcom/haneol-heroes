class_name PaperBurst
extends Node2D
## 종이 두 쪽이 맞부딪치는 순간 접힌 선에서 양쪽으로 터지는 먹 (FoldPaper, 묵포공 30). 네모 한 장 = 그리기 한 번. 그림만.

const SHADER := preload("res://shaders/paper_burst.gdshader")
const LIFE := 0.62
const HALF := 175.0  ## 그리는 네모의 반폭 (px, 방울까지)

var _t := 0.0
var _length := 1500.0
var _dir := Vector2.RIGHT
var _hero := 0.0


## at0 = 접힌 선 위 영웅 자리까지의 거리 (선 가운데에서, px).
## band = 맞는 띠의 반폭: 줄기와 그 끝에 뭉친 먹까지 여기를 넘지 않는다 (방울만 25px 안에서 옅어지며 넘는다).
static func play(parent: Node2D, dir: Vector2, length: float, hero: float, band: float) -> PaperBurst:
	var n := PaperBurst.new()
	n._dir = dir
	n._length = length
	n._hero = hero
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("seed", VfxRng.f())
	m.set_shader_parameter("life", LIFE)
	m.set_shader_parameter("half_px", HALF)
	m.set_shader_parameter("reach_px", band)
	n.material = m
	parent.add_child(n)
	return n


## 어려움 (33): 영웅 둘레의 먹을 비우고, 잠시 뒤 영웅에서 선을 따라 양쪽에서 작게 한 번씩 더 터진다.
func ends(h: HardFxData, hero: Node2D) -> void:
	var m := material as ShaderMaterial
	var at := _dir * _hero
	if hero:
		var rel := to_local(hero.global_position + Vector2(0.0, -30.0))
		at = _dir * rel.dot(_dir)
		m.set_shader_parameter("clear_at", Vector2(rel.dot(_dir) - _hero, rel.dot(_dir.orthogonal())))
		m.set_shader_parameter("clear_px", h.fold_clear)
	var band: float = m.get_shader_parameter("reach_px")
	TickDelay.after(self, h.fold_again, func() -> void:
		for s in [-1.0, 1.0]:
			var n := PaperBurst.play(self, _dir, h.fold_end_len, 0.0, band)
			n.position = at + _dir * h.fold_end * s
			(n.material as ShaderMaterial).set_shader_parameter("flash", 0.0)
			(n.material as ShaderMaterial).set_shader_parameter("end_px", h.fold_end_len * 0.5))


func _process(delta: float) -> void:
	_t += delta
	(material as ShaderMaterial).set_shader_parameter("age", _t)
	if _t >= LIFE:
		queue_free()


func _draw() -> void:
	var side := _dir.orthogonal() * HALF
	var a := -_dir * _length * 0.5
	var b := _dir * _length * 0.5
	var l := -_length * 0.5 - _hero
	draw_polygon(PackedVector2Array([a - side, b - side, b + side, a + side]), PackedColorArray([Color.WHITE]),
		PackedVector2Array([Vector2(l, -1), Vector2(l + _length, -1), Vector2(l + _length, 1), Vector2(l, 1)]))
