class_name InfantryWallPlan
extends RefCounted
## 신라 고구려 원군 세 무리의 셈 (33 → 36, 순수 계산 — 시험이 직접 읽는다): 군사마다 어디서 떠나 누구 앞에 멈춰 언제 내지르나.

enum Pose { LEVEL, BACK, THRUST, GUARD, RUN }

const DT := 1.0 / 60.0


class Man:
	var kind: int  ## 0 방패 · 1 긴 창 · 2 깃발
	var group: int
	var own: float  ## 0~1, 저마다 다른 값
	var size := 1.0
	var flip := false
	var aim: Vector2  ## 창끝이 닿을 자리 (월드)
	var foe := 0  ## 맡은 졸병 (instance id, 0 = 없음)
	var lean := Vector2.ZERO  ## 졸병 한가운데서 비켜 찌르는 px
	var at: Vector2  ## 발 자리 (월드)
	var hit: float  ## 내지르는 때 (u)
	var waits := false  ## 맡을 졸병이 없어 뒤를 받친다 (찌르지 않는다)
	var out := false  ## 뛰어들었다
	var stood := false  ## 멈춰 디뎠다
	var off := false  ## 달려 나가는 중
	var left := INF  ## 영웅이 다가와 먼저 비킨 때 (u)


## 군사 하나씩: 무리·종류·옆 자리. o = 화면 왼쪽 위 (월드).
static func men(d: InfantryWallSceneData, o: Vector2, size: Vector2) -> Array[Man]:
	var out: Array[Man] = []
	var each := d.kinds.size() / d.rests.size()
	for i in d.kinds.size():
		var m := Man.new()
		m.kind = d.kinds[i]
		m.group = i / each
		m.own = fposmod(i * 0.618034 + 0.2, 1.0)
		m.size = 0.92 + 0.18 * fposmod(i * 0.754878, 1.0)
		m.flip = i % 2 == 1
		var k := i % each
		var x := fposmod(0.2 + m.group * 0.6, 1.0) if m.kind == 2 else (k + 0.5 + 0.35 * (m.group % 2) - 0.17 + 0.3 * (m.own - 0.5)) / float(each - 1)
		m.aim = o + Vector2(x, d.rests[m.group] + 0.07 * (m.own - 0.5)) * size
		out.append(m)
	return out


## 창끝이 aim에 닿을 때의 발 자리. 깃발은 줄 뒤에 선다.
static func stand(d: InfantryWallSceneData, m: Man) -> Vector2:
	if m.kind == 2:
		return m.aim + Vector2(0.0, d.crowd.size.y * 0.95)
	return m.aim - tip(d, m)


## 발에서 내지른 창끝까지 (px).
static func tip(d: InfantryWallSceneData, m: Man) -> Vector2:
	var t := (d.tips[m.kind] - d.crowd.foot) * d.crowd.size * m.size
	return Vector2(-t.x if m.flip else t.x, t.y)


## 졸병 n명(아래 = 획이 먼저 닿는 쪽부터)을 창 든 군사(idle, 무리 차례)에게 나눈다: 앞 무리가 아래 적, 다음 무리가 그 너머. 한 졸병에 한 사람.
## 돌려줌 = idle마다 졸병 차례 (-1 = 맡을 졸병이 없다: 뒤를 받친다).
static func share(d: InfantryWallSceneData, idle: Array[Man], n: int) -> PackedInt32Array:
	var seats := PackedInt32Array()
	seats.resize(d.rests.size())
	var give := seats.duplicate()
	for m in idle:
		seats[m.group] += 1
	var left := mini(n, idle.size())
	var g := 0
	while left > 0:  # 먼저 온 무리부터 하나씩 돌아가며
		if give[g] < seats[g]:
			give[g] += 1
			left -= 1
		g = (g + 1) % seats.size()
	var from := PackedInt32Array()
	var next := 0
	var after := mini(n, idle.size())
	for k in seats.size():  # 졸병이 더 많으면 무리마다 높이를 벌려 맡는다
		from.append(clampi(n * k / seats.size(), next, n - after))
		next = from[k] + give[k]
		after -= give[k]
	var out := PackedInt32Array()
	var seat := PackedInt32Array()
	seat.resize(seats.size())
	for m in idle:
		out.append(from[m.group] + seat[m.group] if seat[m.group] < give[m.group] else -1)
		seat[m.group] += 1
	return out


