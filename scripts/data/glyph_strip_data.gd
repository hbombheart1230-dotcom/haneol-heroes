class_name GlyphStripData
extends Resource
## 글자 입자(SkillVfxData GLYPH) 그림 한 장: 게임 글꼴로 구운 흰 글자 칸들 (tools/art/bake_glyph_strip.gd).
## 글자마다 draw_string이면 글자마다 그리기 호출이 하나씩 (세종 성좌진 입자 층 ~16, 2026-12-03 cover_probe) → 한 장이면 묶인다.
## 칸 가운데 = 입자 원점, 칸 한 변 = 글자 크기 × cell_k (구울 때 같은 값).

@export var tex: Texture2D
@export var chars: String = ""
@export var cols: int = 4
@export var cell_px: int = 288
@export var cell_k: float = 1.5


## 글자 g의 칸 (없으면 크기 0).
func region(g: String) -> Rect2:
	var i := chars.find(g)
	if i < 0 or tex == null:
		return Rect2()
	return Rect2((i % cols) * cell_px, (i / cols) * cell_px, cell_px, cell_px)
