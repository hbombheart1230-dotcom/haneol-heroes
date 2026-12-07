class_name ChargeBuildupData
extends Resource
## 모으기 '기 모았다 쾅' (사용자 2026-12-08 "광개토 모으기가 애들 모으는 건 잘 보이는데, 뭔가 기 모았다 쾅이 없어").
## 두 박자: 모으는 동안 몸 둘레 번개 기운이 커지고 바닥(하늘빛)이 어두워지며 소리가 차오른다 → 놓으면 끝 큰 벼락 직전
## 잠깐 멈칫 → 쾅 (큰 벼락의 멈춤·흔들림·북·땅 자국은 LightningSkill last_* 그대로, 여기선 번쩍임만 더함).
## 그림만 (판정·피해 그대로). LightningSkill.buildup에 붙인다. 비면 예전. 실행은 ChargeBuildupFx.

@export_group("번개 기운 (몸 둘레)")
## 붓 번개 획 (가로로 긴 그림).
@export var spark_art: Texture2D
## 모은 정도 0 → 1에 따라: 획 수, 몸에서의 거리(px), 획 길이(px).
@export var spark_count: Vector2i = Vector2i(2, 9)
@export var spark_radius: Vector2 = Vector2(34, 110)
@export var spark_size: Vector2 = Vector2(36, 96)
## 획을 새 자리에 다시 뿌리는 간격(초): 지지직 떨림.
@export var spark_flicker: float = 0.07
@export var spark_color: Color = Color(1, 0.85, 0.4, 0.9)
@export_group("어두워지는 하늘 (바닥 위·적 아래)")
## 화면을 덮는 먹 씻김 그림. 적·영웅·적 예고는 이 위에 그려진다 (LowHpVignette와 같은 층).
@export var sky_art: Texture2D
@export var sky_color: Color = Color(0.04, 0.03, 0.09, 1)
## 다 모았을 때 진하기, 차오르는 곡선 지수 (클수록 끝에서 몰아서).
@export var sky_max: float = 0.45
@export var sky_curve: float = 1.6
@export_group("차오르는 소리")
@export var rise_sfx: StringName = &"mat_lightning"
## 소리 간격(초)과 음높이: 모은 정도 0 → 1.
@export var rise_every: Vector2 = Vector2(0.32, 0.09)
@export var rise_pitch: Vector2 = Vector2(0.8, 1.35)
@export_group("쾅")
## 끝 큰 벼락 직전 멈칫 (실제 초, 멈춤 끈 쪽은 없음).
@export var pre_still: float = 0.08
## 큰 벼락 순간 번쩍임 (더하기 빛, 화면 전체 붓 씻김).
@export var flash_color: Color = Color(1, 0.95, 0.75, 0.5)
@export var flash_time: float = 0.18
## 쾅 뒤(또는 다 못 모으고 놓았을 때) 하늘이 밝아지는 시간(초), 놓은 뒤 쾅을 기다리는 안전판(실제 초, 보통은 쾅이 먼저).
@export var fade_time: float = 0.35
@export var hold_max: float = 2.5
