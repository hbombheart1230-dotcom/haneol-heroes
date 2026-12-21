class_name AuraSlot
extends Resource
## 거인 기운 획이 나는 화면 자리 한 곳 (12-21 astra 합의: 자리는 뼈가 아니라 실제 화면에서 정한다 — 거인은 화면 위 절반을 채워
## 어깨·머리 둘레는 화면 밖이다). 값은 기준 화면 330x587 px, 실제 화면 폭에 맞춰 늘어난다.

## 획 머리가 찍히는 네모 (기준 px).
@export var rect: Rect2 = Rect2(8, 120, 70, 165)
## 획이 그어지는 쪽과 길이 (기준 px, 머리 → 바늘 끝).
@export var to: Vector2 = Vector2(0, -45)
## 옆으로 휘는 몫 (길이의 배수, +면 그어지는 쪽의 오른편으로 볼록).
@export var bend: float = 0.12
## 적 몸을 따라 좌우로 옮길지 (몸 옆·밑단 = 참, 화면 가장자리 = 거짓).
@export var follow: bool = true
