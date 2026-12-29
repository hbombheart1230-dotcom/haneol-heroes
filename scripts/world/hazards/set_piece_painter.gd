class_name SetPiecePainter
extends RefCounted
## 화면을 쓰는 장면의 그리기 뿌리 (33): SetPieceSceneData.painter()가 가리키는 스크립트가 이어받는다.
## AllyShow가 예고 시작에 begin(), 그릴 때마다 paint(part)를 부른다 (HULL = 적·영웅 몸 아래, FIRE = 위 — body_under일 때 둘로).
## 판정은 하지 않는다: 때와 자리는 sweep()의 획을 읽어 그림과 판정이 같은 순간에 닿게 한다. 순환 참조를 만들지 않게 느슨한 타입.

const LOOSE := -(1 << 40)  ## dodge_ease의 step: 발이 떠 있다 (디딤 번호는 바퀴가 음수면 음수도 된다)
const HOLD := 40.0  ## 디딘 발을 닿은 자리로 되돌릴 수 있는 px (더 당기면 다리가 늘어나 보인다)

const VEIL_TIME := 0.15  ## 옅어지거나 돌아오는 데 걸리는 초

var show: Node2D
var reds: SetPieceReds  # 붉은 예고에 비키기
var _pins: Dictionary = {}  # 번호 → 처음 나타난 때의 화면 왼쪽 위
var _sides: Dictionary = {}  # 번호 → 영웅 둘레에 처음 들어올 때 정한 비켜 갈 쪽 (±1)
var _plants: Dictionary = {}  # 번호 → [디딤 번호, 그 발이 닿은 월드 자리, 되돌린 px, 못 되돌려 끌린 px, 그때의 비킴 양]
var _ways: Dictionary = {}  # 번호 → [지난 틀의 월드 자리, 걸은 바퀴]
var _veils: Dictionary = {}  # 번호 → [지금 진하기, 잰 때 u]
var _eases: Dictionary = {}  # 번호 → 지금 적용 중인 비킴 양 (Vector2, 부드럽게 따라감)


func _init(owner_show: Node2D) -> void:
	show = owner_show
	reds = SetPieceReds.new(show)


func begin() -> void:
	_pins.clear()
	_sides.clear()
	_eases.clear()
	_plants.clear()
	_veils.clear()
	_ways.clear()
	reds.reset()


func paint(_part: int) -> void:
	pass


func view() -> Rect2:
	return show.view_now()


## 무대의 큰 소품 그림 칸 (o 기준, 아래 = 밑동): 아군이 그 꼭대기에 서거나 목책이 가로지르지 않게 (PropOccluders).
func props(o: Vector2 = Vector2.ZERO) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var ob := MetaRef.valid((MetaRef.valid(show.ev.host) as Node).get(&"obstacles")) as Obstacles if show.ev.host else null
	var arena := ob.get_parent() as Arena if ob else null
	if arena and arena.occluders:
		for r in arena.occluders.pictures():
			out.append(Rect2(r.position - o, r.size))
	return out


func warn() -> float:
	return show.ev.data.warn_time


func sweep() -> SetPieceSweepData:
	return show.ev.data.sweep


## 영웅 둘레를 비켜 가는 쪽: 둘레에 처음 들어올 때 한 번만 정한다 (영웅이 달려 부호가 바뀌어도 한 틀에 반대쪽으로 튀지 않게). 둘레를 벗어나면 잊는다.
func dodge_side(i: int, raw: float, inside: bool) -> float:
	if not inside:
		_sides.erase(i)
		return raw
	if not _sides.has(i):
		_sides[i] = raw
	return _sides[i]


## 영웅이 달려 저쪽으로 한참 지나갔으면 쪽을 바꾼다 (안 바꾸면 모두 영웅 옆 한 줄로 끌려간다).
func turn_side(i: int) -> float:
	_sides[i] = -float(_sides[i])
	return _sides[i]


## 비킴 양이 한 틀에 확 바뀌지 않게(최대 most px) 목표를 부드럽게 따라간다 (신라·4군·만주 같은 방식).
## step = 지금 디딘 디딤 번호 (안 디뎠으면 LOOSE): 디딘 동안은 발을 그 자리에 붙들 수 있는 만큼만 비키고, 나머지는 다음 걸음에 비킨다.
func dodge_ease(i: int, target: Vector2, most: float = 40.0, step: int = LOOSE) -> Vector2:
	var old: Vector2 = _eases.get(i, Vector2.ZERO)
	var cur := old.move_toward(old.lerp(target, 0.5), most)
	var p: Array = _plants.get(i, [])
	if step != LOOSE and not p.is_empty() and p[0] == step:
		cur = (p[4] as Vector2) + (cur - (p[4] as Vector2)).limit_length(HOLD - 4.0)
	if target == Vector2.ZERO and cur.length() < 0.5:
		_eases.erase(i)
		return Vector2.ZERO
	_eases[i] = cur
	return cur


