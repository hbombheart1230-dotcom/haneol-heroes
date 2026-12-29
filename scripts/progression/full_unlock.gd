class_name FullUnlock
extends RefCounted
## '한 번 사면 전체판' 잠금 판정 (순수 로직). 규칙은 data/monetization/full_unlock_rules.tres (FullUnlockRules),
## 샀는지는 GameSettings.full_unlocked (저장, PurchaseService가 Play 기록으로 맞춘다).
## 규칙이 꺼져 있거나 이미 샀으면 아무것도 잠기지 않는다.

const RULES_PATH := "res://data/monetization/full_unlock_rules.tres"
const LOCK_LABEL := "전체판에서 열림"

static var _rules: FullUnlockRules
## 시험에서 규칙을 바꿔 끼운다 (null이면 파일 규칙).
static var rules_override: FullUnlockRules = null
## would_open이 '샀다면'을 볼 때만 참.
static var _preview := false


static func rules() -> FullUnlockRules:
	if rules_override:
		return rules_override
	if _rules == null:
		_rules = load(RULES_PATH)
	return _rules


static func owned() -> bool:
	if _preview:
		return true
	if PurchaseLockTest.on():  # 시험 구매는 따로 (진짜 기록과 섞지 않는다)
		return PurchaseLockTest.bought()
	return GameSettings.full_unlocked


## 잠금이 지금 걸려 있나: 규칙을 켰고 아직 안 샀다.
static func enforcing() -> bool:
	var r := rules()
	return r != null and (r.enabled or PurchaseLockTest.on()) and not owned()


static func slot_locked(hero_id: StringName, slot_index: int) -> bool:
	return enforcing() and not rules().is_slot_free(hero_id, slot_index)


static func difficulty_locked(level: int) -> bool:
	return enforcing() and not rules().is_difficulty_free(level)


static func expedition_locked() -> bool:
	return enforcing() and not rules().expedition_free


## 이 영웅에게 이 전장이 지금 사야 열리는 곳인가 (제 전장 칸 또는 원정). 앞 전장을 이겨야 하는 조건은 보지 않는다.
static func stage_locked(hero: HeroData, stage_id: StringName) -> bool:
	if hero == null or hero.campaign == null or OpenAll.on():
		return false
	var i := hero.campaign.ids().find(stage_id)
	return slot_locked(hero.id, i) if i >= 0 else expedition_locked()


## 이 난이도가 사면 바로 열리는지 (산 것으로 치고 원래 조건을 본다). 구매 창을 띄울지 정할 때.
static func would_open(e: DifficultyData, hero: HeroData, owner: HeroData, progress: CampaignProgress, stage_id: StringName = &"") -> bool:
	var records := GameSettings.level_cleared.duplicate(true)
	_preview = true
	var ok := DifficultyUnlock.is_open(e, hero, owner, progress, null, stage_id)
	_preview = false
	GameSettings.level_cleared = records  # 미리 보기는 연 기록을 남기지 않는다
	return ok
