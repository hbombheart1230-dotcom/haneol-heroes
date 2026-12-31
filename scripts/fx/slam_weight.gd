class_name SlamWeight
extends Node2D
## 떨어지는 쇳덩이 추 (SlamWeightData, EnemyAttackData.drop_weight): 내려찍기(SLAM) 예고 자리에 그림자가 커지고 짙어지다가
## 예고 뒤쪽에서 사슬 달린 추가 하늘에서 점점 빠르게 내려와 치는 순간 닿는다 (EnemyActions.on_attack_result → land) →
## 쿵: 눌림·땅 갈라짐·돌먼지·흔들림. 예고가 끊기면 조용히 사라진다. 바닥 예고가 안 보이는 동안(TellShowData)은 그리지 않는다.
## 이 노드(생성기 맨 앞 자식, 적 아래)는 그림자·갈라짐, 자식 _top(z 위)은 추·사슬.

const META := &"slam_weight"
## 추 몸을 칠하는 가로 붓 획 줄 수 (draw_weight).
const WEIGHT_ROWS := 8

var enemy: Enemy
var attack_data: EnemyAttackData
var data: SlamWeightData
var radius := 100.0
## 닿은 뒤 지난 시간 (-1 = 아직 떨어지는 중). 끊긴 뒤 사라지는 중이면 _gone.
var landed := -1.0
var _gone := -1.0
var _k := 0.0
var _seen := false
var _seed := 0.0
var _top: Node2D
## 방울(DROP)이 날아오기 시작하는 자리 (적 입·손, 예고 시작 때).
var from_global := Vector2.ZERO


## 예고 시작 (EnemyActions.on_windup): 그 공격에 추가 있으면 예고 자리에 하나.
static func spawn(e: Enemy) -> SlamWeight:
	var d := e.attack.data if e and e.attack else null
	if d == null or d.drop_weight == null or d.kind != EnemyAttackData.Kind.SLAM or d.radius <= 0.0:
		return null
	if PilsalThreat.hides_tell(e.attack):  # 반드시 맞는 칼: 떨어질 자리 그림자도 감춤 (피할 자리처럼 보이지 않게)
		return null
	var sp := e.get_parent()
	if sp == null:
		return null
	if d.drop_weight.falls == SlamWeightData.Falls.POLE and _planted_full(sp, d):
		return null  # 깃발이 이미 상한: 깃대가 떨어져도 아무것도 안 선다 (낙관은 어차피 꺼짐, 독립 검토)
	var old := _held(e)
	if old != null and old.landed < 0.0:
		old.queue_free()  # 앞 예고가 남긴 것 (끊김 처리 전 다시 예고)
	var w := SlamWeight.new()
	w.enemy = e
	w.attack_data = d
	w.data = d.drop_weight
	w.radius = d.radius
	w._seed = float(e.get_instance_id() % 97)
	w.from_global = e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 1.3)
	sp.add_child(w)
	sp.move_child(w, 0)  # 바닥 쪽 (적 몸 아래)
	w.global_position = e.attack.target_point
	e.set_meta(META, w)
	return w


## 이 공격이 세우는 적(spawn_on_strike)이 이미 spawn_cap만큼 살아 있나 (EnemyActions.plant와 같은 셈).
static func _planted_full(sp: Node, d: EnemyAttackData) -> bool:
	if d.spawn_on_strike == null:
		return false
	var n := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.spawn_on_strike and not (c as Enemy).health.is_dead() and not c.has_meta(EnemyDeathPose.META):  # 떠나는 기마는 자리를 안 차지한다
			n += 1
	return n >= d.spawn_cap


## e에 걸어 둔 추 (이미 사라졌으면 null). 풀린 객체를 as로 바꾸면 출시 엔진은 앱이 죽는다 (2026-12-03 S20 SIGSEGV,
## 디버그 엔진은 오류 줄만): 유효한지 먼저 보고 쓴다.
static func _held(e: Enemy) -> SlamWeight:
	var raw: Variant = e.get_meta(META) if e.has_meta(META) else null
	return raw if is_instance_valid(raw) else null


