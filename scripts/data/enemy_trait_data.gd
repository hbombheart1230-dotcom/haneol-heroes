class_name EnemyTraitData
extends Resource
## 적 성질 한 가지 (EnemyData.traits): 난이도가 올라갈 때 켜지는 "똑똑한 버릇". 수치는 여기, 움직임은 EnemyTraits.
## 비어 있으면 지금 그대로 (보통). 어떤 성질을 어느 난이도에 켤지는 난이도 틀이 EnemyData.active_traits()에서 고른다.
## 설계: docs/research/enemy_traits_and_card_pairs.md (한산 잡몹·정예).

enum Kind {
	SCATTER,  ## 흩어짐 (졸병): 영웅 발밑에 4타 마무리 고리가 뜨면 갈라져 물러난다.
	SHIELD_FRONT,  ## 방패막이 (중갑): 철포병이 겨누는 동안 그 앞으로 나와 선다.
	FLANK,  ## 에돌기 (졸병·들쥐): 멀 땐 옆으로 비껴 다가와 한쪽에서만 몰리지 않는다.
	LATE_STRIKE,  ## 늦게 치기 (정예): 예고가 다 찬 뒤 한 박자 숨 고르고 친다 — 빨라진 칼·충전으로 고리 차자마자 받아치는 버릇에 맞섬.
	PUNISH_CHARGE,  ## 노려 쏘기 (쏘는 졸병): 영웅이 기를 모으면 쉬는 시간을 줄여 바로 겨눈다 — 서서 모으기에 맞섬.
	DASH_END,  ## 끝 자리 내려치기 (중갑): 긴 내닫기가 내려앉으면 그 자리에 바로 내려치기 예고 (멀어도) — 긴 내닫기로 파고들어 서 있기에 맞섬.
	GUARD_BREAK,  ## 잔매 (졸병): 영웅에게 막기 고리가 있으면 짧은 두 번 찌르기로 바꿔 친다 — 막기 고리 개수에 맞섬.
	SYNC,  ## 맞춰 덤비기 (졸병): 곁의 같은 성질 졸병이 겨누기 시작하면 쉬는 중이 아닌 한 같은 박자에 겨눈다 — 하나씩 끊어 치는 속도에 맞섬.
	KITE,  ## 물러나며 쏘기 (쏘는 졸병): 겨누는 동안 뒷걸음 — 붙어서 넓게 치는 범위에 맞섬.
	SURROUND,  ## 에워싸기 (졸병): 영웅 둘레를 몇 칸으로 나눠 제 칸으로 돌아 들어온다 — 한 방향 범위·내닫기 빠져나가기에 맞섬.
	CHAIN_EXTRA,  ## 이어치기 한 고리 더 (정예·중간): 자기 이어치기(둘 이상) 끝에 jab 공격을 단다 (같은 꼴도) — 첫 몇 타만 피하고 받아치는 버릇에 맞섬.
	MARKS,  ## 표시 얹기 (정예·중갑): marks_kind 꼴 공격의 예고 때 marks 표시를 함께 깐다 (예: 돌진 + 화살 비) — 옆 내닫기 피하기에 맞섬.
	LEAD_SHOT = 12,  ## 앞질러 쏘기 (쏘는 적): 화살 예고 줄을 영웅이 가던 쪽 앞에 긋는다 — 옆걸음만으로 화살 피하기에 맞섬.
	FAN_SHOT = 13,  ## 부채 화살 (활 대장): 이어 쏘기 마지막 발(홑발이면 그 발)을 여러 발 부채꼴로 — 옆 내닫기·옆걸음으로 빠질 길에 맞섬.
	BACKSTAB = 14,  ## 뒤잡기 (닌자·졸병, 어려움 = 영웅 읽기): 영웅이 등지고 있으면 곧장 오지 않고 등 뒤 자리로 돌아 붙는다 (ReadMoves).
	HAZARD_AVOID = 15,  ## 장치 피하기 (졸병, 지옥 = 함께 싸우기): 앞길에 불·포격 줄 같은 무대 장치가 있으면 비껴 돌아온다 — 장치 안에 선 영웅을 장치째 에워쌈 (ReadMoves).
	BLOCK_PATH = 16,  ## 길막기 (방패병, 어려움 = 영웅 읽기): 영웅이 걷는 쪽 앞자리로 가서 막아선다 (ReadMoves) — 내닫기로 빠져나가는 길을 막음.
	DASH_PUNISH = 20,  ## (번호 고정: 다른 가지의 LEAD_SHOT 12·FAN_SHOT 13과 안 겹치게) 내닫기 직후 노리기 (우두머리, 어려움): 영웅 내닫기가 끝나면 쉬는 시간을 punish_wait초로 줄여 곧바로 겨눈다 — 내닫기 재충전 틈 (BossReads).
	HABIT = 21,  ## 버릇 읽기 (우두머리, 어려움): 영웅이 오래 붙어 있으면 habit_near_attack, 오래 멀리 있으면 habit_far_attack으로 다음 공격을 바꾼다 (BossReads).
	FEINT_LATE = 22,  ## 반 박자 늦춤 (우두머리, 지옥): feint_kinds 꼴 공격 feint_every번에 한 번, 고리가 다 찬 채 feint_hold초 머문다 (BossHell).
	FEINT_TURN = 23,  ## 방향 틀기 (우두머리, 지옥): 줄 공격 예고가 turn_at만큼 찼을 때 영웅 쪽으로 한 번, 최대 turn_max_deg도 꺾는다 (BossHell).
	ESCORT_PIN = 24,  ## 호위 합 (우두머리, 지옥): 부하가 영웅 뒤에서 퇴로를 막으면 쉬는 시간을 pin_wait초로 줄여 바로 친다 (BossHell).
	FAR_RUSH = 26,  ## 먼 데서 맞으면 내닫기 (졸병, 세종 전장): 영웅이 far_px보다 멀 때 맞으면 answer_time초 곧장·빠르게 (FarAnswers).
	FAR_SHIELD = 27,  ## 먼 데서 맞으면 방패 앞세우기 (방패·정예, 세종 전장): 곧장 다가오며 앞에서 오는 평타 글자를 막는다 (FarAnswers).
	FAR_DUCK = 28,  ## 먼 데서 맞으면 몸 낮춰 흩어지기 (쏘는 졸병, 세종 전장): 곁의 같은 성질과 함께 옆으로 갈라진다 (FarAnswers).
	LOW_HP_PRESS = 25,  ## 약점 노리기 (우두머리, 지옥): 영웅 체력이 low_hp_frac 아래면 쉬는 틈·버릇 읽기 쿨을 줄여 몰아붙인다 (BossHell).
}

