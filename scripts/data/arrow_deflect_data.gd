class_name ArrowDeflectData
extends Resource
## 원거리 회피 = 튕겨내기 (사용자 2026-12-05 '다'): 내닫으며 적 탄(EnemyArrow)을 몸으로 피하면 그 탄이 붓 획이 되어
## 쏜 적에게 되날아간다. 피해 = 그 탄 피해 (정예·중간 우두머리·우두머리가 쏜 탄은 elite_mult배). 반격 시간·둘레 휘청은 근접 회피에만.
## 붓 그림만, 빨강 없음 (영웅 효과 금빛 + 먹 그림자).

@export var enabled: bool = true
@export var speed: float = 1100.0
## 쏜 적이 사라지면 이 시간(초) 동안 날던 방향으로 가다 옅어진다.
@export var fade_time: float = 0.25
## 닿는 거리(px, 쏜 적 중심까지), 가장 오래 나는 시간(초).
@export var hit_radius: float = 36.0
@export var max_time: float = 1.2
@export var elite_mult: float = 0.5
## 일제 사격·부채꼴 한 묶음(VolleyBeat 열쇠)에서 되날릴 수 있는 탄 수 (0 = 상한 없음). 영웅이 맞는 쪽 상한(max_hero_hits)과 맞춤.
@export var volley_cap: int = 2
## 붓 획 그림 (비면 CombatFeelData.stroke_art): 길이·굵기(px)·색, 밑 먹 그림자 색·굵기 배.
@export var stroke: Texture2D
@export var length: float = 90.0
@export var width: float = 22.0
@export var color: Color = Color(1.0, 0.82, 0.35, 1.0)
@export var shadow: Color = Color(0.07, 0.05, 0.1, 0.55)
@export var shadow_width: float = 1.7
## 튕겨 나갈 때·맞을 때 소리, 맞은 자리 그림.
@export var deflect_sfx: StringName = &"slash"
@export var hit_sfx: StringName = &"w_heavy"
@export var hit_vfx: SkillVfxData

@export_group("처치·사슬 (사용자 12-09 A)")
## 켜면 정예·중간 우두머리·우두머리가 아닌 쏜 적(졸병 궁수·철포병)은 되날린 탄 한 방에 쓰러진다 (단단한 적은 elite_mult 그대로).
@export var grunt_kill: bool = false
## 맞힌 뒤 chain_radius(px) 안의 다른 원거리 적(우두머리 빼고)에게 이어 날아가는 수 (0 = 끔). 이음마다 붓 획 하나.
@export var chain_count: int = 0
@export var chain_radius: float = 260.0
## 맞은 적마다 휘청(초, 0 = 끔). 슈퍼아머 적은 움찔만 (EnemyHits.parry_stagger 규칙 그대로).
@export var chain_stagger: float = 0.0
## 영웅이 내닫는 중이면 탄 닿는 거리에 이만큼(px) 더 (튕기기 쉽게).
@export var dash_catch_px: float = 0.0
## 정예 (중간 우두머리·우두머리 빼고): 되날린 피해를 적어도 최대 체력 × 이만큼 (0 = 끔, elite_mult만). 그 적의 휘청은 hard_stagger초 (0 = chain_stagger).
@export var hard_frac: float = 0.0
@export var hard_stagger: float = 0.0
## (중간 우두머리·우두머리는 hard_frac·hard_stagger 없음: 갑옷대로 피해, 그림만 움찔 — DeflectChain.after_hit, 12-10 메인)
## 사슬 반경 안에 원거리 적이 없으면 근접 졸병(정예·우두머리·세운 것 빼고)에게도 튄다.
@export var chain_melee: bool = false
## 이음마다 맞는 소리 높이 + 이만큼 (점점 높아짐).
@export var hop_pitch_step: float = 0.0
## 튕기는 순간 탄 자리 금빛 번쩍 (붓 획 둘 엇갈림): 길이(px, 0 = 끔)·굵기·남는 시간.
@export var flash_len: float = 0.0
@export var flash_width: float = 40.0
@export var flash_time: float = 0.12

@export_group("튕기는 순간 (사용자 2026-12-07 '추천대로' A)")
## 탄 자리 붓 터짐 그림·단계, 멈칫(초, 0 = 끔)·그동안 시간 배율, 소리·높이.
@export var cue_vfx: SkillVfxData
@export var cue_level: int = 0
@export var cue_stop: float = 0.0
@export var stop_scale: float = 0.05
@export var cue_sfx: StringName = &""
@export var cue_pitch: float = 1.0
## 튕김 소리(쇠 "챙")의 더한 dB와, 잇따를 때 지키는 최소 간격(초) — 맞음 소리(hit_sfx)도 같은 간격.
## 12-25 "오락실 뾰롱뾰롱": 맑은 편경이 간격 없이 잇따라 났다.
@export var cue_db: float = 0.0
@export var sfx_gap: float = 0.1
@export_group("맞을 때·처음 한 번 (C)")
## 쏜 적이 맞을 때 멈칫(초)·흔들림·큰 터짐 그림, 판에서 처음 튕겼을 때 영웅 머리 위 글 (비면 끔)·높이·크기(-1 = 기본)·남는 시간 배.
@export var hit_stop: float = 0.0
@export var hit_shake: float = 0.0
@export var hit_big_vfx: SkillVfxData
@export var first_label: String = ""
@export var label_lift: float = 110.0
@export var label_size: int = -1
@export var label_dur: float = 1.4
## 판마다 처음 몇 번 글을 띄울지.
@export var label_times: int = 1
@export_group("화면 밖 가장자리 (쏜 적이 화면 밖에서 맞으면)")
## 가장자리 금빛 붓 획: 남는 시간(초, 0 = 끔)·길이·굵기(px, 세계)·화면 안쪽 여백·색 (빨강 없음).
@export var edge_time: float = 0.0
@export var edge_len: float = 160.0
@export var edge_width: float = 26.0
@export var edge_margin: float = 40.0
@export var edge_color: Color = Color(1.0, 0.82, 0.35, 0.95)
