class_name HeroSelectFeel
extends Resource
## 영웅 고르기 화면 느낌 수치 (HeroSelect·HeroSelectFx): 숨 쉬는 크기 변화, 고를 때 연출 시간·세기. 값은 data/ui/hero_select_feel.tres.

@export_group("서 있을 때")
## 일러스트가 숨 쉬듯 커졌다 작아지는 비율 (0.012 = ±1.2%)과 빠르기(Hz).
@export var breath_amount: float = 0.012
@export var breath_hz: float = 0.45
## 기운(영웅마다 다른 둘레 효과: 물결·번개·빛 글자·꽃잎 도형) 진하기 배율. 0이면 끔
## (사용자 2026-11-30 시험판 6: "1차원적 도형 다 빼" → tres에서 0, 그림 숨쉬기만).
@export var aura_alpha: float = 0.55

@export_group("고를 때")
## 0이면 연출 없이 바로 고른다 (시험·창이 없을 때도 바로).
@export var pick_time: float = 0.8
## 앞으로 다가오는 최대 배율, 흰 번쩍 최대 진하기, 번쩍이 가장 센 때(0~1).
@export var zoom: float = 1.22
@export var flash_alpha: float = 0.75
@export var flash_at: float = 0.3
## 기운이 터지는 갈래 수(0이면 끔, 지금 tres 0), 터지는 거리 배율(카드 너비 대비).
@export var burst_count: int = 16
@export var burst_reach: float = 0.9
## 붓 획이 화면을 넘기며 들어가는 구간 (연출 뒤쪽 비율, 0.35 = 마지막 35%).
@export var wipe_part: float = 0.35
## 고르지 않은 카드가 어두워지는 정도 (0~1).
@export var others_dim: float = 0.7

@export_group("소리")
## 카드를 누를 때 소리: 그 영웅의 무기 소리(BasicAttackData.melee_hit_sfx), 비었거나 준비 중이면 이것. 값은 tres.
@export var touch_sound: StringName = &""
## 고를 때 기운이 터지는 소리 (함께 울린다, SoundBank 이름). 값은 tres.
@export var pick_sounds: Array[StringName] = []
