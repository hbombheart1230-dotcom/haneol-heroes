class_name FlipbookData
extends Resource
## 여러 장 효과 (12-17 메인 '가+나 섞기', 사용자 "그림 덩어리" 답): 한 아틀라스에 칸을 줄지어 넣고 차례로 넘긴다.
## 칸 = tools/vfx/flipbook_sheet.py가 Codex image_gen 시트를 잘라 같은 크기·같은 기준점으로 맞춘 것 (README 외부 자산).
## 재생은 FlipbookFx (게임 시간, 멈춤·느린 시간에 같이 느려짐). 붓 셰이더(flipbook_ink)는 칸 안 UV로 칠함·마름을 얹는다.

@export var atlas: Texture2D
@export var hframes: int = 4
@export var vframes: int = 2
## 쓰는 칸 수 (0 = first부터 끝까지).
@export var frames: int = 0
## 아틀라스의 몇째 칸부터 (같은 시트의 한 칸을 따로 오래 둘 때: 예 박힘 갈라짐 바닥 자국 = 마지막 칸 하나).
@export var first: int = 0
## 칸마다 초 (짧은 기술 효과는 18~24).
@export var fps: float = 20.0
## 칸마다 머무는 배수 (비면 1): 정점 칸을 길게 (예: [1,1,1,2.5,1,1]).
@export var holds: PackedFloat32Array = PackedFloat32Array()
@export var loop: bool = false
## 반복이면 몇 초 뒤 끝 (0 = 부른 쪽이 끈다).
@export var life: float = 0.0
## 이 칸이 보이기 시작할 때 hit 신호 (타격 순간; 흔들림·소리를 붙일 자리).
@export var hit_frames: PackedInt32Array = PackedInt32Array()
@export_group("놓기")
## 칸의 기준점 (0~1, 칸 안): 이 점이 부른 자리에 놓인다 (예: 용 목 뿌리 (0.18, 0.5)).
@export var pivot: Vector2 = Vector2(0.5, 0.5)
## 칸 긴 변을 이 px로 (fit을 주면 fit × fit_k).
@export var size_px: float = 256.0
@export var fit_k: float = 1.0
## 칸 그림의 '앞'이 오른쪽(+x)이면 참: 부른 방향으로 돌린다. 거짓이면 돌리지 않음 (물기둥 등 위로 솟는 것).
@export var rotate_with_dir: bool = true
## 돌릴 때 왼쪽을 보면 위아래를 뒤집는다 (용 머리가 뒤집혀 보이지 않게).
@export var flip_when_left: bool = true
@export var modulate: Color = Color.WHITE
@export var z_index: int = 2
@export_group("붓 (flipbook_ink)")
## 붓 칠함: 처음 이 초 동안 칸 안에서 축을 따라 칠해진다 (0 = 칠함 없음).
@export var reveal_time: float = 0.0
@export var reveal_axis: Vector2 = Vector2(1, 0)
## 마름: 전체 길이의 이 몫부터 끝까지 마른 붓처럼 갉아진다 (1 = 마름 없음).
@export var erode_from: float = 1.0
## 붓 셰이더를 아예 안 씀 (그리기 묶음이 더 잘 묶인다).
@export var plain: bool = false
## 있으면 그림 밝기로 이 띠에서 색을 찾아 다시 칠한다 (왼쪽 = 어두운 곳). 움직임·모양은 그대로.
@export var tone: GradientTexture1D
## 그 그림의 밝기 범위 (낮은 값, 높은 값, 굽이): 그림마다 결의 밝기가 달라도 띠의 같은 자리에 걸리게 (39). (0, 1, 1) = 그대로.
@export var tone_range: Vector3 = Vector3(0, 1, 1)
@export_group("흐름 섞기 (방법 3)")
## 칸 i → i+1 흐름 그림 (tools/vfx/flipbook_flow.py, 같은 칸 배치, RG = 칸 UV 움직임). 있으면 칸 사이를 흐름으로 밀며 섞는다
## (6칸이 끊기지 않고 흐름). plain이면 안 씀.
@export var flow: Texture2D
## 흐름 그림 1 = 칸 UV 이만큼 (굽기 도구 출력 flow_scale).
@export var flow_scale: float = 0.0
@export_group("손맛 층 (조사 12-17: 끊어 치기·끓음·그라디언트 사라짐·오버슈트·빛)")
## 셰이더 움직임(끓음)을 끊는 박자 (12 = on twos, 0 = 끊지 않음).
@export var step_fps: float = 12.0
## 끓는 선 떨림 (칸 px, 0 = 끔).
@export var boil_px: float = 0.0
## 마를 때 갉아지는 가장자리 폭 (알파 몫, 0 = 끔) · 그 색 그라디언트 (비면 먹 한 색).
@export var burn_width: float = 0.0
@export var burn_ramp: Texture2D
## 오버슈트: 나올 때 크기가 1 + overshoot까지 넘쳤다가 pop_time초에 1로 (0 = 끔).
@export var overshoot: float = 0.0
@export var pop_time: float = 0.12
## 빛 한 층: 타격 칸(hit_frames 첫째)에서 밝은 곳에 이만큼 빛을 더하고 glow_time초에 빠진다 (0 = 끔).
@export var glow: float = 0.0
@export var glow_time: float = 0.18
@export_group("장 사이 섞기 (방법 3 가벼운 판, 12-17)")
## 0보다 크면 칸 끝 이 몫 동안 다음 칸으로 섞어 넘어간다 (1 = 칸 내내 섞음). 0 = 칸이 툭 바뀜.
@export_range(0.0, 1.0) var blend: float = 0.0
## 섞는 동안 가운데에서 바깥으로 미는 몫 (퍼지는 터짐·충격파: 흐름 지도 대신 방사 흐름). 0 = 그냥 겹쳐 섞기.
@export var flow_push: float = 0.0


