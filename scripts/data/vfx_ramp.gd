class_name VfxRamp
extends Resource
## 영웅마다 기술 그림 색 띠 (그라데이션 맵, 사용자 결정 2026-12-02 안 '나'): 그림 밝기로 띠에서 색을 찾아 섞고,
## 수명이 줄수록 띠의 어두운 쪽으로 밀어 '빛이 식는' 느낌. 겹(빛 심·바깥 물듦·흐르는 가장자리)도 함께 켠다.
## SkillVfxData.ramp에 달면 그 그림만 (적·무대 그림은 그대로). 모든 띠는 한 장(ATLAS_W × ROWS)에 줄마다 담아
## 기술 그림 셰이더(ink_decal) 하나로 그린다 — 그리기 호출 그대로. 줄 번호는 정점 색에 함께 싣는다 (SkillVfxData.ink_color).
## 영웅을 더하면 data/vfx/ramp/<영웅>.tres를 만들고 ALL에 넣는다 (row는 겹치지 않게 0~3).
## 영웅마다 두 줄: 기본 띠 (그림 줄 row×2)와 기술 모습 성장 1단계 '물듦' 짙은 띠 (row×2+1, deep — 없으면 기본 그대로).

const HEROES := 4
## 영웅 줄 넷 + 덧띠 칸 둘 (같은 영웅의 둘째 띠: 4 = 광개토 금빛, 5 = 광개토 왕관 쪽빛) + 군대 칸 셋 + 원소 칸 셋 (12-22 사임당 장 무대 원소:
## 9 이끼·10 낙엽·11 벌, BossElementSet.move_ramp) + 나머지 전장 원소 아홉 (12~20, 12-27).
## 칸마다 기본·짙은 두 줄. 셰이더 ink_decal의 줄 수(42.0, 네 자리)와 같이 바꾼다 (test_element_ramps가 맞춰 본다).
const SLOTS := 21
## 이 칸부터 군대 색 (중장·정예 공용 기술 그림을 군대 색으로 물들임, EnemyFxSet.move_ramp, 메인 12-13).
## 셰이더는 이 줄(ARMY_SLOT × 2 = 12)부터 띠 색만 입힌다 (영웅 겹 — 빛 심·바다색 가장자리·번쩍 — 없음).
const ARMY_SLOT := 6
const ROWS := SLOTS * 2
const ATLAS_W := 256
const ALL: Array[String] = ["res://data/vfx/ramp/yi_sun_sin.tres", "res://data/vfx/ramp/gwanggaeto.tres",
	"res://data/vfx/ramp/sejong.tres", "res://data/vfx/ramp/shin_saimdang.tres",  # 영웅 넷 모두 그림에 닮 (2026-12-02)
	"res://data/vfx/ramp/gwanggaeto_gold.tres",  # 광개토 금빛 띠 (1·2번·타격, 4번 낙뢰만 푸른 기본 띠, 사용자 12-09)
	"res://data/vfx/ramp/gwanggaeto_crown.tres",  # 광개토 3번 왕관 고리 쪽빛 띠 (금 없이, 12-14)
	"res://data/vfx/ramp/army_waegun.tres", "res://data/vfx/ramp/army_north.tres",  # 군대 색 (공용 기술 그림, 12-13)
	"res://data/vfx/ramp/army_garden.tres",
	"res://data/vfx/ramp/element_moss.tres", "res://data/vfx/ramp/element_leaves.tres", "res://data/vfx/ramp/element_bees.tres",  # 원소 칸 (12-22)
	"res://data/vfx/ramp/element_powder.tres",  # 나머지 전장 (12-27)
	"res://data/vfx/ramp/element_earth.tres",
	"res://data/vfx/ramp/element_snow.tres",
	"res://data/vfx/ramp/element_blizzard.tres",
	"res://data/vfx/ramp/element_ice.tres",
	"res://data/vfx/ramp/element_fire.tres",
	"res://data/vfx/ramp/element_iron.tres",
	"res://data/vfx/ramp/element_wind.tres",
	"res://data/vfx/ramp/element_typhoon.tres"]

