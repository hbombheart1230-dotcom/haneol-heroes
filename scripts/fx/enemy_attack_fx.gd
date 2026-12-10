class_name EnemyAttackFx
extends RefCounted
## 지휘관 공격 이펙트 (정예·중장·대장, 겉모습만): 영웅 기술과 같은 그리기(VfxDecals.burst·strip_for, 같은 수묵 셰이더)로
## 예고 꾸밈 · 휘두름 자취 · 맞닿음 터짐을 그린다. 판정·시간은 건드리지 않는다 (EnemyAttack이 정한 자리·방향을 읽기만).
## 그림 고르기: 공격 제 칸(EnemyAttackData.windup_vfx…) → 적의 군대 벌(EnemyData.attack_fx, 꼴마다).

const K := EnemyAttackData.Kind
## 띠(직선) 자취 두께 = 판정 폭 × 이 배율 (판정보다 조금 넓게, 몸 둘레 먹이 판정 끝을 보이게).
const STRIP_WIDTH_K := 1.5
## 부채꼴 자취: 그림 가운데가 판정 길이의 이 비율 자리, 칠해진 지름 = 길이 × FAN_SIZE_K (초승달 앞끝이 판정 끝 근처).
const FAN_CENTER_K := 0.35
const FAN_SIZE_K := 1.3
## 예고 기운 고리의 칠해진 반지름 = 몸 반지름 × 이 배율 (정예는 작게, 대장은 크게 — 덩치 따라). 예고·영웅을 덮지 않게 몸 둘레만 (Codex 12-10).
const AURA_BODY_K := 1.25
## 판정에 안 맞추는 그림(맞닿음·총구)의 크기 기준 몸 반지름 (중장·대장 46px = 배율 1). 배율 상·하한.
const REF_BODY := 46.0
const BODY_SCALE_MIN := 0.6
const BODY_SCALE_MAX := 1.6


## 공격 하나의 칸 그림 (제 칸 → 군대 벌).
static func pick(d: EnemyAttackData, fx: EnemyFxSet, slot: EnemyFxSet.Slot) -> SkillVfxData:
	if d == null:
		return null
	var own: SkillVfxData = d.windup_vfx if slot == EnemyFxSet.Slot.WINDUP else (
		d.strike_vfx if slot == EnemyFxSet.Slot.STRIKE else d.impact_vfx)
	if own:
		return own
	return fx.get_slot(slot, int(d.kind)) if fx else null


## 그릴 자리 (순수 계산, 시험용): {strip: bool, a, b, w} 또는 {pos, dir, fit}. fit = 그림 반지름(px, 판정 맞춤).
## origin = 공격을 겨눈 자리(몸), target = 예고 자리, aim = 겨눈 방향.
static func plan(slot: EnemyFxSet.Slot, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2,
		scale: float = 1.0, body: float = 0.0) -> Dictionary:
	var kind := int(d.kind)
	var line := kind == K.CHARGE or kind == K.THRUST or kind == K.PULL
	if slot == EnemyFxSet.Slot.WINDUP:  # 몸 둘레에 모이는 기운 (body = 몸 반지름, 0이면 데이터 크기)
		return {"strip": false, "pos": origin, "dir": aim, "fit": body * AURA_BODY_K}
	if slot == EnemyFxSet.Slot.STRIKE:
		if line:  # 찌르기·돌진·끌기: 판정 길을 따라 펼쳐지는 띠
			return {"strip": true, "a": origin, "b": origin + aim * d.length, "w": d.width * STRIP_WIDTH_K}
		if kind == K.CONE:  # 부채꼴 베기: 초승달이 겨눈 쪽에
			return {"strip": false, "pos": origin + aim * d.radius * FAN_CENTER_K, "dir": aim,
				"fit": d.radius * FAN_SIZE_K * 0.5}
		if kind == K.SHOOT:  # 쏘기: 총구 앞 자취 (부르는 쪽이 무기 끝을 origin으로 준다)
			return {"strip": false, "pos": origin, "dir": aim, "fit": 0.0}
		return {"strip": false, "pos": target if kind == K.SLAM else origin, "dir": aim, "fit": d.radius * scale}
	# 맞닿음: 내려찍기는 예고 자리, 충격파는 몸, 직선은 끝, 부채꼴은 겨눈 끝, 쏘기는 없음 (탄이 맞는 곳은 탄의 몫)
	if (kind == K.SLAM or kind == K.SHOCKWAVE) and d.radius <= 0.0:  # 판정 없는 내려찍기 (함께 터질 표시만): 터짐 없음
		return {}
	match kind:
		K.SLAM:
			return {"strip": false, "pos": target, "dir": aim, "fit": d.radius}
		K.SHOCKWAVE:
			return {"strip": false, "pos": origin, "dir": aim, "fit": d.radius}
		K.CONE:
			return {"strip": false, "pos": origin + aim * d.radius * 0.8, "dir": aim, "fit": 0.0}
		K.SHOOT:
			return {}
	return {"strip": false, "pos": origin + aim * d.length, "dir": aim, "fit": 0.0}


