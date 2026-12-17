class_name BossFrenzyData
extends Resource
## 우두머리 광폭 (사용자 시험판 8: "우두머리 안 아파, 맞을 일이 없어" · "광폭 모드가 있어야 할 듯, 마지막에").
## 모든 난이도에서 체력이 hp_frac 아래로 내려가면 한 번 켜진다 (BossFrenzy). 체력·피해는 그대로 — 빠르고 똑똑하게만:
## 공격 간격·회복 짧게, 예고는 짧아지되 windup_min 밑으로는 안 (읽히게), 따라치기 한 번 이어 붙이기, 따라붙는 내닫기 자주.
## 지옥 단계(extra_phase, 15%)와 다른 문턱 — 광폭은 단계가 아니라 상태라 그 뒤 단계에도 그대로 걸린다.

@export var hp_frac: float = 0.25
@export_group("광폭 새 기술 (메인 12-07 북극성 \"잡몹은 쓸어버리고 우두머리는 빡세게\")")
## 비어 있지 않으면 광폭이 켜질 때 우두머리 뽑기 묶음(BossFeelData.draw_pool)에서 draw_tags에 이 꼴이 있는 첫 기술을
## 광폭 공격 목록에 더한다 (이미 뽑혀 있으면 안 더함). 처음 쓸 때 이름 외침 + 예고 더 길게는 뽑기 기술과 같다. "" = 예전 그대로.
@export var add_tag: String = ""
@export_group("광폭 밀고 당기기 (사용자 12-08 \"붙어있으면 확 밀어내고 … 확 땡기고\", BossFrenzyShove)")
## 0보다 크면 광폭 동안 이 초마다 거리 보고 밀기(BossFeelData.frenzy_push)·당기기(frenzy_pull)를 다음 공격으로. 0 = 안 함.
@export var shove_every: float = 0.0
## 영웅이 이 거리(px) 안이면 밀기, shove_far 밖이면 당기기 (그 사이면 다음 틱에 다시 봄).
@export var shove_near: float = 200.0
@export var shove_far: float = 300.0
## 밀리거나 끌려간 뒤 다음 예고까지 적어도 이 초 (영웅이 자리 잡을 틈).
@export var shove_settle: float = 1.2
## 0보다 크면 광폭에 든 순간 한 번 크게 밀기·당기기 (거리·넓이 이만큼 크게, 사용자 12-08 "광폭하는 순간에도 크게"). 0 = 안 함.
@export var shove_enter_mult: float = 0.0
@export_group("빠르게")
## 쿨타임 × (공격 사이 간격), 회복 × (치고 난 뒤 틈). 줄여도 쿨타임은 gap_min, 조합 끝 회복은 end_recovery_min 밑으로 안
## (원래 그보다 짧으면 그대로) — 우두머리 리듬 규칙(test_boss_rhythm: 때릴 틈)을 광폭에서도 아주 깨지 않게.
@export var cooldown_mult: float = 1.0
## 보통(고른 난이도 0) 쿨타임 × (음수면 cooldown_mult 그대로). 보통 긴장감은 '압박과 박자'로만 (build/plan/boss_difficulty_tools_12-04.md).
@export var cooldown_mult_normal: float = -1.0
@export var gap_min: float = 1.2
## 보통 쿨타임 바닥 (음수면 gap_min 그대로). 보통은 이어치기 없이 '박자'로만 긴장 (메인 12-05).
@export var gap_min_normal: float = -1.0
## 지옥 쿨타임 바닥 (음수면 gap_min 그대로). 사용자 12-07 "전부 추천대로": 지옥만 1.2→0.9초, 예고 길이는 그대로.
@export var gap_min_hell: float = -1.0
@export var recovery_mult: float = 1.0
@export var end_recovery_min: float = 0.9
## 예고 × . 짧아져도 windup_min초 밑으로는 줄이지 않는다 (우두머리 예고는 이미 0.8초 바닥 — 읽히는 길이).
@export var windup_mult: float = 1.0
@export var windup_min: float = 0.8
## 광폭 중 공격력 × (기본 1 = 그대로). 능력치 배율 표(EnemyStatBands 광폭 줄)가 사본에 넣는다 — 이 .tres 값은 1로 둔다.
@export var damage_mult: float = 1.0
@export_group("이어치기")
## 켜면 따라치기가 없는 근접 공격에 같은 공격을 한 번 더 이어 붙인다 (chain_gap초 뒤). 쏘기·부르기 공격은 그대로.
@export var chain_once: bool = false
## 이어치기는 '영웅을 읽는 수'라 이 난이도(0 보통·1 어려움·2 지옥) 이상에서만 (사용자 확정 12-04: 보통에 쓰지 않음).
@export var chain_min_mode: int = 0
@export var chain_gap: float = 0.3
@export_group("따라붙기")
## 따라붙는 내닫기(ChaseDashData) 쿨타임 ×.
@export var chase_cooldown_mult: float = 1.0
@export_group("보임")
## 몸에 두르는 먹 기운 (붉은색은 예고 전용이라 쓰지 않는다). 알파 0이면 없음. 반지름 = 몸 × aura_scale.
@export var aura_color: Color = Color(0.04, 0.03, 0.06, 0.65)
@export var aura_scale: float = 2.6
@export var aura_pulse_hz: float = 1.6
## 켜지는 순간 글 (비면 없음)과 멈춤(우두머리 공격만 hold초 쉼, 0이면 없음).
@export var label: String = "광폭"
@export var enter_hold: float = 0.6
@export_group("광폭 중 부르기 (시험판 9 \"몹 막 불러, 대형도 막 불러, 정하지 말고\")")
## 0보다 크면 광폭에 들어가는 순간과 그 뒤 summon_every초마다 무대 물결에서 무작위로 부른다 (FrenzySummons):
## formation_chance 확률로 원거리 대형 하나(살아 있는 대형이 없을 때만), 아니면 잡몹 무리 swarm_min~swarm_max마리.
## 어떤 무리·대형·자리도 고정하지 않고 뽑는다 (생성기 난수 — 시뮬은 씨앗대로). 모두 먹 번짐 예고 뒤 나온다 (warn_spawn).
## 화면 전체 상한은 alive_cap (폭주만): 부르기 한 번이 공용 부르기 줄(CallQueue)의 묶음 하나 — 우두머리 대형 부르기와 한 순간 burst_max까지 나눠 쓴다.
@export var summon_every: float = 0.0
@export var formation_chance: float = 0.35
@export var swarm_min: int = 3
@export var swarm_max: int = 5
## 무리는 영웅에게서 이 거리 띠(px) 무작위 각도에 (벽·바위 밖 safe_point).
@export var swarm_dist: Vector2 = Vector2(300, 440)
## 우두머리 말고 살아 있는 적(나타나는 중 포함, FrenzySummons.extra_alive)이 이만큼 차 있으면 이번 부르기는 쉰다.
## 무리는 남은 자리만큼만, 대형은 구성원이 다 들어갈 때만 (0 = 상한 없음). 폭주만 잡는다 — 메인 결정 우두머리 판 부하 16
## (test_boss_balance_sim MINION_CAP)에서 광폭 정예·중간 우두머리·우두머리 주기 부르기·중간 우두머리 부르기 몫을 남긴 값.
@export var alive_cap: int = 0
@export_group("광폭 채우기 (시험판 10 \"광폭하고 피통 채워, 중간 보스도 소환하고\")")
## 광폭이 시작될 때 (공격 목록을 갈아 끼우는 순간) 외침 heal_time초: 그동안 무적(phase_invuln — 막대가 금빛으로 맥박)이고
## 기절·휘청이 걸리지 않으며, 체력을 최대의 heal_frac만큼 고르게 다시 채운다 (25% → 60%). 0이면 채우지 않음.
@export var heal_frac: float = 0.0
@export var heal_time: float = 1.2
## 외침 때 큰 붓 글씨 크기 (label, 먹빛 대신 금빛).
@export var roar_label_size: int = 64
## 외침이 끝나면 그 전장의 중간 우두머리(생성기 elite_data)를 공용 부르기 줄로 부른다. 난이도 단계마다 수 (보통·어려움·지옥…, 끝 값이 그 위).
## 둘째부터는 체력이 elite_next_hp 아래로 내려가면 (채운 뒤 다시).
@export var elite_by_level: PackedInt32Array = PackedInt32Array()
@export var elite_next_hp: float = 0.3
## 외침이 끝날 때 정예와 함께 부를 그 전장의 다른 중간 우두머리 수 (물결 elite_group 가운데 정예가 아닌 것, 차례로).
## 난이도(EnemySpawner.difficulty_mode: 보통·어려움·지옥)마다. 사용자 2026-12-01 "보통: 중간 우두머리 1 + 정예 1"
## (어려움·지옥 값은 아직 보통과 같게 둔 자리값 — 보통이 잡힌 뒤 정함, build/plan/boss_frenzy_summons_by_level.md. 0으로 두면 보통보다 쉬워진다).
## 정예 수 elite_by_level은 똑똑함 단계(difficulty_level), 이것은 난이도(difficulty_mode)로 고른다 — 어려움·지옥 때 하나로 맞출 것. 묶음 배열 기본값은 비워 둔다.
@export var mid_by_level: PackedInt32Array = PackedInt32Array()
## 외침 뒤 체력이 mid_next_hp 아래로 내려가면 중간 우두머리를 이만큼 더 (난이도 difficulty_mode마다, 한 번). 비면 꺼짐 (기본).
## 막는 영웅 성장: 개수·범위 (hard_hell_plan 3장 '어려움 체력 50%에서 중간 1 더').
@export var mid_next_by_level: PackedInt32Array = PackedInt32Array()
@export var mid_next_hp: float = 0.5
## 어려움 이상 (난이도 단계 1+) 광폭 중 부르기 간격 (0이면 summon_every 그대로).
@export var summon_every_hard: float = 0.0
@export_group("또렷이 (사용자 시험판 11 \"광폭인지 뭔지 하나도 안 보여. 소리로도 알려 주고 보스 피통에도 표시를 확실하게\")")
## 외침 소리: 있는 소리를 낮게(roar_pitch배) 한꺼번에 겹친다 (받아 오지 않음). 비면 예전처럼 gugak_kill 하나.
@export var roar_sfx: Array[StringName] = []
@export var roar_pitch: float = 0.6
## 외침 동안 음악을 이만큼(dB) 낮췄다가 (music_duck_in초) music_duck_hold초 머문 뒤 music_duck_out초에 걸쳐 되돌린다. 0이면 끔.
@export var music_duck_db: float = 0.0
@export var music_duck_in: float = 0.08
@export var music_duck_hold: float = 1.0
@export var music_duck_out: float = 0.8
## 체력 막대: 광폭 문턱 눈금 색, 광폭 중 막대 테두리 금빛 맥박 (색·두께 px·박자 Hz), 채워지는 몫을 밝게 보이는 시간(초).
## 빨강은 예고 전용이라 쓰지 않는다.
@export var bar_mark_color: Color = Color(1.0, 0.78, 0.25)
@export var bar_glow_color: Color = Color(1.0, 0.8, 0.3)
@export var bar_glow_width: float = 5.0
@export var bar_glow_hz: float = 1.6
@export var refill_show_time: float = 1.6
## 외침 때 큰 '광폭' 붓 글씨를 화면(체력 막대 아래 가운데)에 이 시간(초) 띄운다 (roar_label_size px). 우두머리 머리 위에 쓰면
## 우두머리가 화면 위쪽일 때 막대 밑에 가려 안 보였다 (시험판 11 영상). 0이면 예전처럼 우두머리 머리 위.
@export var roar_banner_time: float = 0.0
@export var refill_color: Color = Color(1.0, 0.95, 0.7)
## 광폭 중 몸 둘레 금빛 고리 (먹 기운 위, 알파 0이면 없음): 색·두께 px·반지름(몸 × 배).
@export var ring_color: Color = Color(1.0, 0.8, 0.3, 0.0)
@export var ring_width: float = 6.0
@export var ring_scale: float = 1.35
@export_group("멈춤 연출 (사용자 시험판 12 \"광폭에서는 다 멈춰야겠어 플레이 멈추고 보스에 줌\")")
## 광폭 외침이 시작될 때 판 전체를 freeze_time초(실제 시간) 멈춘다 (FrenzyFreeze: 나무 일시정지 — 영웅·적·탄·장판·입력·피해 모두).
## 그동안 카메라가 우두머리 쪽으로 freeze_pan만큼 옮겨 가며 기준 × freeze_zoom으로 freeze_zoom_in초에 당겼다가, 끝 freeze_zoom_out초에
## 원래 시야로 돌아온다. 우두머리 그림만 움직여 광폭 자세(phase_anim)를 보인다. 0이면 끔 (시뮬은 판 시각이라 늘 끔).
@export var freeze_time: float = 1.5
@export var freeze_zoom: float = 1.35
@export var freeze_zoom_in: float = 0.3
@export var freeze_zoom_out: float = 0.35
@export var freeze_pan: float = 1.0
## 풀린 직후 resume_guard초 동안은 어느 적도 새 공격을 시작하지 않는다 (쉬는 적에 hold — 풀리자마자 억울하게 맞지 않게).
@export var resume_guard: float = 0.3
@export_group("함성·몸짓 (사용자 2026-12-04 \"광폭 모션이랑 함성 막 지르는거 넣어줘\")")
## 우두머리 함성은 EnemyData.voice의 'frenzy' 쓰임 (BossFrenzy._roar). 그 뒤 둘레 cry_radius px 안 졸개 가운데 가까운 cry_max마리가
## cry_delay초(실제 시간 — 멈춤 연출 중에도) 사이 무작위로 하나씩 cry_sfx로 따라 외친다. 동시에 나는 수는 소리 묶음 max_voices가 막는다.
## cry_sfx가 비면 따라 외치기 없음. 말소리 없이 외침만 (사용자).
@export var cry_sfx: StringName = &""
@export var cry_max: int = 4
@export var cry_radius: float = 900.0
@export var cry_delay: Vector2 = Vector2(0.35, 0.9)
## 졸개 외침 음높이 무작위 폭 (배율, 목소리가 다 같게 들리지 않게).
@export var cry_pitch: Vector2 = Vector2(0.92, 1.08)
## 광폭 동안 공격 사이(쉬는 때) taunt_every초(무작위 폭)마다 한 번 우두머리 'taunt' 쓰임 + 졸개 taunt_follow마리 따라 (cry_sfx).
## x가 0이면 끔.
@export var taunt_every: Vector2 = Vector2.ZERO
@export var taunt_follow: int = 1
## 포효 몸짓 (그림만, 판정 그대로): motion_time초(실제 시간) 동안 영웅 반대쪽으로 lean_deg도 젖히고 rise만큼 커지며
## tremble_px로 떤다. 앞 motion_in초에 젖히고 끝 motion_out초에 돌아온다. motion_time 0이면 끔.
@export var motion_time: float = 0.0
@export var motion_in: float = 0.15
@export var motion_out: float = 0.3
@export var lean_deg: float = 12.0
@export var rise: float = 0.1
@export var tremble_px: float = 3.0
@export var tremble_hz: float = 18.0
## 외침 때 기운에서 바깥으로 튀는 붓 획 수·색 (BossFrenzyAura, 먹·금 — 붉은색은 예고 전용). 0이면 없음.
@export var burst_strokes: int = 0
@export var burst_color: Color = Color(0.08, 0.06, 0.05, 0.85)
@export var burst_gold: Color = Color(0.9, 0.95, 1.0, 0.8)  # 이름만 금 — 12-17 '금=기꺾만'으로 쇠빛 흰색


## 고른 난이도의 광폭 쿨타임 바닥: 보통 gap_min_normal · 지옥 gap_min_hell (음수면 gap_min).
func gap_for(mode: int) -> float:
	if mode <= 0 and gap_min_normal >= 0.0:
		return gap_min_normal
	if mode >= 2 and gap_min_hell >= 0.0:
		return gap_min_hell
	return gap_min