@export var id: StringName = &""
## 전장 성질(StageTheme.grunt_traits)일 때 이 적 id들에만 붙는다 (여러 전장이 같이 쓰는 졸병을 그 전장에서만). 적 자료에 직접 단 성질은 안 본다.
@export var for_ids: PackedStringArray = PackedStringArray()
@export var kind: Kind = Kind.SCATTER
## 화면 글 (한국어만).
@export var label: String = ""
## 이 똑똑함 단계(SmartsLadder: 지도 칸 + 원정 덤 + 난이도 덤)부터 켜진다. 0(자기 전장 1칸 보통)은 어떤 성질도 안 켜진다
## (EnemyData.active_traits). 1 = 원정 보통·2칸 보통부터, 2 = 어려움 1칸부터.
@export_range(1, 6) var min_level: int = 1
## 고른 난이도(0 보통·1 어려움·2 지옥)가 이 값 이상일 때만 (똑똑함 단계와 함께 본다). 우두머리 '읽는 수'는 1 — 보통 판은 사다리 칸·원정 덤이 올라도 그대로
## (build/plan/boss_difficulty_tools_12-04.md: 보통은 압박과 박자만, 영웅 읽기는 어려움부터).
@export_range(0, 2) var min_mode: int = 0
## 0보다 크면 보통(0)에서도 이 물결(1부터 셈)부터 켜진다 (보통 후반이 너무 쉬워서, 사용자 결정 2026-11-30: 전장마다 1개). 0 = 보통은 안 켬.
## 수치(체력·피해·속도·적 수)는 안 건드리고 움직임만 바뀐다. 어려움·지옥은 min_level대로 전 물결.
@export_range(0, 6) var normal_from_wave: int = 0
@export_group("흩어짐")
## 영웅이 이 거리(px) 안일 때만 물러난다.
@export var trigger_radius: float = 220.0
## 물러나는 비중 (0 = 그대로 쫓음, 1 = 완전히 물러남).
@export_range(0.0, 1.0) var retreat_mix: float = 0.8
## 뒤로만이 아니라 옆으로 갈라지는 정도 (0 = 곧장 뒤).
@export var split_side: float = 0.6
@export_group("방패막이")
## 지킬 아군 적 id.
@export var ally_ids: PackedStringArray = PackedStringArray(["waegun_gunner"])
## 아군에게서 영웅 쪽으로 이만큼(px) 앞에 선다.
@export var gap: float = 90.0
## 이 안의 아군만 지킨다 (px).
@export var ally_radius: float = 600.0
## 자리에 닿았다고 보는 거리 (px): 이 안이면 선 채로 영웅을 본다.
@export var hold_radius: float = 24.0
## 0보다 크면 마리마다 자리를 옆으로 이만큼(px)씩 (-1·0·+1칸) 벌려 한 줄로 선다 (방패 벽, 신라 구원 지옥). 0 = 한 자리.
@export var wall_spread: float = 0.0
@export_group("에돌기")
## 영웅이 이 거리(px)보다 멀면 비껴 다가온다. 가까우면 곧장.
@export var flank_range: float = 160.0
## 비껴가는 각도(도). 마리마다 ±로 갈린다.
@export var flank_deg: float = 35.0
@export_group("성장 맞서기 (GrowthCounters)")
## 늦게 치기: 다 찬 뒤 숨 고르는 시간(초).
@export var late_hold: float = 0.3
## 노려 쏘기: 영웅이 모으는 동안 남은 쉬는 시간을 이 초로 줄인다.
@export var punish_wait: float = 0.25
## 끝 자리 내려치기: 긴 내닫기가 내려앉은 자리가 이 거리(px) 안이고 쉬는 중이 아니면 그 자리에 예고 (자기 공격이 내려치기일 때만).
@export var dash_end_range: float = 420.0
## 끝 자리 치기를 걸 자기 공격 꼴 (EnemyAttackData.Kind 번호: 0 내려치기, 4 돌진 = 초충도 2 사마귀 내리꽂기).
@export var dash_end_kinds: PackedInt32Array = PackedInt32Array([0])
## 끝 자리 겨누기: 켜면 사격도 내려앉은 자리로 바로 겨눈다 (궁수, 메인 2026-12-03 원거리 견제 ④). 끄면 내려치기만.
@export var dash_end_shoot: bool = false
## 잔매: 영웅에게 막기 고리가 있을 때 쓰는 공격 (이어치기로 두 번). 고리가 없으면 원래 공격으로 돌아간다.
@export var jab: EnemyAttackData
@export_group("어려움·지옥 손잡이 (SmartMoves)")
## 맞춰 덤비기: 이 거리(px) 안 같은 성질 졸병이 겨누기 시작한 지 sync_window초 안이면 같이 겨눈다 (사거리 안이고 쉬는 중이 아닐 때).
@export var sync_radius: float = 260.0
@export var sync_window: float = 0.2
## 물러나며 쏘기: 겨누는 동안 걷기 빠르기 배율로 뒷걸음 (EnemyAttack.kite_extra).
@export var kite: float = 0.5
## 앞질러 쏘기: 영웅 속도 × (예고 + 날아갈 시간) × shot_lead_k 만큼 앞에 겨눈다, 최대 shot_lead_max px (예고 줄도 그 자리).
@export var shot_lead_k: float = 0.5
@export var shot_lead_max: float = 150.0
## 부채 화살: 마지막 발을 fan_count발, 가운데 줄에서 ±fan_deg도로 고르게 (예고 줄도 그만큼, 동시 예고 상한은 한 묶음).
@export var fan_count: int = 3
@export var fan_deg: float = 15.0
## 에워싸기: 영웅 둘레 칸 수와 그 고리 반지름(px). 영웅이 이보다 멀면 제 칸 쪽으로 돌아 들어온다.
@export var surround_slots: int = 4
@export var surround_radius: float = 200.0
@export_group("전장 손잡이 (StageKnobs)")
## 표시 얹기: 깔 표시와 그 표시를 얹을 공격 꼴 (EnemyAttackData.Kind 번호, 4 = 돌진). 이어치기 한 고리 더는 위 jab을 쓴다.
@export var marks: BossMarkData
@export var marks_kind: int = 4
@export_group("물결 3 정예 수 (ReadMoves)")
## 뒤잡기: 영웅이 보는 쪽에서 이 각(도)보다 벌어진 쪽에 있으면 '등졌다'고 본다. 영웅이 backstab_range(px) 안일 때만.
@export var backstab_cone_deg: float = 100.0
@export var backstab_range: float = 340.0
## 등 뒤 자리: 영웅 뒤로 이만큼(px). 자리에 닿으면 곧장 영웅에게.
@export var backstab_gap: float = 70.0
## 장치 피하기: 이만큼(px) 앞을 보고, 막혔으면 ±avoid_turn_deg씩 (두 번까지) 돌려 본다.
@export var avoid_look: float = 70.0
@export var avoid_turn_deg: float = 45.0
## 길막기: 영웅이 걷고 있으면(초당 block_min_speed px 이상) 걷는 쪽으로 block_ahead px 앞자리로 간다.
@export var block_ahead: float = 110.0
@export var block_min_speed: float = 40.0
@export_group("우두머리 읽는 수 (BossReads)")
## 버릇 읽기: 영웅이 habit_near px 안에 habit_near_secs초 넘게 있으면 habit_near_attack (붙는 영웅 밀어내기).
@export var habit_near: float = 220.0
@export var habit_near_secs: float = 2.5
@export var habit_near_attack: EnemyAttackData
## 영웅이 habit_far px 밖에 habit_far_secs초 넘게 있으면 habit_far_attack (먼 영웅 끌어오기).
@export var habit_far: float = 380.0
@export var habit_far_secs: float = 3.0
@export var habit_far_attack: EnemyAttackData
## 내닫기 직후 노리기: 내닫기를 시작한 지 이 초 안에 끝났으면 '막 끝남' (내닫기 하나에 한 번만).
@export var dash_window: float = 0.6
## 한 번 바꾼 뒤 이 초 동안은 다시 읽지 않는다.
@export var habit_cooldown: float = 8.0
@export_group("우두머리 지옥 수 (BossHell)")
## 반 박자 늦춤: 이 꼴(EnemyAttackData.Kind 번호, 0 내려치기·3 부채·4 돌진·5 끌기·6 찌르기) 공격을 feint_every번에 한 번 feint_hold초 늦게 친다.
@export var feint_kinds: PackedInt32Array = PackedInt32Array([0])
@export var feint_every: int = 3
@export var feint_hold: float = 0.3
## 늦출 때 바닥 예고와 몸이 멎는 때 (치기 전 초, LateStop).
@export var feint_stop_left: float = 0.25
## 묶는 기술(root_time)은 늦추지 않는다 (죽림공 대숲 낫질 되잡기는 짧은 찌르기라 늦추면 읽기 어렵다).
@export var feint_skip_root: bool = false
## 방향 틀기: 이 꼴 줄 공격을 turn_every번에 한 번, 예고가 turn_at만큼 찬 뒤 영웅이 줄에서 turn_min_deg 넘게 비껴난 순간 영웅 쪽으로 turn_max_deg도까지 꺾는다.
## 꺾은 뒤 남은 예고가 turn_min_left초 아래면 안 꺾는다 (새 줄이 읽히게). turn_min_deg보다 덜 틀어졌으면 그대로.
@export var turn_kinds: PackedInt32Array = PackedInt32Array([4])
@export var turn_every: int = 2
## 대장 하나가 한 싸움에서 꺾는 수의 위 끝 (메인 12-28: 두세 번이면 충분).
@export var turn_max: int = 3
@export var turn_at: float = 0.35  # 0.9초 돌진이면 꺾인 뒤 0.58초 남음 (0.5는 남은 예고 0.45 경계에 걸려 거의 안 꺾였다)
@export var turn_max_deg: float = 30.0
@export var turn_min_deg: float = 8.0
@export var turn_min_left: float = 0.45
## 예고 전체가 이보다 짧으면 안 꺾는다 (메인 규칙 예외 조건: 처음 예고 + 꺾인 뒤 남은 시간 합 0.8초 이상, boss_difficulty_tools_12-04.md 지옥 칸).
@export var turn_min_total: float = 0.8
## 꺾이는 순간 줄이 이만큼(초) 번쩍인다 (붓 예고의 번쩍임 그대로 — 꺾임을 알아보게, 메인 12-05 '가').
@export var turn_flash: float = 0.12
## 꺾이면 우두머리 몸 앞(몸 반지름 + turn_stamp_ahead px, 새 방향)에 붓 도장을 이만큼(초) 크게(turn_stamp_scale배) 찍는다 —
## 바닥 예고가 아니라 '돌아섰다' 몸짓 신호라 지옥 바닥 없는 판에도 보인다. 공용 '맞기 직전' 번쩍과 모양이 다르다 (메인 12-05 '나').
@export var turn_stamp: float = 0.25
@export var turn_stamp_scale: float = 4.0
@export var turn_stamp_alpha: float = 0.95  # 예고 끝 도장 진하기(stamp_flash_alpha)는 출시 그림새에서 0이라 따로
@export var turn_stamp_ahead: float = 130.0  # 몸 반지름 46 + 130: 우두머리 그림(1.35배) 밖 — 50이면 몸 그림 밑에 묻혔다 (내 눈 확인)
## 호위 합: 부하가 영웅에게서 pin_back px 안, 우두머리 반대쪽(pin_cos 이상)에 서 있으면 남은 쉬는 시간을 pin_wait초로.
@export var pin_back: float = 150.0
@export var pin_cos: float = 0.5
@export var pin_wait: float = 0.2
## 약점 노리기: 영웅 체력 비율이 low_hp_frac 아래면 쉬는 시간 × low_rest_mult, 버릇 읽기 쿨 × low_read_mult.
@export var low_hp_frac: float = 0.35
@export var low_rest_mult: float = 0.8
@export var low_read_mult: float = 0.5
@export_group("먼 데서 맞음 (FarAnswers, 세종 전장)")
## 영웅이 이 거리(px)보다 멀 때 맞으면 답한다 (세로 화면 반폭 330).
@export var far_px: float = 380.0
## 답하는 시간(초). 그동안 다시 맞아도 늘리지 않는다.
@export var answer_time: float = 1.2
## 답이 끝난 뒤 이 초 동안은 다시 답하지 않는다 (먼 데서 계속 맞아도 늘 흩어지거나 늘 내닫지 않고 한 박자씩, 자기 공격도 하게).
@export var answer_cooldown: float = 3.0
## 내닫기: 빠르기 배율 (Enemy.boost).
@export var rush_mult: float = 1.8
## 방패: 다가오는 빠르기 배율 (1 = 걷던 대로).
@export var shield_speed_mult: float = 1.0
## 방패: 앞 막는 각 (도).
@export var shield_front_deg: float = 120.0
## 흩어짐: 옆걸음 빠르기 배율.
@export var duck_mult: float = 1.3
## 흩어짐: 옆걸음에 섞는 앞으로 (0 = 옆으로만, 음수 = 물러나며).
@export var duck_forward: float = 0.2
## 흩어짐: 이 거리(px) 안 같은 성질 적도 함께.
@export var duck_radius: float = 220.0
