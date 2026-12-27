class_name BossFrameData
extends Resource
## 보스 틀 (BossFrame, 메인 12-09 "보스 장치마다 할 일 하나"): BossFeelData.frame에 걸면 그 우두머리는 다섯 순간으로만 싸운다.
##   1 평소 공격: 무력화가 아닐 때 받는 체력 피해 × armor. 죽일 수 있는 것은 필살 사슬뿐 (그 밖의 공격은 데이터 피해 그대로).
##   2 필살 (큰 박자): 35초 시계 대신 체력 줄(pilsal_lines)을 처음 넘을 때, 마지막 줄 아래에서는 pilsal_repeat초마다.
##   3 무력화 체크: 필살 앞 check_time초 기 모으기 — 그 안에 게이지를 깨면 필살 취소 + 그로기, 못 깨면 필살이 그대로.
##     체크 밖 무력화는 plain_break_time초 휘청뿐 (피해 배율·잠금 없음).
##   4 막는 상태: 우두머리가 세운 것(spawn_on_strike, 와키자카 군기)이 하나라도 살아 있으면 체력 피해 × guard_mult.
##   5 광폭: frenzy_at에서 한 번, frenzy_invuln초 무적 + 그동안만 부르기, 채우기 없음, 돌아오면 쿨타임·이동 배율 + 밀고 당기기 한 번.
## 비면(null) 지금 규칙 그대로.

@export_group("평소")
## 무력화가 아닐 때 받는 체력 피해 배율.
@export var armor: float = 0.9
## 우두머리 체력 배율 (BossHpScale, 영웅 배율에 곱함). 12-09: 틀이 35% 채우기를 빼 싸움이 7~13초 짧아짐(60 vs 68~73초) → +15%.
## 12-10 적장 이빨 (욕심 벌·몰아치기·비켜서기로 맞는 틈이 줄어든 뒤) 다시 +25% → 1.15 × 1.25 ≈ 1.44.
@export var hp_mult: float = 1.44

@export_group("평소 공격 두 박자 (12-09 적장 위협)")
## 큰 수 (큰 한 방 문턱 BigHit.is_big 이상, 필살 사슬 밖) 피해 = 영웅 최대 체력 × 이 값 (데이터 피해보다 약해지지 않음).
## 큰 수는 예고 1.0~1.3초, 빠른 작은 수는 예고 0.45~0.6초·데이터 피해 그대로 (와키자카 데이터). 0 이하면 데이터 피해 그대로.
@export var big_hit_frac: float = 0.4

@export_group("내닫기 읽기 (12-09 적장 위협)")
## 피한 자리 이어치기 (AttackLevelData.follow_by_level — follow_if_evaded·chain_repeat)를 이 난이도 단계 것부터 (보통 0에서도 1 = 어려움 것).
@export var read_level: int = 1
## 영웅이 이 초 안에 내닫았으면 이어치기 다음 타(필살 사슬 포함)가 내닫기 끝 자리를 다시 겨누고, 내닫기·회피 무적이 끝날 때 친다.
@export var read_window: float = 1.0
## 무적이 끝난 뒤 이만큼(초) 더 두고 친다.
@export var read_slack: float = 0.1
## 그래도 예고는 이 초보다 짧게 줄이지 않는다 (데이터 예고보다 길게 늘이지도 않음).
@export var read_min_windup: float = 0.45
## 착지 맞춤 (12-10 '빠름', 메인 결정): 0보다 크면 읽은 이어치기는 영웅 무적(내닫기·회피 무적 가운데 지금 지키는 것)이 끝난 뒤
## 이 초에 내닫기 끝 자리에 떨어진다 (영웅마다 실제 무적 길이로, 데이터 예고보다 길어질 수 있음, read_min_windup 밑으로는 안).
## 남은 내닫기로 다시 내닫으면 피한다. 0이면 무적 끝 + read_slack 규칙 (데이터 예고 상한).
@export var read_land_slack: float = 0.0

