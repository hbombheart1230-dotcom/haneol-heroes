class_name SlamWeight
extends Node2D
## 떨어지는 쇳덩이 추 (SlamWeightData, EnemyAttackData.drop_weight): 내려찍기(SLAM) 예고 자리에 그림자가 커지고 짙어지다가
## 예고 뒤쪽에서 사슬 달린 추가 하늘에서 점점 빠르게 내려와 치는 순간 닿는다 (EnemyActions.on_attack_result → land) →
## 쿵: 눌림·땅 갈라짐·돌먼지·흔들림. 예고가 끊기면 조용히 사라진다. 바닥 예고가 안 보이는 동안(TellShowData)은 그리지 않는다.
## 이 노드(생성기 맨 앞 자식, 적 아래)는 그림자·갈라짐, 자식 _top(z 위)은 추·사슬.

const META := &"slam_weight"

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


## 예고 시작 (EnemyActions.on_windup): 그 공격에 추가 있으면 예고 자리에 하나.
static func spawn(e: Enemy) -> SlamWeight:
	var d := e.attack.data if e and e.attack else null
	if d == null or d.drop_weight == null or d.kind != EnemyAttackData.Kind.SLAM or d.radius <= 0.0:
		return null
	var sp := e.get_parent()
	if sp == null:
		return null
	var old := held(e)
	if old and old.landed < 0.0:
		old.queue_free()  # 앞 예고가 남긴 것 (끊김 처리 전 다시 예고)
	var w := SlamWeight.new()
	w.enemy = e
	w.attack_data = d
	w.data = d.drop_weight
	w.radius = d.radius
	w._seed = float(e.get_instance_id() % 97)
	sp.add_child(w)
	sp.move_child(w, 0)  # 바닥 쪽 (적 몸 아래)
	w.global_position = e.attack.target_point
	e.set_meta(META, w)
	return w


## 치는 순간 (EnemyActions.on_attack_result): 쿵.
static func land(o: Variant) -> void:  # 형 없음: 풀린 주인으로 불려도 인자 형 검사에서 멈추지 않게 (Object 형도 풀린 것은 거절)
	if not is_instance_valid(o) or not o is Enemy:
		return
	var e := o as Enemy
	var w := held(e)
	if e.has_meta(META):
		e.remove_meta(META)
	if w and w.landed < 0.0:
		w._land()


## 적이 쥔 추 (없거나 이미 풀렸으면 null, 풀린 것은 메타에서 지운다). 풀린 것을 `as`로 바꾸면 오류·폰에서 멈춤 (시험판 13, 메인 12-03):
## MetaRef.live가 먼저 거른다.
static func held(e: Enemy) -> SlamWeight:
	return MetaRef.live(e, META) as SlamWeight


func _ready() -> void:
	_top = Node2D.new()
	_top.z_index = data.top_z
	_top.draw.connect(_draw_top)
	add_child(_top)


## 풀릴 때: 주인이 아직 이 추를 쥐고 있으면 메타를 지운다 (주인이 먼저 풀렸으면 건드리지 않음).
func _exit_tree() -> void:
	if is_instance_valid(enemy) and enemy.has_meta(META):
		var v: Variant = enemy.get_meta(META)
		if not is_instance_valid(v) or v == self:
			enemy.remove_meta(META)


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
		_k = enemy.attack.strike_progress()  # 늦게 치기 한 박자까지 (예고가 다 차고 추가 먼저 닿지 않게, 독립 검토)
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


func _draw() -> void:
	if not _seen:
		return
	var fade := _after_alpha() if landed >= 0.0 else (1.0 - _gone / 0.15 if _gone >= 0.0 else 1.0)
	var k := 1.0 if landed >= 0.0 else _k
	var r := radius * lerpf(data.shadow_scale.x, data.shadow_scale.y, k)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, data.shadow_squash))
	InkPaint.wash(self, Vector2.ZERO, r, Color(Ink.INK, lerpf(data.shadow_alpha.x, data.shadow_alpha.y, k) * fade))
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
			Color(data.halo, data.dust_alpha * (1.0 - puff)))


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
	draw_weight(_top, base, s, sq, fade, data, _seed)


## 쇳덩이 추 한 개 (밑동이 base, 크기 s): 아래가 넓은 종 모양 몸 위에 붓 획(털이 갈라진 brush_stroke)으로 윤곽·무거운 밑동·쇠 띠·
## 비친 빛을 긋고, 먹 번짐으로 쇠 얼룩, 위 고리 + 사슬. 매끈한 도형으로 읽히지 않게 (그림 검사 47009611719).
static func draw_weight(c: CanvasItem, base: Vector2, s: float, sq: float, fade: float, d: SlamWeightData, seed: float) -> void:
	var hgt := s * 1.05 * sq
	var pts := PackedVector2Array()
	var n := 12
	for i in n:  # 종 모양 윤곽: 밑은 넓고 위는 좁게 (가장자리 붓 떨림)
		var t := float(i) / (n - 1)
		pts.append(base + Vector2(_half(s, t) * (1.0 + 0.06 * sin(seed + i * 1.7)), -hgt * t))
	for i in n:
		var t := 1.0 - float(i) / (n - 1)
		pts.append(base + Vector2(-_half(s, t) * (1.0 + 0.06 * sin(seed * 1.3 + i * 2.3)), -hgt * t))
	if d.halo.a > 0.0:  # 밝은 종이 테: 몸보다 halo_px 큰 같은 윤곽 (어두운 바닥에서 윤곽이 읽히게)
		var mid := base + Vector2(0, -hgt * 0.45)
		var ring := PackedVector2Array()
		for q in pts:
			ring.append(q + (q - mid).normalized() * d.halo_px)
		c.draw_colored_polygon(ring, Color(d.halo, d.halo.a * fade))
	c.draw_colored_polygon(pts, Color(d.iron, d.iron.a * fade))
	InkPaint.stamp(c, InkPaint.WASH, base + Vector2(s * 0.15, -hgt * 0.3), 0.4, Vector2(s * 1.5, hgt * 0.8), Color(d.iron_dark, 0.55 * fade))  # 쇠 얼룩
	var ink := Color(d.iron_dark, fade)
	var w0 := s * d.outline
	InkPaint.along(c, InkPaint.STROKE, base + Vector2(-_half(s, 0.0), 0), base + Vector2(-_half(s, 1.0), -hgt), w0, ink, 0.06)  # 왼 윤곽
	InkPaint.along(c, InkPaint.STROKE, base + Vector2(_half(s, 1.0), -hgt), base + Vector2(_half(s, 0.0), 0), w0, ink, 0.06)  # 오른 윤곽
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


## 종 모양 반폭 (t = 0 밑동 → 1 꼭대기).
static func _half(s: float, t: float) -> float:
	return lerpf(s * 0.95, s * 0.42, pow(t, 0.8))
