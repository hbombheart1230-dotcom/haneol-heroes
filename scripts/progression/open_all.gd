class_name OpenAll
extends RefCounted
## 시험판 '모두 열기' (사용자 2026-12-08: "테스트용으로 다 열어주고 본판용으로 닫는 것도 설정에 넣어줘").
## 켜면 영웅 넷·전장 전부(만든 칸, 원정 포함)·난이도 전부가 열려 보인다. 저장 기록(깬 전장·연 단계·영웅 열림)은 건드리지 않는다:
## 열림 판정(HeroUnlock·CampaignProgress·DifficultyUnlock)이 이 값을 먼저 볼 뿐이라 끄면 원래 기록대로 보인다.
## 출시(Play) 빌드는 디버그 빌드가 아니라 늘 꺼짐 — 시험 화면도 안 보인다 (TestToggles.enabled()와 같은 기준).


## 지금 모두 열림인지. 시험판이고 설정 → 시험에서 켰을 때만.
static func on() -> bool:
	return GameSettings.test_open_all and TestToggles.enabled() and allowed(OS.is_debug_build()) and not PurchaseLockTest.on()  # 잠금 시험 중엔 무시


## 이 빌드에서 모두 열기를 쓸 수 있나 (출시 빌드 = 디버그 아님은 늘 거짓, 시험용 강제 켬(HitRecordLog.force)이 있어도). ReleaseGate가 본다.
static func allowed(debug_build: bool) -> bool:
	return debug_build