@export_group("붙잡기 (12-09 적장 위협)")
## 우두머리 자신의 '사거리 안·쿨다운 끝인데 안 침' 붙잡기 배율: 큰 한 방 미루기(BossHush.defer의 pre_hush·defer_max)와
## 화면 안 문턱(onscreen_margin). 다른 적의 숨죽임(hush)은 그대로.
@export var hold_scale: float = 0.5

@export_group("욕심 벌 (12-10 적장 이빨)")
## 버티기 (Brace, 12-10 정예 버티기와 하나로): 영웅이 쉬지 않고 이어 때리면 (내닫기·틈이 끊음) 몸 둘레를 털어 낸다. 비면 끔.
@export var brace: BraceData

@export_group("몰아치기 (12-10 적장 이빨)")
## 공격 사이 쿨타임·마지막 타 회복 배율 (BossLevels가 우두머리 데이터 사본에, 이어치기 안 틈·빗나간 돌진 회복은 그대로).
@export var gap_mult: float = 0.7
## 몫 피해(frame_hp_frac) 이어치기 다음 타는 내닫기 읽기로도 예고를 이 초보다 짧게 줄이지 않는다.
@export var chain_min_tell: float = 0.45

@export_group("자리 옮기기 (12-10 적장 이빨)")
## 영웅이 이보다(px) 멀면 비켜 서지도 물러나지도 않고 바로 뒤쫓는다 (0 = 늘 비켜 섬). 와키가 1,200px 달아난 영웅에게서 또 물러났다 (12-23).
@export var step_within: float = 420.0
## 공격 회복이 끝나면 영웅 옆·뒤로 이만큼(px) 비켜 선다 (BossFrameStep, 무력화·체크·광폭 외침 밖).
@export var step_px: float = 180.0
## 비켜 서는 빠르기 = 이동 속도 × 이 값.
@export var step_speed_mult: float = 1.5
## 옆걸음에 섞는 뒤로 물러남 (0 = 바로 옆, 1 = 45도 뒤).
@export var step_back: float = 0.4
## 벽에 막혀 이 초 동안 못 움직이면 그만.
@export var step_stuck: float = 0.2

@export_group("필살 (큰 박자)")
## 체력 비율이 이 줄들을 처음 넘을 때 필살 (높은 줄부터).
@export var pilsal_lines: PackedFloat32Array = PackedFloat32Array([0.7, 0.35])
## 마지막 줄 아래에서 이 간격(초)마다 다시. 0 이하면 줄에서만.
@export var pilsal_repeat: float = 27.0
## 광폭 중 필살 (12-22 '광폭 = 쉼 없는 몰아치기'): 0보다 크면 광폭이 켜진 뒤 남은 줄·되풀이·걸려 있던 필살은 버리고
## 체력 비율이 이 값 아래로 내려갈 때 마지막 한 번만 (광폭 끝 무렵 절정). 0 이하 = 예전 (줄·되풀이가 광폭 안에서도).
@export var pilsal_frenzy_line: float = -1.0
## 광폭 절정 뒤 이 간격(초)마다 또 (싸움이 길어질 때). 0 이하 = 절정 한 번만.
@export var pilsal_frenzy_repeat: float = 27.0
## 필살이 끝난 뒤 다음 필살을 여는 데까지 적어도 이만큼(초). 걸린 필살은 사라지지 않고 기다린다.
@export var pilsal_min_gap: float = 15.0
## 외침이 끝난 뒤 걸려 있던 필살이 기다리는 몫 (pilsal_min_gap × 이 값, 15 × 0.4 = 6초) · 와키 필살용 군기 꽂기를 광폭 새 기술이 덮지 않는 초.
@export var pilsal_frenzy_hold: float = 0.4
@export var pilsal_plant_hold: float = 0.3
## 필살 사슬 한 타 피해 = 영웅 최대 체력 × 이 값.
@export var pilsal_hit_frac: float = 0.5
## 고른 난이도(0 보통·1 어려움·2 지옥, Enemy.difficulty_mode)별 필살 사슬 몫 배율 — 보통 '다 맞으면 50%'가 어려움 65·지옥 80 (사용자 12-14).
@export var pilsal_level_mult: PackedFloat32Array = PackedFloat32Array([1.0, 1.3, 1.6])

