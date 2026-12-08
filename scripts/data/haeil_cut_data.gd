class_name HaeilCutData
extends Resource
## 해일검기 '검사가 해일을 베어 낸다' 연출 (사용자 18.3 피드백 12-07 "여전히 파도 덩어리가 밀고 나가는 느낌이야, 연출이 필요해").
## HaeilSkill.cut에 붙인다 (비면 지금 그대로). 피해·범위·판정은 그대로 — 그림·박자·소리만 (HaeilCut).

@export_group("칼선 (놓는 순간 앞에 크게 긋는 붓 초승달, 물결이 그 칼선에서 솟는다)")
@export var slash_tex: Texture2D
## 칼선 길이(앞뒤)·폭(좌우) = 물결 판정 폭(aim_width) × 이 값. 0이면 칼선 없음.
@export var slash_len_k: float = 0.0
@export var slash_width_k: float = 1.4
## 칼선이 영웅 앞 이만큼(px)에서. 사는 시간·그어지는 시간(초, 게임 시간).
@export var slash_ahead_px: float = 70.0
@export var slash_time: float = 0.28
@export var slash_reveal: float = 0.07
## 칼선 밝기 (그림 띠 r 채널: 1 = 흰 붓 그대로, 낮을수록 짙은 먹 — 흰 물결 위에서도 보이게, 사용자 12-08 S20).
@export var slash_bright: float = 1.0
## 칼선을 물결 위에 그린다 (물결 탄을 그림 띠 층 아래로, Projectile.art_below_strips).
@export var slash_over: bool = false
## 물결이 칼선에서 태어난다 (ArtEmerge): 칼선(slash_ahead_px)보다 뒤 그림은 안 그리고, 칼선이 이 시간(게임 초) 그어진 뒤에 물이 나온다.
## 모든 칸 (칼선이 있을 때). 판정은 그대로.
@export var emerge: bool = false
@export var emerge_delay: float = 0.0
## 내딛어 베기 몸 동작 (HaeilSkill.body_motion = LUNGE일 때, 놓는 쪽으로).
@export var lunge: bool = false
## 물결이 칼선에서 늘어나며 솟는 시간 (Projectile.launch_stretch, 음수면 지금 값 그대로).
@export var launch: float = -1.0

@export_group("검기 물마루 (덩어리 대신 칼날 모양 물결 + 안에서 칼빛)")
## 물결 그림을 이것으로 (비면 그대로). 물마루 겹 수 x~y (음수면 그대로)·잔상 수·뒤 큰 물결 흐림.
@export var wave_art: Texture2D
## 그 그림의 크기(px)와 판정 비율 — 판정 칸(크기 × 비율)이 지금과 같은 px가 되게 맞춘다 (0·빈 칸이면 그대로).
@export var art_size: Vector2 = Vector2.ZERO
@export var hit_body: Rect2 = Rect2()
@export var blades: Vector2i = Vector2i(-1, -1)
@export var ghosts: int = -1
@export var back_alpha: float = -1.0
## 물결 길을 따라 지나가는 칼빛 줄 (ink_streak 같은 가는 붓 획) 수·길이(px)·사는 시간.
@export var streak_tex: Texture2D
@export var streaks: int = 0
@export var streak_len_px: float = 520.0
@export var streak_time: float = 0.22

@export_group("모았다 쏟아짐 (가득일 때)")
## 놓는 순간 짧은 슬로 (실제 초·게임 배율): 칼선이 그어지는 동안 물이 멈칫 → 쏟아진다. 판정·무적은 게임 시간이라 그대로.
@export var hold_time: float = 0.0
@export var hold_scale: float = 0.15
## 물결이 끝에서 부서지는 그림 (사는 시간의 이 비율 때 물결 자리에서 한 번). 비면 없음.
@export var break_vfx: SkillVfxData
@export var break_at: float = 0.55
@export var break_sfx: StringName = &""

@export_group("칸")
## true면 멈칫·부서짐은 다 모았을 때(가득)만, 1·2칸은 가볍게 (칼선·칼선에서 솟기·검기 물마루 그림은 늘, 사용자 12-08 '통짜로 나가').
@export var full_only: bool = true
