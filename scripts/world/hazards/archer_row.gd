class_name ArcherRow
extends RefCounted
## 궁수들의 때와 자세 (ArcherRowData, 36). 그리는 묶음은 부르는 쪽(ArrowRainPainter)이 연다. 발은 땅에 박혀 있고, 나오고 물러나는 한 걸음에만 움직인다.

const CELLS := 5
enum Pose { STEP, NOCK, HALF, FULL, LOOSE }

var d: ArcherRowData
var shift := PackedFloat32Array()  ## 궁수마다 큰 소품 꼭대기를 비켜 옆으로 옮긴 px
var shots: Array[PackedFloat32Array] = []  ## 궁수마다 놓는 때 (차례 순)


## times = 차례가 닿는 때.
func _init(data: ArcherRowData, times: PackedFloat32Array) -> void:
	d = data
	shift.resize(d.spots.size())
	for i in d.spots.size():
		var own := fposmod(i * 0.618034, 1.0) * d.late
		var line := PackedFloat32Array()
		for t in times:
			line.append(t - d.lead + own)
		shots.append(line)


## 소품(o 기준 칸) 꼭대기에 설 궁수는 옆으로 비켜 선다.
func clear_tops(props: Array[Rect2], size: Vector2) -> void:
	for i in d.spots.size():
		var dx := PropOccluders.side_step(d.spots[i] * size, props, 40.0, size.x - 40.0)
		shift[i] = dx if dx != INF else 0.0


## 궁수 i의 발 자리 (o 기준).
func foot(i: int, size: Vector2) -> Vector2:
	return d.spots[i] * size + Vector2(shift[i], 0.0)


## 궁수 i의 [자세(없으면 -1), 제자리에서 옆으로 난 거리(px), 물러나는 중인가].
func pose(i: int, u: float) -> Array:
	var line := shots[i]
	var enter := line[0] - d.ready - d.step_time
	var leave := line[-1] + d.linger + fposmod(i * 0.41, 1.0) * 0.15
	if u < enter or u >= leave + d.step_time:
		return [-1, 0.0, false]
	if u < enter + d.step_time:
		var t := (u - enter) / d.step_time
		return [Pose.STEP, -d.step_far * (1.0 - t) * (1.0 - t), false]
	if u >= leave:
		var t := (u - leave) / d.step_time
		return [Pose.STEP, -d.step_far * t * t, true]
	var from := enter + d.step_time
	for shot in line:
		if u < shot:
			var f := (u - from) / maxf(shot - from, 0.01)
			return [Pose.NOCK if f < 0.34 else (Pose.HALF if f < 0.62 else Pose.FULL), 0.0, false]
		from = shot + 0.1
		if u < from:
			return [Pose.LOOSE, -d.kick * (1.0 - (u - shot) / 0.1), false]
	return [Pose.LOOSE if u < line[-1] + 0.24 else Pose.NOCK, 0.0, false]


## 발 자리들과 몸·그림자. o = 땅에 박은 화면 왼쪽 위.
func paint(bodies: SetPieceCrowd, shade: SetPieceBatch, u: float, o: Vector2, size: Vector2, alpha: float) -> void:
	var rows := d.crowd.cells.y - 1  # 맨 아랫줄은 화살
	for i in d.spots.size():
		var p := pose(i, u)
		if p[0] < 0:
			continue
		var at := o + foot(i, size) + Vector2(p[1], 0.0)
		var sc := bodies.scale[i % bodies.scale.size()]
		var box := d.crowd.size * sc
		var here := alpha * minf(2.0 * (1.0 - absf(p[1]) / d.step_far), 1.0)  # 나오고 물러날 때 옅게
		shade.quad(at, d.shadow * sc, 0.0, Color(d.shadow_color, d.shadow_color.a * here))
		bodies.quad(i % rows * CELLS + p[0], Transform2D(0.0, Vector2(-1.0 if p[2] else 1.0, 1.0), 0.0, at), Rect2(-d.crowd.foot * box, box), Color(1, 1, 1, here))


## 놓은 화살들 [촉 자리, 쪽, 꼬리가 자란 몫]: 오른쪽 위로 날아 화면 밖으로.
func flying(u: float, o: Vector2, size: Vector2) -> Array:
	var out: Array = []
	for i in d.spots.size():
		for shot in shots[i]:
			var age := u - shot
			if age >= 0.0 and age < d.shot_life:
				var dir := Vector2.from_angle(deg_to_rad(d.aim_deg + 9.0 * sin(i * 2.4)))
				out.append([o + foot(i, size) + d.hand + dir * (110.0 + d.shot_speed * age), dir, minf(age / 0.09, 1.0)])
	return out