@export_group("필살 피하기 (12-10 필살이 시험)")
## 필살 마지막 칼을 피하면 그로기 (BossPilsalDodge): 칠 때 − dodge_lookback초의 영웅 자리가 칼 영역 안이었고, 칠 때 내닫기로 피했으면 (EVADED).
## 끄면 (false) 필살은 그냥 사슬 — 무력화 체크(check_time)가 있으면 그쪽.
@export var pilsal_dodge: bool = false
@export var pilsal_dodge_lookback: float = 0.25
## 마지막 칼 예고 (초, 0 이하면 데이터 windup). 시뮬 피하기 비율 맞추는 손잡이.
@export var pilsal_final_windup: float = 0.8
## 늦은 다시 겨눔: 칠 때까지 이 초 남으면 영웅 지금 자리로 다시 겨눈다 (일찍 내닫거나 서 있으면 맞음). 0이면 안 함.
@export var pilsal_reaim_at: float = 0.3
## 잡기(사슬 첫 타)가 맞으면: hold초 붙잡힘 (아무것도 못 함, 무적) → throw_px를 throw_time초에 트인 쪽으로 던짐 → 곧장 마지막 칼.
@export var pilsal_grab_hold: float = 0.8
@export var pilsal_throw_px: float = 200.0
@export var pilsal_throw_time: float = 0.3
## 피해서 그로기가 열리는 조건 (12-17 사용자 "기세를 꺾었다가 피하면? 너무 쉽지 않나?", 시험판 스위치):
##   0 피하기만 (지금) · 1 가: 피한 뒤 pilsal_answer_time초 안에 우두머리를 쳐야 (평타·기술·3번 반격 — 피하기는 살기만)
##   2 나: 딱 맞춰 피하기 — 칼이 닿기 pilsal_just_time초 안에 내닫기를 시작했을 때만 (일찍 피하면 살기만).
@export var pilsal_groggy_need: int = 0
## 마지막 칼을 피해서 기꺾(그로기)이 열리나 (12-23 사용자 "피하기만 했는데 기꺾?", 메인: 기꺾은 답으로만).
## 거짓(기본) = 피하면 살기만 — 위 pilsal_groggy_need의 받아치기 창·딱 맞춤 길도 열리지 않는다. 와키 기꺾은 군기를 다 꺾었을 때만.
@export var pilsal_dodge_groggy: bool = false
## 우두머리마다 제 필살 답 (12-17, BossPilsalAnswer): 비면 지금 규칙 (셈 또는 피하기).
@export var pilsal_answer: PilsalAnswerData
## 답이 있는 필살과 문제 없는 필살을 섞는다 (PilsalMix, 12-25 구루시마부터). 비면 답 자료의 큰 것·작은 것 규칙 그대로.
@export var pilsal_mix: PilsalMixData
## 답(셈 포함)을 못 하면 마지막 칼이 반드시 맞는다 (12-17 사용자 "필살기가 발동되면 무조건 맞는다"). 답 자료가 있으면 늘 켜짐.
@export var pilsal_must_hit: bool = false
## 반드시 맞는 타의 범위 (PilsalRange, 12-17 사용자 "범위 밖으로 내닫기로 뛰쳐나가면 살려는 드릴게"): 0 없음 (어디서든 맞음) ·
## 1 원 · 2 돌진 띠 · 3 쓸기 띠 · 4 반쪽 · 5 엇갈린 두 줄 (12-23 PilsalShape, exit = 반 너비) · 6 가로지르는 띠 · 7 한 자리만 삶 · 8 등 뒤만 삶 (7·8은 대장이 범위에 맞춰 뛰어 앉음) · 9 골목 둘만 삶 · 10 금 셋 (exit = 반 너비) · 11 두 번 떨어짐 · 12 접힘. 굳을 때 영웅에서 가장 가까운 끝까지 exit px, 치기 lock초 전에 굳음.
@export var pilsal_range_kind: int = 0
## 280 → 200 (사용자 23 "필살 피하기가 잘 안 먹히는 듯"): 내닫기 한 번이 실제로 가는 거리는 순신 311 · 사임당 287 · 세종 263 · 광개토 233
## (끝 미끄러짐까지) — 280이면 세종·광개토는 내닫기만으로 못 나갔다. 새 모양도 광개토 233에서 30도 빗나감(202)을 보고 정한다.
@export var pilsal_range_exit: float = 200.0
@export var pilsal_range_lock: float = 0.8
## 마지막 타까지 이만큼(초) 남았을 때부터 범위 예고를 보인다 (작은 필살의 '삼'과 함께).
@export var pilsal_range_show: float = 3.0
## 살 곳의 크기: 7 = 반지름 (px), 8 = 등 뒤 반각 (도), 9·12 = 골목의 반 너비 (px).
@export var pilsal_range_size: float = 0.0
## 11: 굳고 이만큼(초) 뒤 살 곳 쪽에 먼저 떨어짐 · 그때 거기 있으면 받는 피해 (최대 체력 몫).
@export var pilsal_range_first: float = 0.35
@export var pilsal_first_frac: float = 0.12
## 굳는 순간의 글 (비면 '내달려라'): 갈 곳이 '밖'이 아닌 모양에.
@export var pilsal_lock_text: String = ""
## 7·8: 굳기 전 이만큼(초) 동안 뛰어 굳는 순간 내려앉는다 · 뛰는 높이 (px).
@export var pilsal_hop_time: float = 0.55
@export var pilsal_hop_px: float = 240.0
## 새 모양 (4~8)의 바라는 쪽 (도, 화면 기준: 0 오른쪽·90 아래). 반쪽 = 살 곳 쪽, 두 줄 = 첫 줄의 방향, 띠 = 달리는 방향, 7·8 = 내려앉는 쪽 (비면 지금 대장 쪽). 막히면 다른 쪽.
@export var pilsal_range_prefer: PackedFloat32Array = PackedFloat32Array([90.0, -90.0])
## 새 모양의 치는 획 (PilsalShapeFx): 큰 붓 획 하나가 길을 따라 그어지고 머물다 마른다. 비면 획 없음.
@export var pilsal_blow_stroke: ElementStrokeData
## 치기 이만큼(초) 전부터 긋는다: 칠 때 붓끝이 영웅 자리를 지나게 (한꺼번에 나타나지 않게). 0.3보다 크면 고른 빠르기로 느리게.
@export var pilsal_blow_early: float = 0.0
## 8 (등 뒤만 삶): 불붙은 칼을 한 번 크게 휘두름 (PilsalFireSweep, 12-24 소다). 있으면 위의 획 대신.
@export var pilsal_sweep: PilsalSweepData
## 4 (반쪽): 뒤에서 눈사태가 밀려와 칠 때 줄까지 덮는다 (SnowSlide, 30 갈다합). 있으면 위의 획 대신.
@export var pilsal_slide: SnowSlideData
## 9~11 (획이 없던 모양): 위험한 곳을 가득 채워 떨어지고 솟는 것 (StrikeField, 33 오시와케 화살 비). 있으면 위의 획 대신.
@export var pilsal_field: StrikeFieldData
## 6 (가로지르는 띠): 획 앞을 달리는 떼의 몸 (PilsalHerd, 그 적의 걸음 그림). 비면 획만.
@export var pilsal_herd: EnemyData
## 마지막 타 겉 (PilsalBlowFx): 대장마다 제 그림 한 장 (오른쪽이 앞). 비면 없음.
@export var pilsal_blow_art: Texture2D
## 마지막 타 빛 색 (더하기, 투명이면 빛 없음). 빨강·금·보라 금지 (색 규칙).
@export var pilsal_blow_light: Color = Color(0, 0, 0, 0)
@export var pilsal_answer_time: float = 0.6
@export var pilsal_just_time: float = 0.12  # 지금 피하기 창은 다시 겨눔(0.25초 남음) 뒤 아무 때나 — 나는 그 반

