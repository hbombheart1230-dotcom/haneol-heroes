class_name AllyBlaze
extends GhostFire
## 아군 장면의 붓 불꽃 떼 (33): 발밑 도깨비불의 붓 혀 그리기(그리기 한 번, foot_fire 셰이더)를 그대로 쓰고, 어디에 얼마나 큰 불이 있는지만 장면이 준다.
## 색은 자료의 몇 가지만 (GhostFire가 색마다 점 색을 기억한다): 꺼질 때는 옅어지는 대신 작아진다.

## 그릴 불 [자리, 반지름, 색, 위상] (장면 그리기가 채운다).
var list: Array = []
var show: Node2D
var _lit := false
var arc := 0.0  ## 혀 뿌리가 한 줄로 서지 않게: 가장자리 혀는 이만큼(반지름 몫) 뒤에서, 하나 걸러 조금 앞에서 솟는다


func _init(owner_show: Node2D, z: int) -> void:
	show = owner_show
	name = "Blaze"
	z_as_relative = false
	z_index = z
	pool_alpha = 0.0  # 납작한 바닥 번짐은 접시처럼 보였다: 자국은 장면의 먹 획이 맡는다
	tongues = 3
	height = 2.0
	width = 0.42
	tongue_half = 0.55
	tongue_alpha = 0.95


func unit_shape(theta: float) -> PackedVector2Array:
	var pts := super(theta)
	if arc > 0.0:
		for k in tongues:
			var dy := arc * (0.45 * (k % 2) - _u(k) * _u(k))
			for i in (SEG + 1) * 2:
				pts[4 + k * (SEG + 1) * 2 + i].y += dy * (1.0 - float(i / 2) / SEG)
	return pts


## 쉬는 동안은 다시 그리지 않는다 (끝난 뒤 한 번 비우기만).
func _process(delta: float) -> void:
	var on: bool = show.active() and not list.is_empty()
	if on or _lit:
		super(delta)
	_lit = on


func fires() -> Array:
	return list if show.active() else []
