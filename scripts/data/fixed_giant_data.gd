class_name FixedGiantData
extends Resource
## 고정 거대형 우두머리 (BossFeelData.fixed_giant, 벤치마크 유형 '고정 거대형' — 명량 구루시마, 사용자 12-08 지정):
## 우두머리는 제자리(걷기·쫓기 0은 EnemyData·BossFeelData에서)이고 경기장이 움직인다 — 조류가 영웅을 늘 한쪽으로 민다 (내닫기 중엔 안 밂).
## 큰 박자(물때)가 시작될 때마다 조류가 반대로 돈다. 정해진 공격(open_after)을 친 뒤 open_time초 동안만 제대로 맞는다
## (뱃전이 낮아짐: 몸이 sink_px만큼 내려앉음). 그 밖에는 받는 피해 × closed_mult.

## 조류 세기 (px/초)와 첫 방향 (정규화해서 씀).
@export var current_speed: float = 70.0
@export var current_dir: Vector2 = Vector2.RIGHT
## 큰 박자가 시작될 때 조류를 뒤집나.
@export var flip_on_beat: bool = true
## 이 이름(EnemyAttackData.resource_name)의 공격을 친 뒤 뱃전이 낮아진다.
@export var open_after: PackedStringArray = PackedStringArray()
## 뱃전이 낮아진 시간 (초).
@export var open_time: float = 3.0
## 뱃전이 높을 때 받는 피해 배율 (0 = 그때만 맞음).
@export var closed_mult: float = 0.0
## 낮아질 때 몸이 내려앉는 깊이 (px, 그림만)와 내려앉는·올라오는 시간 (초).
@export var sink_px: float = 36.0
@export var sink_time: float = 0.25

@export_group("움직이는 거인 (오이당 12-14)")
## 깡충 뛰기(EnemyBehaviourData HOP)가 내려앉을 때마다: 먹 먼지·흔들림(0~1)·소리. 비면/0이면 없음. 피해는 없다.
@export var hop_land_vfx: SkillVfxData
@export var hop_land_shake: float = 0.0
@export var hop_land_sfx: StringName = &""
## 깡충 착지마다 발밑에 까는 장판 (12-16 거인 위협: 오이당 물웅덩이 — 밟으면 느려짐). 비면 없음. 상한은 patch.cap (오래된 것부터 지움).
@export var hop_land_patch: GroundPatchData

@export_group("뱃전 그림 (GiantDeck)")
## 켜면 낮아진 뱃전 그림(deck_low)을 몸 앞에 그리고 땅 자리에 둔다 (움직이는 거인 오이당: 진흙에 박힘). deck은 비어도 된다.
@export var deck_low_front: bool = false
## deck_low_front일 때 세로 납작 배율 (땅에 누운 웅덩이).
@export var deck_low_squash: float = 1.0
## 뱃전·낮아진 뱃전 그림 (비면 그림 없음, 기존 우두머리 그림만).
@export var deck: Texture2D
@export var deck_low: Texture2D
## 뱃전 그림 배율·자리 (우두머리 발 기준, px).
@export var deck_scale: float = 0.6
@export var deck_offset: Vector2 = Vector2(0, 30)
## 난간 앞을 갑판 널로 바꿔 전장 바닥에 잇는 값 (비면 그림 그대로).
@export var deck_floor: GiantDeckFloorData
## 포격(open_after 공격) 예고 동안 뱃전 구멍에서 나오는 포 그림과 자리 (뱃전 그림 기준 px, 배율 전).
@export var cannon: Texture2D
@export var cannon_scale: float = 0.3
@export var cannon_ports: PackedVector2Array = PackedVector2Array()
## 갈고리(PULL) 공격 때 줄 끝으로 날아가는 쇠갈고리 그림.
@export var hook: Texture2D
@export var hook_scale: float = 0.35

@export_group("부위 파괴 (GiantPart, 사용자 12-08 레이드 시범)")
## 이 이름(resource_name)의 공격을 쓰는 팔: 그 공격을 겨누거나 거두는 동안(팔이 나와 있을 때) 맞은 피해가 팔에 쌓인다. 비면 끔.
@export var part_attack: String = ""
## 팔 체력 (우두머리 최대 체력 비율). 다 깎이면 팔이 부서지고 그 공격이 사라진다.
@export var part_hp_frac: float = 0.12
## 부서질 때 우두머리 휘청 (초)과 글자.
@export var part_reel: float = 1.5
@export var part_label: String = "갈고리 팔을 꺾었다!"
## 끼운 공격이 이만큼(초) 닿지 않으면 지금 거리로 다시 고른다 (움직이지 못하는 거인이 멀리 선 영웅 앞에서 마냥 기다리지 않게).
@export var repick_after: float = 1.0