@export_group("무력화 체크")
## 필살 앞 기 모으기 (초).
@export var check_time: float = 3.0
## 체크 동안 받는 체력 피해 배율.
@export var check_armor: float = 0.4
## 체크 동안 게이지 깎기 배율 (영웅 id → 배율, 없으면 check_k_default).
## 12-09 보통·사람 봇 성공률 목표 65~75%: k 14·20·35·14에서 광개토 40%·세종 85%·순신 85%·사임당 100% → 28·16·27·9.
@export var check_k: Dictionary[StringName, float] = {&"yi_sun_sin": 35.0, &"gwanggaeto": 22.0, &"sejong": 20.0, &"shin_saimdang": 8.0}
@export var check_k_default: float = 20.0
## 체크 안에 깨면 그로기: 기절 groggy_time초, 받는 피해 × groggy_mult, 최대 체력의 groggy_cap만큼 깎이면 일찍 끝.
@export var groggy_time: float = 3.2
@export var groggy_mult: float = 2.75
@export var groggy_cap: float = 0.18
## 그로기 뒤 쉼 (메인 12-13, 대장 기절 잠금 금지): 그로기가 끝난 뒤 우두머리가 한 번 칠 때까지 필살 앞 셈 동안 게이지가 깎이지 않는다
## (맞음·기술·군기 꺾기 모두, 그 필살은 나간다) — 그로기 → 셈 → 또 그로기로 묶이지 않게. 셈 밖 휘청(1초)은 그대로. 치지 못해도 groggy_rest_max초면 풀림. 0이면 쉼 없음.
@export var groggy_rest_max: float = 5.0
## 받아치기 창 (BossCheckWindows, 12-10 "셈 동안 붙어서 치면 됨" → "마구 치면 풀림"): 셈 동안 창을 최대 이 수만큼. 0이면 지금 규칙
## (셈 내내 맞으면 깎임). 창 모드면 창 안 맞음만 깎고 (× check_k × check_window_k_mult), 창 밖 맞음은 곧장 욕심 벌 털기.
@export var check_window_count: int = 0
## 무력화 막대 A (메인 12-13, 사용자 19.2d "흰창이 뜨고 두번 뭐 이런걸 잘 모르겠는데"): 참이면 흰 창을 끄고 (창 값은 남겨 둠, 시험 스위치
## '무력화 셈'), 셈 동안 모든 맞음이 큰 막대를 깎는다 — × 영웅별 check_k × check_bar_k_mult, 창 상한 없음.
@export var check_simple_bar: bool = false
@export var check_bar_k_mult: float = 1.0
## 막대일 때 셈 동안 묶임(느려짐·기절) 몫의 배율 — 영웅 check_k 대신 하나 (영웅 차이는 HeroData.break_cc_mult). 0이면 check_k.
## 메인 12-13: 사임당 check_k 6은 겹친 느려짐이 막대를 채우던 것을 누르려고 낮춘 값이라 피해 몫까지 깎였다 → 묶임을 따로.
@export var check_cc_k: float = 0.0
## 묶임 몫은 덮은 시간만 (BossCcCover): 겹친 장판·거듭 느려짐이 쌓이지 않음.
@export var cc_cover: bool = false
## 창이 열리는 때: 뒤로 내닫기가 끝난 뒤 영웅이 이 거리(px) 안으로 다가오면 칼을 들어 받는다 (셈 시작 min_at초 뒤부터, 창 사이 gap초).
## 영웅이 안 오면 fallback_at초에 하나 (아직 하나도 안 열렸을 때만, 0이면 없음).
@export var check_window_reach: float = 160.0
## 창 거리 = max(check_window_reach, 영웅 평타 사거리 + 이 값) — 원거리 영웅은 자기 사거리에서 창을 연다 (영웅별 값 없음).
@export var check_window_reach_margin: float = 30.0
## 창 하나가 깎을 수 있는 게이지 몫 상한 (게이지 크기 비율) — 깨려면 두 창이 다 필요. 0 이하면 상한 없음.
@export var check_window_cap: float = 0.55
@export var check_window_min_at: float = 0.5
@export var check_window_gap: float = 0.8
@export var check_window_fallback_at: float = 2.0
@export var check_window_time: float = 0.4
## 낸 때로 판단 (12-10 세종 화살): 잠기지 않은 창 안에서 낸 손 탭·기술이 창이 닫힌 뒤 이 초 안에 닿으면 창 안 맞음으로 친다.
@export var check_window_grace: float = 0.5
## 잠금: 셈 동안 창 밖에서 일부러 친 맞음(손 탭 lock_input초 안·기술 진행 중 — 자동 평타는 아님)은 다음 창을 잠근다.
## 잠긴 창도 열리지만 깎기 0, 표시 없음 (먹빛 X는 12-17 사용자 요청으로 뺌).
@export var check_lock_input: float = 0.5
@export var check_window_k_mult: float = 4.0
## 셈 시작에 영웅 반대쪽으로 뒤로 내닫기 (px, 0이면 끔)·빠르기 (이동 × 배율). 창이 열릴 때 작은 헛몸짓 (px, 빠르기).
## 셈 시작 밀치기 (사용자 12-10 "확 밀어내고 거리 벌리고"): 붙어 있는 영웅을 충격파로 밀쳐 낸 뒤 뒤로 내닫는다. 붉은 예고, 핀 고정 없음 (비면 끔).
@export var check_shove_attack: EnemyAttackData
@export var check_backdash_px: float = 0.0
@export var check_backdash_speed: float = 3.0
@export var check_feint_px: float = 0.0
@export var check_feint_speed: float = 2.5
## 체크 밖 무력화 (휘청, 초).
@export var plain_break_time: float = 1.0
## 광폭 (외침이 끝난 뒤, 사용자 12-23 '추천'): 휘청이 덜 자주 (게이지 × 이 값)·더 짧게 (초). 필살 답·체크로 얻은 그로기는 그대로.
## 열두 대장 모두 이 기본값 하나 — 대장 틀 .tres에는 적지 않는다.
@export var frenzy_gauge_mult: float = 1.5
@export var frenzy_break_time: float = 0.6

