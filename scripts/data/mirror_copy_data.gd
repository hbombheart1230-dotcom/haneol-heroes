class_name MirrorCopyData
extends Resource
## 영웅 그림자 사본 값 (ShadowMirror, 적 다양화 4묶음 12-08 — 명량 중간 '그림자' myeong_shadow):
## 그 판 영웅의 먹빛 사본이 영웅이 지나간 길을 delay초 늦게 따라오며 평타·내닫기를 그대로 되풀이한다.
## 되풀이한 내닫기 끝 자리에 영웅이 아직 있으면 맞는다 (평타 되풀이는 swing_hits일 때만) — 내닫은 자리에 서 있으면 제 그림자에 맞음 (내닫고 한 걸음, 방향 비틀기).
## 그림자 중간이 쓰러지면 사본도 사라진다 (먼저 잡을 것). 보통에서도 켬 (정체성 장치).

## 사본이 늦는 시간(초). 이 시간이 곧 예고 (영웅 제 동작이 먹 사본으로 되풀이된다).
@export var delay: float = 0.5
## 되풀이 평타: 영웅이 쳤던 자리에서 친 쪽으로 이만큼(px) 앞이 가운데.
@export var strike_reach: float = 50.0
## 되풀이 평타·내닫기 끝 자리에서 이 거리(px) 안에 영웅이 있으면 맞는다.
@export var hit_radius: float = 70.0
## 되풀이 평타도 맞히는지 (끄면 먹 획만 — 짝 측정 12-08: 평타 되풀이까지 맞히면 명량 보통 miss50 28.6 → 7.9, 제자리 치기마다 맞음).
@export var swing_hits: bool = false
@export var damage: int = 6
## 한 번 맞힌 뒤 이 시간(초)은 다시 맞히지 않는다 (연타 평타가 잇달아 깎지 않게).
@export var hit_cooldown: float = 2.0
## 난이도별 (보통·어려움·지옥) 다시 맞히기까지. 비면 hit_cooldown.
@export var hit_cooldown_by_level: PackedFloat32Array = PackedFloat32Array()
## 1인 난이도에서는 내닫기마다가 아니라, 그림자 중간이 제 공격을 한 번(이어치기까지 하나) 친 뒤에 시작한 첫 내닫기만 되풀이한다.
## (12-28 봇: 명량 보통 넷째 물결 피해의 46%가 사본이었다.) 비면 늘 내닫기마다.
@export var after_strike_by_level: PackedInt32Array = PackedInt32Array()
@export_group("칠 자리")
## 내닫기가 끝나자마자 칠 자리에 여느 적 예고와 같은 붉은 붓 원 (크기 = hit_radius, 치는 순간까지).
## (12-28~12-30에는 무대 원소 색 초록 번짐이라 위험으로 안 읽혔다.)
@export var show_mark: bool = false
@export_group("")
## 사본 먹빛 (영웅 그림을 이 색으로 물들임 — 빨강은 예고 전용이라 먹만).
@export var color: Color = Color(0.05, 0.04, 0.07, 0.62)
@export_group("치켜듦")
## 되풀이 내닫기로 치기 이만큼(초) 전에 사본이 치켜들며 밝아지고 예고 소리가 난다 (12-25: 소리·번쩍임·바닥이 하나도 없던 공격). 0 = 끔.
@export var cue_lead: float = 0.35
## 치켜든 키 (배율)와 마지막 순간의 빛 (한지빛 — 빨강 아님).
@export var cue_rise: float = 1.22
@export var cue_color: Color = Color(1.0, 0.95, 0.82, 0.95)
## 예고 소리는 영웅이 칠 자리에서 이만큼(px) 안에 있을 때만 (내닫을 때마다 울리지 않게).
@export var cue_sound_px: float = 150.0

@export_group("")
## 되풀이 평타·내닫기의 먹 획 (Feedback.vfx_stroke): 길이(평타)·굵기·남는 시간.
@export var stroke_px: float = 90.0
@export var stroke_width: float = 12.0
@export var stroke_time: float = 0.2
@export var stroke_color: Color = Color(0.08, 0.06, 0.1, 0.75)
