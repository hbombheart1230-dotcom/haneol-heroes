class_name ShotLobData
extends Resource
## 포탄 포물선 그림 (사용자 12-08 "대포알도 안 보인다"): 내려치기 예고(떨어질 자리 원)의 끝 flight초 동안 쏜 자리에서
## 원 가운데로 포탄이 포물선으로 날아와 원이 터질 때 닿는다. 그림만 — 판정·피해·예고 시간은 공격 자료 그대로.
## 쓰는 곳: EnemyAttackData.lob (명량 '화포 한 방'), LaneStrikeData.lob (한산 포격선). 그리기는 CannonLob.

## 날아오는 시간(초): 예고 끝 이 몫에 보인다 (예고보다 길면 예고 처음부터).
@export var flight: float = 0.75
## 가장 높이 뜨는 높이(px, 화면 위쪽으로).
@export var height: float = 190.0
## 쏘는 자리: 쏜 몸에서 이만큼 위 (포구).
@export var muzzle_up: float = 40.0
## 포탄 반지름(px)·먹 몸·종이빛 테두리 (어두운 바다·밝은 갑판 모두 읽히게)·위 빛 한 점.
@export var ball_radius: float = 13.0
@export var ball_color: Color = Color(0.07, 0.06, 0.08, 1.0)
@export var halo_mult: float = 1.6
@export var halo_color: Color = Color(0.98, 0.95, 0.86, 0.7)
@export var shine_color: Color = Color(0.95, 0.93, 0.88, 0.85)
## 뒤로 끌리는 먹 자취 (지난 길 이 몫만큼, 0~1)·굵기.
@export var trail_part: float = 0.12
@export var trail_width: float = 10.0
@export var trail_color: Color = Color(0.06, 0.05, 0.07, 0.55)
## 바닥 그림자 (떨어질 자리로 다가옴, 닿을수록 진하고 커짐).
@export var shadow_color: Color = Color(0.05, 0.04, 0.06, 0.4)
