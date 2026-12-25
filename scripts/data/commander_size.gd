class_name CommanderSize
extends Resource
## 대장 크기 (12-13 크기 기준표, 12-14 스위치 접음): 판정은 그대로, 그림만 적 자료 art_scale (look)·3D 대장 hires_render_scale (hires).
## 정예·중장은 등급 배율을 더 곱한다 (tier, 사용자 12-13 "조금 크게").

const PATH := "res://data/feel/commander_size.tres"
## 정예·중장 조금 크게 (사용자 12-13 "정예 중장들 조금만 더 키워줘"): 등급 배율을
## 적 자료 art_scale 위에 곱한다 (그림만, 판정·닿는 거리·속도 그대로). 정예 105~110 → 115~118, 중장 120 → 130. 대장·졸병 그대로.
@export var elite_look_mult: float = 1.07
@export var mid_look_mult: float = 1.08
## 등급 배율로 올린 3D render_scale의 상한 (크기 기준표와 같은 3.5).
@export var hires_cap: float = 3.5
## 중장을 정예처럼 세운 가벼운 사본 (WavePartner)의 그림 배율: 중장의 art_scale은 우두머리 배율 1.3을 받는 것으로 맞춰져 있어,
## 그것 없이 정예 키 (117)로 서려면 0.9 × 1.3 × 1.08 ÷ 1.07.
@export var light_mid_look: float = 1.18

static var _data: CommanderSize


## 크기 기준표 (12-13): 그림만의 배율 = 적 자료 art_scale × 등급 배율.
static func look(d: EnemyData) -> float:
	return d.art_scale * tier(d) if d else 1.0


## 등급 배율 (정예·중장 조금 크게, 12-13): 중장(MidBossArt.is_mid) mid_look_mult,
## 정예(EliteArt.is_plain_elite) elite_look_mult, 그 밖(대장·졸병) 1.
static func tier(d: EnemyData) -> float:
	if _data == null:
		_data = load(PATH) as CommanderSize
	if d == null or _data == null:
		return 1.0
	if MidBossArt.is_mid(d):
		return _data.mid_look_mult
	if EliteArt.is_plain_elite(d):
		return _data.elite_look_mult
	return 1.0


## 중장 d의 가벼운 사본 c의 그림: 정예 키로 키우고, 화면 배율은 중장과 같게 (판 시작에 만든 몸·3물결이 두고 간 몸을 그대로 다시 쓴다).
static func as_light(c: EnemyData, d: EnemyData) -> void:
	var elite := tier(c)
	c.art_scale = d.art_scale * _data.light_mid_look
	if d.hires_render_scale > 0.0:
		c.hires_render_scale = hires(d) / elite


## 고해상 render_scale (0 = 3D 설정 그대로): 적 자료 hires_render_scale.
## 등급 배율로 그림이 커지면 render_scale도 같은 몫 (base = 3D 설정 값, 적 자료에 고해상이 없을 때) — S20 늘림이 그대로 (1/32 단위 올림).
static func hires(d: EnemyData, base: float = 0.0) -> float:
	if d == null:
		return 0.0
	var t := tier(d)
	var hr := d.hires_render_scale if d.hires_render_scale > 0.0 else base
	if is_equal_approx(t, 1.0) or hr <= 0.0:
		return d.hires_render_scale
	return minf(ceilf(hr * t * 32.0 - 0.001) / 32.0, _data.hires_cap)
