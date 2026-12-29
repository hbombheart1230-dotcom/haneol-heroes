class_name HeroUnlock
extends RefCounted
## 영웅 순서대로 열기 판정 (순수 로직, 규칙은 data/progression/hero_unlock_order.tres — HeroUnlockOrder).
## 열림: 규칙 꺼짐 · 넷 다 열린 저장(GameSettings.heroes_all_open) · 전체판 구매 · 순서 첫 영웅 ·
##        바로 앞 영웅이 자기 첫 전장(need_slot)을 보통(need_level)으로 이김 (DifficultyUnlock.cleared_at) ·
##        제 첫 전장을 이미 이긴 영웅 (사서 먼저 해 본 영웅은 환불 뒤에도 무료 첫 전장을 할 수 있게, 메인 12-25).
## 한꺼번에 (together, 사용자 12-29): 누구로든 제 첫 전장을 이긴 기록이 있으면 모두 열림. 새 저장은 순신뿐이니 곧 "순신이 한산도를 이기면",
##        12-27~12-29에 다른 영웅부터 하던 저장은 다시 잠기지 않는다.
## 넷이 다 열리는 순간 heroes_all_open을 켠다 (저장은 부른 쪽) — 그 뒤로는 기록과 상관없이 열림.

const RULES_PATH := "res://data/progression/hero_unlock_order.tres"
const PURCHASE_PATH := "res://scripts/progression/full_unlock.gd"  # 전체판 구매 (feat/full-unlock, 들어오면 자동으로 이어짐)

static var _rules: HeroUnlockOrder
## 시험에서 규칙을 바꿔 끼운다 (null이면 파일 규칙).
static var rules_override: HeroUnlockOrder = null


static func rules() -> HeroUnlockOrder:
	if rules_override:
		return rules_override
	if _rules == null:
		_rules = load(RULES_PATH)
	return _rules


static func bought() -> bool:
	if not ResourceLoader.exists(PURCHASE_PATH):
		return false
	var s: Script = load(PURCHASE_PATH)
	if s == null or not s.get_script_method_list().any(func(m: Dictionary) -> bool: return m.get("name", "") == "owned"):
		return false
	return bool(s.call("owned"))


## 순서 규칙이 아직 걸려 있나 (꺼짐·다 열림·구매·시험판 모두 열기면 false).
static func enforcing() -> bool:
	var r := rules()
	return r != null and r.enabled and not GameSettings.heroes_all_open and not bought() and not OpenAll.on()


static func is_open(hero: HeroData, heroes: Array) -> bool:
	if hero == null or not enforcing():
		return true
	var order := rules().order
	var i := order.find(hero.id)
	if rules().together:
		return i <= 0 or _any_won(heroes)
	if i <= 0:  # 첫 영웅, 또는 순서에 없는 영웅 (새로 더한 영웅이 실수로 영영 잠기지 않게)
		return true
	var prev := _by_id(heroes, order[i - 1])
	if prev == null or prev.campaign == null or rules().need_slot >= prev.campaign.ids().size():
		return true
	return _won_first(prev) or _won_first(hero)


## 이 영웅이 제 첫 전장(need_slot)을 need_level 이상으로 이겼나.
static func _won_first(h: HeroData) -> bool:
	var ids := h.campaign.ids() if h.campaign else ([] as Array[StringName])
	var need := rules().need_slot
	if need >= ids.size():
		return false
	return range(rules().need_level, 3).any(func(l: int) -> bool: return DifficultyUnlock.cleared_at(h.id, l).has(String(ids[need])))


static func _any_won(heroes: Array) -> bool:
	return heroes.any(func(h: Variant) -> bool: return h is HeroData and _won_first(h))


## 영웅 고르기 카드의 처음 안내 한 줄: 순서 첫 영웅에게만, 어느 영웅으로도 전장을 이긴 적 없을 때. 없으면 "".
static func first_hint(hero: HeroData) -> String:
	var r := rules()
	if r == null or hero == null or r.order.is_empty() or hero.id != r.order[0] or not GameSettings.cleared_stages.is_empty():
		return ""
	for ids: PackedStringArray in GameSettings.hero_cleared.values():
		if not ids.is_empty():
			return ""
	return Loc.t(r.first_hint)


## 고를 수 있는 영웅만 (원정 목록·전장 고르기의 영웅 바꾸기).
static func open_heroes(heroes: Array) -> Array[HeroData]:
	var out: Array[HeroData] = []
	for h in heroes:
		if h is HeroData and is_open(h, heroes):
			out.append(h)
	return out


## 잠긴 영웅 id → 그 카드 한 줄 ("순신으로 한산도를 깨면 열립니다"). 영웅 고르기가 받는다.
static func locks(heroes: Array, stages: Array) -> Dictionary:
	var out := {}
	if not enforcing():
		return out
	var order := rules().order
	for h in heroes:
		var hd := h as HeroData
		if hd == null or is_open(hd, heroes):
			continue
		var prev := _by_id(heroes, order[0 if rules().together else order.find(hd.id) - 1])
		if prev == null:
			continue
		var sid: StringName = prev.campaign.ids()[rules().need_slot]
		var st := Loc.t(_stage_title(prev, sid, stages))
		out[String(hd.id)] = Loc.t(rules().lock_format).format({
			"hero": Loc.t(prev.display_name) + Josa.ro(prev.display_name), "stage": st + Josa.reul(st)})
	return out