## 치는 순간 (EnemyActions.on_attack_result): 쿵.
static func land(e: Enemy) -> void:
	if e == null or not e.has_meta(META):
		return
	var w := _held(e)
	e.remove_meta(META)
	if w != null and w.landed < 0.0:
		if BossHitFx.owns_floor(e, w.attack_data) or EliteBrush.slams(e, w.attack_data):  # 바닥 얼룩·튐·돌먼지는 제 맞는 순간이 대신, 흔들림만
			if Feedback.instance and w.data.trauma > 0.0:
				Feedback.instance.add_trauma(w.data.trauma)
			w.queue_free()
			return
		w._land()


func _ready() -> void:
	_top = Node2D.new()
	_top.z_index = data.top_z
	_top.draw.connect(_draw_top)
	add_child(_top)


func _land() -> void:
	landed = 0.0
	_seen = true  # 바닥 예고가 안 보이던 판(지옥)도 닿는 순간의 쿵은 보인다
	if data.dust:
		Feedback.vfx_burst(data.dust, global_position, Vector2.ZERO, 0, radius)
	var fb := Feedback.instance
	if fb and data.trauma > 0.0:
		fb.add_trauma(data.trauma)


func _process(delta: float) -> void:
	if landed >= 0.0:
		landed += delta
		if landed >= data.hold + data.fade:
			queue_free()
	elif _gone >= 0.0:
		_gone += delta
		if _gone >= 0.15:
			queue_free()
	elif not is_instance_valid(enemy) or enemy.attack == null or enemy.attack.data != attack_data \
			or enemy.attack.state != EnemyAttack.State.WINDUP:
		_gone = 0.0  # 예고가 끊겼다 (기절·죽음·잠잠이): 내려오지 않고 사라진다
	else:
		_k = LateStop.ratio(enemy.attack) if LateStop.on(enemy.attack) else enemy.attack.strike_progress()  # 늦게 치기 한 박자까지 (예고가 다 차고 추가 먼저 닿지 않게, 독립 검토)
		from_global = enemy.global_position + Vector2(0, -enemy.body_radius * EnemySprite.look(enemy) * 1.3)  # 방울은 지금 입에서 (예고 중 움직여도)
		if global_position != enemy.attack.target_point:
			global_position = enemy.attack.target_point  # 영웅을 따라가는 예고 (개구리 땅 파고 덮치기)
		_seen = TellShowData.get_default().floor_visible(enemy.attack, enemy.attack.tell_level)
	queue_redraw()
	_top.queue_redraw()


## 닿은 뒤 진하기 (hold 동안 1, fade 동안 0으로).
func _after_alpha() -> float:
	return clampf(1.0 - (landed - data.hold) / maxf(data.fade, 0.01), 0.0, 1.0)


## 떨어지는 높이 (px, 0 = 바닥) — 나타난 뒤 점점 빠르게 (t²). 나타나기 전이면 -1.
func fall_height() -> float:
	if landed >= 0.0:
		return 0.0
	if _k < data.appear_at:
		return -1.0
	var t := (_k - data.appear_at) / maxf(1.0 - data.appear_at, 0.01)
	return data.height * (1.0 - t * t)


## 땅 눌림 정도 (닿는 순간 1 → press_time 뒤 0).
func press_k() -> float:
	if landed < 0.0 or data.press_time <= 0.0:
		return 0.0
	return pow(clampf(1.0 - landed / data.press_time, 0.0, 1.0), 1.3)


