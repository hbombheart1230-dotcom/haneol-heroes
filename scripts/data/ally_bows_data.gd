class_name AllyBowsData
extends Resource
## 뱃머리 포격 (35, 사용자 12-28 "그냥 맨땅에 뱃머리만 가장자리에 크게 나와서 포격해"): 화면 가장자리에서 판옥선 뱃머리만 크게 밀고 들어와 쏘고 물러난다 (AllyBows).
## 뱃머리 뒤는 마른 붓으로 그리다 만 듯 스러지고 (영웅이 그쪽으로 달려도 온 배가 서 있지 않게), 바닥은 판 그대로 (물 없음). 때 u는 AllyShow와 같다 (치는 순간 0).

@export_group("배마다 (쏘는 차례)")
@export var at: PackedVector2Array  ## 화면 안으로 들어온 길이(화면 폭 몫)와 높이 자리(화면 높이 몫, 가운데 0)
@export var side: PackedInt32Array  ## -1 왼쪽 가장자리 / +1 오른쪽
@export var scale: PackedFloat32Array
@export var late: PackedFloat32Array  ## 늦게 떠나는 시간(초)
@export var lean: PackedFloat32Array  ## 더 기운 각도(도)

@export_group("뱃머리")
@export var tex: Texture2D  ## 오른쪽을 보는 뱃머리 (왼쪽은 결을 따라 스러진다, tools/art/pack_ship_bow.py)
@export var solid: float = 0.7655  ## 뱃머리 끝에서 이만큼(그림 폭 몫)은 온전하고 그 뒤로 스러진다
@export var tall: float = 0.33  ## 화면 높이 몫
@export var push_time: float = 0.5  ## 밀고 들어오는 시간
@export var push_over: float = 1.5  ## 멈출 때 앞으로 밀렸다 서는 세기
@export var dip_deg: float = 2.2  ## 설 때 뱃머리가 숙는 각도
@export var tilt_deg: float = -7.0  ## 뱃머리가 위를 보는 기울기
@export var recoil: Vector3 = Vector3(30, 0.32, 2.0)  ## 쏠 때 뒤로 밀리는 거리(px), 돌아오는 시간(초), 들리는 각도
@export var leave: Vector2 = Vector2(0.95, 1.5)  ## 뒤로 빠지는 때
@export var wood: Color = Color.WHITE  ## 전장마다 나무 빛깔을 조금 다르게 (바닥에 묻히지 않게, 1보다 크면 밝게)
@export var shadow: Color = Color(0.05, 0.035, 0.025, 0.5)  ## 뱃머리 밑에 붙은 그림자
@export var shadow_drop: PackedFloat32Array = PackedFloat32Array([0.075, 0.035])  ## 그림자가 내려앉은 거리 (배 높이 몫, 넓은 것 → 붙은 것)

@export_group("들어오는 길의 적")
@export var ram: Vector3 = Vector3.ZERO  ## 받혀 날아가는 높이(px)·시간(초), 뱃머리 앞 닿는 거리(px). 0 = 안 받는다. 받힌 졸병은 배 앞에 떨어지고, 정예·중장은 앞으로 밀리기만 한다 (SetPieceSweep)
@export var front: bool = false  ## 배 뒤에 선 졸병을 배가 가린다. 영웅·적장과 배 앞에 선 적은 늘 배 위에

@export_group("땅을 긁는 먼지")
@export var dust_tex: Texture2D  ## 왼쪽이 굵고 오른쪽으로 흩어지는 흙먼지 획
@export var dust: Vector3 = Vector3(230, 78, 0.45)  ## 길이·폭(px), 걷히는 시간(초)
@export var dust_color: Color = Color(0.86, 0.79, 0.68, 0.85)
@export var keel: PackedVector2Array = PackedVector2Array([Vector2(0.9602, 0.8), Vector2(0.8726, 0.94), Vector2(0.7451, 0.985), Vector2(0.6018, 0.99)])  ## 그림에서 땅에 닿는 밑동 (0~1)

