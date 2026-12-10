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
@export var read_min_windup: float = 0.35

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
## 필살 사슬 한 타 피해 = 영웅 최대 체력 × 이 값.
@export var pilsal_hit_frac: float = 0.5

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

@export_group("무력화 체크")
## 필살 앞 기 모으기 (초).
@export var check_time: float = 3.0
## 체크 동안 받는 체력 피해 배율.
@export var check_armor: float = 0.4
## 체크 동안 게이지 깎기 배율 (영웅 id → 배율, 없으면 check_k_default).
## 12-09 보통·사람 봇 성공률 목표 65~75%: k 14·20·35·14에서 광개토 40%·세종 85%·순신 85%·사임당 100% → 28·16·27·9.
@export var check_k: Dictionary[StringName, float] = {&"yi_sun_sin": 35.0, &"gwanggaeto": 22.0, &"sejong": 20.0, &"shin_saimdang": 6.0}
@export var check_k_default: float = 20.0
## 체크 안에 깨면 그로기: 기절 groggy_time초, 받는 피해 × groggy_mult, 최대 체력의 groggy_cap만큼 깎이면 일찍 끝.
@export var groggy_time: float = 3.2
@export var groggy_mult: float = 2.75
@export var groggy_cap: float = 0.18
## 체크 밖 무력화 (휘청, 초).
@export var plain_break_time: float = 1.0

@export_group("막는 상태")
## 세운 것이 살아 있는 동안 받는 체력 피해 배율. 1 이상이면 끔.
@export var guard_mult: float = 0.2

@export_group("광폭")
## 체력 비율이 이 값 이하가 되면 한 번.
@export var frenzy_at: float = 0.5
## 무적·부르기 시간 (초).
@export var frenzy_invuln: float = 7.0
## 돌아온 뒤 공격 쿨타임 배율·이동 속도 배율.
@export var frenzy_cooldown_mult: float = 0.85
@export var frenzy_speed_mult: float = 1.15
## 광폭 막대 테두리·'광폭' 글자 색 (Codex 12-09 "금빛이 상태·게이지·장식에 겹쳐 쓰임" — 금빛은 무력화만). 한지빛 먹.
@export var frenzy_bar_color: Color = Color(0.93, 0.9, 0.84)
## 그로기 동안 맞음 번쩍임 세기 (1 = 그대로). 앞 절반만 번쩍 (짧게).
@export var groggy_flash: float = 0.5
