class_name AllyShipPainter
extends RefCounted
## 한산 학익진 판옥선 그리기 (AllyShow의 배 몫, 12-15 안 ㄱ+ㄴ+ㄹ — ally_show.gd 400줄 규칙으로 나눔):
## 화면 밖에서 물결을 가르며 들어와 서고(ㄱ), 쏠 때 반동으로 밀리며 뱃머리를 들고 먹·주황 포구 불(ㄴ), 친 뒤 연기를 남기며 빠져나간다(ㄹ).
## 판정·피해·박자는 건드리지 않는다 — AllyShow의 시간 u·자리·흩음을 읽기만 하고 AllyShow._stamp로 그린다.
## AllyShow.Part — HULL = 몸 층(적·영웅 몸 아래: 배 몸·그림자·물결·빠질 때 연기), FIRE = 위 층(포탄·포구 불·포연·떨어진 자리 연기), ALL = 둘 다 한 층에.

var show: AllyShow


func _init(owner_show: AllyShow) -> void:
	show = owner_show


func paint(part: int) -> void:
	var d := show.data
	var size := show._body_size()
	var u := show.u
	var a := AllyShowPlan.ship_alpha(u, show.ev.data.warn_time, d)
	var flight := d.fly_time + d.shot_stagger
	var per := show._per_spot()
	var sides := AllyShowPlan.ship_sides(show._spots, show._view)
	for i in show._spots.size():
		var side := sides[i]
		var anchor := AllyShowPlan.ship_anchor(show._spots[i], show._view, side, size, d.body_inset)
		var launches := PackedFloat32Array()
		for k in per:
			launches.append(-flight + show._stag[i * per + k])
		if part != AllyShow.Part.FIRE:
			_exit_smoke(i, anchor, side, launches, size)
			var pose := _pose(u, i, anchor, side, launches)
			var at := Vector2(pose.x, pose.y)
			if a > 0.0:
				show._shadow(at + Vector2(0, size.y * d.shadow_drop), size.x, a)
				var fwd := clampf((u + show.ev.data.warn_time) / 0.15, 0.0, 1.0) if u < 0.0 else d.wake_back  # 들어올 땐 물살이 차오르고, 빠질 때(뒷걸음)는 옅게
				_wake(at, side, size, a * fwd * AllyShowPlan.ship_speed(_pose(u - 0.04, i, anchor, side, launches), pose, d))
				_exit_tail(at, side, size)
				if show._lp:  # 모습 시험 (12-16 안 나·다): 지나간 물길 띠 + 노 젓기
					_wake_trail(i, anchor, side, launches, size, a)
					_rowing(at, pose.z, size, Color(d.body_color, d.body_color.a * a), side > 0.0, i)
				else:
					show._stamp(d.body_region, at, pose.z, size, Color(d.body_color, d.body_color.a * a), side > 0.0)
		if part == AllyShow.Part.HULL:
			continue
		for k in per:
			var j := i * per + k
			var to := show._spots[i] + show._jit[j] * show.ev.data.radius
			var launch := launches[k]
			var muzzle := _muzzle(_pose(launch, i, anchor, side, launches), side, size)  # 쏜 자리에 남는다 (배가 밀려도)
			show._shot(muzzle, to, u, launch)
			var m := AllyShowPlan.puff(u - launch, d.puff_life * d.muzzle_life, d.puff_grow, d.puff_rise)
			if m.x > 0.0:
				show._puff(muzzle, d.puff_size * d.muzzle_scale * m.x, m.y, float(j))
			var aim := (to - muzzle).normalized().lerp(AllyShowPlan.arc_dir(muzzle, to, 0.0, d.arc_height), 0.35).normalized()
			_flash(muzzle, aim, u - launch, float(j))  # 불줄기는 과녁 쪽으로 (포물선 첫 방향은 거의 위라 조금만 섞음)
		show._impact(show._spots[i], i)


## 배 i의 때 t 모습: (x, y) = 몸 가운데, z = 돌림 (반동·빠짐 기울기 + 물결 흔들림).
func _pose(t: float, i: int, anchor: Vector2, side: float, launches: PackedFloat32Array) -> Vector3:
	var d := show.data
	var off := AllyShowPlan.ship_offset(t, show.ev.data.warn_time, d, d.body_width, launches)
	var wave := (t + i) * TAU * d.bob.y
	var at := anchor + Vector2(side * off.x, sin(wave) * d.bob.x)
	return Vector3(at.x, at.y, side * off.y + cos(wave) * deg_to_rad(d.rock_tilt))  # 뱃머리(가운데 쪽)가 든다


func _muzzle(pose: Vector3, side: float, size: Vector2) -> Vector2:
	var o := Vector2(-side * size.x * show.data.muzzle_offset.x, size.y * show.data.muzzle_offset.y)
	return Vector2(pose.x, pose.y) + o.rotated(pose.z)


## 물결(항적): 뱃머리에서 고물 쪽으로 흰 자취 두 줄 + 뱃머리 물보라 (진하기 = 움직이는 빠르기).
func _wake(at: Vector2, side: float, size: Vector2, alpha: float) -> void:
	var d := show.data
	if d.wake_color.a <= 0.0 or alpha <= 0.01:
		return
	var bow := at + Vector2(-side * size.x * 0.45, size.y * 0.3)
	for k in 2:
		var ln := size.x * d.wake_size.x * (1.0 - 0.25 * k)
		var c := bow + Vector2(side * ln * 0.5, size.y * 0.08 * k)
		show._stamp(d.trail_region, c, 0.0, Vector2(ln, d.wake_size.y * (1.0 - 0.3 * k)),
			Color(d.wake_color, d.wake_color.a * alpha * (1.0 - 0.35 * k)), side < 0.0)  # 굵은 끝이 뱃머리
	show._stamp(d.trail_region, bow + Vector2(side * d.wake_size.y, -size.y * 0.04), 0.0, Vector2(d.wake_size.y * 3.2, d.wake_size.y * 1.3),
		Color(d.wake_color, d.wake_color.a * alpha), side < 0.0)  # 뱃머리 물보라: 둥근 덩이 아니라 길쭉한 붓 물살


