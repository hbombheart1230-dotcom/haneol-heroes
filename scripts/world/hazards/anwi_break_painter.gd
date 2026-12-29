extends SetPiecePainter
## 안위의 배 (35, AnwiBreakData): 뱃머리 하나가 왼쪽에서 밀고 들어와 여러 번 쏘고 (AllyBows), 널조각과 먼지가 배 앞에서 양옆으로 번져 나간다.
## 닿는 자리마다 판정의 획이 지나는 바로 그 때에 터진다.

var d: AnwiBreakData
var bows: AllyBows
## 닿는 자리 [화면 몫 자리(px, 왼쪽 위 기준), 닿는 때, 크기, 쏜 포 (-1 = 배가 밀고 들어오며 튀는 자리)]. bows.bursts와 같은 차례.
var _hits: Array = []


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as AnwiBreakData
	bows = AllyBows.new(show, d.bows, reds)


func begin() -> void:
	super()
	var v := view()
	bows.reset(v, warn())
	_hits = plan(v.size)
	for i in d.salvos.size():
		bows.shots.append([0, i, d.salvos[i], v.get_center(), d.last_scale if i == d.salvos.size() - 1 else 1.0])
	for h: Array in _hits:
		bows.bursts.append([v.position + h[0], h[1], h[2]])
	_place()


## 닿는 자리와 때: 화면을 나눈 칸마다 하나 (우리 배 위는 뺀다), 판정의 획이 지나는 때에. 저마다 알맞게 앞서 쏜 포에서 날아온다.
func plan(size: Vector2) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 1_597
	bows.view = Rect2(bows.view.position, size)
	for y in d.grid.y:
		for x in d.grid.x:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5) + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * d.scatter) / Vector2(d.grid) * size
			var big := rng.randf_range(d.burst_size.x, d.burst_size.y)
			if bows.covers(bows.view.position + at):
				continue
			var land := sweep().land_u(at, size)
			var from := -1
			for i in d.salvos.size():
				if _fits(land, i):
					from = i
			out.append([at, land, big, from])
	for i in d.salvos.size():  # 빈 포가 없게: 포탄이 여럿인 포에서 하나를 넘겨받는다
		var shells := out.map(func(h: Array) -> int: return h[3])
		if shells.has(i):
			continue
		for h: Array in out:
			if _fits(h[1], i) and (h[3] < 0 or shells.count(h[3]) > 1):
				h[3] = i
				break
	return out


## 포 i에서 떠난 포탄이 때 land에 알맞게 닿을 수 있나.
func _fits(land: float, i: int) -> bool:
	return land - d.salvos[i] >= d.flight.x and land - d.salvos[i] <= d.flight.y


## 판정은 지금 화면으로 잰다: 떠나기 (포가 없으면 닿기) 전의 자리는 화면을 따라가고, 떠난 뒤에는 땅에 박힌다.
func _place() -> void:
	for n in _hits.size():
		var h: Array = _hits[n]
		if show.u <= (h[1] if h[3] < 0 else d.salvos[h[3]]) or show.u == INF:
			bows.bursts[n][0] = view().position + h[0]
			bows.bursts[n][2] = 0.0 if bows.covers(bows.bursts[n][0]) else h[2]  # 영웅이 배 쪽으로 달려가 우리 배 위가 된 자리에는 안 터진다
			if h[3] >= 0:
				bows.shots[h[3]][3] = bows.bursts[n][0]


func paint(part: int) -> void:
	reds.look()
	bows.follow(view())
	_place()
	if part != AllyShow.Part.FIRE:
		bows.ships()
		bows.ground()
		bows.hits()
		bows.smokes()
		bows.guns(true)
	if part != AllyShow.Part.HULL:
		bows.guns(false)
	if reds.tops(part):
		for n in _hits.size():
			var h: Array = _hits[n]
			if h[3] < 0 or show.u >= h[1] or bows.bursts[n][2] <= 0.0:
				continue
			var s: Array = bows.shots[h[3]]
			if show.u >= s[2]:
				bows.shell(bows.muzzle(s, s[2]), bows.bursts[n][0], show.u - s[2], h[1] - s[2], d.arc)
