class_name HeroGrowthData
extends Resource
## 판을 넘어 남는 영웅 성장 수치 (data/progression/hero_growth.tres). 입력은 성장 점수 하나 (지금은 처음 깬 전장 수,
## 나중에 재화로 산 점수로 바꿔도 HeroGrowth.points 한 곳만 바뀐다).

const PATH := "res://data/progression/hero_growth.tres"

## 판 밖 성장 끔 (사용자 2026-12-01 "판 밖 성장 없애고 스킬 이펙트만 가져가게"): 체력·피해 %와 기술 시작 단계는
## data/progression/hero_growth.tres에서 0 (코드·기본값은 그대로 — 되돌리려면 그 파일의 hp_per·atk_per·skill_start_max 줄 셋을
## 지우면 된다: 옛 값 0.08 / 0.08 / 2. top_stage_from_points = 3은 남겨도 옛 문턱과 같다).
## 기술 맨 위 단계(5단계)도 판 밖으로는 열지 않는다 (top_stage_from_points 9999, 판 안 경지 15에서만).
## 점수 하나당 최대 체력·모든 피해 (기본 공격·기술) 오름 비율.
@export var hp_per: float = 0.08
@export var atk_per: float = 0.08
## 이 점수마다 기술 시작 단계 +1 (SkillGrowthData 단계), 시작 단계 상한.
@export var skill_every: int = 3
@export var skill_start_max: int = 2
## 시작 단계가 이 이상이면 기술 맨 위 단계(5단계)가 열린다.
@export var top_stage_from_start: int = 1
## 0 이상이면 시작 단계 대신 점수(깬 전장 수)가 이 이상일 때 맨 위 단계가 열린다. -1 = 시작 단계 기준 (top_stage_from_start).
## 데이터 값 9999 = 판 밖으로는 안 열림 (사용자 2026-12-01: 맨 위 단계는 판 안 경지 15에서만 — 그 열기는 판 안 쪽이 한다).
@export var top_stage_from_points: int = -1
## 점수 상한 (데이터 값으로만).
@export var max_points: int = 99
