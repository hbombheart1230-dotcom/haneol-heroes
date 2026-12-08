class_name VfxRamp
extends Resource
## 영웅마다 기술 그림 색 띠 (그라데이션 맵, 사용자 결정 2026-12-02 안 '나'): 그림 밝기로 띠에서 색을 찾아 섞고,
## 수명이 줄수록 띠의 어두운 쪽으로 밀어 '빛이 식는' 느낌. 겹(빛 심·바깥 물듦·흐르는 가장자리)도 함께 켠다.
## SkillVfxData.ramp에 달면 그 그림만 (적·무대 그림은 그대로). 모든 띠는 한 장(ATLAS_W × ROWS)에 줄마다 담아
## 기술 그림 셰이더(ink_decal) 하나로 그린다 — 그리기 호출 그대로. 줄 번호는 정점 색에 함께 싣는다 (SkillVfxData.ink_color).
## 영웅을 더하면 data/vfx/ramp/<영웅>.tres를 만들고 ALL에 넣는다 (row는 겹치지 않게 0~3).
## 영웅마다 두 줄: 기본 띠 (그림 줄 row×2)와 기술 모습 성장 1단계 '물듦' 짙은 띠 (row×2+1, deep — 없으면 기본 그대로).

const HEROES := 4
## 영웅 띠 뒤에 붙는 기술 띠 (SKILL 차례 = skill_row): 한 영웅 안에서 기술끼리 겉모습을 가를 때 (광개토 2번 번개·3번 대지, 12-08).
const SKILL: Array[String] = ["res://data/vfx/ramp/gwanggaeto_thunder.tres", "res://data/vfx/ramp/gwanggaeto_earth.tres"]
const ROWS := HEROES * 2 + 2  # 셰이더 ink_decal의 줄 수와 같게 (SKILL 크기)
const ATLAS_W := 256
const ALL: Array[String] = ["res://data/vfx/ramp/yi_sun_sin.tres", "res://data/vfx/ramp/gwanggaeto.tres",
	"res://data/vfx/ramp/sejong.tres", "res://data/vfx/ramp/shin_saimdang.tres"]  # 영웅 넷 모두 그림에 닮 (2026-12-02)

## 띠 (왼쪽 = 어두운 곳 색, 오른쪽 = 밝은 곳 색).
@export var gradient: Gradient
## 한 장 띠 그림의 몇째 줄 (0~3, 영웅마다 다르게).
@export_range(0, 3) var row: int = 0
## 0 이상이면 영웅 줄 대신 기술 띠 줄 (SKILL의 차례). 짙은 띠 없음.
@export var skill_row: int = -1
## 기술 모습 성장 1단계 '물듦'부터 쓰는 짙은 띠 (HeroLookGrowth, LookTier). 비면 기본 띠 그대로.
@export var deep: Gradient
## 안 '다': 그림 모양대로 번지는 더하기 빛 세기 (0 = 끔). 빛 층에 그림 자체를 한 번 더 그려 그림 종류당 그리기 +1.
@export_range(0.0, 2.0) var shape_glow: float = 0.0
## 안 '다': 빛 색 (띠의 밝은 쪽이 기본).
@export var shape_glow_color: Color = Color(0.55, 0.95, 1.0)
## 안 '다': 띠 그림이 나오는 순간 흰 번쩍 세기 (수명 앞 18%, 0 = 끔). 셰이더 값은 하나라 모든 띠 중 가장 큰 값을 쓴다.
@export_range(0.0, 1.0) var flash: float = 0.0

static var _atlas: ImageTexture
## 영웅 줄(row)마다 짙은 띠를 쓸지 (LookTier.refresh가 정한다, 1 = 물듦 이상).
static var deep_rows: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])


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
		var base := clampi(r.row, 0, HEROES - 1) * 2
		var deep_g := r.deep if r.deep else r.gradient
		for x in ATLAS_W:
			var u := float(x) / (ATLAS_W - 1)
			img.set_pixel(x, base, r.gradient.sample(u))
			img.set_pixel(x, base + 1, deep_g.sample(u))
	for p in SKILL:
		var r := load(p) as VfxRamp
		if r == null or r.gradient == null or r.skill_row < 0:
			continue
		for x in ATLAS_W:
			img.set_pixel(x, HEROES * 2 + r.skill_row, r.gradient.sample(float(x) / (ATLAS_W - 1)))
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
## b: (줄 + 감김/4 × 0.99) / ROWS — 줄 = floor(b×ROWS), 감김 = fract(b×ROWS)×4. 줄 = 영웅 row×2 + 짙은 띠(deep_rows).
static func pack(bright: float, flicker: float, twist: float, life: float, ramp: VfxRamp = null) -> Color:
	var f := clampf(flicker, 0.0, 1.0) * 0.499 + (0.5 if ramp else 0.0)  # 0.499: 띠 없는 일렁임 1이 띠 켬(0.5)으로 읽히지 않게
	var row := atlas_row(ramp) if ramp else 0
	var b := (float(row) + clampf(twist / 4.0, 0.0, 1.0) * 0.99) / ROWS
	return Color(bright, f, b, life)


## 이 띠가 지금 쓰는 한 장 띠 그림의 줄 (영웅 row×2, 물듦 이상이면 +1).
static func atlas_row(ramp: VfxRamp) -> int:
	if ramp.skill_row >= 0:
		return HEROES * 2 + mini(ramp.skill_row, ROWS - HEROES * 2 - 1)
	var r := clampi(ramp.row, 0, HEROES - 1)
	return r * 2 + (1 if deep_rows[r] > 0 else 0)
