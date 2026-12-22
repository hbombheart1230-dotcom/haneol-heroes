class_name BladeSlashFx
extends BladeTrailFx
## 대장 칼붓 한 획 (12-22, blade_trail.tres enemies[id].slash): 칼끝 띠(BladeTrailFx)는 칼날이 쓸고 간 면이라, 칼이 날 방향 그대로
## 떨어지면(갈다합 도끼) 옆으로 서서 9px로 가늘어졌다. 여기서는 같은 칼끝 길을 따라 길에 수직으로 폭을 준 붓 한 획을 긋는다:
## 진한 먹 몸통 + 바깥 가장자리 원소 색, 가늘게 들어가 치는 순간 가장 굵다. 바깥 가장자리 = 칼끝 길 그대로, 폭은 몸 쪽으로만
## (닿는 거리보다 크게 보이지 않게). 휘두르는 동안 자라고(점이 마르지 않음),
## 멈추면(finish) 획 전체가 life초에 붓결대로 마른다. 길은 실제 칼끝 그대로, 그리기 호출 1 (띠와 같음).

## 획 굵기(세계 px, 붓 그림 여백 때문에 보이는 폭은 8할쯤), 길 위치(0 칼끝 ~ 1 날 안쪽), 굵기 상한 = 획 길이 × 이 몫 (짧은 획이 덩어리가 되지 않게).
var width_px := 50.0
var inset := 0.0
var width_cap := 0.5
## 내려찍기: 가장 높은 자리부터만, 흔들린 칼끝 길을 더 곧게 펴 위 → 아래 한 획으로.
var from_top := false
## 평타 획 (12-22 메인 "한 번에 획 하나, 몸을 덮지 않게"): 폭을 몸 바깥으로 (outward), 두 끝이 모두 뾰족한 초승달 (crescent),
## 먹 둘레의 가는 밝은 붓 결 (rim 색 · rim_px, 0 = 없음 — 어두운 갑판에서 먹이 묻히지 않게).
var outward := false
var crescent := false
## 지나가는 획 (12-22 메인 2차 "멈춘 초승달 금지"): 점마다 제 나이로 마른다 — 칼끝이 가는 대로 앞이 그어지고 꼬리부터 사라져 서 있는 모양이 없다.
## keep = 이 자리(세계)에 그려도 되나 (맞는 부채 안). 점 수명 = dry.
var trail := false
var keep: Callable
var rim := Color(0, 0, 0, 0)
var rim_px := 0.0
var drawing := false
var _ended := -1.0


func setup(c: Dictionary) -> void:
	width_px = float(c.get("width_px", width_px))
	inset = float(c.get("inset", inset))
	life = float(c.get("dry", 0.3))
	outward = bool(c.get("outward", false))
	crescent = bool(c.get("crescent", false))
	trail = bool(c.get("trail", false))
	rim = c.get("rim", rim)
	rim_px = float(c.get("rim_px", 0.0))
	color = c.get("ink", Color(0.05, 0.05, 0.07, 0.96))
	_stroke = {"crest_w": float(c.get("edge_w", 0.42)), "crest_break": float(c.get("edge_break", 0.4)),
		"crest_color": c.get("edge", Color.WHITE), "dissolve": 1.0, "boil": 0.0}


func _ready() -> void:
	super._ready()
	if _stroke_mat:
		material = _stroke_mat


## 휘두름 시작 (이미 긋는 중이면 그대로). 앞 획이 마르던 중이면 새 획이 대신한다.
func begin(top: bool) -> void:
	if drawing:
		return
	_pts.clear()
	from_top = top
	drawing = true
	_ended = -1.0


## 휘두름 끝: 더 자라지 않고 마른다 (칼을 거두는 길은 그리지 않는다).
func finish() -> void:
	if drawing:
		drawing = false
		_ended = _clock


