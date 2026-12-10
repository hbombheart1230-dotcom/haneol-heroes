class_name TierLookData
extends Resource
## 등급 사다리 (12-09 Codex 대장 모습 검토, 사용자 '응'): 졸병·정예·중간 우두머리·우두머리가 한눈에 갈리게.
## 전장마다 StageTheme.tier_look으로 켠다 (비우면 예전 그대로). 겉모습만 — 판정·크기 판정은 그대로.
## 크기 사다리(정예 ×1.15·중간 ×1.35 이상·우두머리 ×1.65 이상, 그 전장 졸병 키 기준)는 적 자료 sprite_scale에 넣는다.
## 목록 값은 [졸병, 정예, 중간 우두머리, 우두머리] 순.

## 발밑 도깨비불 크기 (몸 반지름 배율, EnemyData.ghost_fire_scale 대신). 0이면 불 없음.
@export var fire_scale := PackedFloat32Array([0.0, 1.1, 1.5, 2.0])
## 테두리 두께 (화면 px). 졸병은 먹빛 가는 선, 나머지는 진영 색 (발 불꽃 색) 높은 채도 띠.
@export var rim_px := PackedFloat32Array([1.0, 2.0, 3.0, 4.0])
@export var grunt_rim := Color(0.086, 0.075, 0.102, 0.85)
## 진영 색 테두리의 채도·밝기. 중간 우두머리는 어둡고 무거운 띠 (Codex 12-09: 발 불꽃과 같은 밝은 색이면 고른 표시처럼 읽힌다).
@export var rim_sat := PackedFloat32Array([0.0, 0.8, 0.5, 0.8])
@export var rim_value := PackedFloat32Array([0.0, 0.95, 0.36, 0.95])
@export var rim_alpha: float = 0.9
## 테두리 바깥 옅은 빛 (중간 우두머리 옅게, 우두머리는 숨 쉬듯 일렁임).
## 중간 우두머리 빛은 테두리 색(어두움)이라 그림자 띠, 우두머리는 진영 색 (Codex 12-09: 0.4는 뿌옇다 → 0.28).
@export var halo := PackedFloat32Array([0.0, 0.0, 0.22, 0.28])
@export var halo_pulse := PackedFloat32Array([0.0, 0.0, 0.0, 1.0])
## 몸 채도 배율 (정예 +15%)·대비 (중간 두 단계, 우두머리 가장 짙은 어둠 옆 가장 밝은 빛).
@export var body_sat := PackedFloat32Array([1.0, 1.15, 1.15, 1.2])
@export var body_contrast := PackedFloat32Array([1.0, 1.0, 1.12, 1.22])
## 몸 밝기 더하기: 정예 한 단계 어둡게 (Codex 12-09: 창백·비침 없이).
@export var body_lift := PackedFloat32Array([0.0, -0.05, 0.0, 0.0])
## 발쪽 망령 물듦 배율 (ghost_color 알파): 정예는 발이 허옇게 비쳐 보이지 않게 줄인다.
@export var foot_ghost := PackedFloat32Array([1.0, 0.3, 1.0, 1.0])


## 0 졸병, 1 정예, 2 중간 우두머리, 3 우두머리.
static func tier(d: EnemyData) -> int:
	if d == null:
		return 0
	if d.is_boss:
		return 3
	if d.boss_feel != null:
		return 2
	return 1 if d.is_elite else 0


## 진영 색: 발 불꽃 색(fire_color)이 있으면 그것, 아니면 망령 색. 색상만 따고 채도·밝기는 사다리 값.
func faction_rim(d: EnemyData) -> Color:
	var c := d.fire_color if d.fire_color.a > 0.0 else d.ghost_color
	if c.a <= 0.0:
		c = d.rim_color
	var t := tier(d)
	return Color.from_hsv(c.h, rim_sat[t], rim_value[t], rim_alpha)


## 재질에 이 등급 값을 넣는다 (EnemyLook이 다른 값을 다 넣은 뒤에 부른다).
## 정예 성질(affix)이 있으면 그 테두리 색·더 두께가 이긴다 (성질이 보이는 표시, 독립 검토 12-09).
func apply(m: ShaderMaterial, d: EnemyData, affix: EliteAffixData = null) -> void:
	var t := tier(d)
	m.set_shader_parameter("rim_clean", 1.0)
	m.set_shader_parameter("rim_color", affix.rim_color if affix else (grunt_rim if t == 0 else faction_rim(d)))
	var add := affix.rim_width_add * d.sprite_scale if affix else 0.0  # 성질 더 두께(텍스처 px)를 화면 px로
	m.set_shader_parameter("rim_width", (rim_px[t] + add) / maxf(d.sprite_scale, 0.1))
	m.set_shader_parameter("halo_alpha", halo[t])
	m.set_shader_parameter("halo_pulse", halo_pulse[t])
	m.set_shader_parameter("body_sat", float(m.get_shader_parameter("body_sat")) * body_sat[t])
	m.set_shader_parameter("body_contrast", float(m.get_shader_parameter("body_contrast")) * body_contrast[t])
	m.set_shader_parameter("body_lift", float(m.get_shader_parameter("body_lift")) + body_lift[t])
	var g := m.get_shader_parameter("ghost_color") as Color
	m.set_shader_parameter("ghost_color", Color(g.r, g.g, g.b, g.a * foot_ghost[t]))


func fire(d: EnemyData) -> float:
	return fire_scale[tier(d)]
