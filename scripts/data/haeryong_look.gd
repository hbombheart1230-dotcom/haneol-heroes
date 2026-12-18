class_name HaeryongLook
extends Resource
## 해룡참 연출 크기 (12-18 사용자 '너무 크고 계속 때려'): 4타마다 나오는 잦은 기술이라 큰 용은 가끔, 평소엔 물마루만.
## 판정(부채·시각·피해)은 그대로 — 그림만. 시험 스위치 '해룡참 크기' (작게 / 반 / 지금).

const PATH := "res://data/heroes/look/haeryong_look.tres"

## 큰 용이 나오는 해룡참 차례 (1 = 늘, 3 = 세 번째마다). 아닌 차례는 용 없이 물마루(FanWaveFx)만.
@export var dragon_every: int = 1
## 용 굵기·머리 크기 배율 (휘감는 길 = 판정 부채는 그대로).
@export var size_k: float = 1.0
## 용 꼬리 길이·사라짐 배율 (머무는 시간; 머리가 지나는 시각 = 판정 시각은 그대로).
@export var linger_k: float = 1.0
## 높은 단계 쌍둥이 용 (InkDragonData.extra_by_stage).
@export var twins: bool = true
## 겹물결(beats)·다시 베기마다 용을 새로 그림. 끄면 물마루만.
@export var rebeat_dragon: bool = true
## 겹물결 다시 베기에 그림(물마루)을 그림. 끄면 맞는 적의 맞음 반응만 (화면이 계속 덮이지 않게).
@export var rebeat_crest: bool = true
## 물마루(FanWaveFx) 줄기 수 상한 (0 = 그대로)과 짙기 배율.
@export var crest_count: int = 0
@export var crest_alpha: float = 1.0

static var _d: HaeryongLook


static func get_default() -> HaeryongLook:
	if _d == null:
		_d = load(PATH) as HaeryongLook if ResourceLoader.exists(PATH) else HaeryongLook.new()
	return _d


## 이번 해룡참에 큰 용을 그리는지 (영웅 메타에 차례를 센다).
func dragon_now(player: Node) -> bool:
	if dragon_every <= 1 or player == null:
		return true
	var n := int(player.get_meta(&"haeryong_n", 0)) + 1
	player.set_meta(&"haeryong_n", n)
	return n % dragon_every == 1 % dragon_every


## 그려진 용에 크기·머무는 시간 배율을 씌운다.
func shape(fx: InkDragonFx) -> void:
	if fx == null:
		return
	fx.size_k *= size_k
	if not is_equal_approx(linger_k, 1.0):
		var d := fx.data.duplicate() as InkDragonData
		d.body_len *= linger_k
		d.fade_time *= linger_k
		fx.data = d


## 물마루에 줄기 수·짙기를 씌운다.
func shape_crest(fx: FanWaveFx) -> void:
	if fx == null:
		return
	if crest_count > 0:
		fx.count = mini(fx.count, crest_count)
	fx.modulate.a *= crest_alpha
