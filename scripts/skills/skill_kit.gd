class_name SkillKit
extends Resource
## 영웅 하나의 단일 버튼 기술 구성 (무공 연계).
##   tap    : 짧게 눌렀다 뗌
##   dash   : 대시 중 / 대시 직후 누름
##   charge : 길게 눌러 충전 후 뗌

@export var tap: SkillDef
@export var dash: SkillDef
@export var charge: SkillDef
## 회피 성공 직후 반격 기술 (기획서 §6.3 우선순위 1).
@export var counter: SkillDef
@export_group("스킬 좌표 (원거리 영웅)")
## true면 설치·낙하·고리 기술이 영웅 자리 대신 겨눈 적 자리에 떨어진다 (SkillAim, 세종). 다른 영웅은 false (예전 그대로).
@export var skills_at_target: bool = false
## 떨어지는 자리의 사거리 상한(px, 영웅에서): 더 먼 적은 이 거리에서 자른다.
@export var target_range: float = 520.0
## 기술 겨눔(SkillAim)·탭 마무리 거리도 화면 + 이 여백(px) 안 적만 (AimView). -1 = 끔 (세종 12-16).
@export var target_on_screen_margin: float = -1.0
## 겨눌 적을 찾는 거리(px)와, 적이 없을 때 바라보는 방향으로 떨어지는 기본 거리(px).
@export var target_search: float = 760.0
@export var target_default: float = 240.0
@export_group("")
## 회피 성공 후 반격을 쓸 수 있는 시간(초).
@export var counter_window: float = 1.0
## 대시가 끝난 뒤에도 dash 기술로 인정하는 시간(초).
@export var dash_link_window: float = 0.45
## 내닫아 치기 (DashAutoSkill): 켜면 내닫기 길이 적에 닿을 때 둘째 기술이 저절로 나가고, 내닫는 중·직후 손 떼기·탭·기술 단추는
## 둘째 기술을 내지 않는다 (반격은 그대로). 끄면 예전 "내닫고 떼기".
@export var dash_auto: bool = false
## 닿음 판정: 내닫기 길에서 적 몸 둘레까지 이 거리(px) 안.
@export var dash_auto_reach: float = 30.0
## 0보다 크면 내닫는 쪽 이 각도(전체, 도) 안의 적에 닿을 때만 (적을 향해 내닫을 때만). 0이면 닿기만 하면.
@export var dash_auto_cone_deg: float = 0.0
## 저절로 나간 둘째 기술의 피해 배율 (내닫기만 마구 해도 연타보다 세지 않게, 메인 결정 2026-11-24 ②). 1이면 그대로.
@export var dash_auto_damage_mult: float = 1.0
## 끄면 적에 닿지 않아도 적 쪽(dash_auto_cone_deg 안, dash_auto_ahead_range px 안에 적이 있을 때)으로 내달으면 나간다
## (사용자 2026-11-25: 세종만 — 멀리 서서 쓰는 영웅이라 몸으로 닿을 일이 드물다). 켜면(기본) 내닫기 길이 적에 닿아야.
@export var dash_auto_needs_touch: bool = true
@export var dash_auto_ahead_range: float = 420.0
## 0보다 크면: 내닫기가 끝날 때까지 앞쪽 적에 닿지 않았으면(피하는 데 쓴 내닫기) 이 거리(px) 안 가장 가까운 적 쪽으로
## 둘째 기술을 펼친다 (어느 쪽이든, 아무도 없으면 안 나감). 사용자 12-08 사임당 '발묵이 잘 안 나간다'. 0이면 예전.
@export var dash_auto_fallback_range: float = 0.0
## 그때 몸을 그쪽으로 돌려 보이는 시간(초, FaceTarget.look).
@export var dash_auto_fallback_turn: float = 0.2
## 내닫기가 끝나고 이만큼(초, 이어 내닫기 틈 chain_gap보다 길지 않게) 기다렸다 펼친다: 그 사이 이어 내닫으면 그 내닫기로 (닿으면 거기서).
@export var dash_auto_fallback_delay: float = 0.15
## 이 시간 이상 누르면 충전으로 본다(초).
@export var hold_threshold: float = 0.2
## 충전 시작 후 최대 충전까지(초).
@export var full_charge_time: float = 1.0

