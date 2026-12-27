class_name AllyShowData
extends Resource
## 아군 전장 사건의 모습 (메인 12-13 안 C 1단계): 판정·피해·박자는 BattleEventData 그대로, 여기엔 보이는 것만 — 누가 돕는지.
## 배(학익진 포격): 화면 옆 가장자리에 배가 떠서 포를 쏘고, 포탄이 날아가 자리에 떨어지면 포연.
## 기병(원군 돌격): 기병 무리가 줄을 따라 화면을 가로질러 달리고, 지나간 자리에 먼지·말발굽 자취.
## 화살(신기전): 화면 아래(영웅 뒤 아군 진)에서 불꼬리 화살 다발이 날아가 자리에 꽂힌다.
## 그림은 한 장의 아틀라스(atlas)에서 칸만 골라 그린다 — 한 노드·한 텍스처라 그리기가 묶인다. 사건이 쉬는 동안엔 아무것도 안 그린다.

enum Kind { SHIPS, RIDERS, ROCKETS, DRAGON, CROW, HOST }

@export var kind: Kind = Kind.SHIPS
## 모습 시험 (12-16 안 가·나·다·라, AllyLookData — 끄면 예전 그대로). 비면 없음.
@export var look: AllyLookData
## 역사 장면의 순간 겹 (가장자리 어둠·정점 물결·바닥 먹 자국, 12-16 "크게크게"). 비면 없음.
@export var moment: SetPieceMomentData
## 그림만 더하는 자리 (배·화살 무리·기병 줄을 늘림): 진짜 자리 둘레 ±extra_spread에 extra_spots개. 판정은 진짜 자리만.
@export var extra_spots: int = 0
@export var extra_spread: Vector2 = Vector2(260, 220)
## 붓 그림 아틀라스 한 장 (assets/vfx/ally/ally_fx.png) — 아래 칸들은 이 그림 안의 자리.
@export var atlas: Texture2D
@export var body_region: Rect2 = Rect2(0, 0, 512, 352)
@export var shot_region: Rect2 = Rect2(512, 544, 128, 128)
## 날아가는 것의 따로 그림 (있으면 아틀라스 칸 대신 — 초충도 장면 나비 12-16: 기술 나비와 다른 그림, 색 안은 그림 한 줄로 바꿈).
@export var shot_tex: Texture2D
@export var puff_region: Rect2 = Rect2(768, 352, 256, 256)
@export var trail_region: Rect2 = Rect2(0, 544, 512, 64)

@export_group("몸 (배·기병 무리)")
## 몸 그림 폭(px, 월드). 높이는 칸 비율 그대로. 배는 자리마다 하나 (최대 body_count), 기병은 줄마다 무리 body_count개.
@export var body_width: float = 220.0
@export var body_count: int = 3
## 배: 화면 가장자리에서 안쪽으로 들어온 거리(px, 음수면 반쯤 밖). 기병: 무리끼리 줄 방향 간격(px).
@export var body_inset: float = 30.0
@export var body_gap: float = 150.0
## 예고 시작부터 몸이 드러나는 시간, 친 뒤 그대로 있는 시간, 사라지는 시간(초).
@export var fade_in: float = 0.35
@export var hold: float = 0.3
@export var fade_out: float = 0.7
## 기병: 줄 길이 + 양 끝 여유를 이 시간(초)에 달린다. 무리 한가운데가 줄 가운데를 지나는 때 = 치는 순간.
@export var sweep_time: float = 1.1
## 기병: 달리는 흔들림 (px, 번/초). 배: 물결 흔들림 (px, 번/초).
@export var bob: Vector2 = Vector2(6.0, 7.0)
## 기병: 무리를 줄 반폭 × 이 비율씩 가로로 벌린다. 무리마다 흔들림 시차(초).
@export var lane_spread: float = 0.55
@export var bob_phase: float = 0.13
## 배: 포구 자리 (몸 크기 비, 뱃머리 쪽 +x·위 -y).
@export var muzzle_offset: Vector2 = Vector2(0.42, -0.05)