@export_group("포구")
@export var guns: PackedVector2Array = PackedVector2Array([Vector2(0.8096, 0.68), Vector2(0.9514, 0.629)])  ## 그림 안 포구 구멍 (0~1)
@export var barrel: Vector2 = Vector2(1.0, 0.12)  ## 그림 안 포신이 보는 쪽
@export var flame_tex: Texture2D  ## 붓 불꽃
@export var flame_uv: Rect2 = Rect2(0.62, 0, -0.62, 1)  ## 쓰는 자리 (거울: 가는 쪽이 포구에)
@export var flame_root: float = 0.6  ## 그 자리에서 뿌리의 높이 (0 위 ~ 1 아래)
@export var flame_size: Vector2 = Vector2(160, 128)
@export var flame_life: float = 0.14
@export var flame_way: float = 0.2  ## 불이 과녁 쪽으로 꺾이는 몫 (0 = 포신 앞으로 곧게)
@export var hero_clear: float = 130.0  ## 포구가 영웅·적장에서 이만큼(px) 안이면 불·연기를 몸 아래 층에
@export var soot: Vector3 = Vector3(56, 120, 0.42)  ## 먹 연기 (처음 크기, 다 퍼진 크기 px, 걷히는 시간 초)
@export var soot_color: Color = Color(0.21, 0.19, 0.17, 0.6)
@export var smoke_core: Rect2 = Rect2(512, 544, 128, 128)  ## 연기 속 흰 덩이 (아군 그림판의 칸)
@export var smoke_size: float = 200.0
@export var smoke_life: float = 0.5
@export var smoke_color: Color = Color(1.06, 0.97, 0.84, 0.76)

@export_group("닿은 자리 (튀는 널조각 + 흙먼지 + 연기)")
@export var chip_tex: Texture2D  ## 널조각 낱장 (3 × 2칸)
@export var chip_frame: float = 0.075  ## 낱장 한 칸의 시간
@export var burst_dust: Vector3 = Vector3(0.72, 0.3, 0.42)  ## 먼지 획의 길이·폭 (터짐 크기 몫), 걷히는 시간(초)
@export var burst_fan: PackedFloat32Array = PackedFloat32Array([-162, -118, -80, -48, -14])  ## 먼지가 튀는 쪽 (도)
@export var burst_smoke: Vector2 = Vector2(0.62, 0.55)  ## 연기 크기 (터짐 크기 몫), 걷히는 시간(초)


func count() -> int:
	return at.size()


func warm_textures() -> Array[Texture2D]:
	return [tex, dust_tex, flame_tex, chip_tex]


## 들어온 몫: 0 = 화면 밖, 1 = 제자리. 끝에서 앞으로 밀렸다 선다 (1을 조금 넘었다 돌아옴). 물러날 때는 천천히 떼어져 빨라진다.
func pushed(i: int, u: float, warn_time: float) -> float:
	var t := clampf((u + warn_time - late[i]) / maxf(push_time, 0.01), 0.0, 1.0) - 1.0
	var out := 1.0 + (push_over + 1.0) * t * t * t + push_over * t * t
	return out - 1.15 * pow(clampf((u - leave.x) / maxf(leave.y - leave.x, 0.01), 0.0, 1.0), 2.0)


## 뱃머리 끝의 자리 (화면 가운데 기준 px, 그림의 오른쪽 변 가운데 높이).
func tip_at(i: int, u: float, warn_time: float, size: Vector2) -> Vector2:
	return Vector2(side[i] * (0.5 - at[i].x * pushed(i, u, warn_time)), at[i].y) * size


## 뱃머리 그림의 크기 (px).
func size_of(i: int, size: Vector2) -> Vector2:
	var high := tall * scale[i] * size.y
	return Vector2(high * tex.get_width() / tex.get_height(), high)


## 큰 기술 단추를 켠 설정에서 오른쪽 배들이 단추 뒤에 가리지 않게 (크기 몫, 붙잡는 위 끝의 화면 높이 몫). 끄면 크기 몫 1.
func right_fit(screen_h: float) -> Vector2:
	if not GameSettings.skill_button_enabled:
		return Vector2.ONE
	var top := 1.0
	var low := 0.0
	for i in count():
		if side[i] > 0:
			var half := tall * scale[i] * 0.5
			top = minf(top, 0.5 + at[i].y - half)
			low = maxf(low, 0.5 + at[i].y + half + 0.03)  # 기운 밑동 몫
	return Vector2(BigButtonRoom.fit(top, low, screen_h), top)
