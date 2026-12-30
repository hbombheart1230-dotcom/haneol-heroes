class_name TroopHitFx
extends RefCounted
## 졸개·정예·중장 '친 순간' (TroopHitData, 메인 12-17): 공격이 나갈 때(EnemyActions.on_attack_result) 한 번 부른다.
## 그림은 짧은 붓 조각 층(PaintFlashLayer)에: 빛(번쩍·총구·불똥) · 위(먹 호·연기) · 바닥(흙먼지·자국) · 막 위(졸병이 영웅을 맞힌 한 획, 39).
## 대장(우두머리)은 제 큰 그림이 있어 빼고, 궁수(화살 그림 탄)는 화살 꽂힘이 이미 읽혀서 뺀다.

const L := PaintFlashLayer.Layer
const CHEST := Vector2(0, -46)  ## 영웅 발에서 몸 가운데까지
const ARC_GROW := 0.35  ## 붓 호가 끝까지 커지는 몫
## 공격이 나간 횟수 (꺼져 있어도 셈 — 낱장 도구가 앞뒤 같은 순간을 고르려고).
static var strike_count := 0


## 공격이 나가는 순간. 꺼졌거나 시뮬·대장·궁수면 아무것도 안 한다.
## a = 그릴 공격 (비면 지금 공격): 달리는 돌진은 설 때 이미 다음 공격으로 바뀌어 있을 수 있다 (ChargeFx).
## landed = 맞았나 (1·0, -1 = last_hit): 돌진은 맺은 것을 직접 넘긴다 — last_hit이 앞이나 다음 공격의 값이어도 안 섞이게.
static func strike(e: Enemy, a: EnemyAttackData = null, landed: int = -1) -> void:
	strike_count += 1
	if not TroopHitData.enabled() or GameTime.clock.is_valid() or not eligible(e, a):
		return
	var l := PaintFlashLayer.shared()
	if l:
		play(l, e, e.attack.last_hit if landed < 0 else landed > 0, a)


static func eligible(e: Enemy, a: EnemyAttackData = null) -> bool:
	if e == null or e.data == null or e.data.is_boss or e.attack == null or e.attack.data == null:
		return false
	return not is_archer(a if a else e.attack.data)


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


## 정예·중장 붓 호의 길 (순수): x = 처음 가운데 (맞닿는 자리에서 겨눈 쪽으로 px), y = 겨눈 쪽 빠르기 px/s.
## 그림의 앞머리(+x 끝)가 arc_from에서 떠나 다 커졌을 때 arc_to에 닿는다.
static func arc_way(d: TroopHitData, r: float) -> Vector2:
	var half := r * d.arc_k * 0.5
	var start := r * d.arc_from - half
	var stop := r * d.arc_to - half * (1.0 + ARC_GROW)
	return Vector2(start, (stop - start) / maxf(d.arc_time, 0.01))


## 이 적이 지금 입은 원소: 제 벌의 것 (기술만 다른 원소면 그것, atk = 그릴 공격), 벌이 없으면 이 판의 것.
static func tone_set(e: Enemy, atk: EnemyAttackData = null) -> BossElementSet:
	var fx := EliteBrush.dressed(e.data.attack_fx, atk if atk else e.attack.data)
	if fx and fx.element_set():
		return fx.element_set()
	return GroundHitFx.stage.element if GroundHitFx.stage else null


static func arc_alpha(d: TroopHitData, el: BossElementSet) -> float:
	return el.hit_alpha if el.hit_alpha > 0.0 else d.arc_color.a


## 붓 호의 색 (순수): 원소 색표의 한 칸, 진하기는 예전 그대로.
static func arc_tone(d: TroopHitData, el: BossElementSet) -> Color:
	return Color(el.hit_tone.get(el.hit_shade) as Color, arc_alpha(d, el)) if el and el.hit_tone else d.arc_color


## 정예·중장의 호를 공용 그림 대신 긋는 전장의 제 획 (순수, 39). 없으면 null.
static func own_stroke(el: BossElementSet, big: bool) -> ElementStrokeData:
	return el.hit_stroke if big and el else null


## 그 호의 앞날 색 (순수, 37): 원소가 hit_edge를 정했을 때만, 아니면 투명 = 한 톤.
static func edge_tone(d: TroopHitData, el: BossElementSet) -> Color:
	return Color(el.hit_tone.get(el.hit_edge) as Color, arc_alpha(d, el)) if el and el.hit_tone and el.hit_edge != &"" else Color.TRANSPARENT