@export_group("막는 상태")
## 세운 것이 살아 있는 동안 받는 체력 피해 배율. 1 이상이면 끔.
@export var guard_mult: float = 0.2
## 남은 군기 수로 막는 배율 (12-22 사용자 '응 고쳐'): [없음, 하나, 둘, 셋 이상] — 비면 guard_mult 하나. 와키 틀 1 / .8 / .5 / .2.
@export var guard_by_left: PackedFloat32Array = PackedFloat32Array()
## 깃발 A (메인 12-13, BossFlag): 군기 알림·막힘 먹 튐·꺾으면 게이지 깎기. 비면 끔.
@export var flag: BossFlagData
## 군기 멀리 여럿 (12-17 사용자 "깃발은 그냥 녹아버려 … 멀리 여러개 둬서 골치아프게", 시험판 스위치, BossFlagFar):
## far_px > 0이면 군기 꽂기가 영웅 발밑 대신 전장 가운데 둘레 far_px에 flag_count개를 고르게 (우두머리 반대쪽부터) 꽂고,
## 군기 체력 × flag_hp_mult (1 아래면 무르게, 0 이하는 그대로). 살아 있는 군기가 하나라도 있으면 막는 상태 (note_plant 그대로). far_px 0이면 끔.
@export var flag_far_px: float = 0.0
@export var flag_count: int = 3
@export var flag_hp_mult: float = 1.0
## 군기가 필살의 힘 (12-17 사용자 '오키', 와키): 살아 있는 군기가 없으면 필살을 시작하지 못한다 (다시 꽂을 때까지).
## 필살을 모으는 동안 남은 군기를 다 꺾으면 기세를 꺾었다 + 그로기 (답 PilsalAnswerData.Kind.BANNERS), 못 하면 반드시 맞음.
## 모으기 전에 다 꺾으면 그로기 없이 필살만 막힘. 거짓이면 끔.
@export var flag_powers_pilsal: bool = false
## flag_powers_pilsal일 때 군기 알림 붓 글 (깃발 A의 prompt_text 대신, 처음 몇 번 크게).
@export var flag_hint: String = "깃발을 꺾어라"

