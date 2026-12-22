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
## 고리 (붓 고리 그림)와 몸 번쩍 색. 12-17 메인 '금=기꺾만' (Codex·Claude·Gemini 검토가 우두머리 금빛 후광 지적) → 금빛에서 쇠빛 흰색.
@export var color: Color = Color(0.9, 0.95, 1.0)
@export var ring_radius: float = 150.0
## 몸을 이 배율로 밝힌다 (금빛 번쩍, EnemySprite.flash_color).
@export var body_glow: Color = Color(1.5, 1.6, 1.8)
## 창이 열리는 순간 '지금 받아쳐라' 흰 먹 신호 (메인 12-10, 금빛·빨강 아님): 몸에 붙은 짧은 흰 붓 고리 + 칼 쪽 흰 붓 획 번쩍.
## 고리 반지름 = 몸 반지름 × size_mult × cue_ring_k. 0초면 끔. 시뮬에선 안 그림.
@export var cue_color: Color = Color(1.0, 1.0, 1.0, 0.95)
@export var cue_time: float = 0.25
@export var cue_ring_k: float = 1.6
## 칼 쪽 번쩍 (영웅 쪽으로 가슴 높이에서 뻗는 짧은 흰 획): 길이(몸 반지름 배율), 굵기 px.
@export var cue_glint_len: float = 2.2
@export var cue_glint_width: float = 14.0
## 고리 둘(창 고리·몸 고리) 대신 무기 끝 흰 붓 빛살을 쓰는 적 id (WeaponCueFx, 12-23 — 와키로 먼저 보고 사용자가 정하면 모두).
## 몸 번쩍·영웅 쪽 흰 획은 그대로.
@export var weapon_cue: PackedStringArray = PackedStringArray()
## 빛살 길이·굵기 (몸 반지름 × 그림 배율의 배수).
@export var weapon_cue_len: float = 3.4
@export var weapon_cue_width: float = 0.42