func count() -> int:
	var n := maxi(maxi(hframes, 1) * maxi(vframes, 1) - maxi(first, 0), 0)
	return mini(frames, n) if frames > 0 else n


## 재생 i번째 → 아틀라스 칸 번호.
func cell(i: int) -> int:
	return maxi(first, 0) + i


func hold(i: int) -> float:
	return holds[i] if i < holds.size() and holds[i] > 0.0 else 1.0


## 한 바퀴 길이 (초).
func length() -> float:
	var s := 0.0
	for i in count():
		s += hold(i)
	return s / maxf(fps, 0.001)


## t초에 보이는 칸 (순수 계산). 반복 아니면 끝을 지나면 -1.
func frame_at(t: float) -> int:
	var n := count()
	var span := length()
	if n == 0 or span <= 0.0:
		return -1
	if t < 0.0:
		return 0
	if t >= span:
		if not loop:
			return -1
		t = fmod(t, span)
	var acc := 0.0
	for i in n:
		acc += hold(i) / fps
		if t < acc:
			return i
	return n - 1


## t초에 칸 i에서 다음 칸으로 섞는 몫 (0~1, 순수 계산). 마지막 칸·섞기 끔이면 0.
func mix_at(t: float, i: int) -> float:
	if blend <= 0.0 or i < 0 or (i >= count() - 1 and not loop):
		return 0.0
	var span := length()
	if loop and span > 0.0 and t >= span:
		t = fmod(t, span)
	var d := hold(i) / maxf(fps, 0.001)
	var into := clampf((t - frame_start(i)) / maxf(d, 0.0001), 0.0, 1.0)
	return clampf((into - (1.0 - blend)) / blend, 0.0, 1.0)


## 첫 타격 칸이 시작하는 시각 (초, 타격 칸 없으면 0): 박히는 칸을 기술 박자에 맞출 때 그만큼 일찍 건다.
func hit_time() -> float:
	return frame_start(hit_frames[0]) if not hit_frames.is_empty() else 0.0


## i번 칸이 시작하는 시각 (초).
func frame_start(i: int) -> float:
	var s := 0.0
	for k in clampi(i, 0, count()):
		s += hold(k)
	return s / maxf(fps, 0.001)


## 아틀라스 칸 i의 UV 사각 (x, y, w, h — 0~1).
func cell_uv(i: int) -> Rect2:
	var h := maxi(hframes, 1)
	var v := maxi(vframes, 1)
	return Rect2(float(i % h) / h, float(i / h) / v, 1.0 / h, 1.0 / v)


## 붓 셰이더가 필요한가 (하나라도 켜짐).
func wants_shader() -> bool:
	return not plain and (reveal_time > 0.0 or erode_from < 1.0 or boil_px > 0.0 or glow > 0.0 or flow != null or blend > 0.0 or tone != null)


## 오버슈트 크기 배율 (나이 t초): 0.85에서 1 + overshoot까지 솟았다가 pop_time에 1.
func pop_k(t: float) -> float:
	if overshoot <= 0.0 or pop_time <= 0.0 or t >= pop_time:
		return 1.0
	var k := t / pop_time
	return lerpf(0.85, 1.0 + overshoot, ease(minf(k * 2.0, 1.0), 0.4)) if k < 0.5 else lerpf(1.0 + overshoot, 1.0, ease((k - 0.5) * 2.0, 2.0))


## 빛 한 층 세기 (나이 t초): 첫 타격 칸이 보이는 순간 glow, glow_time에 0.
func glow_at(t: float) -> float:
	if glow <= 0.0 or hit_frames.is_empty():
		return 0.0
	var d := t - frame_start(hit_frames[0])
	return glow * (1.0 - clampf(d / maxf(glow_time, 0.001), 0.0, 1.0)) if d >= 0.0 else 0.0
