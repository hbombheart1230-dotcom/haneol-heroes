class_name TroopHitFx
extends RefCounted
## 졸개·정예·중장 '친 순간' (TroopHitData, 메인 12-17): 공격이 나갈 때(EnemyActions.on_attack_result) 한 번 부른다.
## 그림은 짧은 붓 조각 층(PaintFlashLayer)에: 빛(번쩍·총구·불똥) · 위(먹 호·연기) · 바닥(흙먼지·자국).
## 대장(우두머리)은 제 큰 그림이 있어 빼고, 궁수(화살 그림 탄)는 화살 꽂힘이 이미 읽혀서 뺀다.

const L := PaintFlashLayer.Layer
## 공격이 나간 횟수 (꺼져 있어도 셈 — 낱장 도구가 앞뒤 같은 순간을 고르려고).
static var strike_count := 0


## 공격이 나가는 순간. 꺼졌거나 시뮬·대장·궁수면 아무것도 안 한다.
static func strike(e: Enemy) -> void:
	strike_count += 1
	if not TroopHitData.enabled() or GameTime.clock.is_valid() or not eligible(e):
		return
	var l := PaintFlashLayer.shared()
	if l:
		play(l, e)


static func eligible(e: Enemy) -> bool:
	if e == null or e.data == null or e.data.is_boss or e.attack == null or e.attack.data == null:
		return false
	return not is_archer(e.attack.data)


static func is_archer(d: EnemyAttackData) -> bool:
	return d.kind == EnemyAttackData.Kind.SHOOT and d.shot_look == null


static func is_gun(d: EnemyAttackData) -> bool:
	return d.kind == EnemyAttackData.Kind.SHOOT and d.shot_look != null and d.shot_look.art == null  # 둥근 탄 = 조총


static func is_commander(e: Enemy) -> bool:
	return e.data.is_elite or e.data.boss_feel != null or e.data.super_armor


## 맞닿는 자리 (순수 계산): 내려찍기는 예고 자리, 나머지는 겨눈 쪽으로 영웅까지(판정 길이 안).
static func contact(kind: int, origin: Vector2, target: Vector2, aim: Vector2, reach: float, body: float) -> Vector2:
	if kind == EnemyAttackData.Kind.SLAM:
		return target
	var along := clampf((target - origin).dot(aim), body, maxf(reach, body))
	return origin + aim * along


static func play(l: PaintFlashLayer, e: Enemy) -> void:
	var d := TroopHitData.get_default()
	var a := e.attack.data
	var aim := e.attack.aim_dir if e.attack.aim_dir.length_squared() > 0.0001 else Vector2.DOWN
	var r := maxf(e.body_radius * EnemySprite.look(e), d.min_radius) * (d.commander_k if is_commander(e) else 1.0)
	var origin := e.global_position
	var lift := Vector2(0, -r * 0.8)  # 몸 가운데 높이 (발 자리 아님)
	if is_gun(a):
		var tip := EnemySprite.weapon_tip(e, String(a.anim), aim)
		l.put(L.ADD, d.flash_art, tip, Vector2.ZERO, Vector2.ONE * r * d.muzzle_k * 0.6, 0.0, 0.4, d.muzzle_time, d.muzzle_color)
		l.put(L.ADD, d.spark_art, tip + aim * r * 0.5, Vector2.ZERO, Vector2(1.0, 0.35) * r * d.muzzle_k, aim.angle(), 0.3,
			d.muzzle_time, d.muzzle_color)  # 총구 불 혀 (그린 불똥 줄, 겨눈 쪽)
		l.put(L.TOP, d.splat_art, tip, Vector2(0, -d.smoke_rise) + aim * 30.0, Vector2.ONE * r * d.smoke_k,
			VfxRng.f() * TAU, 0.9, d.smoke_time, d.smoke_color)
		return
	var reach := a.radius if a.kind == EnemyAttackData.Kind.CONE or a.kind == EnemyAttackData.Kind.SLAM else a.length
	var at := contact(int(a.kind), origin, e.attack.target_point, aim, reach, r) + lift
	if a.kind == EnemyAttackData.Kind.SHOOT:  # 수리검 등: 손끝 번쩍만
		at = EnemySprite.weapon_tip(e, String(a.anim), aim)
	l.put(L.TOP, d.splat_art, at, Vector2.ZERO, Vector2.ONE * r * d.ink_k, VfxRng.f() * TAU, 0.5, d.ink_time, d.ink_color)
	l.put(L.ADD, d.flash_art, at, Vector2.ZERO, Vector2.ONE * r * d.flash_k, 0.0, 0.3, d.flash_time, d.flash_color)
	var plain := not (e.data.is_elite or e.data.boss_feel != null)  # 정예·중장은 제 기술 그림이 있다
	if plain and a.kind == EnemyAttackData.Kind.SLAM and d.slam_streaks > 0:
		ground_burst(l, at - lift, maxf(a.radius, r))
	elif plain and _is_line(a) and d.thrust_k > 0.0:
		_thrust(l, d, origin + lift, at, aim, r)
	elif a.kind != EnemyAttackData.Kind.SHOOT:
		l.put(L.TOP, d.arc_art, at + aim * r * 0.4, Vector2.ZERO, Vector2(1.0, 0.53) * r * d.arc_k, aim.angle(), 0.35,
			d.arc_time, d.arc_color)
	if e.data.super_armor:  # 중갑·방패: 부딪힘 불똥
		for i in d.sparks:
			var turn := aim.angle() + VfxRng.range_f(-0.7, 0.7)
			l.put(L.ADD, d.spark_art, at, Vector2.from_angle(turn) * 160.0, Vector2(1.0, 0.27) * r * d.spark_k, turn, 0.2,
				d.spark_time, d.spark_color)
	if MountStride.is_mount(e):  # 기병: 발밑 흙먼지
		l.put(L.FLOOR, d.splat_art, origin - aim * r, -aim * 60.0, Vector2(1.0, 0.45) * r * d.dust_k, VfxRng.f() * 0.6, 0.7,
			d.dust_time, d.dust_color)
	if a.kind == EnemyAttackData.Kind.SHOOT:
		return
	var big := e.data.is_elite or e.data.boss_feel != null  # 정예·중장: 크고 오래 남는 자국, 졸개: 짧은 자국
	l.put(L.FLOOR, d.splat_art, at - lift, Vector2.ZERO, Vector2(1.0, 0.5) * r * (d.mark_k if big else d.grunt_mark_k),
		VfxRng.f() * TAU, 0.25, d.mark_time if big else d.grunt_mark_time, d.mark_color if big else d.grunt_mark_color)