## 영웅이 앞에 있으면 멀리서부터 조금씩 비키는 몫 (0~1): 가는 쪽으로 far px 앞에서 시작해 near px 안이면 다 비켰다.
static func dodge_share(ahead: float, near: float, far: float) -> float:
	return 1.0 - smoothstep(near, far, absf(ahead))


## 디딘 발은 닿은 자리에 남는다: 비키거나 화면이 움직여 발이 지금 at에 그려질 때, 닿은 자리로 되돌릴 px (most 너머는 따라온다).
func hold_foot(i: int, step: int, at: Vector2, most: float = HOLD) -> Vector2:
	var p: Array = _plants.get(i, [])
	if p.is_empty() or p[0] != step:
		_plants[i] = [step, at, Vector2.ZERO, 0.0, _eases.get(i, Vector2.ZERO)]
		return Vector2.ZERO
	p[2] = ((p[1] as Vector2) - at).limit_length(most)
	p[3] = ((p[1] as Vector2) - at - p[2]).length()
	return p[2]


## 화면 밖에서 자리를 옮긴 군사: 비킴과 디딤을 새로 시작한다.
func forget(i: int) -> void:
	_eases.erase(i)
	_sides.erase(i)
	_plants.erase(i)
	_veils.erase(i)


## 영웅이 달려들어 못 비킨 그림은 옅게 (least ~ 1): 발이 at인 그림이 영웅을 덮는 만큼. room = 옆, 위, 아래로 안 덮는 거리 px.
static func veil(at: Vector2, hero: Vector2, room: Vector3, least: float) -> float:
	var off := at - hero
	var far := maxf(absf(off.x) / room.x, off.y / room.z if off.y > 0.0 else -off.y / room.y)
	return lerpf(least, 1.0, smoothstep(0.7, 1.0, far))


## 진하기를 want로, 다 바뀌는 데 VEIL_TIME초에 걸쳐 (몇 틀 만에 바뀌면 깜박여 보인다).
func fade(i: int, want: float, least: float) -> float:
	var p: Array = _veils.get(i, [])
	if p.is_empty():
		_veils[i] = [want, show.u]
		return want
	p[0] = move_toward(p[0], want, (1.0 - least) / VEIL_TIME * maxf(show.u - p[1], 0.0))
	p[1] = show.u
	return p[0]


## 발이 뜬 동안(part 0 → 1) 되돌린 몫을 서서히 푼다: 뜨는 순간 툭 튀지 않게.
func loosen_foot(i: int, part: float) -> Vector2:
	return (_plants[i][2] as Vector2) * (1.0 - part) if _plants.has(i) else Vector2.ZERO


## 걸은 바퀴 수: 땅(월드)에서 가는 쪽 dir로 실제 나간 거리로 센다 (화면이 영웅을 따라 움직이면 그만큼 더·덜 걷는다). first = 처음 그릴 때의 바퀴.
func turns_of(i: int, at: Vector2, dir: Vector2, stride: float, first: float) -> float:
	var w: Array = _ways.get(i, [])
	if w.is_empty():
		_ways[i] = [at, first]
		return first
	w[1] += (at - (w[0] as Vector2)).dot(dir) / stride
	w[0] = at
	return w[1]


## 땅에 붙은 그림 (말뚝·불꽃·거품)의 기준점: 처음 나타난 때의 화면 왼쪽 위에 박아 둔다. 영웅이 달려 화면이 움직여도 땅 위에서 미끄러지지 않게.
## 판정도 그 순간의 화면으로 재므로 닿는 때는 서로 맞는다.
func pin(key: int) -> Vector2:
	if not _pins.has(key):
		_pins[key] = view().position
	return _pins[key]


## 그림이 덮으면 안 되는 몸들 · 발이 at인 그림이 그 몸을 가리는가 (SetPieceReds).
func leads() -> Array[Rect2]:
	return reds.leads()


static func near_lead(at: Vector2, bodies: Array[Rect2], clear: float, tall: float = 0.0) -> bool:
	return SetPieceReds.near_lead(at, bodies, clear, tall)
