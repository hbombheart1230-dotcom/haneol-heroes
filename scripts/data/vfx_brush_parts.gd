class_name VfxBrushParts
extends Resource
## 기술·내닫기 입자와 기술 빛 번짐에 쓰는 붓 그림 (전투 화면 기본 도형 금지, 2026-12-02 규칙).
## SkillVfxData.shape의 코드 텍스처(VfxTextures: 부드러운 점·별·꽃잎·불똥·덩어리) 대신 이 그림을 color로 물들여 그린다.
## 흰(밝은) 붓 그림이어야 물들인 색이 그대로 나온다. 비운 칸은 예전 코드 텍스처.
## 그림은 아틀라스 한 장(assets/vfx/brush_parts_atlas.png, tools/art/pack_brush_atlas.py)의 칸 (AtlasTexture): 입자가 섞여도 그리기 호출 하나.

@export var dot: Texture2D  ## 물방울·불똥 점
@export var splat: Texture2D  ## 먹·물 덩어리
@export var shard: Texture2D  ## 길쭉한 불똥·물줄기 (속도 방향으로 늘림)
@export var petal: Texture2D  ## 꽃잎
@export var star: Texture2D  ## 반짝임
## 기술 바닥 빛·다 모인 순간 번쩍 (VfxPieces·VfxDecals 더하기 층): 매끈한 원 대신 가장자리가 고르지 않은 붓 번짐.
@export var glow: Texture2D
## 물들인 붓 입자 밝기 올림 (붓 그림이 순백이 아니라 회색이라 물들이면 데이터 색보다 15~30% 어둡다, 2026-12-03 검토).
## 1 = 그대로. rgb에 곱한다 (1을 넘는 색은 그림의 밝은 데서 잘린다).
@export_range(1.0, 2.0) var lift: float = 1.0


## col을 lift만큼 밝힌 색 (투명도는 그대로).
func lifted(col: Color) -> Color:
	return Color(col.r * lift, col.g * lift, col.b * lift, col.a)


func for_shape(shape: SkillVfxData.Shape) -> Texture2D:
	match shape:
		SkillVfxData.Shape.DOT:
			return dot
		SkillVfxData.Shape.SPLAT:
			return splat
		SkillVfxData.Shape.SHARD:
			return shard
		SkillVfxData.Shape.PETAL:
			return petal
		SkillVfxData.Shape.STAR:
			return star
	return null