@export_group("끝까지 휘두름 (12-11 '공격하다 마는' 고침)")
## 참이면 예고를 시작한 공격은 영웅이 끊지 못한다: 예고 중에 깨진 무력화(BossBreak.open)·휘청(BossReel, 받아치기 등)은
## 그 공격을 친 뒤에 걸린다 (SwingThrough). 단계 전환·광폭 외침은 그대로.
@export var swing_through: bool = true

@export_group("기세 (12-11 무력화 중심 '가')")
## 큰 수(BigHit.is_big, 필살 사슬 밖)를 아슬하게 피한 수가 이만큼 차면 짧은 휘청 (BossMomentum, 12-23: 그로기·금빛 글은 필살의 답으로만). 0이면 끔.
## 아슬하게 = 친 결과가 회피(EVADED: 칠 때 칼 안에서 내닫기 무적 / 칼 안에서 막 빠져나감)이고 내닫기가 칠 때 앞 read_window초 안에 시작.
@export var momentum_stacks: int = 3

@export_group("기술 무력화 (메인 12-13, BossSkillBreak)")
## 기술 타격이 무력화 게이지를 평타 몫의 몇 배로 깎는지 (1·2번·덜 모은 4번 / 3번 반격 / 4번 다 모음) + 깎인 자리 그림. 비면 지금 규칙.
@export var skill_break: SkillBreakData