## 그림 하나를 계획대로 (fit이 0이면 데이터 크기 × 벌 배율).
static func play(v: SkillVfxData, p: Dictionary, scale: float) -> void:
	var dec := layer()
	if v == null or p.is_empty() or dec == null:
		return
	if bool(p["strip"]):
		dec.strip_for(v, p["a"], p["b"], 0, float(p["w"]))
		return
	var fit := float(p["fit"])
	if fit <= 0.0 and v.fit_to_hit:
		fit = v.decal_size * scale * v.art_fill * 0.5
	dec.burst(v, p["pos"], p["dir"], 0, fit)


## 지휘관 이펙트 층: 영웅 기술 그림(Feedback.decals)과 같은 VfxDecals를 하나 더, FxLayer 높이에 (적·영웅 몸 위).
## 기술 그림은 몸 아래로 내리지만(SkillArtLayer) 적 공격은 몸 위여야 보인다 (명량 구루시마는 갑판이 바닥 층을 덮음).
## 바닥 자국(VfxGround)은 그 안에서 늘 바닥 층. 비어 있으면 그리지 않는다 (그리기 호출 0).
const LAYER_META := &"enemy_attack_decals"


static func layer() -> VfxDecals:
	var f := Feedback.instance
	if f == null or f.fx == null:
		return null
	if f.has_meta(LAYER_META) and is_instance_valid(f.get_meta(LAYER_META)):
		return f.get_meta(LAYER_META) as VfxDecals
	var dec := VfxDecals.new(f.feel)
	dec.name = "EnemyAttackDecals"
	f.fx.add_child(dec)
	f.set_meta(LAYER_META, dec)
	return dec


static func _fx_of(e: Enemy) -> EnemyFxSet:
	return e.data.attack_fx if e.data else null


## 예고 시작 (EnemyActions.on_windup).
static func windup(e: Enemy) -> void:
	var d := e.attack.data
	var fx := _fx_of(e)
	var v := pick(d, fx, EnemyFxSet.Slot.WINDUP)
	if v:
		var sc := _scale(e, fx)
		play(timed(v, d.windup), plan(EnemyFxSet.Slot.WINDUP, d, e.global_position, e.attack.target_point, e.attack.aim_dir, sc, _body(e)), sc)


## 타격(발사) 순간 (EnemyActions.on_attack_result, 몸이 돌진하기 전).
static func strike(e: Enemy) -> void:
	var d := e.attack.data
	var fx := _fx_of(e)
	var s := pick(d, fx, EnemyFxSet.Slot.STRIKE)
	var i := pick(d, fx, EnemyFxSet.Slot.IMPACT)
	if s == null and i == null:
		return
	var origin := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	if d.kind == K.CONE or d.kind == K.SHOCKWAVE:
		origin = e.global_position
	elif d.kind == K.SHOOT:
		origin = EnemySprite.weapon_tip(e, String(d.anim), e.attack.aim_dir)
	var sc := _scale(e, fx)
	play(s, plan(EnemyFxSet.Slot.STRIKE, d, origin, e.attack.target_point, e.attack.aim_dir, sc), sc)
	play(i, plan(EnemyFxSet.Slot.IMPACT, d, origin, e.attack.target_point, e.attack.aim_dir, sc), sc)


## 예고 기운은 예고 내내 (그림 시간 = 예고 시간, 데이터보다 짧아지지는 않음). 사본은 (그림, 시간)마다 한 번만 만든다.
static var _timed: Dictionary = {}


static func timed(v: SkillVfxData, t: float) -> SkillVfxData:
	if v == null or t <= v.decal_time:
		return v
	var key := Vector2i(v.get_instance_id(), roundi(t * 100.0))
	if not _timed.has(key):
		var c := v.duplicate() as SkillVfxData
		c.decal_time = t
		_timed[key] = c
	return _timed[key]


static func _body(e: Enemy) -> float:
	return e.body_radius * e.size_mult


## 그림 배율 = 벌 배율 × 덩치 (몸 반지름 / REF_BODY, 상·하한).
static func _scale(e: Enemy, fx: EnemyFxSet) -> float:
	return (fx.size_scale if fx else 1.0) * clampf(_body(e) / REF_BODY, BODY_SCALE_MIN, BODY_SCALE_MAX)