func _draw() -> void:
	if not _seen:
		return
	var fade := _after_alpha() if landed >= 0.0 else (1.0 - _gone / 0.15 if _gone >= 0.0 else 1.0)
	var k := 1.0 if landed >= 0.0 else _k
	var r := radius * lerpf(data.shadow_scale.x, data.shadow_scale.y, k)
	var press := press_k()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, data.shadow_flat))
	InkPaint.wash(self, Vector2.ZERO, r * lerpf(1.0, data.press_scale, press),
		Color(Ink.INK, lerpf(lerpf(data.shadow_alpha.x, data.shadow_alpha.y, k), data.press_alpha, press) * fade))
	if press > 0.0:
		InkPaint.wash(self, Vector2.ZERO, r * lerpf(1.0, data.press_scale, press), Color(Ink.INK, data.press_alpha * press * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if landed >= 0.0:  # 땅 갈라짐: 닿은 자리에서 붓 꼬리 획이 사방으로 뻗는다
		var grow := clampf(landed / maxf(data.crack_grow, 0.01), 0.0, 1.0)
		for i in data.cracks:
			var a := TAU * (float(i) + 0.35 * sin(_seed + i * 2.1)) / data.cracks
			var dir := Vector2(cos(a), sin(a) * data.shadow_squash)
			var len := radius * data.crack_length * (0.7 + 0.3 * absf(sin(_seed * 0.7 + i))) * grow
			InkPaint.tail(self, dir * radius * 0.25, dir, len, data.crack_width + data.crack_halo_px, Color(data.halo, data.halo.a * fade))  # 밝은 테 (벽돌·흙 바닥에서도 읽히게)
			InkPaint.tail(self, dir * radius * 0.25, dir, len, data.crack_width, Color(Ink.INK, data.crack_alpha * fade))
		var puff := clampf(landed / maxf(data.hold + data.fade, 0.01), 0.0, 1.0)  # 쿵 먼지: 밝은 붓 튐이 퍼지며 옅어진다
		InkPaint.stamp(self, InkPaint.SPLAT, Vector2.ZERO, _seed, Vector2(2.0, 2.0 * data.shadow_squash) * radius * lerpf(0.8, 1.3, puff),
			Color(data.drop_color if data.falls == SlamWeightData.Falls.DROP else data.halo, data.dust_alpha * (1.0 - puff)))  # 방울은 제 색으로 튄다


func _draw_top() -> void:
	var h := fall_height()
	if not _seen or h < 0.0:
		return
	var fade := _after_alpha() if landed >= 0.0 else (1.0 - _gone / 0.15 if _gone >= 0.0 else 1.0)
	if fade <= 0.01:
		return
	var s := radius * data.size_scale
	var sq := 1.0
	if landed >= 0.0 and landed < data.squash_time:
		sq = lerpf(data.squash, 1.0, landed / data.squash_time)  # 닿는 순간 눌렸다 돌아온다
	var base := Vector2(0, -h)
	match data.falls:
		SlamWeightData.Falls.IRON:
			draw_weight(_top, base, s, sq, fade, data, _seed)
		SlamWeightData.Falls.DROP:  # 입·손에서 호를 그리며 날아와 닿는다 (닿으면 바닥 튐이 대신)
			if landed < 0.0:
				var t := sqrt(clampf(1.0 - h / maxf(data.height, 1.0), 0.0, 1.0))  # 고른 빠르기로 호를 따라 (떨어짐의 t²를 풀어서 — 입 앞에 오래 머물지 않게)
				var at := (from_global - global_position).lerp(Vector2.ZERO, t) + Vector2(0, -data.drop_arc * 4.0 * t * (1.0 - t))
				SlamDropArt.drop(_top, at, radius * data.drop_size, data.drop_color, data.halo, fade, _seed)
		SlamWeightData.Falls.POLE:  # 깃대가 꽂힌다 (닿으면 꽂힌 깃발 적이 대신)
			if landed < 0.0:
				SlamDropArt.pole(_top, base, radius * data.pole_length, data.drop_color, data.halo, fade)


## 쇳덩이 추 한 개 (밑동이 base, 크기 s): 아래가 넓은 종 모양 몸 위에 붓 획(털이 갈라진 brush_stroke)으로 윤곽·무거운 밑동·쇠 띠·
## 비친 빛을 긋고, 먹 번짐으로 쇠 얼룩, 위 고리 + 사슬. 매끈한 도형으로 읽히지 않게 (그림 검사 47009611719).
static func draw_weight(c: CanvasItem, base: Vector2, s: float, sq: float, fade: float, d: SlamWeightData, seed: float) -> void:
	var hgt := s * 1.05 * sq
	# 몸: 종 모양을 가로 붓 획 줄로 칠한다 (아래 줄일수록 넓게, 줄마다 방향을 바꿈) — 채운 다각형이 '검은 사다리꼴'로 보여 (그림 검사 12-07).
	# 밝은 종이 테도 같은 줄을 halo_px만큼 넓고 굵게 먼저 (어두운 바닥에서 윤곽이 읽히게).
	var rows := WEIGHT_ROWS
	var rh := hgt / rows
	for pass_i in (2 if d.halo.a > 0.0 else 1):
		var halo := pass_i == 0 and d.halo.a > 0.0
		var col := Color(d.halo, d.halo.a * fade) if halo else Color(d.iron, d.iron.a * fade)
		var grow := d.halo_px if halo else 0.0
		for i in rows:
			var t := (i + 0.6) / (rows + 0.2)  # 맨 위 줄이 둥근 꼭대기에 닿게
			var hw := _half(s, t) * (1.0 + 0.1 * sin(seed + i * 1.7)) + grow  # 줄 끝이 들쭉날쭉 = 붓으로 칠한 윤곽
			var y := -hgt * t
			var a := base + Vector2(-hw, y)
			var b := base + Vector2(hw, y)
			if i % 2 == 1:
				var tmp := a
				a = b
				b = tmp
			InkPaint.along(c, InkPaint.STROKE, a, b, rh * 1.9 + grow * 2.0, col, 0.04)
	InkPaint.stamp(c, InkPaint.WASH, base + Vector2(s * 0.15, -hgt * 0.3), 0.4, Vector2(s * 1.5, hgt * 0.8), Color(d.iron_dark, 0.55 * fade))  # 쇠 얼룩
	var ink := Color(d.iron_dark, fade)
	var w0 := s * d.outline
	for side in [-1.0, 1.0]:  # 윤곽: 불룩한 옆선을 두 획으로 (곧은 한 획이면 사다리꼴로 읽힌다)
		var lo := base + Vector2(side * _half(s, 0.02), 0)
		var mid := base + Vector2(side * _half(s, 0.55), -hgt * 0.55)
		var hi := base + Vector2(side * _half(s, 0.97), -hgt * 0.97)
		InkPaint.along(c, InkPaint.STROKE, lo, mid, w0, ink, 0.08)
		InkPaint.along(c, InkPaint.STROKE, hi, mid, w0 * 0.8, ink, 0.08)
	InkPaint.along(c, InkPaint.STROKE, base + Vector2(-_half(s, 0.0) * 1.05, -s * 0.04), base + Vector2(_half(s, 0.0) * 1.05, -s * 0.04), s * 0.34, ink, 0.04)  # 무거운 밑동
	InkPaint.along(c, InkPaint.STROKE, base + Vector2(_half(s, 0.42), -hgt * 0.42), base + Vector2(-_half(s, 0.42), -hgt * 0.42), s * 0.16, Color(d.iron_dark, 0.85 * fade))  # 쇠 띠
	InkPaint.along(c, InkPaint.STROKE, base + Vector2(-s * 0.5, -hgt * 0.18), base + Vector2(-s * 0.26, -hgt * 0.86), s * 0.15, Color(d.iron_light, d.iron_light.a * fade))  # 비친 빛
	var top := base + Vector2(0, -hgt)
	InkPaint.arc(c, top + Vector2(0, -s * 0.2), s * 0.22, 0.0, TAU, d.link_width * 1.2, Color(d.chain, fade), 6)  # 위 고리 (마디 6 — 그리기 호출 줄임)
	var step := d.chain_length / maxi(d.chain_links, 1)
	for i in d.chain_links:  # 사슬: 굵고 가는 고리가 번갈아 (위로 갈수록 옅게 — 하늘에서 내려오는 줄)
		var at := top + Vector2(0, -s * 0.42 - step * (i + 0.5))
		var a := Color(d.chain, fade * (1.0 - float(i) / (d.chain_links + 1)))
		var lw := d.link_width * (1.5 if i % 2 == 0 else 0.9)
		InkPaint.along(c, InkPaint.STROKE, at + Vector2(0, step * 0.5), at + Vector2(0, -step * 0.5), lw + d.halo_px, Color(d.halo, d.halo.a * a.a))  # 사슬 뒤 밝은 테
		InkPaint.along(c, InkPaint.STROKE, at + Vector2(0, step * 0.5), at + Vector2(0, -step * 0.5), lw, a)


## 종 모양 반폭 (t = 0 밑동 → 1 꼭대기): 옆이 불룩하고 위가 둥글게 좁아진다 (밑동 0.95s 그대로, 꼭대기는 고리 쪽으로 둥글게).
static func _half(s: float, t: float) -> float:
	return s * 0.95 * sqrt(maxf(1.0 - 0.98 * pow(t, 2.2), 0.0))