## 띠 (왼쪽 = 어두운 곳 색, 오른쪽 = 밝은 곳 색).
@export var gradient: Gradient
## 한 장 띠 그림의 몇째 줄 (0~3, 영웅마다 다르게).
@export_range(0, 3) var row: int = 0
## 덧띠 칸 (-1 = 영웅 줄 row 그대로, 4~5 = 같은 영웅의 둘째 띠, 6~8 = 군대 색 ARMY_SLOT~, 9~20 = 원소 색 — 군대 색처럼 띠 색만). 성장 단계·짙은 띠 여부는 row(영웅)를 따른다.
@export_range(-1, 20) var slot: int = -1
## 기술 모습 성장 1단계 '물듦'부터 쓰는 짙은 띠 (HeroLookGrowth, LookTier). 비면 기본 띠 그대로.
@export var deep: Gradient
## 군대·원소 칸: 그림의 옅은 결까지 속이 비치지 않게 하는 몫 (0 = 그림 투명도 그대로). 띠 그림의 알파에 1 - 값으로 싣는다.
@export_range(0.0, 1.0) var solid: float = 0.0
## 이 띠를 쓰는 그림들의 밝기 범위 (낮은 값, 높은 값, 굽이) → 띠의 0~1 (39). 띠 그림을 구울 때 미리 편다.
@export var fit: Vector3 = Vector3(0, 1, 1)
## 안 '다': 그림 모양대로 번지는 더하기 빛 세기 (0 = 끔). 빛 층에 그림 자체를 한 번 더 그려 그림 종류당 그리기 +1.
@export_range(0.0, 2.0) var shape_glow: float = 0.0
## 안 '다': 빛 색 (띠의 밝은 쪽이 기본).
@export var shape_glow_color: Color = Color(0.55, 0.95, 1.0)
## 안 '다': 띠 그림이 나오는 순간 흰 번쩍 세기 (수명 앞 18%, 0 = 끔). 셰이더 값은 하나라 모든 띠 중 가장 큰 값을 쓴다.
@export_range(0.0, 1.0) var flash: float = 0.0
## 군대 칸(slot ≥ ARMY_SLOT)의 짙은 줄을 쓰는 띠: 색은 그 칸 군대 띠(ALL의 army_*.tres)의 deep — 이 자원의 gradient는 안 씀.
## 대장 영웅급 그림을 흰 쪽 없이 깊은 색 + 먹으로 (와키자카 waki_deep.tres, 사용자 12-15 '밝음보다 묵직함').
@export var army_deep: bool = false
## 빛 테 먹 (12-16 대장 효과 대비 연구 안 A): 짙은 줄의 밝은 끝을 무대 띠의 밝은 색으로 — 몸은 먹 그대로, 획 가장자리만 밝게.
## 있으면 deep 대신 쓴다. 그리기 호출 그대로 (띠 그림 한 장의 같은 줄).
@export var deep_lit: Gradient
## 빛 테 먹 밑빛 (연구 12-17 안 7: 밑빛 → 먹 몸 → 한지 테 세 겹): 그림 밑 더하기 붓 번짐(빛 층)을 이 색·세기로.
## 그림에 빛(glow)이 없던 대장도 빛 층이 생긴다 (그리기 +1 묶음). 0이면 그림 값 그대로.
@export var lit_glow: float = 0.0
@export var lit_glow_color: Color = Color(0.8, 0.74, 0.62)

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
		var base := _slot_of(r) * 2
		var deep_g := r.deep_lit if r.deep_lit else (r.deep if r.deep else r.gradient)
		for x in ATLAS_W:
			var u := pow(clampf((float(x) / (ATLAS_W - 1) - r.fit.x) / (r.fit.y - r.fit.x), 0.0, 1.0), r.fit.z)
			img.set_pixel(x, base, Color(r.gradient.sample(u), 1.0 - r.solid))
			img.set_pixel(x, base + 1, Color(deep_g.sample(u), 1.0 - r.solid))
	_atlas = ImageTexture.create_from_image(img)
	return _atlas


## 그림 밑빛 세기: 이 띠에 lit_glow가 있으면 그 값과 그림 값 중 큰 쪽.
static func glow_of(r: VfxRamp, base: float) -> float:
	return maxf(base, r.lit_glow) if r and r.lit_glow > 0.0 else base


## 그림 밑빛 색: lit_glow가 있으면 띠 색, 아니면 그림 색.
static func glow_color_of(r: VfxRamp, base: Color) -> Color:
	return r.lit_glow_color if r and r.lit_glow > 0.0 else base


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
	if ramp.slot >= ARMY_SLOT:  # 군대 색: 성장 단계 없음 (짙은 줄은 army_deep 띠만, 대장 영웅급 그림)
		return _slot_of(ramp) * 2 + (1 if ramp.army_deep else 0)
	var r := clampi(ramp.row, 0, HEROES - 1)
	return _slot_of(ramp) * 2 + (1 if deep_rows[r] > 0 else 0)


static func _slot_of(ramp: VfxRamp) -> int:
	return clampi(ramp.slot, HEROES, SLOTS - 1) if ramp.slot >= 0 else clampi(ramp.row, 0, HEROES - 1)