@export_group("한 손 제스처")
## 이동 손가락을 제자리에서 이 시간 이상 누르면 충전 시작(초). 기술 단추는 hold_threshold 그대로
## (사용자 12-08: 연타 중 조금 길게 누른 한 번이 모으기로 들어가 약한 4번이 나감 → 0.3 → 0.45;
## 18.7 "기 모으기가 너무 둔해졌고 미끄러진다" → 0.35, 연타 보호는 아래 mash 값이 맡는다).
@export var gesture_hold_threshold: float = 0.35
## 연타 중 보호: 직전 제스처 탭이 이 시간(초) 안이면 이번 누름의 모으기 시작은 gesture_mash_hold_threshold초.
@export var gesture_mash_window: float = 0.6
@export var gesture_mash_hold_threshold: float = 0.55
## 제스처 모으기가 이 마디(ChargeScaling.stage_of, 1 = 첫 칸)까지 차기 전에 떼면 아무것도 나가지 않고 재사용 대기도 안 쓴다.
## 0이면 예전 (조금만 모아도 약한 4번). 그 마디를 채운 뒤 떼면 나가는 것은 그대로.
@export var gesture_min_stage: int = 1
## 이 거리(px) 이상 움직이면 탭/충전이 아니라 이동으로 본다 (누른 뒤 gesture_slop_grace초 안: 빠른 끌기는 바로 이동).
@export var gesture_tap_slop: float = 14.0
## 그 뒤 모으기 시작 전까지(제자리 누름 판정 중)는 천천히 밀리는 손가락을 이 거리(px)까지 봐준다 (18.7 "미끄러진다").
## 판정 중에는 영웅을 걷게 하지 않는다 (TouchController): 이 거리를 넘어 이동으로 바뀌어야 걷는다.
@export var gesture_slop_grace: float = 0.12
@export var gesture_hold_slop: float = 28.0
## 손가락이 이 빠르기(px/초) 넘게 움직이는 동안은 모으기를 시작하지 않고, 멎고 gesture_still_time초 뒤에 시작한다 (손맛 연구 12-23):
## 쉬었다 튕기거나 천천히 밀기 시작한 손가락이 봐주는 거리(28px) 안에서 시작 시간을 맞아 모으기로 잡히고 내닫기·걷기가 사라지던 것.
## 제자리 떨림은 이보다 훨씬 느리다. 0이면 끔.
@export var gesture_still_speed: float = 150.0
@export var gesture_still_time: float = 0.05
## 그렇게 미루는 것은 모두 합쳐 이만큼(초)까지: 허용(28px) 안에서 떨거나 맴도는 손가락은 그 뒤 모으기로 본다.
## 한쪽으로 미는 손가락은 그 전에 허용을 벗어나 걷기가 된다 (150px/초면 0.19초).
@export var gesture_still_max: float = 0.25
## 모으기 첫 1/stages 동안(SkillGesture.drag_cancel_time) 누른 곳에서 이 거리(px) 넘게 끌면 모으기를 버리고 걷는다
## (사용자 12-13 M1 "이동하려 했는데 써짐"). 첫 칸은 더 일찍 차지만(떼면 나감) 이 시간은 그대로. 그 뒤엔 멀리 끌어도 조준만 (다 모은 조준이 풀리지 않게). 0이면 끔.
## 12-26 사용자 결정으로 끔 (90 → 0), 폴드 기록에서 75번 중 11번이 이것으로 취소됨. 다시 켜려면 90.
@export var gesture_charge_cancel_drag: float = 0.0
## 제자리 누름이 이 시간(초) 넘으면 모으기 고리가 옅게 차오르기 시작 (모으기 시작 전에도 반응이 보이게, 실제 시작 시점은 그대로).
## 연타 탭(이보다 짧음)에는 보이지 않는다.
@export var gesture_pre_ring_from: float = 0.12

@export_group("탭 연타 (A안)")
## 켜면 제자리 탭 = 평타 한 타 (근접 영웅은 근접 연계 1·2·3타, ranged_taps면 원거리), combo_hits타 뒤 탭 = tap 기술 마무리.
## 끄면 예전처럼 탭 = tap 기술 (쿨타임). 스킬 단추 누름은 켜도 예전 그대로.
@export var tap_combo: bool = true
## 탭 평타를 원거리로 (세종: 글자 던지기 연사).
@export var ranged_taps: bool = false
## 마무리 전에 이을 타 수 (3 = 탭·탭·탭 → 넷째 탭 마무리).
@export var combo_hits: int = 3
## 마무리 기술 피해 배율 (범위·개수는 그대로). 강화의 tap 수치를 먼저 반영한 뒤 곱한다.
@export var combo_finisher_mult: float = 0.6
## 마무리 뒤 tap 기술 쿨타임 = cooldown × 이 값 (연타로 쿨타임 없이 쏟아붓지 않게). 쿨타임 중 넷째 탭은 평타.
@export var combo_finisher_cd_ratio: float = 0.5
## 켜면 연타 마무리는 tap 기술 쿨타임과 따로: 1·2·3 뒤 넷째 탭은 늘 마무리, 단추 쿨타임을 쓰지도 기다리지도 않는다
## (순신·광개토, 사용자 2026-11-24 "해보자"). 끄면 예전대로 (세종 정음진·사임당 풀벌레는 남는 기술이라 쌓임 방지).
@export var combo_finisher_free: bool = false
## 손 평타 최소 간격 = 평타 간격(근접 melee_interval·원거리 ranged_interval) × 이 값 (무한 연타 방지, 공격속도 강화를 따른다).
@export var tap_min_gap_mult: float = 0.7
## 너무 빨리 친 탭을 기억하는 시간(초).
@export var tap_buffer: float = 0.2
## 연계가 이어지는 시간(초): 마지막 손 타 뒤 이 안에 다음 탭.
@export var combo_window: float = 1.2
## 자동 평타도 연계 수에 넣을지 (기본 끔: 마무리는 손으로 연타한 보상).
@export var combo_auto_counts: bool = false
## 마무리 탭은 3타가 닿고 이만큼(초) 지난 뒤에 나간다 (그 전 탭은 finisher_buffer초 기억, F1): 3타 내려베기가 보이게.
@export var finisher_after_strike: float = 0.1
@export var finisher_buffer: float = 0.5
## 마무리(넷째 탭 기술) 동안 평타(손·자동)가 끼어들지 못하는 시간(초). 음수면 마무리 시전 동작이 끝날 때까지 (CastAnim).
## 그 사이 탭은 한 번만 기억했다가 풀리면 1타로 나간다. 대시는 언제든 끊는다.
@export var finisher_recover: float = -1.0
## 빠른 칼 (12-23 메인): 칼 카드를 익힌 장 수(quick_cards, 카드가 더함). 0보다 크면 마무리는 앞 마무리로부터 quick_min_cycle초 안에는 나가지 않고 그 탭은 평타가 된다 (0장은 하나도 안 바뀜).
@export var quick_cards: float = 0.0
@export var quick_min_cycle: float = 0.88
