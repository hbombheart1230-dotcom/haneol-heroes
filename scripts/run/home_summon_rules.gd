class_name HomeSummonRules
extends RefCounted
## 주인 영웅 부르기 규칙 (순수 로직, 화면·노드 없음): 누가 주인인지, 남은 횟수. 피해는 손대지 않는다 (12-24).

var data: HomeSummonData
## 이 판에 부를 주인 영웅 (자기 전장이거나 주인이 없으면 null → 단추 없음).
var home: HeroData
var entry: HomeSummonEntry
var charges: int = 0
var used: int = 0
## 다음 한 번까지 찬 비율 (0~1, 다 차 있으면 0).
var progress: float = 0.0
var _boss_given := false


func _init(p_data: HomeSummonData = null) -> void:
	data = p_data if p_data else HomeSummonData.get_default()


## 판 시작: 이 전장의 주인 영웅을 찾고 첫 횟수를 준다. 부를 수 있으면 true.
func begin(heroes: Array, player_hero: HeroData, stage_id: StringName) -> bool:
	home = home_hero(heroes, player_hero, stage_id)
	entry = data.entry_for(home.id) if home else null
	if not data.enabled or entry == null or skill() == null:
		home = null
		entry = null
	charges = mini(data.charges_start, data.charges_max) if home else 0
	progress = 0.0
	used = 0
	_boss_given = false
	return home != null


func active() -> bool:
	return home != null


## 시계로 다시 차는 규칙인가 (HomeSummonData.recharge_rule).
func by_clock() -> bool:
	return data.recharge_rule != &"events"


## 우두머리가 나왔다: 한 번만 횟수를 더한다 (최대까지). 더했으면 true.
func on_boss() -> bool:
	if home == null or _boss_given:
		return false
	_boss_given = true
	if not by_clock():
		return refill()  # 아군 지원처럼: 이미 썼을 때만 다시 하나
	var before := charges
	charges = mini(charges + data.charges_boss, data.charges_max)
	return charges > before


## 다음 싸움 (적장 사냥은 한 판에 대장이 여럿): 대장이 나올 때마다 이미 썼으면 다시 하나.
func next_fight() -> void:
	_boss_given = false


## 시간으로 채운다 (판이 흐르는 동안만 부른다). 이번에 한 번이 다 찼으면 true.
func tick(delta: float) -> bool:
	if home == null or not by_clock() or data.recharge_time <= 0.0 or charges >= data.charges_max:
		progress = 0.0
		return false
	progress += delta / data.recharge_time
	if progress < 1.0:
		return false
	progress = 0.0
	charges += 1
	return true


## 영웅 피가 처음 25% 아래로 (LowHpRefill): 쿨 중(횟수 0)이면 바로 한 번 찬다. 이미 찼으면 그대로. 다시 찼으면 true.
func refill() -> bool:
	if home == null or charges >= 1:
		return false
	charges = 1
	progress = 0.0
	return true


## 단추 고리: 쓸 수 있으면 1, 아니면 찬 비율.
func fill() -> float:
	return 1.0 if charges > 0 else progress


func can_use() -> bool:
	return home != null and charges > 0


## 한 번 쓴다. 쓸 수 있었으면 true.
func use() -> bool:
	if not can_use():
		return false
	charges -= 1
	used += 1
	return true


## 부를 때 쓰는 기술: 주인 영웅 기술 묶음의 entry.slot 칸 그대로.
func skill() -> SkillDef:
	if home == null or home.kit == null or entry == null:
		return null
	match entry.slot:
		1:
			return home.kit.tap
		2:
			return home.kit.dash
		4:
			return home.kit.counter
	return home.kit.charge


## 판 시작 예열(FxWarmup.run extra)에 넣을 것: 이 판에 불려 올 영웅(몸·기술 묶음·평타)과 부르기 기술. 없으면 빈 배열.
static func warm_roots(heroes: Array, player_hero: HeroData, stage_id: StringName) -> Array:
	var r := HomeSummonRules.new()
	if not r.begin(heroes, player_hero, stage_id):
		return []
	return [r.home, r.skill()]


## 이 전장의 주인 영웅: 전장 목록(campaign)에 이 전장이 있는 영웅. 고른 영웅 자신이면(자기 전장) null.
static func home_hero(heroes: Array, player_hero: HeroData, stage_id: StringName) -> HeroData:
	if player_hero and player_hero.campaign and player_hero.campaign.has(stage_id):
		return null
	for h in heroes:
		var hd := h as HeroData
		if hd and hd != player_hero and (player_hero == null or hd.id != player_hero.id) and hd.campaign \
				and hd.campaign.has(stage_id):
			return hd
	return null
