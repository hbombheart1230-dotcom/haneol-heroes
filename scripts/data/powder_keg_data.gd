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
## 터지는 불·연기와 튀는 나뭇조각 (StageBlastFx, 33). 있으면 blast_vfx 대신.
@export var blast: PowderJarData
@export var staves: FlowBurstData
@export var blast_sfx: StringName = &"e_gun"
@export var blast_pitch: float = 0.6
@export var fuse_sfx: StringName = &"mat_blunt"

@export_group("그림")
## 터질 둘레 먹 고리 (붙은 동안).
@export var ring_color: Color = Color(0.09, 0.09, 0.11, 0.8)
## 통에 두른 띠: 쉴 때는 바닥에 어울리는 죽은 금빛, 붙으면 밝은 금빛 (사용자 12-08 "너무 튀잖아 — 평소 조용, 건드리면 분명").
## 높이 비율(위에서), 굵기.
@export var ring_gold: Color = Color(0.62, 0.5, 0.3, 0.75)
@export var ring_gold_lit: Color = Color(0.95, 0.74, 0.28, 0.95)
@export var hoops: PackedFloat32Array = PackedFloat32Array([0.28, 0.74])
@export var hoop_width: float = 9.0
## 연기 한 줄 (먹 꼬리 획): 길이·굵기·색.
@export var smoke_length: float = 46.0
@export var smoke_width: float = 12.0
@export var smoke_color: Color = Color(0.35, 0.33, 0.31, 0.2)
## 심지: 통 뚜껑 가운데에서의 점들 (통 높이 비율), 굵기, 먹색.
@export var fuse_shape: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(0.08, -0.14), Vector2(-0.05, -0.26), Vector2(0.06, -0.38)])
@export var fuse_width: float = 11.0
@export var fuse_color: Color = Color(0.12, 0.1, 0.08, 1.0)
## 심지 끝 불꽃 (먹 방울, 금↔주황 깜박임 — 빨강 아님), 크기(px). 쉴 때는 spark_idle배 크기·흐린 빛, 붙으면 거의 두 배·밝게.
@export var spark_size: float = 22.0
@export var spark_idle: float = 0.5
@export var spark_idle_alpha: float = 0.6
@export var spark_gold: Color = Color(1.0, 0.82, 0.35, 0.95)
@export var spark_orange: Color = Color(1.0, 0.55, 0.15, 0.95)
## 쉴 때 다시 그리는 횟수(초당): 불꽃 깜박임만이라 낮게 (끊김 규칙). 붙은 동안은 매 틱.
@export var idle_redraw_hz: float = 10.0


func make() -> Node2D:
	return PowderKegs.new(self)
