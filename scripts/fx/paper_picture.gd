class_name PaperPicture
extends RefCounted
## 묵포공의 그림 폭에 비치는 바닥 그림 (FoldPaper 30): 지도에 없는 것 — 구역 표지(포도송이)·그림 소품·풀숲. 띠 자리에 있는 것만 골라
## 종이의 (쪽, 길이 몫 s, 접힌 선에서 가장자리까지 r)로 옮긴다. 있는 그림과 풀잎 자리를 읽기만 한다.

const SHADER := preload("res://shaders/paper_sprite.gdshader")
const MOST := 3  ## 비추는 소품 그림 수 (쪽마다 그리기 하나씩 더)
const BLADES := 150

var pictures: Array = []  # [그림, 전장 칸 Rect2]
## 풀잎: 쪽마다 [s, r, 끝 s, 끝 r, 색]
var blades: Array = [[], []]
var _from := Vector2.ZERO
var _dir := Vector2.RIGHT
var _across := Vector2.DOWN
var _length := 1.0
var _half := 1.0


func _init(center: Vector2, dir: Vector2, across: Vector2, length: float, half: float) -> void:
	_from = center - dir * length * 0.5
	_dir = dir
	_across = across
	_length = length
	_half = half


## 전장 자리 → (쪽, s, r). 종이 밖이면 r > 1.
func spot(at: Vector2) -> Vector3:
	var off := at - _from
	var y := off.dot(_across)
	return Vector3(0.0 if y < 0.0 else 1.0, off.dot(_dir) / _length, absf(y) / _half)


## 종이의 (쪽, s, r) → 전장 자리 (누웠을 때).
func ground(side: int, s: float, r: float) -> Vector2:
	return _from + _dir * _length * s + _across * (-1.0 if side == 0 else 1.0) * _half * r


func read(arena: Arena) -> void:
	var found: Array = []
	if arena.landmarks:
		for l in arena.landmarks.items:
			if l and l.texture:
				found.append([l.texture, l.rect()])
	if arena.props and arena.props.theme:
		for it: Array in arena.props.items:
			if int(it[1]) == 2:
				var tex: Texture2D = arena.props.theme.prop_textures[int(it[3])]
				found.append([tex, StageProps.picture_rect(it[0], tex.get_size() * float(it[2]))])
	for f: Array in found:
		f.append(overlap(f[1]))
	found = found.filter(func(f: Array) -> bool: return float(f[2]) > 2500.0)
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[2]) > float(b[2]))
	pictures = found.slice(0, MOST)
	if arena.hazards:
		for g in arena.hazards.get_children():
			if g is GrassHide:
				_read_grass(g)


## 칸이 띠에 걸치는 넓이 (어림: 칸을 6×6으로 훑음).
func overlap(box: Rect2) -> float:
	var n := 0
	for i in 6:
		for j in 6:
			var p := spot(box.position + box.size * Vector2((i + 0.5) / 6.0, (j + 0.5) / 6.0))
			n += int(p.z <= 1.0 and p.y >= 0.0 and p.y <= 1.0)
	return box.get_area() * n / 36.0


func _read_grass(g: GrassHide) -> void:
	for b: Array in g.blades():
		if blades[0].size() + blades[1].size() >= BLADES:
			return
		var a := spot(b[0])
		var e := spot(b[1])
		if a.z > 0.98 or a.y < 0.01 or a.y > 0.99:
			continue
		var tip_r := e.z if e.x == a.x else -e.z  # 접힌 선을 넘는 끝은 제 쪽에서 선까지만
		blades[int(a.x)].append([a.y, a.z, e.y, clampf(tip_r, 0.0, 1.0), b[2]])