## 포구 불 (쏜 뒤 age초): 주황 불줄기 + 가운데 먹·테 주황 번쩍임 + 옅은 심 — 붉은색(적 예고)·금색(무력화) 아님.
func _flash(at: Vector2, dir: Vector2, age: float, seed: float) -> void:
	var d := show.data
	if d.flash_color.a <= 0.0 or d.flash_life <= 0.0 or age < 0.0 or age > d.flash_life:
		return
	var t := age / d.flash_life
	var fade := 1.0 - t
	var jet := Vector2(d.flash_jet.x * (0.6 + 0.6 * t), d.flash_jet.y * (1.0 - 0.5 * t))
	show._stamp(d.trail_region, at + dir * jet.x * 0.5, dir.angle(), jet, Color(d.flash_color, d.flash_color.a * fade), false)
	show._stamp(d.puff_region, at, seed * AllyShow.GOLDEN, Vector2.ONE * d.flash_size * (0.7 + 0.5 * t),
		Color(d.flash_color, d.flash_color.a * fade), false)
	show._stamp(d.shot_region, at, 0.0, Vector2.ONE * d.flash_size * 0.45 * (1.0 - 0.5 * t),
		Color(d.flash_core, d.flash_core.a * fade * fade), false)


## 빠져나가는 배 뒤(가운데 쪽)로 길어지는 얇은 먹 꼬리 — 떠나는 방향이 읽히게 (12-15 Codex).
func _exit_tail(at: Vector2, side: float, size: Vector2) -> void:
	var d := show.data
	if d.exit_time <= 0.0 or d.exit_tail.x <= 0.0 or show.u <= d.exit_start:
		return
	var t := (show.u - d.exit_start) / d.exit_time
	var ln := size.x * d.exit_tail.x * minf(t * 1.5, 1.0)
	var alpha := 1.0 - clampf((t - 0.6) / 0.5, 0.0, 1.0)
	var bow := at + Vector2(-side * size.x * 0.45, size.y * 0.2)
	show._stamp(d.trail_region, bow - Vector2(side * ln * 0.5, 0.0), 0.0, Vector2(ln, d.exit_tail.y),
		Color(d.smoke_color, d.smoke_color.a * 1.6 * alpha), side > 0.0)  # 굵은 끝이 뱃머리


## 빠져나가는 배가 뒤에 남기는 연기: 빠지는 동안 고르게 exit_smoke번, 그때 배 자리에 남아 퍼지며 바랜다.
func _exit_smoke(i: int, anchor: Vector2, side: float, launches: PackedFloat32Array, size: Vector2) -> void:
	var d := show.data
	for k in d.exit_smoke:
		var tk := d.exit_start + d.exit_time * (k + 0.5) / d.exit_smoke
		var pf := AllyShowPlan.puff(show.u - tk, d.smoke_life, d.puff_grow, d.puff_rise)
		if pf.x <= 0.0:
			continue
		var p := _pose(tk, i, anchor, side, launches)
		show._stamp(d.puff_region, Vector2(p.x, p.y - size.y * 0.1), float(i * 5 + k) * 0.3,
			Vector2(1.3, 0.65) * d.puff_size * pf.x, Color(d.smoke_color, d.smoke_color.a * pf.y), false)  # 빠지는 쪽으로 길게 끌린 연기


## 시험 안 나: 배가 실제로 지나간 물길 (지난 look.trail_time초의 물 닿는 자리를 시간에 거슬러 짚음) — 반동·들어옴·빠짐 모두 따라간다.
func _wake_trail(i: int, anchor: Vector2, side: float, launches: PackedFloat32Array, size: Vector2, a: float) -> void:
	var look := show.data.look
	var pts := PackedVector2Array()
	var al := PackedFloat32Array()
	for k in look.trail_steps + 1:
		var t := show.u - look.trail_time * float(k) / look.trail_steps
		var p := _pose(t, i, anchor, side, launches)
		pts.append(Vector2(p.x, p.y) + Vector2(0, size.y * look.trail_anchor.y))
		al.append(a * (1.0 - float(k) / look.trail_steps))
	show.stamps += AllyLook.ribbon(show._cv, show.data.atlas, show.data.trail_region, pts, look.trail_width, look.trail_color,
		look.trail_end if look.trail_end.a > 0.0 else look.trail_color, al)


## 시험 안 다: 노 젓기 — 몸 칸 아래 띠 중 노가 있는 쪽(그림 왼쪽 58%)만 앞뒤로 휜다 (띠 위·뱃머리는 그대로, 이음매 없음).
func _rowing(at: Vector2, ang: float, size: Vector2, col: Color, flip: bool, i: int) -> void:
	var look := show.data.look
	var amp := look.band_shear * size.y * (look.band.y - look.band.x)
	var ph := (show.u + i * 0.37) * TAU * look.band_hz
	var sway := func(x: float, depth: float) -> float:
		return amp * depth * sin(ph) * (1.0 - smoothstep(0.5, 0.62, x))
	show.stamps += AllyLook.warp_stamp(show._cv, show.data.atlas, show.data.body_region, at, ang, size, col, flip, look.band, sway)
