class_name FoeMark
extends RefCounted
## 거듭 꽂히는 벼락이 쫓는 적의 자리 (32): 살아 있고 보이면 지금 발밑, 쓰러졌거나 숨었으면 마지막으로 본 자리.
## 판정(물리 틱)이 읽는다 — 그림(StandBoltFx)은 따로 쫓아, 그림이 없어도 맞는 곳이 같다.

var foe: Enemy
var at: Vector2
var from := Vector2.ZERO  ## 기술을 낸 자리 (변형이 닿는 340의 가운데)
var known := {}  ## 누를 때 기둥 둘레였던 적들 (번호)
var big := false  ## 정예부터 (쓰러진 뒤에도 안다)


static func on(en: Enemy) -> FoeMark:
	var m := FoeMark.new()
	m.foe = en
	m.at = en.global_position
	m.big = StrongestFoe.rank(en) > 0
	if en.is_inside_tree():  # 틱마다 적어 둔다: 꽂히기 전에 쓰러지거나 숨어도 마지막으로 보인 자리 (그림과 같은 곳)
		en.get_tree().physics_frame.connect(m._step)
	return m


func _step() -> void:
	now()


func now() -> Vector2:
	if here(foe):
		at = foe.global_position
	return at


## 기둥이 칠 때 이 적의 몫 (at = 지금 꽂힌 자리). 꽂힌 적은 늘 제 몫.
func share(l: LightningSkill, en: Enemy, spot: Vector2) -> float:
	if l.leap_count > 0:
		return 1.0
	if l.pillar_grow > 1.0:  # 벼락 기둥: 꽂힌 적과 둘레 적의 몫이 다르다
		return l.pillar_hit * (l.form_boss.x if big else 1.0) if en == foe else lerpf(l.pillar_near, l.pillar_side, clampf(en.global_position.distance_to(spot) / 50.0 - 1.0, 0.0, 1.0))
	if en == foe:
		return 1.0
	if big:
		return l.stand_side
	return 1.0 if known.has(en.get_instance_id()) or StrongestFoe.rank(en) > 0 else l.stand_late


## 벼락 기둥이나 튀는 벼락을 고른 낙뢰인가 (완성과 0장은 범위 규칙 밖, 31 그대로).
static func form(l: LightningSkill) -> bool:
	return l.leap_count > 0 or l.pillar_grow > 1.0


## 끌어 겨눈 원의 반경 (적 몸 빼고, 넓게 장 수마다). 그리는 원 = 고르는 원.
static func circle(l: LightningSkill) -> float:
	return l.steer_by_wide[mini(SkillGrowthData.get_default().wide_cards(l.vfx_level), l.steer_by_wide.size() - 1)] - l.aim_edge_px


## 이번 한 번의 끝 (영웅에서): 끌어 겨눴으면 조준 원의 맨 끝까지 (변형도 원 안의 적을 다 고르고 맞힌다).
static func end_of(l: LightningSkill, ctx: SkillContext) -> float:
	return maxf(l.reach_end(), l.steer_reach + circle(l) + l.aim_edge_px) if l.charge_aim and ctx.aim_steered else l.reach_end()


## 변형이 고를 수 있는 적만: 영웅에서 이번 기술의 끝(end_of) 안, 지금 화면 안. 변형이 아니면 그대로.
static func within(l: LightningSkill, foes: Array[Enemy], ctx: SkillContext) -> Array[Enemy]:
	return StrongestFoe.fair(foes, ctx.player.global_position, end_of(l, ctx)) if form(l) else foes


## 살아서 보이는 적인가 (땅굴·뛰어오른 적은 아니다).
static func here(en: Variant) -> bool:
	return is_instance_valid(en) and not en.is_queued_for_deletion() and en.health.is_alive() and not EnemyLeap.is_hidden(en)


## 기둥이 꽂힐 적 (targets는 가까운 순, 비지 않음). form = 변형: 공통 규칙대로 화면 안, 기술의 끝(end) 안에서 가장 센 적, 없으면 null (기둥 없이 여느 벼락).
## 완성은 거리와 상관없이 가장 센 적, 목책 같은 세움 것은 다른 적이 없을 때만.
static func pick(targets: Array[Enemy], from: Vector2, form: bool, end: float = StrongestFoe.PICK) -> Enemy:
	var seen := targets.filter(func(en: Enemy) -> bool: return here(en))
	if form:
		return StrongestFoe.of(StrongestFoe.fair(seen, from, end))
	var foes := seen.filter(func(en: Enemy) -> bool: return en.data == null or en.data.auto_target)
	return strongest(foes if not foes.is_empty() else (seen if not seen.is_empty() else targets))


## 가장 센 적: 대장 > 정예·중장 > 나머지, 같으면 가까운 쪽 (targets는 가까운 순).
static func strongest(targets: Array[Enemy]) -> Enemy:
	var best: Enemy = targets[0]
	var top := -1
	for en in targets:
		var rank := 0 if en.data == null else (2 if en.data.is_boss else (1 if en.data.is_elite or en.data.boss_feel != null else 0))
		if rank > top:
			top = rank
			best = en
	return best
