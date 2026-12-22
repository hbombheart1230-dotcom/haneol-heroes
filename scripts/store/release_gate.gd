class_name ReleaseGate
extends RefCounted
## 정식(출시) 빌드 관문 (순수 로직): 전체판 잠금이 켜졌는지, 상품 id가 Play Console 것과 같은지,
## 출시 빌드(디버그 아님)에서 가짜 구매·시험용 모두 열기가 막히는지 본다. 문제 글 목록이 비면 통과.
## 시험판 동안 data/monetization/full_unlock_rules.tres는 enabled=false라 이 관문에 걸린다 (그대로 둔다):
## 출시 AAB를 만들 때 tools/build/check_release_gate.gd가 이것을 불러 막는다 (tools/build/export_aab*.ps1).

## Play Console 인앱 상품 id (한 번 만들면 바꿀 수 없다).
const PRODUCT_ID := "full_unlock"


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
	for fake_setting in [false, true]:
		for play in [false, true]:
			if PurchaseService.pick_backend(fake_setting, false, play) == PurchaseService.BACKEND_FAKE:
				out.append("출시 빌드에서 가짜 구매 창구가 쓰임 (fake_store=%s, play=%s)" % [fake_setting, play])
	if OpenAll.allowed(false):
		out.append("출시 빌드에서 시험용 모두 열기가 켜질 수 있음")
	if PurchaseLockTest.allowed(false):
		out.append("출시 빌드에서 시험용 구매 잠금 스위치가 켜질 수 있음")
	return out
