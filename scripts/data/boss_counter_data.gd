class_name BossCounterData
extends Resource
## 우두머리 카운터 신호 (BossCounter, 사용자 12-08 레이드): EnemyAttackData.counter_cue가 켜진 공격은 예고를 시작할 때
## window초 동안 금빛으로 번쩍인다 (빨강 아님). 그 창 안에 영웅 반격(3번)이 우두머리에 맞으면 무력화 게이지를 크게 깎고 휘청인다.
## 창이 열리면 회피 없이도 반격 단추가 나간다 (SkillCaster.open_counter). 반격 피해 자체는 그대로.

## 금빛 창 (초, 0.4~0.6).
@export var window: float = 0.5
## 받아치기 휘청을 건 뒤 이만큼(초)은 받아쳐도 휘청(공격 취소) 없이 게이지만 깎는다 — 취소된 공격을 곧장 다시 걸 때마다 받아쳐 우두머리가 못 치게 묶는 것 막기 (구루시마 세종 16초). 창·게이지 깎기는 그대로라 싸움 길이는 안 늘어난다 (명량 smoke 시간 한도, 12-09).
@export var min_interval: float = 3.0
## 반격이 맞으면 깎는 무력화 게이지 (게이지 크기 비율).
@export var chip_frac: float = 0.6
## 반격이 맞으면 휘청 (초, 공격 취소).
@export var reel: float = 1.0
## '받아쳤다!' 글 색. 12-17 메인 '금=기꺾만' → 금빛에서 쇠빛 흰색.
@export var color: Color = Color(0.9, 0.95, 1.0)
## '지금 받아쳐라' 신호 = 몸 전체를 이 배율로 밝힌다 (EnemySprite.flash_color) + 반격 단추의 시간 테. 고리·빛살·칼 획은 없다
## (12-23: 난전에서 먼저 보이는 것은 몸 번쩍뿐이었다).
@export var body_glow: Color = Color(1.5, 1.6, 1.8)