## 졸병이 영웅을 맞힌 한 획 (39): 때린 쪽에서 들어와 영웅 몸(chest)에 닿는다. 내려치기의 호는 위에서 떨어지는 쪽으로 기운다.
## body = 때린 놈의 몸 가운데, wide = 그 반지름, tip = 무기 끝.
static func hit_line(l: PaintFlashLayer, d: TroopHitData, kind: int, body: Vector2, wide: float, tip: Vector2, chest: Vector2, r: float,
		el: BossElementSet = null) -> void:
	var lay := L.TOP if HeroOcclusion.hero_covered else L.FRONT  # 큰 적에 가린 영웅은 막 위로 안 올라오니 획도 그 적 위로 올리지 않는다
	var own := el != null and el.hit_small  # 졸병도 그 전장의 색 (한산 은빛)
	var c := Color(arc_tone(d, el) if own else d.arc_color, d.hit_alpha)
	var edge := edge_tone(d, el) if own else Color.TRANSPARENT
	var way := (chest - body).normalized() if chest.distance_to(body) > 1.0 else Vector2.DOWN
	if kind == EnemyAttackData.Kind.THRUST or kind == EnemyAttackData.Kind.CHARGE:
		var size := thrust_len(d, body, wide, tip, chest)
		if chest.distance_to(tip) > size and (chest - tip).dot(way) > 0.0:
			way = (chest - tip).normalized()
		l.put(lay, d.stroke_art, chest - way * size * 0.5, Vector2.ZERO, Vector2(size, d.hit_thick), way.angle(), 0.0, d.hit_time, c, edge, d.hit_dry)
	else:
		if kind == EnemyAttackData.Kind.SLAM:
			way = way.rotated(d.hit_tilt if way.x >= 0.0 else -d.hit_tilt)
		var size := d.hit_arc * minf(r, d.hit_long / d.hit_arc.y)
		l.put(lay, d.arc_art, chest - way * (size.x * 0.5 + d.hit_back + d.hit_push), way * d.hit_push / d.hit_time, size, way.angle(), 0.0,
			d.hit_time, c, edge)
	l.keep_newest(L.FRONT, d.hit_most)


## 찌르기 획의 길이 (순수): 무기 끝까지, 다만 제 몸을 덮는 것은 획의 hit_over까지. 붙어 있으면 짧다.
static func thrust_len(d: TroopHitData, body: Vector2, wide: float, tip: Vector2, chest: Vector2) -> float:
	var gap := maxf(chest.distance_to(body) - wide, 0.0)
	return clampf(minf(chest.distance_to(tip), gap / (1.0 - d.hit_over)), d.hit_short, d.hit_long)


## landed = 영웅이 정말 맞았다 (EnemyAttack.last_hit). 빗나갔거나 피했거나 막았으면 '맞았다' 그림(번쩍·먹 심·불똥·맞은 자국·
## 붓 호)은 없다. 남는 것: 총구, 졸병이 바닥을 때린 조각, 말발굽 먼지. 피해 0인 기술(부르기·자세·장막)은 아무것도 없다 (36).
static func play(l: PaintFlashLayer, e: Enemy, landed: bool = true, atk: EnemyAttackData = null) -> void:
	var d := TroopHitData.get_default()
	var a := atk if atk else e.attack.data
	if a.damage <= 0:
		return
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
	var big := e.data.is_elite or e.data.boss_feel != null
	var line := landed and not big and a.kind != EnemyAttackData.Kind.SHOOT  # 졸병이 맞혔다: 막 위의 한 획이 먹 심·옛 호를 대신한다 (39)
	if line:
		var chest := (e.target.global_position + CHEST) if is_instance_valid(e.target) else at
		hit_line(l, d, int(a.kind), origin + lift, maxf(e.body_radius * EnemySprite.look(e), d.min_radius), EnemySprite.weapon_tip(e, String(a.anim), aim),
			chest, r, tone_set(e, a))
	if landed or a.kind == EnemyAttackData.Kind.SHOOT:  # 쏘는 것은 손끝의 번쩍 (맞음이 아님)
		if not line:
			l.put(L.TOP, d.splat_art, at, Vector2.ZERO, Vector2.ONE * r * d.ink_k, VfxRng.f() * TAU, 0.5, d.ink_time, d.ink_color)
		l.put(L.ADD, d.flash_art, at, Vector2.ZERO, Vector2.ONE * r * d.flash_k, 0.0, 0.3, d.flash_time, d.flash_color)
	if a.kind == EnemyAttackData.Kind.SLAM and not big:
		GroundHitFx.troop(at - lift, maxf(a.radius, r), e.data.super_armor)  # 졸병 내려찍기: 그 바닥이 맞아 튄다 (정예·중장은 제 기술 그림)
	elif big and a.kind != EnemyAttackData.Kind.SHOOT and landed:
		var el := tone_set(e, a)
		var way := arc_way(d, r)
		var stroke := own_stroke(el, true)
		if stroke and Feedback.instance:
			HitArcFx.play(Feedback.instance.fx, stroke, at, aim, r * d.arc_k, way)
		else:
			l.put(L.TOP, d.arc_art, at + aim * way.x, aim * way.y, Vector2(1.0, 0.53) * r * d.arc_k, aim.angle(), ARC_GROW,
				d.arc_time, arc_tone(d, el), edge_tone(d, el))
	if e.data.super_armor and landed:  # 중갑·방패: 부딪힘 불똥
		for i in d.sparks:
			var turn := aim.angle() + VfxRng.range_f(-0.7, 0.7)
			l.put(L.ADD, d.spark_art, at, Vector2.from_angle(turn) * 160.0, Vector2(1.0, 0.27) * r * d.spark_k, turn, 0.2,
				d.spark_time, d.spark_color)
	if MountStride.is_mount(e):  # 기병: 발밑 흙먼지
		l.put(L.FLOOR, d.splat_art, origin - aim * r, -aim * 60.0, Vector2(1.0, 0.45) * r * d.dust_k, VfxRng.f() * 0.6, 0.7,
			d.dust_time, d.dust_color)
	if a.kind == EnemyAttackData.Kind.SHOOT or not landed:
		return
	# 정예·중장: 크고 오래 남는 자국, 졸개: 짧은 자국
	l.put(L.FLOOR, d.splat_art, at - lift, Vector2.ZERO, Vector2(1.0, 0.5) * r * (d.mark_k if big else d.grunt_mark_k),
		VfxRng.f() * TAU, 0.25, d.mark_time if big else d.grunt_mark_time, d.mark_color if big else d.grunt_mark_color)

