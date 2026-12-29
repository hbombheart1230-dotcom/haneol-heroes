class_name HeroUnlockOrder
extends Resource
## 영웅 여는 순서 (사용자 확정 2026-12-03, build/plan/hero_unlock_order.md): 처음 한 번만 — 앞 영웅이 자기 첫 전장(첫 지도 칸)을
## 보통으로 깨면 다음 영웅이 열린다. 넷이 다 열리면 규칙은 끝 (GameSettings.heroes_all_open, 다시 잠기지 않음).
## 어려움·지옥 여는 규칙(DifficultyUnlock)과 따로. 판정은 HeroUnlock.

## 끄면 모든 영웅이 처음부터 열림 (12-27~12-29 파일에서 끔).
@export var enabled: bool = true
## 한꺼번에 (사용자 12-29): 순서 첫 영웅이 첫 전장을 한 번 이기면 나머지가 모두 열린다. 끄면 옛 규칙 (앞 영웅이 이기면 다음 영웅).
@export var together: bool = false
## 여는 순서 (영웅 고르기·원정 목록의 나열 순서도 같다 — main.tscn Main.heroes).
@export var order: Array[StringName] = [&"yi_sun_sin", &"gwanggaeto", &"shin_saimdang", &"sejong"]
## 앞 영웅이 깨야 하는 난이도 단계 (0 = 보통)와 지도 칸 (0 = 첫 칸).
@export var need_level: int = 0
@export var need_slot: int = 0
## 잠긴 카드 한 줄: {hero} 앞 영웅 이름 + 으로/로, {stage} 전장 이름 + 을/를.
@export var lock_format: String = "{hero} {stage} 깨면 열립니다"
## 열릴 때 결과 화면 한 줄: {hero} 열린 영웅 이름 + 을/를. 영웅 = 한얼이 부른 위인 (사용자: '깨어났다'·'혼' 쓰지 않음).
@export var call_format: String = "한얼이 {hero} 불렀습니다"
## 한꺼번에 열릴 때 그 줄 · 전장 고르기에서 아직 안 만난 영웅들을 알리는 줄.
@export var call_together: String = "한얼이 세 영웅을 불렀습니다"
@export var wait_together: String = "새 영웅 셋 · 아래 '영웅 고르기'에서 만나세요"
## 열릴 때 소리 (결과 화면).
@export var call_sound: StringName = &"gugak_jing"
## 영웅 고르기에서 새로 열린 카드가 실루엣에서 색이 차오르는 시간(초).
@export var reveal_time: float = 1.2
## 잠긴 카드 그림 밝기 (먹 실루엣).
@export_range(0.0, 1.0, 0.01) var silhouette: float = 0.1
## 아직 어느 영웅으로도 전장을 이긴 적 없는 사람에게 순서 첫 영웅 카드에 붙는 한 줄 (규칙이 꺼져도).
@export var first_hint: String = "처음이면 순신부터"
