class_name VfxRamp
extends Resource
## 영웅마다 기술 그림 색 띠 (그라데이션 맵, 사용자 결정 2026-12-02 안 '나'): 그림 밝기로 띠에서 색을 찾아 섞고,
## 수명이 줄수록 띠의 어두운 쪽으로 밀어 '빛이 식는' 느낌. 겹(빛 심·바깥 물듦·흐르는 가장자리)도 함께 켠다.
## SkillVfxData.ramp에 달면 그 그림만 (적·무대 그림은 그대로). 모든 띠는 한 장(ATLAS_W × ROWS)에 줄마다 담아
## 기술 그림 셰이더(ink_decal) 하나로 그린다 — 그리기 호출 그대로. 줄 번호는 정점 색에 함께 싣는다 (SkillVfxData.ink_color).
## 영웅을 더하면 data/vfx/ramp/<영웅>.tres를 만들고 ALL에 넣는다 (row는 겹치지 않게 0~3).

const ROWS := 4
const ATLAS_W := 256
const ALL: Array[String] = ["res://data/vfx/ramp/yi_sun_sin.tres", "res://data/vfx/ramp/gwanggaeto.tres",
	"res://data/vfx/ramp/sejong.tres", "res://data/vfx/ramp/shin_saimdang.tres"]  # 영웅 넷 모두 그림에 닮 (2026-12-02)

## 띠 (왼쪽 = 어두운 곳 색, 오른쪽 = 밝은 곳 색).
@export var gradient: Gradient
## 한 장 띠 그림의 몇째 줄 (0~3, 영웅마다 다르게).
@export_range(0, 3) var row: int = 0
## 안 '다': 그림 모양대로 번지는 더하기 빛 세기 (0 = 끔). 빛 층에 그림 자체를 한 번 더 그려 그림 종류당 그리기 +1.
@export_range(0.0, 2.0) var shape_glow: float = 0.0
## 안 '다': 빛 색 (띠의 밝은 쪽이 기본).
@export var shape_glow_color: Color = Color(0.55, 0.95, 1.0)
## 안 '다': 띠 그림이 나오는 순간 흰 번쩍 세기 (수명 앞 18%, 0 = 끔). 셰이더 값은 하나라 모든 띠 중 가장 큰 값을 쓴다.
@export_range(0.0, 1.0) var flash: float = 0.0
## 밝은 바닥(모래·벽돌·종이)에서도 모양 빛이 읽히게: 그림 모양대로 조금 크게 까는 먹 번짐 (보통 섞기, 0 = 끔).
## 더하기 빛은 밝은 바닥 위에서 더할 밝기가 없어 사라지므로, 그 아래를 먹으로 눌러 빛이 올라앉을 자리를 만든다
## (예고 테 안 '라'의 바탕 테와 같은 생각). 어두운 바다 위에서는 거의 안 보인다. 그림 종류당 그리기 +1.
@export_range(0.0, 1.0) var shape_rim: float = 0.0
## 먹 번짐 크기 (그림 크기 배율, 모양 빛 1.08보다 커야 빛 둘레가 먹 위에 앉는다).
@export_range(1.0, 1.6) var shape_rim_scale: float = 1.2
## 먹 번짐 색 (빨강 금지 — 적 예고 색).
@export var shape_rim_color: Color = Color(0.04, 0.035, 0.05)

static var _atlas: ImageTexture


## 모든 영웅 띠를 줄마다 담은 한 장 (처음 부를 때 한 번 만든다).
static func atlas() -> ImageTexture:
	if _atlas:
		return _atlas
	var img := Image.create(ATLAS_W, ROWS, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	for p in ALL:
		var r := load(p) as VfxRamp
		if r == null or r.gradient == null:
			continue
		for x in ATLAS_W:
			img.set_pixel(x, clampi(r.row, 0, ROWS - 1), r.gradient.sample(float(x) / (ATLAS_W - 1)))
	_atlas = ImageTexture.create_from_image(img)
	return _atlas


## 띠 그림이 나올 때 번쩍 세기 (셰이더 ramp_flash): 모든 띠 중 가장 큰 값.
static func flash_strength() -> float:
	var f := 0.0
	for p in ALL:
		var r := load(p) as VfxRamp
		if r:
			f = maxf(f, r.flash)
	return f


## 정점 색 g·b 채널에 띠 쓰기 여부·줄을 함께 싣는다 (셰이더 ink_decal이 푼다).
## g: [0, 0.5) = 띠 없음 (일렁임 ≈ g×2), [0.5, 1] = 띠 있음 (일렁임 ≈ (g−0.5)×2).
## b: (줄 + 감김/4 × 0.99) / 4 — 줄 = floor(b×4), 감김 = fract(b×4)×4.
static func pack(bright: float, flicker: float, twist: float, life: float, ramp: VfxRamp = null) -> Color:
	var f := clampf(flicker, 0.0, 1.0) * 0.499 + (0.5 if ramp else 0.0)  # 0.499: 띠 없는 일렁임 1이 띠 켬(0.5)으로 읽히지 않게
	var row := clampi(ramp.row, 0, ROWS - 1) if ramp else 0
	var b := (float(row) + clampf(twist / 4.0, 0.0, 1.0) * 0.99) / ROWS
	return Color(bright, f, b, life)
