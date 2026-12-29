class_name SnowWake
extends SoilWake
## 내닫는 몸이 갈아엎는 눈 (33, 갈다합 광폭 "왕복 돌진"). 길을 잇고 몸을 따라가는 틀만 SoilWake와 같고 움직임은 눈의 것이다:
## 흙은 말려 솟았다 떨어지지만, 눈은 낮게 깔려 길게 밀리고 (밀린 둑 · 눈발), 가루가 떠서 늦게 가라앉고, 갈린 길이 푸른 그늘로 남는다.
## 치는 동안과 직후에는 길 전체가 희고 꽉 찬 눈 획 하나로 이어지고, 그 획이 가라앉아 눈길이 된다 (같은 띠의 진하기만 바뀐다). 그리기 둘.

const SNOW := preload("res://shaders/snow_wake.gdshader")


static func lay(parent: Node, palette: FlowPaletteData) -> SnowWake:
	return _place(SnowWake.new(), parent, palette) as SnowWake


func _init() -> void:
	_shader = SNOW
	_hold = 1.0
	_dry = 1.0
	_dust = Vector2(0.7, 1.9)
	_bank = 0.62
	_rise = 0.08
	_far = 1.05
	_thick = Vector2(0.1, 0.4)  # 따라가기는 돌진보다 0.05초 길다: 돌진 뒤 0.15초


## 떠나거나 설 때: 낮은 눈더미 여럿이 앞으로 밀려 나간다.
func burst(at: Vector2, way: Vector2) -> void:
	var lead := 48.0 if _path.size() < 2 else -18.0  # 떠날 때는 획이 시작하는 데, 설 때는 멈춘 발밑 (떨어진 덩이로 남지 않게)
	for i in 6:
		_side = -1.0 if i % 2 else 1.0
		kick(at + way * (lead + VfxRng.range_f(-14.0, 26.0)), way, VfxRng.range_f(58.0, 104.0), VfxRng.range_f(1.0, 1.5), i * 0.02)


## 눈발은 옆으로 꺾지 않고 몸이 간 쪽으로 밀린다. 좌우는 씨의 반쪽으로 (셰이더).
func kick(at: Vector2, _way: Vector2, px: float, big: float, late: float = 0.0) -> void:
	var mine := _next
	super(at + _heading.orthogonal() * _side * _wide * 0.95, _heading, px, big, late)
	_many.set_instance_color(mine, Color(fposmod(_heading.angle() / TAU, 1.0) * 0.99, VfxRng.f() * 0.49 + (0.5 if _side > 0.0 else 0.0), VfxRng.f(), 1.0))


static func warm(parent: Node) -> void:
	_warm(lay(parent, FlowPaletteData.new()))
