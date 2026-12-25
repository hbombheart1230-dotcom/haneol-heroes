class_name WaveData
extends Resource
## 물결 하나 (하데스식): enemies를 차례로. 처음 first_count마리가 먼저 나오고, 나머지는 살아 있는 적이
## WaveSetData.next_when_left 이하일 때마다 이어서 나온다. 다 나오고 다 죽으면 물결 끝.

## 원래 물결 번호 (1부터, 0 = 차례 그대로): 물결을 골라 짠 판(적장 사냥)에서도 물결 번호로 켜지는 적 성질·무대 장치가 그대로이게.
@export var number: int = 0
## 물결 알림 띠의 글과 작은 줄 (비면 "첫째 물결" 꼴 그대로, WaveBanner).
@export var title: String = ""
@export var note: String = ""
@export var enemies: Array[EnemyData] = []
@export var first_count: int = 4
## 맨 첫 무리만 이 수 (0 = first_count 그대로): 적장 사냥의 첫 정예는 혼자 (메인 12-24).
@export var lead_count: int = 0
## 이 물결에서 동시에 있는 적 최대 (0 = WaveSetData.max_alive). 난이도 단계의 추가 수는 여기에도 더해진다.
## 하데스: 상한 = 2.3 + 0.35 × 방 깊이 (docs/research/hades_data.md) → 한산 3 · 4 · 5.
@export var max_alive: int = 0
## 이 물결 마지막에 정예 한 마리 (무대의 elite, 변종 무작위).
@export var elite_last: bool = false
## 0 이상이면 정예는 살아 있는 적이 이 수 이하가 될 때까지 기다렸다 나온다 (중간 보스: 잡몹 몇 마리 → 등장).
## 정예가 마지막이라 그 뒤로는 일반 보충이 없고, 잡몹은 중간 보스의 소환으로만 나온다.
@export var elite_when_left: int = -1
## 비어 있지 않으면 정예 자리에 이 적들이 한꺼번에 나온다 (중간 우두머리 무리: 돌격·원거리·지원). 비면 무대의 정예 하나.
@export var elite_group: Array[EnemyData] = []
## 둘째 적장 (WavePartner, 메인 12-25): 이 물결의 적장이 나온 뒤 partner_after초에 하나 더. 난이도 partner_from (0 보통·1 어려움·2 지옥)부터.
## 그 전장에 이미 나오는 적장만. partner_hp > 0이면 중장의 가벼운 사본 (그 체력, 우두머리 막대·소개·단계·이름표 없음).
@export var partner: EnemyData
@export var partner_after: float = 2.5
@export var partner_from: int = 1
@export var partner_hp: int = 0
## 끄면 이 물결은 근접 잡몹 수 배율(WaveSetData.melee_count_mult)을 받지 않는다 (첫 물결을 가볍게 여는 무대).
@export var swarm: bool = true
## 대형 묶음 (FormationData): formation_after[i]마리가 나온 뒤 formations[i]가 한꺼번에 선다 (없으면 0, 물결 처음).
@export var formations: Array[FormationData] = []
@export var formation_after: PackedInt32Array = PackedInt32Array()
## 똑똑함 단계(SmartsLadder: 난이도 + 지도 덤)가 smarts_formation_from[k] 이상일 때만 더하는 대형 (자리는 smarts_formation_after[k]).
## 0.5 새 전장처럼 지도 뒤쪽·어려움에서 대형을 늘릴 때 데이터 한 줄로 (사용자 2026-12-01, 수치 올리기 아님). from이 없으면 1.
@export var smarts_formations: Array[FormationData] = []
@export var smarts_formation_after: PackedInt32Array = PackedInt32Array()
@export var smarts_formation_from: PackedInt32Array = PackedInt32Array()


## 똑똑함 단계 s에서 이 물결의 대형과 자리: [[FormationData, 자리], ...] (기본 대형 다음 똑똑함 대형).
func formations_at(s: int) -> Array:
	var out: Array = []
	for k in formations.size():
		out.append([formations[k], formation_after[k] if k < formation_after.size() else 0])
	for k in smarts_formations.size():
		var from := smarts_formation_from[k] if k < smarts_formation_from.size() else 1
		if s >= from:
			out.append([smarts_formations[k], smarts_formation_after[k] if k < smarts_formation_after.size() else 0])
	return out

@export_group("나타나는 모습 (2026-12-02 사용자 안 '다', SpawnEntry)")
## 첫 무리(first_count)·중간 우두머리 무리: 먹이 번진 자리에서 솟아오름 (끄면 예전처럼 예고 박자 뒤 그냥 생김).
@export var first_rise: bool = true
## 솟는 시간(초): 이 동안 움직이지도 치지도 맞지도 않는다.
@export var rise_time: float = 0.45
## 이어 나오는 잡몹: 화면 바로 밖에서 생겨 걸어 들어옴 (끄면 예전처럼 화면 안).
@export var rest_walk_in: bool = true
## 화면 끝에서 얼마나 밖(px)에서 생기나.
@export var walk_in_margin: float = 60.0
## 카메라가 없을 때(시뮬) 영웅에게서 생기는 거리(px).
@export var walk_in_dist: float = 700.0