## 아직 안 뛰어든 군사가 내지르는 때(hit)까지 그 앞에 가서 설 수 있는가.
static func in_time(d: InfantryWallSceneData, m: Man, hit: float, u: float, v: Rect2) -> bool:
	var goal := stand(d, m)
	return u + (gate(d, m, goal, v).y - goal.y) / (d.speed.y * 0.94) + d.ready * 0.5 <= hit


## 창끝을 aim에 두고, 이미 정한 자리(taken)와 영웅에게서 더 먼 쪽 손으로 선다. 그래도 붙으면 apart만큼 옆으로 비켜 비스듬히 찌른다.
static func place(d: InfantryWallSceneData, m: Man, aim: Vector2, taken: PackedVector2Array, hero: Vector2, props: Array[Rect2] = []) -> void:
	var best := -INF
	var base := aim
	var side := false
	for k in 6:
		m.flip = k % 2 == 1
		m.aim = base + Vector2([0.0, -0.5, 0.5][k / 2] * d.apart, 0.0)
		var at := stand(d, m)
		var dodge := PropOccluders.side_step(at, props)  # 소품 위면 실제로 설 자리로 잰다
		at.x += dodge if dodge != INF else 0.0
		var room := absf(at.x - hero.x) - 1000.0 if crowds(d, at, hero) else INF
		for t in taken:
			if absf(t.y - at.y) < 130.0:
				room = minf(room, absf(t.x - at.x))
		room = minf(room, d.apart) - k / 2 * 12.0
		if dodge != 0.0:
			room -= 500.0
		if room > best:
			best = room
			aim = m.aim
			side = m.flip
	m.aim = aim
	m.flip = side


## at에 서면 영웅과 겹쳐 보이는가. part = 자리의 몫 (멈춘 뒤에는 조금 좁게 봐, 서자마자 비키지 않는다).
static func crowds(d: InfantryWallSceneData, at: Vector2, hero: Vector2, part: float = 1.0) -> bool:
	var off := at - hero
	return absf(off.x) < d.hero_room.x * part and off.y > -d.hero_room.y * part and off.y < d.hero_room.z * part


## 멈출 자리: 달리는 사이 영웅이 그리로 오면 옆으로 비켜 잡는다 (제 자리에서 가까운 쪽).
## 큰 소품 꼭대기도 옆으로 비킨다.
static func beside(d: InfantryWallSceneData, goal: Vector2, hero: Vector2, props: Array[Rect2] = []) -> Vector2:
	var dx := PropOccluders.side_step(goal, props)
	if dx != INF:
		goal.x += dx
	if not crowds(d, goal, hero):
		return goal
	var side := 1.0 if goal.x >= hero.x else -1.0
	var spot := Vector2(hero.x + d.hero_room.x * side, goal.y)
	if props.any(func(r: Rect2) -> bool: return PropOccluders.on_top(spot, r)):  # 비킨 자리가 소품 위면 영웅의 다른 쪽으로
		spot.x = hero.x - d.hero_room.x * side
	return spot


## 아직 뛰어들지 않은 군사가 나올 자리: 멈출 자리 바로 아래, 화면 밖.
static func gate(d: InfantryWallSceneData, m: Man, goal: Vector2, v: Rect2) -> Vector2:
	return Vector2(goal.x + 60.0 * (m.own - 0.5), maxf(v.end.y + d.crowd.size.y * m.size + 40.0 * m.own, goal.y + 60.0))


## 맡을 적이 없는 군사와 깃발: 앞줄(line = 무리의 가장 아래 적) 뒤, 화면 폭에서 가장 빈 자리에 선다.
static func back_up(d: InfantryWallSceneData, m: Man, line: float, taken: PackedVector2Array, v: Rect2, hero: Vector2, props: Array[Rect2] = []) -> void:
	var best := -INF
	var aim := m.aim
	for k in 9:
		m.aim = Vector2(v.position.x + v.size.x * (0.07 + 0.105 * k + 0.02 * m.own) + (tip(d, m).x if m.kind != 2 else 0.0), line + lerpf(d.behind.x, d.behind.y, m.own))
		var at := stand(d, m)
		var dodge := PropOccluders.side_step(at, props)
		at.x += dodge if dodge != INF else 0.0
		var room := 260.0
		for t in taken:
			room = minf(room, Vector2(t.x - at.x, (t.y - at.y) * 0.6).length())
		if crowds(d, at, hero):
			room -= 1000.0
		if dodge != 0.0:
			room -= 500.0
		if room > best:
			best = room
			aim = m.aim
	m.aim = aim


