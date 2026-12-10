class_name CoachMarkData
extends Resource
## 조작 안내 화면(코치마크) 한 곳: 화면을 어둡게 하고 한 곳을 밝혀 짧은 이름표로 가리킨다.
## 글은 한국어 짧게, 외래어·순서 번호 없음 (단추는 이름이나 자리·모양으로 부른다), 붉은색 안 씀.

enum Kind { HUD, GESTURE }

@export var kind: Kind = Kind.HUD
## HUD: 밝힐 곳 이름 (CoachTargets: hero_badge · skills · settings). GESTURE는 비움.
@export var target: StringName = &""
## 이름표 제목(금빛 한두 낱말)과 아래 작은 설명 한 줄.
@export var title: String = ""
@export var sub: String = ""
## GESTURE: 손가락 자리와 (있으면) 가는 쪽, 화면 비율 (0~1).
## HUD: 이름표를 밝힌 곳에서 이만큼 더 내린다 (위쪽 가운데 안내 글을 피할 때).
@export var label_drop: float = 0.0
@export var finger_at: Vector2 = Vector2(0.5, 0.6)
@export var arrow_to: Vector2 = Vector2.ZERO
