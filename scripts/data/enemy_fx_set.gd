class_name EnemyFxSet
extends Resource
## 군대 한 벌의 지휘관 공격 이펙트 (정예·중장·대장, 겉모습만 — 판정·시간은 EnemyAttackData 그대로).
## 공격 꼴(EnemyAttackData.Kind)마다 세 칸: 예고 꾸밈(windup) · 휘두름 자취(strike) · 맞닿음 터짐(impact, 바닥 자국은 그 ground_*).
## 배열 순서 = Kind (SLAM, SHOOT, SHOCKWAVE, CONE, CHARGE, PULL, THRUST). 빈 칸(null)이면 그 꼴은 없음.
## 공격 하나에 제 칸(EnemyAttackData.windup_vfx…)이 있으면 그것이 이 벌보다 먼저다. 색: 빨강(예고 전용)·금(무력화 전용) 금지.

enum Slot { WINDUP, STRIKE, IMPACT }

@export var windup: Array[SkillVfxData] = []
@export var strike: Array[SkillVfxData] = []
@export var impact: Array[SkillVfxData] = []
## 뛰어내려 찍기(SLAM + leap, 제 몸이 예고 자리에 떨어짐)의 맞닿음: 몸 아래 바닥에서 바깥으로 번지는 고리 (가운데는 몸이 가리니).
## 비면 impact의 SLAM 칸을 몸 아래에.
@export var landing: SkillVfxData
## 그림 크기 배율 (덩치: 정예 < 중장 < 대장). 판정에 맞추는 그림은 판정 그대로.
@export var size_scale: float = 1.0
## 맞는 순간 세기 (휘두름 자취·맞닿음 터짐·우두머리 표시 터짐만, 예고는 그대로): 1 = 그대로, 1보다 크면 그만큼 크게 +
## 한 겹 더 겹쳐 진하게 + 빛 세게 (EnemyAttackFx.boosted). 구루시마 시험 스위치 '구루시마 효과' 지금 1 / 강하게 (메인 12-13).
@export var hit_boost: float = 1.0
## 내려찍기 맞닿음 터짐을 몸 아래 바닥 층에 (영웅 자리에서 터지니 영웅 몸을 덮지 않게, Codex 12-13 대마도 두목).
## 바닥 층이 덮이는 무대(명량 갑판)에서는 끄고 둔다.
@export var slam_under_bodies: bool = false
## 영웅급 큰 그림(휘두름·맞닿음 모두)을 영웅 기술 그림처럼 몸 아래 바닥 층에 (영웅·대장 몸이 늘 위, 메인 12-13 와키자카).
## 예고 꾸밈은 그대로 위 층. 바닥 층이 덮이는 무대(명량 갑판)에서는 끄고 둔다.
@export var art_under_bodies: bool = false
## 띠(찌르기·돌진·끌기) 그림 폭 배율 (판정 폭 × STRIP_WIDTH_K × 이 값). 몸 아래 큰 그림이면 넓게 (와키자카 쇠사슬 1.8).
@export var strip_width_k: float = 1.0
## 세기 단계 (시험 스위치 '구루시마 효과' 등, 메인 12-13): 지금 = 맞는 순간 그대로, 강하게 = hit_boost,
## 영웅급 = 강하게 + hero 벌의 영웅 기술 그림 수준 큰 그림 (간판·필살). 기본 영웅급.
enum Grade { NOW, STRONG, HERO }
@export var grade: Grade = Grade.HERO
## 영웅급 단계에서 먼저 쓰는 칸 (꼴마다, 빈 칸은 이 벌 칸). 비면 영웅급 = 강하게.
@export var hero: EnemyFxSet
## 영웅급 단계에서 우두머리 표시 터짐(BossMarkData.top_vfx) 대신 쓸 큰 그림 (구루시마 물때 포격 물기둥).
@export var hero_mark: SkillVfxData