## 열린 영웅 id들 (전·후를 견줘 이번 판에 새로 열린 영웅을 찾는다).
static func open_ids(heroes: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for h in open_heroes(heroes):
		out.append(String(h.id))
	return out


## 판 끝 기록 뒤: before(open_ids)와 견줘 새로 열린 영웅. 넷이 다 열렸으면 heroes_all_open을 켠다. 없으면 null.
static func after_record(before: PackedStringArray, heroes: Array) -> HeroData:
	if not enforcing():
		settle(heroes)  # 산 채로 이겼다: 환불 뒤에도 열린 채, 뒤늦은 '새 영웅' 연출도 없이
		return null
	var fresh: HeroData = null
	var all := true
	for h in heroes:
		var hd := h as HeroData
		if hd == null or not hd.playable:
			continue
		var open := is_open(hd, heroes)
		all = all and open
		if open and not before.has(String(hd.id)) and fresh == null:
			fresh = hd
	if fresh:
		GameSettings.hero_unlock_pending = String(fresh.id)  # 규칙이 아래에서 닫혀도 고르기 화면 연출은 한 번 (검토: 넷째 세종)
	if all:
		GameSettings.heroes_all_open = true
	return fresh


## 결과 화면 한 줄 ("한얼이 광개토를 불렀습니다").
static func call_line(hero: HeroData) -> String:
	if hero == null:
		return ""
	if rules().together:
		return Loc.t(rules().call_together)
	return Loc.t(rules().call_format).format({"hero": Loc.t(hero.display_name) + Josa.reul(hero.display_name)})


## 전장 고르기 안내 줄: 새로 열렸는데 아직 영웅 고르기에서 못 본 영웅이 있으면 어디서 만나는지. 없으면 "".
static func waiting_line(heroes: Array) -> String:
	var h := _by_id(heroes, StringName(GameSettings.hero_unlock_pending))
	if not rules().enabled or h == null or GameSettings.hero_unlock_seen.has(String(h.id)):
		return ""
	if rules().together and reveals(heroes).size() == rules().order.size() - 1:
		return Loc.t(rules().wait_together)
	return Loc.t("새 영웅 {hero} · 아래 '영웅 고르기'에서 만나세요").format({"hero": Loc.t(h.display_name)})


## 영웅 고르기에서 열림 연출을 아직 안 본, 열린 영웅 (순서 첫 영웅은 빼고). 없으면 &"".
static func pending_reveal(heroes: Array) -> StringName:
	if not rules().enabled:  # 순서 규칙을 끈 판: 옛 저장에 남은 '새 영웅' 표시도 쓰지 않는다
		return &""
	var p := GameSettings.hero_unlock_pending
	if p != "" and not GameSettings.hero_unlock_seen.has(p) and _by_id(heroes, StringName(p)) != null:
		return StringName(p)
	if not enforcing() or rules().together:  # 한꺼번에: 열린 그 판의 표시(pending)만. 다 연 옛 저장은 연출 없음 (본 기록이 비어 있어도)
		return &""
	var order := rules().order
	for i in range(1, order.size()):
		var h := _by_id(heroes, order[i])
		if h and is_open(h, heroes) and not _won_first(h) and not GameSettings.hero_unlock_seen.has(String(h.id)):  # 이미 이겨 본 영웅은 '새로 열린' 영웅이 아니다
			return h.id
	return &""


## 한꺼번에: 이미 누군가 제 첫 전장을 이긴 저장이면 '다 열림'을 적는다 (구매 창처럼 영웅 목록을 모르는 곳도 알게, 환불 뒤에도 그대로).
static func settle(heroes: Array) -> void:
	if rules().enabled and rules().together and not OpenAll.on() and _any_won(heroes):
		GameSettings.heroes_all_open = true


## 영웅 고르기에서 함께 색이 차오를 영웅들 (한꺼번에면 첫 영웅 빼고 아직 못 만난 모두). 없으면 빔.
static func reveals(heroes: Array) -> PackedStringArray:
	var first := pending_reveal(heroes)
	if first == &"":
		return PackedStringArray()
	if not rules().together:
		return PackedStringArray([String(first)])
	return PackedStringArray(rules().order.slice(1).filter(func(id: StringName) -> bool:
		return _by_id(heroes, id) != null and not GameSettings.hero_unlock_seen.has(String(id))))


static func _by_id(heroes: Array, id: StringName) -> HeroData:
	for h in heroes:
		if h is HeroData and (h as HeroData).id == id:
			return h
	return null


static func _stage_title(hero: HeroData, id: StringName, stages: Array) -> String:
	for sl in hero.campaign.slots:
		if sl.id == id and sl.title != "":
			return sl.title
	for st in stages:
		if st is StageTheme and (st as StageTheme).id == id and (st as StageTheme).title != "":
			return (st as StageTheme).title
	var path := "res://data/stages/%s.tres" % id  # 무대 목록을 안 받았으면 (도구·시험) 파일에서
	if ResourceLoader.exists(path):
		var t := load(path) as StageTheme
		if t and t.title != "":
			return t.title
	return String(id)