@export_group("배 움직임 (들어옴·반동·빠져나감, 12-15)")
## 배: 예고 시작부터 화면 밖(몸 폭 × enter_from)에서 물결을 가르며 제자리까지 들어오는 시간(초). 0이면 예전처럼 제자리에서 바래 나타남.
@export var enter_time: float = 0.0
@export var enter_from: float = 1.1
## 들어옴·빠짐 가감속 지수 (들어옴: 1 - (1-t)^n, 빠짐: t^n — 클수록 들어올 땐 앞에서, 빠질 땐 끝에서 빠르다).
@export_range(0.5, 6.0) var enter_ease: float = 2.0
@export_range(0.5, 6.0) var exit_ease: float = 1.6
## 배: 쏠 때 반동 — 바깥으로 밀리는 거리(px), 뱃머리가 드는 기울기(도), 되돌아오는 시간(초).
@export var recoil_px: float = 0.0
@export var recoil_tilt: float = 0.0
@export var recoil_time: float = 0.35
## 반동 꼭대기 때 (recoil_time 비).
@export_range(0.01, 0.9) var recoil_peak: float = 0.12
## 배: 친 뒤 exit_start초에 빠져나가기 시작해 exit_time초에 몸 폭 × exit_to만큼 바깥으로 (0이면 예전처럼 바램). 빠질 때 기울기(도).
@export var exit_start: float = 0.0
@export var exit_time: float = 0.0
@export var exit_to: float = 1.3
@export var exit_tilt: float = 0.0
## 배 몸·그림자·물결·빠질 때 연기를 적·영웅 몸 아래 층(무대 z 0)에 그린다 (배가 몸을 가리지 않게). 포탄·포구 불·포연은 위 층 그대로.
@export var body_under: bool = false
## 배: 물결 흔들림 기울기(도, bob과 같은 박자).
@export var rock_tilt: float = 0.0
## 배 물결(항적): 자취 칸 2줄 (길이 = 몸 폭 비, 두께 px), 이 속도(px/초)에서 다 진해진다. 알파 0이면 없음.
@export var wake_color: Color = Color(0.9, 0.94, 1.0, 0.0)
@export var wake_size: Vector2 = Vector2(0.9, 18.0)
@export var wake_speed: float = 300.0
## 빠질 때(뒷걸음) 물결 진하기 배율.
@export var wake_back: float = 0.35
## 포구 불: 연기 칸(가운데 먹)을 주황으로 물들인 번쩍임 + 자취 칸 불줄기(길이·두께 px) + 흰 덩이 심. 수명(초), 크기(px). 알파 0이면 없음.
@export var flash_color: Color = Color(1.0, 0.56, 0.18, 0.0)
@export var flash_core: Color = Color(1.0, 0.84, 0.55, 1.0)
@export var flash_size: float = 80.0
@export_range(0.02, 1.0) var flash_life: float = 0.2
@export var flash_jet: Vector2 = Vector2(90.0, 30.0)
## 빠져나갈 때 뒤에 남기는 연기 수·색·수명(초).
@export var exit_smoke: int = 0
@export var smoke_color: Color = Color(0.4, 0.43, 0.52, 0.55)
@export var smoke_life: float = 0.8
## 빠질 때 배 뒤 먹 꼬리 (길이 = 몸 폭 비, 두께 px). 길이 0이면 없음.
@export var exit_tail: Vector2 = Vector2(0.0, 16.0)

@export_group("쏘는 것 (포탄·화살)")
## 날아가는 시간(초): 치는 순간에 떨어지게 이만큼 앞서 쏜다.
@export var fly_time: float = 0.6
## 자리마다 쏘는 수, 떨어지는 자리 흩음(px, 자리 반지름 비), 쏘는 때 흩음(초, 앞당김만).
@export_range(1, 8) var shots_per_spot: int = 1
@export var shot_scatter: float = 0.35
@export var shot_stagger: float = 0.12
@export var shot_size: Vector2 = Vector2(40, 40)
## 포물선 높이(px, 화면 위쪽으로). 화살은 0에 가깝게 곧게.
@export var arc_height: float = 140.0
## 쏜 자리 아래 여백 (화살: 화면 아래 끝에서 이만큼 밖에서 쏜다), 자리마다 여러 발일 때 쏘는 곳끼리 가로 간격(px).
@export var launch_margin: float = 40.0
@export var launch_gap: float = 40.0
## 화살: 쏘는 곳 가로 자리 = 화면 가운데 → 떨어질 자리 사이 이 비율 (0 = 가운데에서, 1 = 자리 바로 아래에서).
@export var launch_pull: float = 0.6
## 자취: 날아가는 것 뒤 꼬리 길이·두께(px). 0이면 꼬리 없음.
@export var trail_length: float = 90.0
@export var trail_width: float = 14.0
## 기병 말발굽 자취 한 조각 길이 (dust_step 비, 1보다 크면 이웃 조각과 겹쳐 이어 보인다).
@export var trail_overlap: float = 1.3
## 꽂힌 화살이 남는 시간(초). 0이면 안 남음. 꽂힌 화살은 그림 앞쪽 stuck_part 비율만 (땅에 박혀 짧게).
@export var stuck_time: float = 0.0
@export_range(0.05, 1.0) var stuck_part: float = 0.45
## 그림 끝(화살촉)이 자리에 닿게 (화살·신기전). 거짓이면 그림 가운데가 닿는다 (포탄).
@export var tip_lands: bool = false

