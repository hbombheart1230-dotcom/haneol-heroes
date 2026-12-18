class_name FlipbookCue
extends Resource
## 기술 한 순간에 여러 장 효과를 건다: 언제(delay)·어디(앞·옆 몫 × 반지름)·얼마나 크게(fit 몫).
## FlipbookFx.cue가 부른다. 스위치 '여러 장 효과'(FlipbookSwitch)가 '지금'이면 아무것도 안 한다.

@export var flipbook: FlipbookData
## 기술 시작 뒤 몇 초에 (정점 칸이 정점 박자에 오게: 정점 시각 − flipbook.frame_start(정점 칸)).
@export var delay: float = 0.0
## 자리: 부른 자리 + (앞 × x + 옆 × y) × 반지름.
@export var offset: Vector2 = Vector2.ZERO
## 칸 긴 변 = 반지름 × 이 값 (0이면 flipbook.size_px).
@export var fit_k: float = 0.0
## 이 단계부터 (GrowthStep 단계, 0 = 처음부터).
@export var from_stage: int = 0
## 이 단계까지만 이 cue의 그림을 낸다 (-1 = 끝까지). 겹(also)은 제 단계대로 나온다:
## 낮은 단계는 싼 그림, 큰 단계는 겹에 둔 비싼 그림으로 갈아 끼울 때 (12-18 무리 끊김: 흐름 섞기는 큰 단계에만).
@export var to_stage: int = -1
## 같이 터지는 겹 (제 delay·offset·크기로): 바닥에 남는 자국 · 퍼지는 먼지 · 튀어 떨어지는 조각을 나눠 깊이를 준다.
@export var also: Array[FlipbookCue] = []
