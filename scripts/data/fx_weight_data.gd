class_name FxWeightData
extends Resource
## 적 효과의 등급 무게 (33): 원소 붓 획(ElementStrokeFx)·맞는 순간(BossHitFx)·디버프 제 그림(쇠사슬·혀)이 같이 읽는 한 곳.
## 등급 = 영웅 성장 단계 번호 (BossFxFrame.tier). 그림만 — 판정·피해·예고·때는 그대로.

const PATH := "res://data/feel/fx_weight.tres"

## 등급(0~4)별 획 폭·조각 굵기 배율.
@export var width_by_tier: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.12, 1.25, 1.4])
## 판정 끝을 넘어도 되는 몫 (1.15 = 15%). 넘게 되면 폭 대신 진하기·막타로.
@export var over_max: float = 1.15
## 막타: 이 등급부터 마지막 획이 finish_hold초 더 머물고 (마르는 시간에서 빼서 전체 시간은 그대로) 끝이 갈라지며 마른다.
@export var finish_from: int = 3
@export var finish_hold: float = 0.06
## 갈라지며 마름: 갉음 세기·잡음 촘촘함(획을 가로지르는 결) 배율.
@export var split_erode: float = 1.5
@export var split_noise: float = 1.8
## 구성: 이 등급부터는 획·조각을 더 굵히지 않고 같은 것을 한 번 더 (획 +1, 맞는 순간·물살은 again_radius배 자리에 한 겹 더).
@export var compose_from: int = 4
@export var again_radius: float = 1.1
## 한 번 더 그리는 것이 본 것보다 늦는 초.
@export var again_late: float = 0.09

static var _cached: FxWeightData
var _hits := {}
var _copies := {}


static func data() -> FxWeightData:
	if _cached == null:
		_cached = load(PATH) as FxWeightData if ResourceLoader.exists(PATH) else FxWeightData.new()
	return _cached


func width(tier: int) -> float:
	return width_by_tier[clampi(tier, 0, width_by_tier.size() - 1)] if width_by_tier.size() > 0 else 1.0


## 획·조각의 굵기 배율: 구성으로 가르는 등급부터는 바로 아래 등급 폭 그대로. (쇠사슬·혀는 width 그대로.)
func line_k(tier: int) -> float:
	return width(mini(tier, compose_from - 1))


## 한 번 더 그리는 수 (0 또는 1).
func again(tier: int) -> int:
	return 1 if tier >= compose_from else 0


## 맞는 순간(BossHitData)에 등급 무게를 준 사본 (한 번 만들어 둠): 줄기·조각 굵기와 먼지 크기. 솟는 자리·높이는 그대로.
func hit(h: BossHitData, tier: int) -> BossHitData:
	var k := line_k(tier)
	if h == null or k <= 1.0:
		return h
	var key := "%d:%d" % [h.get_instance_id(), tier]
	var out: BossHitData = _hits.get(key)
	if out == null:
		out = h.duplicate() as BossHitData
		out.thick = h.thick * k
		out.chip_size = h.chip_size * k
		out.dust_size = h.dust_size * minf(k, over_max)
		out.step_r = h.step_r * k
		if tier >= finish_from:  # 막타: 금·그늘이 조금 더 남음 (수명 life 안에서)
			out.crack_life = minf(h.crack_life + finish_hold, maxf(h.life, h.crack_life))
			out.shade_life = minf(h.shade_life + finish_hold, maxf(h.life, h.shade_life))
		_hits[key] = out
	return out


## 4단계 한 줄 더: 본 획 옆으로 띠 폭의 side_again, 폭 thick_again. 곡선 벤 자국이 한 줄짜리면 gap_again만큼 안쪽에.
const SIDE_AGAIN := 0.3
const THICK_AGAIN := 0.45
const GAP_AGAIN := 0.18


## 획 자료(BladeCutData·PushStrokeData·FlowRibbonData·RoadFxData)의 굵기 값 props에 등급 폭을 곱한 사본 (한 번 만들어 둠).
func thick(res: Resource, tier: int, props: PackedStringArray) -> Resource:
	var k := line_k(tier)
	if res == null or k <= 1.0:
		return res
	var key := "%d:%d" % [res.get_instance_id(), tier]
	var out: Resource = _copies.get(key)
	if out == null:
		out = res.duplicate()
		for p in props:
			out.set(p, res.get(p) * k)
		_copies[key] = out
	return out


## 낱장 그림(물들임) 기술의 크기 배율 (EnemyAttackFx.play의 boost: 1보다 크면 크기 × k + 한 겹 더): 판정 밖 over_max까지.
func art_k(tier: int) -> float:
	return minf(line_k(tier), over_max)


## 낱장 그림의 막타·한 번 더: finish_from부터 finish_hold초 더 머물고, compose_from부터 같은 그림이 again_late초 뒤 작게 한 번 더.
func art(v: SkillVfxData, tier: int) -> SkillVfxData:
	if v == null or tier < finish_from or not v.has_decal():
		return v
	var key := "%d:%d" % [v.get_instance_id(), tier]
	var out: SkillVfxData = _copies.get(key)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.decal_time = v.decal_time + finish_hold
		if again(tier) > 0:
			var echo := v.duplicate() as SkillVfxData
			echo.stack = null
			echo.count = 0
			var s := v.stack.duplicate() as VfxStackData if v.stack else VfxStackData.new()
			var layers: Array[SkillVfxData] = s.layers.duplicate()
			var delays := s.delays.duplicate()
			var sizes := s.sizes.duplicate()
			delays.resize(layers.size())
			while sizes.size() < layers.size():
				sizes.append(1.0)
			layers.append(echo)
			delays.append(again_late)
			sizes.append(again_radius)
			s.layers = layers
			s.delays = delays
			s.sizes = sizes
			out.stack = s
		_copies[key] = out
	return out


## 디버프 제 그림(쇠사슬·혀)의 굵기 배율: BossDebuffData.art_k × 등급 무게, 그림 굵기 base_px가 판정 폭 × over_max까지. art_k 0 = 그대로.
func debuff(e: Enemy, base_px: float) -> float:
	var d := e.attack.data
	if d.debuff == null or d.debuff.art_k <= 0.0:
		return 1.0
	var k := d.debuff.art_k * width(tier_of(e, d))
	return clampf(k, 1.0, maxf(d.width * over_max / base_px, 1.0)) if d.width > 0.0 else maxf(k, 1.0)


## 획 가운데가 원점에서 centre, 반폭 half_w일 때 쓸 수 있는 배율: 바깥이 judged × over_max를 넘지 않게 (1 아래로는 안 줄임).
func capped(k: float, centre: float, half_w: float, judged: float) -> float:
	if half_w <= 0.0 or judged <= 0.0:
		return k
	return clampf((judged * over_max - centre) / half_w, 1.0, maxf(k, 1.0))


## 이 적의 지금 등급 (틀이 없으면 0 = 무게 없음). pilsal = 필살.
static func tier_of(e: Enemy, d: EnemyAttackData) -> int:
	var fr := EnemyAttackFx.frame_of(e.data, e.data.attack_fx) if e and e.data else null
	return fr.tier(SkillGrowthData.mode, EnemyAttackFx.is_pilsal(e, d)) if fr else 0
