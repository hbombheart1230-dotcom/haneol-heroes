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
## 우두머리(is_boss)가 쏜 탄을 되날릴 때 피해 배율 (0이면 획만 날아가 피해 없음). 2026-12-05 v05 초충도: 우두머리전이 7초 짧아져 서툰 봇 패 0/6.
@export var boss_mult: float = 0.0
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