## 단계 넘김 그림 (BossPhases, 옛 붉은 인장 대신): 그 대장 영웅급 붓 고리 하나 (사용자 12-14). 비면 hero 벌의 것 → 맞닿음 칸.
@export var phase: SkillVfxData
## 대장 원소 붓 획 (12-20, 스위치 '대장 원소' 새로만): 꼴마다 휘두름 그림 대신. 비면 예전 그대로.
@export var element: BossElementSet
## 무대 원소 빌리기 (12-21): element가 비면 이 판 무대 원소(StageTheme.element)를 쓴다 — 여러 장이 나눠 쓰는 정예·중장 벌용.
@export var stage_element: bool = false
## 이 판 무대 원소 (StageApply.stage가 판마다 넣고, 없으면 null).
static var stage_now: BossElementSet = null
## 무대 원소 대신 빌릴 제 전장 원소 (끝없는 싸움: 여러 전장의 정예가 한 벌판에 섞인다). 비면 stage_now. 자료에 적지 않고 사본에만 (at_home).
var home: BossElementSet


## 원소 붓 획을 고를 원소: 제 것, 없으면 (빌리기 켰을 때) 무대 것.
func element_set() -> BossElementSet:
	if element != null:
		return element
	if not stage_element:
		return null
	return home if home != null else stage_now


## 제 전장 원소 el을 빌리는 사본. 제 원소가 있거나 빌리지 않는 벌이면 그대로.
func at_home(el: BossElementSet) -> EnemyFxSet:
	if el == null or element != null or not stage_element:
		return self
	var c := duplicate() as EnemyFxSet
	c.home = el
	return c


## 맞는 순간 세기 배율 (단계 '지금'이면 1).
## 공격 제 그림(EnemyAttackData.*_vfx) 중 영웅급 단계에서만 쓰는 것 (시마즈 판자·소다 항아리 고리 등). 다른 단계면 벌 칸으로.
@export var hero_only: Array[SkillVfxData] = []
## 띠 표시(양옆 띠·한 줄 띠)에 제 그림이 없을 때 띠를 따라 긋는 붓 획 (12-23: 띠가 맞는데 아무것도 안 보였다). 모든 벌에 있어야 한다 (test_no_blank_lanes).
@export var band_piece: BandPieceData
## 띠 표시(BossMarkData.band_fx)에 그을 띠 그림. 비면 그 적 원소의 붓 획, 그것도 없으면 벌의 돌진·찌르기·끌기 띠 (BandMarkFx).
@export var band_vfx: SkillVfxData
## 군대 색 (공용 기술 그림 MoveVfxTable을 물들이는 띠, data/vfx/ramp/army_*.tres: 왜군 보라·북방 청록·초충도 풀빛 — 먹 → 짙은 색 → 색 → 옅은 색 → 흰, 빨강·금 없음).
## 비면 기술 그림은 회색 그대로.
@export var move_ramp: VfxRamp
## 대장 기술 효과 공통 틀 (BossFxFrame, 사용자 12-15 영웅 3·4단계 급): 걸면 휘두름·맞닿음·표시·단계 넘김 그림을 틀에 맞춘 사본으로.
## 대장마다 다른 것은 그림과 아래 두 색뿐. 비면 예전 그대로.
@export var frame: BossFxFrame
## 틀이 입히는 그림 색 띠 (깊은 색, 흰 없음 — 와키 waki_deep). 비면 그림 색 그대로.
@export var frame_ramp: VfxRamp
## 틀이 만드는 바닥 먹 웅덩이 색 (깊은 색 먹, 빨강·금 아님).
@export var ground_tint: Color = Color(0.1, 0.08, 0.12, 0.7)


## 맞는 순간을 그림 대신 그물·셰이더로 (30, BossHitFx): 기술(move_name, 비었으면 resource_name)이나 갈아 끼울 원래 그림(표시·착지 SkillVfxData)
## → BossHitData, 무기가 도는 한 획이면 ElementStrokeData. 그림에 null을 걸면 그 그림을 안 그린다. 걸린 기술은 옛 그림·획·자국을 그리지 않는다.
@export var hits: Dictionary = {}


