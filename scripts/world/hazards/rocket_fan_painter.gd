extends SetPiecePainter
## 경복궁 주화 부채 (33, RocketFanSceneData): 주화가 발마다 제 때·제 길·제 흔들림으로 부채꼴로 날아가고 흰 연기 꼬리가 부챗살로 남는다.
## 연기 띠·주화 몸·불꼬리 각각 그리기 한 번.

var d: RocketFanSceneData
var _r := {}
var _smoke := SetPieceBatch.new()
var _body := SetPieceBatch.new()
var _flame := SetPieceBatch.new()
var _fan: SetPieceFan
var _shook := 0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as RocketFanSceneData
	_fan = sweep().strokes[0] as SetPieceFan
	_r = RocketFanPlan.rockets(d, _fan)


func begin() -> void:
	_shook = 0


func paint(_part: int) -> void:
	var u: float = show.u
	var size := view().size
	var org := view().position
	var starts := [_fan.from_u, d.finale_u]
	while _shook < starts.size() and u >= starts[_shook]:
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake * (1.4 if _shook == 1 else 1.0), Vector2.UP)
		_shook += 1
	_smoke.open()
	_body.open()
	_flame.open()
	var n: int = (_r["at"] as PackedFloat32Array).size()
	for i in n:
		var tau := u - float(_r["at"][i])
		if tau < 0.0 or tau > RocketFanPlan.life(d, _r, i):
			continue
		var fly := d.reach_w / d.speed
		var t_head := minf(tau, fly)
		var head := org + RocketFanPlan.pos(d, _r, i, t_head, size)
		var ahead := head - (org + RocketFanPlan.pos(d, _r, i, maxf(t_head - 0.02, 0.0), size))
		var ang := ahead.angle() if ahead.length() > 0.01 else float(_r["dir"][i])
		_trail(i, tau, t_head, org, size)
		if tau <= fly:
			_rocket(head, ang, _r["len"][i])
	_smoke.flush(show._cv, d.smoke_tex)
	_body.flush(show._cv, d.rocket_tex)
	_flame.flush(show._cv, d.flame_tex)


## 연기 꼬리: 지나온 길을 되짚어 가며 점점 옅고 넓게. 주화가 나간 뒤에도 그 자리에서 걷힌다.
func _trail(i: int, tau: float, t_head: float, org: Vector2, size: Vector2) -> void:
	if d.smoke_tex == null:
		return
	var life: float = _r["life"][i]
	var pts := PackedVector2Array()
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	var k := d.smoke_points
	var base_half: float = _r["half"][i]
	for j in k + 1:
		var f := float(j) / float(k)  # 0 = 머리쪽, 1 = 꼬리 끝
		var tt := t_head - f * minf(t_head, life * 0.9)  # 지나온 때
		var age := (tau - tt) / life  # 이 연기가 생긴 지 얼마나
		if age >= 1.0:
			continue
		var p := org + RocketFanPlan.pos(d, _r, i, maxf(tt, 0.0), size)
		# 연기는 곧은 빛살이 아니라 구불거리며 뒤로 갈수록 옆으로 흩어짐
		var dirv := Vector2.from_angle(float(_r["dir"][i]))
		p += dirv.orthogonal() * d.smoke_drift * clampf(age, 0.0, 1.0) * sin(age * 6.0 + float(_r["ph"][i]) * 1.7)
		pts.append(p)
		half.append(base_half * (0.35 + 0.9 * clampf(age, 0.0, 1.0)))
		cols.append(Color(d.smoke_color.r, d.smoke_color.g, d.smoke_color.b, d.smoke_color.a * (1.0 - age) * (1.0 - age * 0.3)))
	if pts.size() >= 2:
		_smoke.strip(pts, half, cols)


func _rocket(head: Vector2, ang: float, len: float) -> void:
	var dir := Vector2.from_angle(ang)
	var back := head - dir * len
	_body.quad((head + back) * 0.5, Vector2(len, d.rocket_width), ang, d.shaft_color)
	_body.quad(head - dir * len * 0.3, Vector2(len * 0.36, d.rocket_width * 2.2), ang, d.tube_color)
	_flame.quad(back - dir * d.flame_size * 0.25, Vector2(d.flame_size, d.flame_size * 0.7), ang, d.flame_color)