func _process(delta: float) -> void:
	_clock += delta
	if trail:
		while not _pts.is_empty() and _clock - float(_pts[0]["t"]) > life:
			_pts.pop_front()
		var had := _pts.size()
		if drawing:
			_sample()
			if _pts.size() > had and keep.is_valid() and not bool(keep.call(_pts[-1]["tip"])):
				_pts.pop_back()
	elif drawing:
		_sample()
	elif _ended >= 0.0 and _clock - _ended >= life:
		_pts.clear()
		_ended = -1.0
	VfxDecals.redraw_if(self, _pts.size() >= 2)


## 마름 (1 = 젖음 → 0): 앞 40%는 그대로 머문다.
func wet() -> float:
	if _ended < 0.0:
		return 1.0
	return 1.0 - smoothstep(0.4, 1.0, (_clock - _ended) / maxf(life, 0.001))


## 칼끝 점들 → 획 가운데 길 (오래된 것부터, 순수 계산). top = 가장 높은 점부터.
static func path(pts: Array[Dictionary], p_inset: float, top: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append((p["tip"] as Vector2).lerp(p["base"], p_inset))
	if top and out.size() > 2:
		var hi := 0
		for i in out.size():
			if out[i].y < out[hi].y:
				hi = i
		if hi < out.size() - 2:
			out = out.slice(hi)
	for _r in (10 if top else 2):  # 흔들림 펴기 (두 끝은 그대로)
		var was := out.duplicate()
		for i in range(1, out.size() - 1):
			out[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	return out


## 획 굵기 (s 0 = 들어간 곳 → 1 = 지금 칼끝): 가늘게 들어가 치는 순간(끝) 가장 굵고, 맨 끝만 뽑힘.
static func thick(s: float) -> float:
	return lerpf(0.18, 1.0, smoothstep(0.0, 0.85, s)) * (1.0 - 0.55 * smoothstep(0.94, 1.0, s))


func _draw() -> void:
	if _pts.size() < 2 or data.tex == null:
		return
	var way := path(BladeCrestFx.smooth(_pts) if trail else _pts, inset, from_top)
	var n := way.size()
	var total := 0.0
	for i in range(1, n):
		total += way[i].distance_to(way[i - 1])
	if n < 2 or total < 1.0:
		return
	var body := sprite.global_position if is_instance_valid(sprite) else global_position
	var side := 1.0 if (way[n - 1] - way[0]).orthogonal().dot((way[0] + way[n - 1]) * 0.5 - body) >= 0.0 else -1.0  # 원소 색 = 몸 바깥쪽
	var w := minf(width_px, total * width_cap)
	var a := 1.0 if trail else wet()
	if rim_px > 0.0 and rim.a > 0.0:
		_strip(way, total, side, w + rim_px * 2.0, rim_px, Color(rim, rim.a * a))
	_strip(way, total, side, w, 0.0, Color(color, color.a * a))


## 길을 따라 붓 띠 한 장. pad = 안쪽으로 더 나온 폭 (밝은 붓 결이 먹의 두 가장자리에 다 보이게).
func _strip(way: PackedVector2Array, total: float, side: float, w: float, pad: float, c: Color) -> void:
	var n := way.size()
	var s := BrushStrip.new()
	var gone := total
	for i in range(n - 1, -1, -1):  # 새것부터 (그림의 굵은 털 쪽이 칼끝)
		var dir := (way[mini(i + 1, n - 1)] - way[maxi(i - 1, 0)]).normalized()
		var u := dir.orthogonal() * side
		var g := clampf(gone / total, 0.0, 1.0)  # 0 = 꼬리, 1 = 칼끝
		var t := pow(g, 0.8) * (1.0 - smoothstep(0.9, 1.0, g)) if trail else (pow(sin(PI * g), 0.7) if crescent else thick(g))
		var cc := Color(c, c.a * smoothstep(0.0, 0.45, g)) if trail else c  # 꼬리는 마르며 옅게
		var far := way[i] + u * (w * t - pad * t if outward else pad * t)
		var near := far - u * w * t
		s.pair(to_local(far), to_local(near), 1.0 - gone / total, cc, cc)
		if i > 0:
			gone = maxf(gone - way[i].distance_to(way[i - 1]), 0.0)
	s.flush(self, data.tex)