## 쏘는 것이 화면 위에서 떨어진다 (성벽 궁수·나비·포도송이, 12-16 역사 장면). 거짓이면 화면 아래(영웅 뒤 아군 진)에서.
@export var launch_top: bool = false
## 쏘는 것을 날아가는 쪽으로 돌리지 않고 바로 세운다 (나비·포도송이). shot_flap > 0이면 그 빠르기(Hz)로 폭을 접었다 편다 (날갯짓).
@export var shot_upright: bool = false
@export var shot_flap: float = 0.0

@export_group("먹 용 (DRAGON, 12-16 오죽헌 몽룡실)")
## 사건 줄(LINE)을 따라 한쪽 끝에서 솟아 다른 끝으로 쓸고 가는 용: 몸 띠 그림·머리 그림, 몸 굵기(px)·머리 크기.
@export var dragon_body: Texture2D
@export var dragon_head: Texture2D
@export var dragon_width: float = 90.0
@export var dragon_head_size: Vector2 = Vector2(150, 117)
## 몸 길이 (줄 길이 비), 머리가 줄 끝에서 끝까지 가는 시간(초, 친 순간 = 줄 가운데), 굽이 폭(px)·굽이 수.
@export var dragon_len: float = 0.55
## 용 그림이 지나는 길 길이 = 사건 줄 길이 × dragon_reach (그림만, 판정은 줄 그대로).
@export var dragon_reach: float = 1.0
@export var dragon_time: float = 0.9
@export var dragon_wave: float = 34.0
@export var dragon_waves: float = 1.6
@export var dragon_color: Color = Color(0.12, 0.13, 0.16, 0.92)

@export_group("연기·먼지")
## 떨어진 자리마다 연기 수, 크기(px), 남는 시간(초), 퍼지는 배율.
@export var puff_count: int = 2
@export var puff_size: float = 110.0
@export var puff_life: float = 0.9
@export var puff_grow: float = 1.6
## 연기가 진해지는 앞 비율 (수명 비): 짧을수록 터지듯 나타난다.
@export_range(0.01, 0.5) var puff_rise: float = 0.15
## 떨어진 자리 연기끼리 나오는 시차(초)·퍼진 거리(자리 반지름 비).
@export var puff_stagger: float = 0.08
@export var puff_spread: float = 0.35
## 기병: 지나간 자리 먼지 간격(px). 배: 포를 쏠 때 뱃전 연기 크기 배율.
@export_range(10.0, 400.0) var dust_step: float = 120.0
## 기병: 먼지가 줄 가운데에서 옆으로 비킨 거리 (줄 반폭 비, 번갈아 위아래).
@export var dust_side: float = 0.4
## 배: 뱃전 포연 크기·수명 배율 (puff_size·puff_life 비).
@export var muzzle_scale: float = 0.7
@export var muzzle_life: float = 0.8

@export_group("색")
## 아군 색 (쪽빛·흰 먹). 금색(무력화 성공 전용)·빨강(적 예고 전용)은 쓰지 않는다.
@export var body_color: Color = Color(1, 1, 1, 1)
@export var shot_color: Color = Color(0.92, 0.94, 1.0, 1.0)
@export var puff_color: Color = Color(0.78, 0.82, 0.9, 0.75)
@export var trail_color: Color = Color(0.85, 0.9, 1.0, 0.7)
## 배·기병 밑 먹 그림자 (연기 칸을 어둡게, 몸 폭 × shadow_scale): 바다·흙 바닥 위에서 몸이 묻히지 않게. 알파 0이면 없음.
@export var body_shadow: Color = Color(0.04, 0.06, 0.12, 0.0)
@export var shadow_scale: float = 1.15
## 그림자 높이 (폭 비), 몸 아래로 내린 거리 (몸 높이 비).
@export var shadow_height: float = 0.45
@export var shadow_drop: float = 0.18

## 판이 움직이는 장면 (kind CROW·HOST, 12-16): 박자·반응·그림 (SetPieceActData).
@export var act: SetPieceActData
## 소리·진동 박자 (12-16 "소리도 없고 썰렁하네"): 조짐·휙·쏟아지는 꽂힘·여운, 정점·물결 진동. 없으면 사건 소리만.
@export var sound: SetPieceSoundData
## 화살 비 물결 (12-16 "순식간이고", 신기전·화살 장면): 켜면 화살마다 닿는 때가 공통 박자의 쓸기 앞(act)을 따라
## 화면을 가로질러 퍼진다 (act.first_u ~ first_u + first_time). 끄면 예전대로 모두 치는 순간(0)에 닿음. 피해는 그대로 0에.
@export var rain_waves: bool = false
## 화면을 쓰는 새 장면 (33, 장면마다 SetPieceSceneData를 이어받음): 있으면 kind 대신 이 장면의 그리기를 쓴다.
@export var scene: SetPieceSceneData
