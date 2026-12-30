class_name BladeCutData
extends Resource
## 벤 자국 한 획 (29, BladeCutFx + shaders/blade_cut): 그림 없이 엔진이 긋는다. 대장마다 이 자료와 색(FlowPaletteData)만 새로.
## 색: hot = 날 선, core → body → deep = 안쪽으로 갈수록, ink = 날 바깥 먹 한 올.
@export var palette: FlowPaletteData
@export_group("시간 (초)")
## 한쪽 끝 → 다른 끝.
@export var draw: float = 0.08
## 다 그어진 뒤 마르기까지. 음수면 긋는 동안 꼬리가 먼저 마른다 (도는 베기).
@export var hold: float = 0.05
## 꼬리부터 마르는 초.
@export var dry: float = 0.38
## 한 번에 보이는 길이의 한도 (길의 몫): 끝이 더 가면 꼬리가 그만큼 뒤쫓는다. 한 바퀴 도는 베기가 고리로 안 보이게 0.83 = 300도. 2 = 한도 없음.
@export var span: float = 2.0
## 맞는 칸에 이미 그어진 몫.
@export var start_k: float = 0.35
@export_group("붓 (32 한 붓)")
## 순신 기술의 파도 붓 그림 (파도격과 같은 wave_band): 있으면 몸을 이 그림의 색·붓결로 칠한다 (모양은 이 자료 그대로). 세기 brush_k.
@export var brush: Texture2D
@export_range(0.0, 1.0) var brush_k: float = 0.0
## 앞날 물마루 띠 그림 (울돌목 물마루의 위쪽 가장자리)과 폭 (굵기의 몫).
@export var crest: Texture2D
@export_range(0.05, 0.5) var crest_w: float = 0.28
@export_group("꼴")
## 날이 휜 정도, 획 깊이 (띠 폭의 몫), 밝은 날 선 굵기 (px).
@export var bow: float = 0.55
@export var depth: float = 0.62
## 부채꼴에서 안쪽에서 시작해 바깥으로 감기는 몫 (반지름의): 한 바퀴 도는 베기가 고리로 읽히지 않게. 0 = 판정 끝만 따라감.
@export var spiral: float = 0.0
@export var edge_px: float = 6.0
## 쓸고 가는 쪽이 안 정해진(sweep_side 0) 부채꼴 연타를 한 번씩 반대로 (당랑거철: 두 앞발이 번갈아).
@export var alternate: bool = false
## 부채꼴의 획을 곧게 펴는 몫 (0 = 판정 끝을 따라 둥글게, 1 = 양 끝을 잇는 곧은 줄): 창의 긴 후리기. 판정은 그대로.
@export_range(0.0, 1.0) var straight: float = 0.0
## 양 끝의 뭉툭함 (0 = 뾰족한 낫·칼, 1 = 뭉툭한 도끼).
@export var blunt: float = 0.0
## 날이 지나간 자리에 잠깐 남는 가는 금: 진하기 (0 = 없음)와 남는 초 (자국이 마르기 시작한 때부터).
@export var crack: float = 0.0
@export var crack_time: float = 0.35
## 금이 안쪽으로 뻗는 길이 (띠 폭의 몫).
@export var crack_reach: float = 0.6
## 날의 뒤쪽에서 휘몰아치는 바람결 세 줄기 (눈보라): 진하기 (0 = 없음), 안쪽으로 번지는 길이 (띠 폭의 몫), 눈송이가 떠 있는 초와 수.
@export var drift: float = 0.0
@export var drift_reach: float = 0.9
@export var drift_time: float = 0.45
@export var flakes: int = 0
## 그 가운데 반드시 큰 눈송이 수 (나머지는 우연히, 거의 잘다).
@export var big_flakes: int = 0
## 안쪽 붓결 채움 더하기 (+ = 무거운 도끼, 0 = 날렵한 낫).
@export var cover: float = 0.0
## 안쪽으로 갈수록 비치는 몫 (0 = 몸이 꽉 찬 초승달, 0.7 = 날 선만 또렷).
@export var inner_fade: float = 0.7
## 갈필 꼬리 (12-27 순신 칼바람): 뒤쪽 절반이 가는 결로 갈라져 흩어지며 사라진다. 0 = 없음 (닫힌 칼날처럼 안 끝나게).
@export_range(0.0, 1.0) var tail_split: float = 0.0
## 굵기가 가장 두꺼운 자리 (작을수록 뿌리 쪽에서 눌러 굵게 시작, 1.25 = 가운데 조금 뒤).
@export_range(0.4, 1.5) var hump_pow: float = 1.25
## 마른 붓털: 몸이 가는 결로 갈라지는 세기 (0 = 없음)와 촘촘함.
@export var bristle: float = 0.0
@export var bristle_n: float = 1.0
## 거친 붓 (33): 가장자리 톱니·끊기는 날 선·갈라지는 끝. 0 = 매끈한 날 그대로.
@export_range(0.0, 1.0) var rough: float = 0.0
## 한 붓 획 (39): 가장자리 떨림을 1px 톱니 대신 긴 붓결로, 날 선은 시작이 굵고 끝이 가늘게 (휘두른 쪽이 읽힌다). 0 = 예전 그대로. hump_pow 0.6쯤과 함께.
@export_range(0.0, 1.0) var press: float = 0.0
## 나란히 긋는 줄 수와 사이 (부채꼴만, 반지름의 몫): 쌍낫 2, 발톱 3. 줄마다 그리기 한 번.
@export var lines: int = 1
@export var line_gap: float = 0.2
## 한 바퀴(360°) 도는 베기에 대신 긋는 것: 꼬리가 먼저 마르고 안에서 바깥으로 감겨 고리로 안 보인다. 없으면 이 획 그대로.
@export var spin: BladeCutData
## 몸 → 끝으로 곧게 내려 베는 띠(EnemyAttackData.swept 아님)에 대신 긋는 것 (39): 띠의 한쪽 반이 아니라 온 폭을 채운다. 없으면 이 획 그대로.
@export var chop: BladeCutData
## 있으면 벤 자국 대신 이 곧은 찌름을 긋는다 (39 긴 창): 앞날을 길게 젖힌 미는 획(PushStrokeFx)이 창끝이 된다. over·broad는 이 자료의 것.
@export var stab: PushStrokeData
## 곧은 띠의 길이를 판정 끝 너머로 늘리는 몫, 폭 배율 (39, 둘 다 판정의 15% 안): 영웅 몸 밖으로 획이 나온다.
@export_range(0.0, 0.15) var over: float = 0.0
@export_range(1.0, 1.15) var broad: float = 1.0
## 이 날이 베는 둘레의 가는 대 (BambooReapFx): 예고 때 서고, 날이 지난 차례대로 잘려 넘어간다. 온 둘레를 도는 부채꼴만. 없으면 안 선다.
@export var grove: BambooReapData
@export_group("튀는 조각 (풀잎·눈·얼음)")
@export var leaves: int = 5
@export var leaf_px: float = 13.0
## 조각의 통통함 (폭 ÷ 길이): 풀잎 0.17, 눈·얼음 조각 0.5쯤.
@export var leaf_fat: float = 0.17
@export var leaf_fly: float = 110.0
@export var leaf_life: float = 0.6
## 조각이 밀려나는 쪽: 0 = 칼이 가는 쪽, 1 = 날 앞쪽 (무거운 도끼가 앞으로 밀어냄).
@export var leaf_out: float = 0.0


func life() -> float:
	return maxf(draw + hold + maxf(dry, maxf(crack_time if crack > 0.0 else 0.0, drift_time * 1.2 if drift > 0.0 else 0.0)), leaf_life + draw if leaves > 0 else 0.0)