@export_group("존재감 (12-11 무력화 중심 '가', BossPresence)")
## 밀치기·끌기가 영웅에 맞으면: 타격 멈춤(초, 0 = 끔)·화면 흔들림 (Feedback.add_trauma 몫).
@export var control_hit_stop: float = 0.08
@export var control_shake: float = 0.45
## 끌려가는 동안 발자리 먹 끌린 자국: 붓 획 굵기(px)·남는 초·찍는 틈(초)·색. 굵기 0 = 끔.
@export var drag_ink_width: float = 16.0
@export var drag_ink_life: float = 0.9
@export var drag_ink_step: float = 0.04
@export var drag_ink_color: Color = Color(0.07, 0.06, 0.05, 0.75)
## 끌린 자국은 발이 이만큼(px)보다 더 움직여야 한 획 더 찍는다 (제자리 점 막기).
@export var drag_ink_min_move: float = 2.0
## 큰 수 예고 시작: 카메라 당김(줌 배율, 1 = 끔)·당기는 초·머무는 초·돌아오는 초, 느린 시간 배율·초 (0 = 끔).
@export var tell_zoom: float = 1.05
@export var tell_zoom_in: float = 0.12
@export var tell_zoom_hold: float = 0.15
@export var tell_zoom_back: float = 0.35
@export var tell_slow: float = 0.7
@export var tell_slow_time: float = 0.15
## 세운 것(군기) 크기 배율 (본디 색 그대로, 판정도 같이)·세울 때 먹 튐 획 수·길이(px)·굵기(px)·남는 초.
@export var plant_scale: float = 2.0
@export var plant_splash_strokes: int = 7
@export var plant_splash_px: float = 70.0
@export var plant_splash_width: float = 22.0
@export var plant_splash_life: float = 0.6
@export var plant_splash_color: Color = Color(0.07, 0.06, 0.05, 0.8)
## 먹 튐 모양: 획 시작(몸에서 px × 몫)·길이·굵기 아래 몫(0~1, 위는 1)·방향 흔들림(칸 몫).
@export var plant_splash_start: float = 0.15
@export var plant_splash_len_min: float = 0.6
@export var plant_splash_width_min: float = 0.6
@export var plant_splash_jitter: float = 0.6