static func _is_line(a: EnemyAttackData) -> bool:
	return a.kind == EnemyAttackData.Kind.THRUST or a.kind == EnemyAttackData.Kind.CHARGE


## 내려찍기 (12-24 troops-29, 때리는 순간 땅이 받게): 찍힌 자리에서 바깥으로 그어지는 짧은 붓 획 몇 줄 + 밀려 나가는 흙먼지.
## 고리·검은 얼룩 없이 획만 — 예고 원(세로 눌림 squash)의 둘레까지. 획마다 길이·때가 달라 도장으로 안 보이게 (VfxRng).
## 전장 장치 (포격 줄·포탄 떨어짐)도 같은 것을 쓴다 — l이 비면 전투 화면의 층. 장치는 제 예고 판이 바닥 층을 덮어 위 층(lay = TOP)에.
static func ground_burst(l: PaintFlashLayer, at: Vector2, reach: float, lay: PaintFlashLayer.Layer = L.FLOOR, dust: bool = true) -> void:
	var d := TroopHitData.get_default()
	l = l if l else PaintFlashLayer.shared()
	if l == null or d == null or d.slam_streaks <= 0 or d.stroke_art == null:
		return
	var sq := TelegraphStyleData.default().circle_squash
	var turn := VfxRng.f() * TAU
	for i in d.slam_streaks:
		var ang := turn + TAU * float(i) / d.slam_streaks + VfxRng.range_f(-0.25, 0.25)
		var dir := Vector2(cos(ang), sin(ang) * sq)
		var span := reach * VfxRng.range_f(0.55, 1.0) * d.slam_len_k
		l.put(lay, d.stroke_art, at + dir * (reach * 0.3 + span * 0.5), dir * reach * 0.6, Vector2(span, span * d.slam_thick),
			dir.angle(), 0.35, d.slam_time * VfxRng.range_f(0.7, 1.0), d.slam_color)
	for i in (d.slam_dust if dust else 0):
		var ang := turn + TAU * (float(i) + 0.5) / d.slam_dust
		var dir := Vector2(cos(ang), sin(ang) * sq)
		l.put(lay, d.splat_art, at + dir * reach * 0.55, dir * reach * 0.9 + Vector2(0, -14.0),
			Vector2(1.0, 0.55) * reach * d.slam_dust_k, VfxRng.f() * TAU, 0.6, d.slam_dust_time, d.slam_dust_color)


## 찌르기·돌진: 초승달 대신 몸에서 맞닿는 자리까지 곧은 붓 한 획 (끝에서 짧게 튐).
static func _thrust(l: PaintFlashLayer, d: TroopHitData, from: Vector2, to: Vector2, aim: Vector2, r: float) -> void:
	var span := maxf(from.distance_to(to), r) + r * d.thrust_k
	l.put(L.TOP, d.stroke_art, from + aim * span * 0.5, aim * 90.0, Vector2(span, r * d.thrust_thick), aim.angle(), 0.15,
		d.thrust_time, d.thrust_color)
	for s: float in [-1.0, 1.0]:
		var side := aim.rotated(s * 0.9)
		l.put(L.TOP, d.stroke_art, to + side * r * 0.35, side * 140.0, Vector2(r * 0.9, r * 0.2), side.angle(), 0.2,
			d.thrust_time * 0.8, d.thrust_color)
