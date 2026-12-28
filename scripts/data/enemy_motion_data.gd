class_name EnemyMotionData
extends Resource
## 적 몸 움직임 생기 (EnemyMotion, 그림만 · 판정·이동 그대로). 사용자 19.0: "적한테 생동감 움직임 주는 거 어떻게 됨?"
## 걸음 재생을 실제 이동에 맞춤(발 미끄럼·제자리 뜀 없게), 몸 돌림 무게(8방향 바로 휙 대신), 무리 박자 흩기(같이 나온 적이 똑같이 걷지 않게).

const PATH := "res://data/feel/enemy_motion.tres"
static var _cache: EnemyMotionData

@export var enabled: bool = true
@export_group("걸음 맞춤")
## 달리기 한 바퀴에 가는 거리 ÷ 몸 높이(칸 크기 × 배율 × body_fill)를 이 띠 안으로 재생 빠르기를 고친다.
## 띠 밖(미끄러짐·제자리 뜀)만 고치고 안쪽은 그대로 둔다 (구운 그림 박자 존중). 잰 것: 졸병 가운데 0.79, 0.2~2.2.
@export var stride_lo: float = 0.55
@export var stride_hi: float = 1.15
@export var body_fill: float = 0.8
## 재생 빠르기 한계 (너무 바쁘거나 멈춘 듯 보이지 않게).
@export var rate_min: float = 0.4
## 잰 보폭(StrideTable)을 믿는 범위 (run 칸 크기 대비): 긴 옷자락·벌레 다리처럼 발이 안 잡혀 너무 작게 잰 시트는 위 띠 방식으로.
@export var stride_min_share: float = 0.25
@export var stride_max_share: float = 1.8
## 이보다 느리면(px/s) 걷기 대신 서기 (아주 느린 밀림에 다리만 바쁘게 도는 것).
@export var idle_below: float = 14.0
@export var rate_max: float = 4.0  # 구운 걷기는 5~8fps라 4배도 20~30fps (12-13 보폭 맞춤)
@export_group("기마·질주 (MountStride, 12-14)")
## 이 적들은 디딘 발 방식 보폭으로 재생을 딱 맞춘다 (띠·흩기 없이, 돌진·예고 달림은 실제 간 거리로).
@export var mount_ids: PackedStringArray = PackedStringArray(["fg_rider", "yodong_rider", "gu_yan_rider", "yodong_ring_rider", "manchuria_ring_rider"])
## 가장 느린 재생 (이보다 느리면 idle_below 아래에서 서기로 바뀌기 전까지 발이 붙게 아주 느리게).
@export var mount_rate_min: float = 0.03
## 재생 상한 = 한 화면 갱신에 반 바퀴(수레바퀴 착시 문턱) × 이 몫.
@export var mount_cap_share: float = 1.0
## 네 발 몸은 그림째 기울지 않는다 (MountSteady, 35): 모두 합쳐 이 각(°)까지, 눌림은 이 배율까지. 각이 음수면 끔 (예전 그대로).
@export var mount_tilt_deg: float = 1.5
@export var mount_squash_min: float = 0.985
## 큰 타를 버틴 발굽 밑의 흙. 비우면 없음.
@export var mount_brace: BossHitData
@export_group("몸 돌림 무게")
## 보는 쪽 돌리는 빠르기 상한 (°/s): 걷는 중 / 공격 겨눔 중 (겨눔은 빨리, 예고 처음에만 돈다).
@export var turn_rate_deg: float = 420.0
@export var busy_turn_rate_deg: float = 900.0
## 8방향 칸 경계를 이만큼(°) 넘어야 그림 방향을 바꾼다 (경계에서 깜빡임 없게).
@export var sticky_deg: float = 10.0
@export_group("밀린 뒤 다시 서기")
## 밀려나는 동안 몸이 밀림 반대로 젖히고 낮아졌다가 밀림이 잦아들며 곧게 선다 (밀림 빠르기 recover_full_speed px/s에서 최대).
@export var recover_tilt_deg: float = 9.0
@export var recover_crouch: float = 0.09
@export var recover_full_speed: float = 320.0
@export_group("무리 박자 흩기")
## 걷기·쉬기 그림을 박자 무리 rhythm_groups개로 나눠 (시작 칸을 한 바퀴의 1/n씩, 빠르기를 무리마다 ±rate_jitter) 같이 나온 적이
## 발맞춰 걷지 않게. 정예·중간 우두머리(무리의 우두머리)는 반 박자 엇갈려 leader_rate로 (12-09 Codex: 우두머리 하나 엇박 + 2~3 박자 무리).
@export var desync: bool = true
@export var rate_jitter: float = 0.1
@export var rhythm_groups: int = 3
@export var leader_rate: float = 0.82
@export_group("달리기 몸무게 (영웅과 같은 MoveBody, 12-13)")
## 출발 숙임·멈춤 젖힘·디딤 눌림·걸음 떠오름 (EnemyGait). 비우면 끔.
@export var gait: MoveBodyData
## 이 빠르기 몫(move_speed 대비) 넘게 가면 '가는 중' — 넘어설 때 출발 숙임, 떨어질 때 멈춤 젖힘.
@export var gait_go_ratio: float = 0.3
## 그림 갱신이 건너뛴 물리 걸음을 한 번에 따라잡는 상한 (잡몹은 두 그리기 프레임에 한 번 갱신, 물리 따라잡기 상한 4걸음 × 2).
@export var gait_max_catchup: int = 8


static func get_default() -> EnemyMotionData:
	if _cache == null:
		_cache = load(PATH) as EnemyMotionData if ResourceLoader.exists(PATH) else EnemyMotionData.new()
	return _cache
