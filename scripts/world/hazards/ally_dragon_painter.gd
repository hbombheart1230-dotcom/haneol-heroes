class_name AllyDragonPainter
extends RefCounted
## 먹 용 (AllyShowData.Kind.DRAGON, 12-16 오죽 숲길 역사 장면 — 몽룡실 검은 용 꿈): 사건 줄(LINE)을 따라 한쪽 끝에서 솟아
## 굽이치며 다른 끝으로 쓸고 지나간다. 몸 = dragon_body를 길 따라 휜 띠 (AllyLook.ribbon), 머리 = dragon_head 사각 도형.
## 둘 다 draw_primitive라 한 묶음. 시간 show.u: 0 = 친 순간 (머리가 줄 가운데). 판정과 무관 — 그리는 자리만.

const SEGS := 14

var show: AllyShow


func _init(owner_show: AllyShow) -> void:
	show = owner_show


## 머리가 줄 위 어디인가 (0 = 들어오는 끝, 1 = 나가는 끝; 1을 넘으면 몸만 남아 빠져나가는 중).
static func head_p(u: float, pass_time: float) -> float:
	return 0.5 + u / maxf(pass_time, 0.01)


## 줄 위 s(0~1)에서 굽이 자리: 줄 가운데 c에서 along으로 (s - 0.5) × 길이, 옆으로 사인 굽이 (끝으로 갈수록 옅게).
static func path_point(c: Vector2, along: Vector2, length: float, s: float, wave: float, waves: float, phase: float) -> Vector2:
	var side := along.orthogonal() * sin(s * TAU * waves + phase) * wave
	return c + along * (s - 0.5) * length + side


func paint() -> void:
	var d := show.data
	if d.dragon_body == null or show.u == INF:
		return
	var length := show.ev.data.length * d.dragon_reach  # 그림 길이 (판정 줄보다 길게 — 경기장보다 큰 용, 12-16)
	var h := head_p(show.u, d.dragon_time)
	if h <= 0.0:
		return
	var tail := h - d.dragon_len
	if tail >= 1.0:
		return
	var a := clampf(h * 4.0, 0.0, 1.0) * clampf((1.0 - tail) * 3.0, 0.0, 1.0)  # 솟을 때·빠질 때 바램
	var col := Color(d.dragon_color, d.dragon_color.a * a)
	var body_region := Rect2(Vector2.ZERO, d.dragon_body.get_size())
	for i in show._spots.size():
		var c := show._spots[i]
		var along := Vector2.from_angle(show._angle) * (show._dirs[i] if i < show._dirs.size() else 1.0)
		var phase := show.u * 5.0
		var pts := PackedVector2Array()
		for k in SEGS + 1:
			var s := clampf(lerpf(h, tail, float(k) / SEGS), 0.0, 1.0)
			pts.append(path_point(c, along, length, s, d.dragon_wave, d.dragon_waves, phase))
		AllyLook.ribbon(show, d.dragon_body, body_region, pts, Vector2(d.dragon_width, d.dragon_width * 0.25), col,
			Color(col, 0.0))
		if d.dragon_head and h <= 1.08:
			var at := path_point(c, along, length, minf(h, 1.0), d.dragon_wave, d.dragon_waves, phase)
			var ahead := path_point(c, along, length, minf(h, 1.0) + 0.02, d.dragon_wave, d.dragon_waves, phase)
			var dir := (ahead - at).normalized() if ahead.distance_squared_to(at) > 0.01 else along
			var flip := dir.x < 0.0
			AllyLook.quad(show, d.dragon_head, Rect2(Vector2.ZERO, d.dragon_head.get_size()),
				at + dir * d.dragon_head_size.x * 0.3, dir.angle() + (PI if flip else 0.0), d.dragon_head_size, col, flip)
		show.stamps += 2
