class_name PurchaseLockTest
extends RefCounted
## 시험판 '구매 잠금 켜기' (사용자 12-22 "넣어"): 규칙 파일은 enabled=false 그대로 두고, 켠 동안만 잠금이 걸린 것처럼 본다
## (FullUnlock). 사 보기는 가짜 창구(TrialPurchaseService)이고 산 기록은 GameSettings.test_bought에 따로 둔다 —
## 진짜 구매 기록(full_unlocked·PurchaseStore)은 읽지도 쓰지도 않는다. 끄면 원래대로. 켠 동안은 '모두 열기'를 무시한다(저장값 그대로).
## 출시 빌드(디버그 아님)는 늘 꺼짐 (OpenAll과 같은 기준).


static func on() -> bool:
	return GameSettings.test_purchase_lock and TestToggles.enabled() and allowed(OS.is_debug_build())


## 이 빌드에서 쓸 수 있나. ReleaseGate가 본다.
static func allowed(debug_build: bool) -> bool:
	return debug_build


## 설정 줄: 끔 ↔ 켬. 어느 쪽이든 시험 구매는 지운다 (다시 켜면 안 산 상태부터).
static func toggle() -> void:
	GameSettings.test_purchase_lock = not GameSettings.test_purchase_lock
	GameSettings.test_bought = false
	GameSettings.save_settings()


static func value_text() -> String:
	if not GameSettings.test_purchase_lock:
		return "끔"
	return "켬·샀음" if GameSettings.test_bought else "켬"