@export_group("무리 부르기 (12-11, BossFrameCalls)")
## 그로기 때·체력 문턱 등장 무리 (비면 없음).
@export var calls: BossFrameCallsData

@export_group("공정함 (메인 12-13 4기술, BossFairGate)")
## 밀치기·끌기가 영웅에 걸린 뒤 (끌려가는 시간 +) 이 초 동안은 예고가 control_grace_windup초보다 짧은 공격(읽기 어려운 수)을 시작하지 않는다. 0 = 끔.
@export var control_grace: float = 0.0
@export var control_grace_windup: float = 0.8
## 참이면 큰 수 예고·필살(기 모으기부터 사슬 끝까지) 동안 부르기 줄(CallQueue)이 서지 않고, 다른 적 사격은 쏘지 않고 기다린다 (그 뒤 바로).
@export var crowd_wait_big: bool = false
## 위 기다림의 상한 (초): 큰 수·필살 상태가 이보다 오래 이어지면(상태가 안 풀림 등) 부르기 줄·사격을 더 막지 않는다 (검토 12-13).
@export var crowd_hold_max: float = 8.0

@export_group("광폭")
## 체력 비율이 이 값 이하가 되면 한 번.
@export var frenzy_at: float = 0.5
## 무적·부르기 시간 (초).
@export var frenzy_invuln: float = 7.0
## 무적 뒤 공격을 더 미루는 초 (−1 = BossFrenzyData.enter_hold). 빠름·아주 빠름 0: 외침 2초 동안만 멈춤 (메인 12-11).
@export var frenzy_hold_extra: float = -1.0
## 광폭 중 단계 넘김 멈춤 (초, 우두머리·영웅 모두 치지도 맞지도 않는 한 박자 — BossStaging.on_phase). 음수 = BossFeelData.transition_hold 그대로.
## 12-22 '광폭 = 쉼 없는 몰아치기': 광폭 안의 단계 넘김(.33)은 짧게.
@export var frenzy_transition_hold: float = -1.0
## 참이면 돌아온 뒤에도 BossFrenzyData.shove_every초마다 밀고 당기기 (거짓 = 돌아온 뒤 한 번만, 19.2).
@export var frenzy_shove_repeat: bool = false
## 돌아온 뒤 공격 기다림(회복·쿨·이어치기 틈, AttackWaits) 배율·이동 속도 배율. 12-22: 예고는 그대로라 기다림 0.78 ≈ 간격 × 0.85.
## 12-22 '광폭 뒤 빠르기' 스위치가 있으면 (BossSpeedAfter.active) 이 둘은 1 — 뒤 빠르기는 그 단계 하나로 (곱해지지 않게).
@export var frenzy_cooldown_mult: float = 0.78
@export var frenzy_speed_mult: float = 1.15
## 광폭 도화선 폭발 (등 화약통, 다 타면 둘레 폭발 되풀이 — FuseBlast, 12-21 소다). 12-23 소다에서 뺌: 지금 거는 대장 없음.
@export var frenzy_fuse: FuseBlastData
## 광폭 막대 테두리·'광폭' 글자 색 (Codex 12-09 "금빛이 상태·게이지·장식에 겹쳐 쓰임" — 금빛은 무력화만). 한지빛 먹.
@export var frenzy_bar_color: Color = Color(0.93, 0.9, 0.84)
## 그로기 동안 맞음 번쩍임 세기 (1 = 그대로). 앞 절반만 번쩍 (짧게).
@export var groggy_flash: float = 0.5
