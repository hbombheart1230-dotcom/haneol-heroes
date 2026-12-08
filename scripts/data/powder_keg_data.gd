class_name PowderKegData
extends StageHazardData
## 화약통 (대마도부터, 양날 장치): 영웅의 공격·기술·탄, 적의 탄, 다른 화약통 폭발이 닿으면 짧은 심지 뒤 터져
## 둘레의 적과 영웅을 모두 날린다 (졸병은 EnemyFling.blast, 무거운 적은 넉백, 영웅은 큰 한 방 밀림). 둘레의 화약통은 이어 터진다.
## 박자가 없다 (period·warn_time 안 씀): 놓인 통을 누가 언제 치느냐가 박자다. 피해: enemy_damage / hero_damage (StageHazardData).

@export_group("놓기")
@export var texture: Texture2D
@export var display_height: float = 78.0
## 한 구역에 놓이는 수, 서로 떨어뜨릴 거리, 영웅 자리에서 떨어뜨릴 거리, 터진 뒤 다시 놓이기까지(초, 0 = 안 놓임).
@export var count: int = 4
@export var min_gap: float = 260.0
@export var clear_radius: float = 320.0
@export var respawn_time: float = 22.0
## 치이는 몸 반지름(px).
@export var body_radius: float = 38.0

@export_group("터짐")
## 맞고 터지기까지 심지(초): 이 동안 폭발 둘레가 먹 고리로 보인다 (양날 = 먹색, 빨강 아님).
@export var fuse_time: float = 0.45
## 이어 터질 때 심지(초, 연쇄가 차례로 번지게).
@export var chain_fuse: float = 0.14
@export var blast_radius: float = 170.0
## 졸병 날림 거리 배율 (EnemyFlingData.fling_px × 이 값), 무거운 적·정예·우두머리 넉백.
@export var fling_mult: float = 0.8
@export var enemy_push: float = 260.0
## 영웅 밀림(px)·시간(초).
@export var hero_push: float = 150.0
@export var hero_push_time: float = 0.28
@export var shake: float = 0.45
@export var blast_vfx: SkillVfxData
@export var smoke_vfx: SkillVfxData
@export var blast_sfx: StringName = &"e_gun"
@export var blast_pitch: float = 0.6
@export var fuse_sfx: StringName = &"mat_blunt"

@export_group("그림")
@export var ring_color: Color = Color(0.09, 0.09, 0.11, 0.8)
@export var fuse_flash: Color = Color(1.0, 0.82, 0.45, 1.0)


func make() -> Node2D:
	return PowderKegs.new(self)
