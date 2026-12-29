class_name ReleaseGate
extends RefCounted
## 정식(출시) 빌드 관문 (순수 로직): 전체판 잠금이 켜졌는지, 상품 id가 Play Console 것과 같은지,
## 출시 빌드(디버그 아님)에서 가짜 구매·시험용 모두 열기가 막히는지 본다. 문제 글 목록이 비면 통과.
## 시험판 동안 data/monetization/full_unlock_rules.tres는 enabled=false라 이 관문에 걸린다 (그대로 둔다):
## 출시 AAB를 만들 때 tools/build/check_release_gate.gd가 이것을 불러 막는다 (tools/build/export_aab*.ps1).

## Play Console 인앱 상품 id (한 번 만들면 바꿀 수 없다).
const PRODUCT_ID := "full_unlock"
## 출시 때 무료여야 하는 범위 (사용자 12-02·12-25). 견줄 값은 여기 한곳에만 적는다 (시험도 이것을 읽음):
## 순신 1·2·3장, 나머지 영웅 1장 (칸은 0부터), 보통만. 원정·끝없는 싸움·적장 사냥은 모두 유료.
const FREE_SLOTS := {"*": [0], "yi_sun_sin": [0, 1, 2]}
const FREE_LEVELS := [0]


static func problems(rules: FullUnlockRules) -> PackedStringArray:
	var out := PackedStringArray()
	if rules == null:
		out.append("전체판 규칙 파일을 읽지 못함 (%s)" % FullUnlock.RULES_PATH)
		return out
	if not rules.enabled:
		out.append("전체판 잠금이 꺼져 있음 (full_unlock_rules.tres enabled=false: 시험판 값)")
	if rules.product_id != PRODUCT_ID:
		out.append("상품 id가 다름: '%s' (Play Console: '%s')" % [rules.product_id, PRODUCT_ID])
	if rules.price_fallback == "" or rules.launch_price_fallback == "":
		out.append("가격 대체 글이 비어 있음")
	out.append_array(range_problems(rules))
	for id in SideMode.ORDER:
		out.append_array(side_problems(SideMode.data(id), id))
	for fake_setting in [false, true]:
		for play in [false, true]:
			if PurchaseService.pick_backend(fake_setting, false, play) == PurchaseService.BACKEND_FAKE:
				out.append("출시 빌드에서 가짜 구매 창구가 쓰임 (fake_store=%s, play=%s)" % [fake_setting, play])
	if OpenAll.allowed(false):
		out.append("출시 빌드에서 시험용 모두 열기가 켜질 수 있음")
	if PurchaseLockTest.allowed(false):
		out.append("출시 빌드에서 시험용 구매 잠금 스위치가 켜질 수 있음")
	return out


## 규칙의 무료 범위가 FREE_SLOTS·FREE_LEVELS와 다르면 그 글 (더 풀렸든 더 잠겼든).
static func range_problems(rules: FullUnlockRules) -> PackedStringArray:
	var out := PackedStringArray()
	var heroes := FREE_SLOTS.keys()
	for k: Variant in rules.free_slots:
		if not heroes.has(String(k)):
			heroes.append(String(k))
	for h: String in heroes:
		var want: Array = FREE_SLOTS.get(h, FREE_SLOTS["*"])
		if _sorted(rules.slots_for(h)) != want:
			out.append("무료 전장 칸이 다름 (free_slots): %s %s (출시: %s)" % [h, rules.slots_for(h), want])
	if _sorted(rules.free_difficulty_levels) != FREE_LEVELS:
		out.append("무료 난이도가 다름 (free_difficulty_levels): %s (출시: %s)" % [rules.free_difficulty_levels, FREE_LEVELS])
	if rules.expedition_free:
		out.append("원정이 무료로 풀려 있음 (expedition_free=true)")
	return out


## 곁 모드(끝없는 싸움·적장 사냥) 하나: 맛보기까지 없이 유료인가.
static func side_problems(d: SideModeData, id: StringName) -> PackedStringArray:
	if d == null:
		return PackedStringArray(["곁 모드 자료를 읽지 못함: %s" % id])
	if d.free or d.free_steps > 0:
		return PackedStringArray(["곁 모드가 무료로 풀려 있음: %s (free=%s, free_steps=%d)" % [id, d.free, d.free_steps]])
	return PackedStringArray()


static func _sorted(list: PackedInt32Array) -> Array:
	var out := Array(list)
	out.sort()
	return out