@export_group("대장 효과 새로 (12-17, BossFxFrame.fresh)")
## 바닥 밝기 → 빛/먹: 0 = 밝은 바닥(먹 그대로, 밝은 심 작게) ~ 1 = 어두운 바닥(빛: 그림 제 색·밝은 심 크게·빛 상한 높게).
@export_range(0.0, 1.0) var light: float = 0.0
## 밝은 심·빛 색 (대장 진영빛 — 빨강·금·보라 아님).
@export var core_color: Color = Color(1.0, 0.93, 0.8)
## 어두운 바닥(light ≥ 0.5)에서 frame_ramp 대신 쓸 띠 (비면 그림 제 색).
@export var lit_ramp: VfxRamp
## 예고 자리 자국: 빨강 예고가 꺼진 자리에 바로 깔리는 바닥 그림 (그을림·균열·서리·진흙). 비면 없음.
@export var mark_art: Texture2D
## 몸↔바닥 잇는 겹: 자국에서 튀어 오르는 붓 조각 색 (밝은 바닥 = 먹·흙, 어두운 바닥 = 밝은 진영빛)과 그림 (비면 틀 link_art).
@export var link_color: Color = Color(0.12, 0.1, 0.08, 0.9)
@export var link_art: Array[Texture2D] = []
## 이름에 맞는 그림으로 바꿔 끼우기 (새로만): {지금 그림 → 새 그림} — 오시와케 징 울림 = 땅 그림 → 징 울림 고리 등.
@export var fresh_swap: Dictionary = {}
## 여러 장 효과: {한 장을 돌리기만 하던 그림 → flip_cue 단 사본} — 와키 칼바람 쓸기 등.
@export var flip_swap: Dictionary = {}


func flipped(v: SkillVfxData) -> SkillVfxData:
	if v == null or flip_swap.is_empty():
		return v
	return flip_swap.get(v, v)


func swapped(v: SkillVfxData) -> SkillVfxData:
	if v == null or frame == null or not frame.fresh:
		return v
	if fresh_swap.has(v):
		return fresh_swap[v]
	return hero.fresh_swap.get(v, v) if hero else v  # 영웅급 벌의 제 그림(SubResource)은 그 벌에 적는다


## 세우기 수(깃발 꽂기, EnemyAttackData.spawn_on_strike)의 치는 그림: 0 이상이면 잔향·바닥 먹 겹을 빼고 본 그림을 이 초만
## (꽂은 군기가 먹 웅덩이에 덮이지 않게 — 와키 12-15). 0보다 작으면 그대로.
@export var plant_decal_time: float = -1.0

var _planted := {}  # 벌마다 (plant_decal_time이 다른 벌이 같은 그림을 써도 섞이지 않게)


## 세우기 수용 사본 (plant_decal_time ≥ 0일 때, 한 번 만들어 둠). 아니면 그대로.
func planted(v: SkillVfxData) -> SkillVfxData:
	if v == null or plant_decal_time < 0.0:
		return v
	var kept: SkillVfxData = _planted.get(v)
	if kept == null:
		kept = v.duplicate() as SkillVfxData
		kept.stack = null
		kept.decal_time = minf(v.decal_time, plant_decal_time)
		_planted[v] = kept
	return kept


func own_allowed(v: SkillVfxData) -> bool:
	return grade == Grade.HERO or not hero_only.has(v)


func boost() -> float:
	return 1.0 if grade == Grade.NOW else hit_boost


## 영웅급 칸 (단계가 영웅급이고 hero 벌에 그 칸이 있을 때만).
func hero_slot(slot: Slot, kind: int) -> SkillVfxData:
	return hero.get_slot(slot, kind) if grade == Grade.HERO and hero != null else null


## 표시 터짐 그림: 영웅급이면 표시의 영웅급 그림(hero_own) → hero_mark, 아니면 표시 제 그림.
func mark_vfx(own: SkillVfxData, hero_own: SkillVfxData = null) -> SkillVfxData:
	if grade != Grade.HERO:
		return own
	if hero_own != null:
		return hero_own
	return hero_mark if hero_mark != null else own


func get_slot(slot: Slot, kind: int) -> SkillVfxData:
	var arr: Array[SkillVfxData] = windup if slot == Slot.WINDUP else (strike if slot == Slot.STRIKE else impact)
	return arr[kind] if kind >= 0 and kind < arr.size() else null
