class_name JeongFormData
extends Resource
## 정음진 변형 둘의 수치 (32): 흩날리는 글자(GaleLettersFx) · 찍히는 글자(StampLetterFx). 피해 비율은 JeongeumSkill (패가 켠다).

const PATH := "res://data/vfx/jeong_forms.tres"

@export_group("흩날리는 글자 (쓸어버리기)")
@export var gale_letters: String = "ㄱㄴㅁㅅㅈㅎㅍㄹ"
## 날아가 닿는 끝 (px, 글자 크기의 0.4배를 더해 272 = 정음진 넓게 4장의 맞는 끝, 메인 12-26), 나가는 시간, 마르는 시간, 나가며 도는 각 (라디안).
@export var gale_reach: float = 237.0
@export var gale_time: float = 0.7
@export var gale_dry: float = 0.25
@export var gale_swirl: float = 1.15
## 글자 크기, 꼬리 반 굵기, 졸병이 밀리는 거리 (px).
@export var gale_px: float = 88.0
@export var gale_tail: float = 34.0
@export var gale_push: float = 90.0
## 우두머리급이 받는 몫 (떼를 쓰는 쪽이라 대장에게는 완성보다 조금 못하게).
@export var gale_boss: float = 0.08
@export_group("찍히는 글자 (몰아치기)")
@export var stamp_letter: String = "ㅂ"
## 획이 날아오는 시간, 획 사이 늦춤, 찍힌 채 머무는 시간, 마르는 시간.
@export var stamp_fly: float = 0.26
@export var stamp_step: float = 0.04
@export var stamp_stay: float = 0.5
@export var stamp_dry: float = 0.35
## 내려찍는 동안만 몸 위 (예고 테 아래): 찍히기 앞 · 뒤 초.
@export var stamp_down: float = 0.07
@export var stamp_press: float = 0.08
## 찍히기 이만큼(초) 전에 자리를 정한다 · 맞는 반지름 = 글자 크기의 이 몫 (몸 반지름은 더한다).
@export var stamp_lock: float = 0.1
## 대장이 고리를 떨쳐 깼을 때 찍히는 피해의 몫.
@export var stamp_shaken: float = 0.5
@export var stamp_hit: float = 0.3
## 글자 크기 = 적 키의 이 배 [졸병, 정예, 중장, 대장] (한 적만 맞으니 둘레를 덮지 않게).
@export var stamp_tall: PackedFloat32Array = PackedFloat32Array([1.35, 1.5, 1.75, 2.1])
## 획 반 폭 (글자 크기의 몫), 획이 떠나는 둘레 (px), 흔들림.
@export var stamp_thick: float = 0.1
@export var stamp_ring: float = 230.0
@export var stamp_shake: float = 0.3

static var _d: JeongFormData


static func get_default() -> JeongFormData:
	if _d == null:
		_d = load(PATH) as JeongFormData
	return _d