## 뛰어드는 때: 제 무리가 멈출 때(early)에 닿도록.
static func leaves(d: InfantryWallSceneData, m: Man, way: float) -> float:
	return maxf(d.first_u + d.start_late * m.own, m.hit - d.early[m.group] - way / lerpf(d.speed.x, d.speed.y, 0.5) - d.start_late * m.own)


## 한 걸음(dt): 멈출 자리로 달린다. 늦었으면 빨라지고, 영웅 둘레는 비켜 간다. 멈췄으면 true.
static func run(d: InfantryWallSceneData, m: Man, goal: Vector2, u: float, dt: float, hero: Vector2) -> bool:
	var left := goal - m.at
	var fast := clampf(absf(left.y) / maxf(m.hit - d.early[m.group] - u, 0.01), d.speed.x * (0.94 + 0.12 * m.own), d.speed.y)
	var side := left.x / maxf(absf(left.y) / fast, dt)
	var off := m.at.x - hero.x
	if absf(off) < d.hero_clear and m.at.y - hero.y > -40.0 and m.at.y - hero.y < 420.0 and goal.y < hero.y + 60.0:
		side = d.side_speed * (1.0 if off > 0.0 or (off == 0.0 and m.flip) else -1.0)
	m.at += Vector2(clampf(side, -d.side_speed, d.side_speed) * dt, clampf(left.y, -fast * dt, fast * dt))
	return absf(goal.y - m.at.y) < 1.0


## 달리는 군사가 다른 군사와 겹쳐 보이면 옆으로 조금씩 벌어진다 (멈춰 디딘 군사는 그대로: 달리는 쪽이 비킨다).
static func ease_apart(d: InfantryWallSceneData, men_: Array[Man], dt: float) -> void:
	for i in men_.size():
		var m := men_[i]
		if not m.out or (m.stood and not m.off):
			continue
		var push := 0.0
		for k in men_.size():
			var off := m.at - men_[k].at
			if k != i and men_[k].out and absf(off.x) < d.apart * 0.65 and absf(off.y) < 60.0:
				push += 1.0 if off.x > 0.0 or (off.x == 0.0 and i > k) else -1.0
		m.at.x += signf(push) * d.side_speed * 0.6 * dt


static func pose(d: InfantryWallSceneData, m: Man, u: float) -> Pose:
	if not m.stood or m.off:
		return Pose.RUN
	if m.waits and m.kind != 2:  # 뒤를 받치는 군사: 겨눈 채
		return Pose.LEVEL if u < m.hit + d.hold_out else Pose.GUARD
	if m.kind == 2:  # 깃발: 세움 → 내지르는 때에 좌우로 흔듦
		return Pose.LEVEL if u < m.hit - d.back else (Pose.BACK if u < m.hit else (Pose.THRUST if u < m.hit + d.hold_out else Pose.GUARD))
	if u >= m.hit - 0.03:
		return Pose.THRUST if u < m.hit + d.hold_out else Pose.GUARD
	return Pose.BACK if u >= m.hit - d.back else Pose.LEVEL


## 몸을 낮춘 정도 (0~1): 멈춰 디딜 때와 창을 당길 때 웅크렸다가 내지르며 편다.
static func coil(d: InfantryWallSceneData, m: Man, u: float) -> float:
	var t := (u - m.hit + d.back) / d.back
	return clampf(t, 0.0, 1.0) if u < m.hit - 0.03 and m.kind != 2 and not m.waits else 0.0


## 내지르고 잠깐 섰다가 위로 달려 나가기 시작하는 때: 제가 찌른 때부터 세어 저마다 다르다 (다 같이 굳어 있지 않게).
static func off_u(d: InfantryWallSceneData, m: Man) -> float:
	return minf(m.hit, 0.0) + d.hold_out + lerpf(d.stay.x, d.stay.y, m.own)


## 보이는 몫 (0~1): 달려 나가며 옅어진다.
static func seen(d: InfantryWallSceneData, m: Man, u: float) -> float:
	return minf(1.0 - smoothstep(d.fade.x, d.fade.y, u - off_u(d, m)), 1.0 - smoothstep(0.0, 0.15, u - m.left))


## 이 바닥 그림(경로)에서 at이 물 위인가.
static func wet(d: InfantryWallSceneData, floor_path: String, at: Vector2) -> bool:
	var i := d.water_floors.find(floor_path)
	if i < 0 or i >= d.water_areas.size() or not Geometry2D.is_point_in_polygon(at, d.water_areas[i]):
		return false
	for s in d.stones:  # 바위를 디디면 땅
		if Geometry2D.is_point_in_polygon(at, s):
			return false
	return true
