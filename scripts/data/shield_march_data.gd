class_name ShieldMarchData
extends Resource
## 방패 무리 (ShieldMarch): 방패병이 졸병 둘셋을 뒤에 숨기고 다가와 방패를 세운다. 수치는 모두 여기. 체력·피해·적 수·빠르기는 없다.

@export var on: bool = true
## 보통에서만, 이 방패병은 한 번에 이만큼의 무리만 (0 = 무리도 대장 곁 방패도 없이 모습만, ShieldPose). 없는 이름과 어려움·지옥은 그대로.
@export var easy_bands: Dictionary[StringName, int] = {&"silla_shieldman": 1}
## 무리를 고르는 사이 (초).
@export var look_gap: float = 0.25
## 방패병이 영웅에게서 이 사이에 있을 때만 무리를 짓는다 (px).
@export var near: float = 280.0
@export var far: float = 640.0
## 이 안의 졸병, 쏘는 줄의 활·총을 부른다 (px). 가장 적게·많게.
@export var call_radius: float = 460.0
@export var line_radius: float = 460.0
@export var men_min: int = 2
@export var men_max: int = 3
## 뒤에 설 자리 [방패 뒤로, 옆으로] px, 가까운 차례. 쐐기꼴로 몸 하나 폭씩 벌린다 (방패병 하나와 뒤의 셋이 따로 세어지게).
@export var spots: PackedVector2Array = PackedVector2Array([Vector2(66, -56), Vector2(66, 56), Vector2(128, 0)])
## 모이는 동안(초) 방패는 이 몫으로 천천히 걷는다. 뒤가 처지면(lag px) 다시 이 몫.
@export var gather_time: float = 1.0
@export var gather_pace: float = 0.45
@export var lag: float = 90.0
## 영웅에게서 이만큼에서 방패를 세운다 (px).
@export var plant_dist: float = 240.0
## 뒤의 활·총이 겨누기 시작하면 이 안에서는 바로 세운다 (px, 칼 거리 밖).
@export var plant_far: float = 440.0
## 세워 두는 시간. 이만큼 걸어도 못 닿으면 거기서 세운다 (초).
@export var plant_time: float = 2.4
## 뒤의 활·총이 쏘고 나면 내린다, 적어도 이만큼은 버틴다 (초).
@export var plant_min: float = 0.6
@export var march_max: float = 5.0
## 세운 뒤에도 영웅이 이만큼보다 멀면 한 번 더 전진 (px), 한 무리에 많아야 rounds번 세운다.
@export var again_dist: float = 300.0
@export var rounds: int = 3
## 풀린 뒤 같은 방패병이 다시 무리를 짓기까지, 무너졌을 때는 더 길게 (초).
@export var rest: float = 4.0
@export var broken_rest: float = 8.0
## 영웅이 이보다 멀어지거나 앞 방패가 화면 밖에 이만큼(초) 있으면 무리를 푼다 (화면 밖에 멈춰 선 무리가 없게).
@export var lost: float = 780.0
@export var off_time: float = 0.5
## 앞 방패가 이만큼(초) 제 틱을 못 돌면(기절 등) 남은 방패가 잇는다.
@export var mate_after: float = 0.25
## 영웅이 앞면 밖에 이만큼(초) 이 거리(px) 안에 있으면 방패가 무너진다.
@export var flank_time: float = 0.3
@export var flank_dist: float = 260.0
@export_group("방패 벽 (ShieldWall)")
## 이 안의 방패병끼리 (px, 영웅 건너편까지) 많아야 wall_max명이 한 줄로 어깨를 맞댄다: 사이는 그려진 몸 너비의 이 몫 (0.2 아래로만 겹쳐 하나하나 보인다), 뒤에 숨는 사람 수.
@export var pair_radius: float = 900.0
## 이보다 먼 (건너편) 방패병은 제 곁에 짝이 없을 때만 불러 온다 (px).
@export var pair_near: float = 460.0
@export var wall_max: int = 4
@export var wall_apart: float = 0.86
## 나아가다 한 방패가 제 칸에서 간격의 이 몫보다 처지면 (돌·화로에 걸림) 줄째 그쪽으로 맞춘다.
@export var stuck: float = 0.6
## 같은 쪽의 둘째 벽은 앞 벽에서 이만큼 뒤에 선다 (px).
@export var wall_behind: float = 150.0
@export var wall_men: int = 5
## 벽이 화면 아래를 볼 때 서 있는 그림: 방패병 → (치기 동작의 칸, 도는 각도). 굽은 그림 가운데 방패가 몸 앞에 곧게 선 칸이다 (세우는 자세는 방패가 옆구리). 없으면 세우는 자세 그대로 (4군: 이미 몸 앞).
@export var wall_cells: Dictionary[StringName, Vector2i] = {&"yodong_shieldman": Vector2i(0, 45), &"silla_shieldman": Vector2i(4, 0)}
## 넘어진 동안의 그림 (그림만): 눕히지 않고 휘청 → 무릎 꿇고 버팀 → 되짚어 일어남. 칸마다 동작·칸 번호·넘어짐 진행 어디까지 (0~1).
## death는 셋째 칸(2)까지만: 그 뒤는 누운 그림이라 죽은 것처럼 보인다. death 그림의 앞뒤는 시트가 돌려 준다 (SpriteSheetSet.row_shifts) — fall_turn은 더 돌릴 칸.
@export var fall_ids: Array[StringName] = [&"yodong_shieldman", &"silla_shieldman", &"fg_shieldman"]
@export var fall_anims: PackedStringArray = PackedStringArray(["break", "break", "death", "death", "death", "death", "break"])
@export var fall_cells: PackedInt32Array = PackedInt32Array([1, 2, 0, 1, 2, 0, 5])
@export var fall_until: PackedFloat32Array = PackedFloat32Array([0.1, 0.17, 0.26, 0.7, 0.82, 0.92, 1.0])
@export var fall_turn: int = 0
## 줄 맞추기를 기다리는 끝 (초). 밀고 오는 빠르기(제 걸음의 몫)와 줄이 도는 빠르기(도/초: 영웅이 옆으로 돌면 못 따라온다).
@export var wall_gather: float = 1.5
@export var wall_pace: float = 0.62
@export var wall_turn_deg: float = 28.0
## 첫 세움 뒤에는 영웅에게서 이만큼까지 밀고 온다 (px, 방패로 밀치기가 닿는 거리).
@export var push_dist: float = 135.0
## 선 방패 앞면: 영웅은 이보다 가까이 못 다가선다 (px, 0 = 끔): 걸음도 평타의 내딛기도. 옆걸음과 내닫기, 무너진 틈은 그대로라 갇히지 않는다.
@export var wall_keep: float = 88.0
## 도로 미는 빠르기 (영웅 걸음의 배, 내딛는 걸음보다 빠르게).
@export var keep_speed: float = 1.5
## 앞길의 돌·통을 줄 전체가 함께 비켜 가려고 내다보는 거리와 옆으로 옮길 한 걸음·끝 (px). 저마다 돌아가면 줄이 갈라진다.
@export var ahead: float = 110.0
@export var aside_step: float = 28.0
@export var aside_max: float = 168.0
## 무너질 때 뒤로 밀려나는 힘 (px/초): 줄에 틈이 바로 보이게.
@export var fall_push: float = 420.0
## 방패에서 튀는 먹 획 (군기 '막힘' 획과 같은 색): 막힌 타의 길이와 굵기 (px), 무너질 때는 fall_look배, 남는 초, 색.
@export var clink_px: float = 46.0
@export var clink_width: float = 9.0
@export var fall_look: float = 2.0
@export var clink_life: float = 0.22
@export var clink_color: Color = Color(0.7, 0.69, 0.66, 0.85)
## 방패 하나가 무너진 틈이 비어 있는 초 (그 뒤 옆 방패가 메운다).
@export var close_time: float = 1.0
## 그동안 틈의 양옆은 이만큼 더 벌어져 선다 (px).
@export var hole_part: float = 16.0
## 줄 뒤로 첫 줄·다음 줄 (px).
@export var wall_back: float = 70.0
@export var wall_row: float = 62.0
## 영웅과의 가로 차이를 이만큼만 센다 (1 = 그대로): 비스듬한 줄은 세로 화면에서 겹쳐 뭉쳐 보여 되도록 가로로 눕힌다.
@export var wall_flat: float = 0.45
## 줄은 가로에서 이만큼(도)까지만 기운다: 영웅이 옆에 있어도 세로 행렬이 되지 않는다. 영웅이 줄 뒤에 about_time초 있으면 뒤로 돈다.
@export var wall_tilt: float = 25.0
@export var about_time: float = 1.2
## 처음 설 자리: 영웅의 위나 아래, 가로로는 그 거리의 이 몫까지만 벗어난다.
@export var wall_beside: float = 0.5
## 첫 무리로 나올 때: 첫 방패병은 영웅의 위나 아래 이만큼 (px), 다음은 그 옆에 붙어 나온다 (0 = 흩어져 나옴).
@export var wall_from: float = 430.0
## 활병 앞을 막는 벽 (ShieldScreen): 영웅에게서 이만큼에서 멈춰 뒤의 줄을 지킨다 (px, 0 = 끔). 뒤 두 줄의 가운데가 활 줄의 제 거리(380)다. 원은 가까이 서므로 따로 (290).
@export var screen_dist: float = 270.0
@export var screen_ring: float = 215.0
## 원에서 벽 뒤로 오는 몫 (벽 쪽 활병만).
@export var ring_share: float = 0.35
## 원에서 벽 쪽으로 치는 폭 (가운데에서 본 쪽의 cos).
@export var ring_side: float = 0.5
## 방패 하나가 가려 주는 옆 폭과 뒤 두 줄이 엇갈리는 폭 (방패 사이의 몫).
@export var cover_part: float = 0.55
@export var row_shift: float = 0.25
## 반이 무너지면 활병이 갈라져 달아난다: 초, 제 걸음의 배, 옆 1에 뒤로 이만큼.
@export var split_time: float = 1.4
@export var split_speed: float = 1.7
@export var split_back: float = 0.45
## 가운데 활병이 옆으로 가는 몫 (가장 바깥이 1).
@export var split_inner: float = 0.35
## 그 물결의 방패는 멈출 자리보다 이만큼 뒤에서 나온다. 나온 지 fresh_time초는 '방금'.
@export var screen_lead: float = 50.0
@export var fresh_time: float = 2.0
## 활병 앞으로 자리를 옮길 때 방패가 다 오기를 기다리는 끝 (초).
@export var trip_max: float = 8.0
## 앞 방패병이 나온 지 이만큼(초) 안에 나오면 같은 줄이다.
@export var row_wait: float = 6.0
## 고른 난이도 이 값까지는 벽이 서 있는 동안 활 차례가 한 줄뿐 (-1 = 끔).
@export var one_line_mode: int = 0
@export_group("")
## 세울 때: 먼지, 소리.
@export var dust: SkillVfxData
@export var sound: StringName = &"thud"
## 대장이 예고하는 동안 이 안의 방패병이 제자리에 방패를 세운다 (px).
@export var boss_radius: float = 340.0
## 모습만 (ShieldPose): 이보다 느리게 pose_wait초 이어지면 선 것, 이보다 빨리 걸으면 방패를 든다 (px/초). 세워 두는 시간과 다시 세우기까지 (초).
@export var pose_still: float = 12.0
@export var pose_wait: float = 0.15
@export var pose_walk: float = 40.0
@export var pose_time: float = 1.6
@export var pose_rest: float = 1.2


## 이 방패병이 한 번에 지을 수 있는 무리 수 (-1 = 끝없이).
func cap(e: Enemy) -> int:
	return easy_bands.get(e.data.id, -1) if e.difficulty_mode < 1 else -1


## 지금 무리가 다 찼나. of = 적 번호 → 무리.
func full(e: Enemy, of: Dictionary) -> bool:
	var most := cap(e)
	if most < 0:
		return false
	var bands := {}
	for b: Variant in of.values():
		bands[b] = true
	return bands.size() >= most
