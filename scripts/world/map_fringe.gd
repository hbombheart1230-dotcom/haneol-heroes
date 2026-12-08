class_name MapFringe
extends Node2D
## 지도 그림 끝이 한지 종이로 번져 나가는 가장자리 (메인 12-08): 카메라가 HUD 여백만큼 지도 밖을 볼 수 있게 된 쪽(위·아래)에만,
## 그림 끝 안쪽 inner_px부터 종이빛(무대 floor_base)이 잡음으로 흔들리며 차올라 그림 끝에서 다 덮고, 그 경계를 따라 옅은 먹 테가 번진다.
## 그 밖은 Arena가 칠한 한지 바닥 그대로. 띠 그림은 엔진 FastNoiseLite로 한 번 만들어 둔다 (새 셰이더·새 파일 그림 없음).
## 그리기: 보이는 쪽마다 한 번 (위·아래 둘 다면 2번, 안 넓힌 무대는 0번).

## 띠 그림 크기, 경계 흔들림 몫, 먹 테 진하기·굵기 몫 (그림 모양). 번지는 깊이는 데이터 CombatFeelData.map_fringe_px.
const TEX_W := 512
const TEX_H := 64
const WOBBLE := 0.35
const TIDE_ALPHA := 0.22
const TIDE_WIDTH := 0.08

var map_rect := Rect2()
var top := false
var bottom := false
var paper := Color(0.92, 0.88, 0.79)
var ink := Color(0.09, 0.09, 0.11)
var depth := 150.0

## 만든 띠 그림 (종이·먹 색과 위/아래마다 한 장): 무대를 다시 열어도 다시 만들지 않는다.
static var _cache := {}


## 지도 사각형과 넓힌 쪽. 둘 다 아니면 숨김.
func setup(r: Rect2, p_top: bool, p_bottom: bool, p_paper: Color, p_ink: Color, p_depth: float = 150.0) -> void:
	map_rect = r
	depth = p_depth
	top = p_top
	bottom = p_bottom
	paper = p_paper
	ink = p_ink
	visible = (top or bottom) and depth > 0.0
	queue_redraw()


## 띠 그림: flip이 아니면 위(y=0)가 그림 안쪽(투명), 아래가 그림 끝(종이빛 가득). 경계가 잡음으로 흔들리고 경계에 옅은 먹 테.
static func strip(p_paper: Color, p_ink: Color, flip: bool) -> ImageTexture:
	var key := "%s/%s/%s" % [p_paper.to_html(), p_ink.to_html(), str(flip)]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(TEX_W, TEX_H, false, Image.FORMAT_RGBA8)
	var n := FastNoiseLite.new()
	n.seed = 1208
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 5.0 / TEX_W
	n.fractal_octaves = 3
	for x in TEX_W:
		var edge := 0.6 + WOBBLE * n.get_noise_2d(x, 0.0)  # 이 열에서 종이가 다 덮는 높이 (0~1)
		for y in TEX_H:
			var v := float(y) / float(TEX_H - 1)
			var cover := smoothstep(edge - 0.4, edge, v)
			var tide := clampf(1.0 - absf(v - (edge - 0.05)) / TIDE_WIDTH, 0.0, 1.0) * (0.6 + 0.4 * n.get_noise_2d(x * 3.0, 50.0))
			tide = clampf(tide, 0.0, 1.0) * TIDE_ALPHA
			var c := p_paper.lerp(p_ink, tide / maxf(cover + tide, 0.001))
			c.a = clampf(cover + tide, 0.0, 1.0)
			img.set_pixel(x, y, c)
	if flip:
		img.flip_y()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


func _draw() -> void:
	if not visible or not map_rect.has_area():
		return
	var h := depth
	if top:  # 위 끝: 그림 끝(위)이 가득, 아래(그림 안쪽)로 투명
		draw_texture_rect(strip(paper, ink, true), Rect2(map_rect.position.x, map_rect.position.y, map_rect.size.x, h), false)
	if bottom:
		draw_texture_rect(strip(paper, ink, false), Rect2(map_rect.position.x, map_rect.end.y - h, map_rect.size.x, h), false)
