class_name EnemyAttackFx
extends RefCounted
## 지휘관 공격 이펙트 (정예·중장·대장, 겉모습만): 영웅 기술과 같은 그리기(VfxDecals.burst·strip_for, 같은 수묵 셰이더)로
## 예고 꾸밈 · 휘두름 자취 · 맞닿음 터짐을 그린다. 판정·시간은 건드리지 않는다 (EnemyAttack이 정한 자리·방향을 읽기만).
## 그림 고르기: 공격 제 칸(EnemyAttackData.windup_vfx…) → 공용 기술 그림(move_tag, 군대 색) → 적의 군대 벌(EnemyData.attack_fx, 꼴마다).

const K := EnemyAttackData.Kind
## 띠(직선) 자취 두께 = 판정 폭 × 이 배율 (판정 길에 맞게, 조금만 넓게).
const STRIP_WIDTH_K := 1.5
## 띠가 영웅 자리(발) 이만큼(px) 앞에서 멈춘다. 위에서 찌르면 영웅 머리·몸이 발 위로 솟으니 그만큼 (Codex 12-10 북방: 60이면 머리를 덮음).
const STRIP_HERO_GAP := 90.0
## 부채꼴 자취: 그림 가운데가 판정 길이의 이 비율 자리, 칠해진 지름 = 길이 × FAN_SIZE_K (초승달 앞끝이 판정 끝 근처).
const FAN_CENTER_K := 0.35
const FAN_SIZE_K := 1.3
## 예고 기운 고리의 칠해진 반지름 = 몸 반지름 × 이 배율 (정예는 작게, 대장은 크게 — 덩치 따라). 예고 시작에 짧게 번쩍 (0.18초, 메인 12-10: 예고 읽힘 우선).
const AURA_BODY_K := 1.0
const REF_BODY := 46.0  # 판정에 안 맞추는 그림(맞닿음·총구)의 크기 기준 몸 반지름 (중장·대장 46px = 배율 1). 배율 하한·상한
const BODY_SCALE_MIN := 0.6
const BODY_SCALE_MAX := 1.6
## 뛰어내려 찍기 터짐(몸 아래)의 칠해진 반지름 = max(판정 반지름, 몸 반지름) × 이 배율 (몸 그림 밖으로 번져 보이게 —
## 머구리 장군은 그림이 몸 반지름보다 훨씬 커서 판정 반지름 기준).
const LANDING_K := 1.7


## 공격 하나의 칸 그림 (제 칸 → 군대 벌).
static func pick(d: EnemyAttackData, fx: EnemyFxSet, slot: EnemyFxSet.Slot) -> SkillVfxData:
	var v := _pick(d, fx, slot)
	v = fx.swapped(fx.flipped(v)) if fx else v  # 여러 장 효과 사본 → 새로 바꿔 끼우기  # 대장 효과 새로: 이름에 맞는 그림으로 바꿔 낌 (EnemyFxSet.fresh_swap)
	return null if slot != EnemyFxSet.Slot.WINDUP and BossElementFx.own_band(fx, d) and not (slot == EnemyFxSet.Slot.IMPACT and fx.element.own_band_tip) else BorrowedMoveLook.rest(fx, d, slot, v, BossElementFx.swap(fx, slot, v))  # 원소 그림으로 갈아 끼움 · 제 띠 획이 있으면 획만


static func _pick(d: EnemyAttackData, fx: EnemyFxSet, slot: EnemyFxSet.Slot) -> SkillVfxData:
	if d == null:
		return null
	var own: SkillVfxData = d.windup_vfx if slot == EnemyFxSet.Slot.WINDUP else (
		d.strike_vfx if slot == EnemyFxSet.Slot.STRIKE else d.impact_vfx)
	if own and (fx == null or fx.own_allowed(own)):
		return own
	var mv := move_pick(d, fx, slot)  # 같은 기술은 어느 전장에서나 같은 그림 (메인 12-13)
	if mv:
		return mv
	if fx == null:
		return null
	var h := fx.hero_slot(slot, int(d.kind))  # 영웅급 단계 큰 그림 (구루시마 등)
	return h if h else fx.get_slot(slot, int(d.kind))


static var _tinted: Dictionary:  # 시험·도구가 비우는 이름 (사전은 하나)
	get: return BorrowedMoveLook.tints


## 공용 기술 그림 (MoveVfxTable, 서랍 번호 move_tag): 기술의 주된 칸 하나만 — 내려찍기·충격파는 맞닿음, 나머지는 휘두름.
## 예고 꾸밈은 군대 벌 그대로 (예고 읽힘은 바꾸지 않음). 군대 색(fx.move_ramp)으로 물들인 사본을 한 번 만들어 둔다.
static func move_pick(d: EnemyAttackData, fx: EnemyFxSet, slot: EnemyFxSet.Slot) -> SkillVfxData:
	if d.move_tag == &"" or slot != move_slot(d):
		return null
	var t := MoveVfxTable.data()
	var v := t.vfx(d.move_tag) if t else null
	var ramp := BorrowedMoveLook.move_ramp(fx)  # 무대 원소를 빌리는 정예·중장은 원소 색 (12-22), 아니면 군대 색
	return BorrowedMoveLook.tint(v, ramp)


## 기술 그림이 들어가는 칸: 내려찍기·충격파는 맞닿음 터짐, 나머지(부채꼴·찌르기·돌진·끌기·쏘기)는 휘두름 자취.
static func move_slot(d: EnemyAttackData) -> EnemyFxSet.Slot:
	return EnemyFxSet.Slot.IMPACT if d.kind == K.SLAM or d.kind == K.SHOCKWAVE else EnemyFxSet.Slot.STRIKE


## 그릴 자리 (순수 계산, 시험용): {strip: bool, a, b, w} 또는 {pos, dir, fit}. fit = 그림 반지름(px, 판정 맞춤).
## origin = 공격을 겨눈 자리(몸), target = 예고 자리, aim = 겨눈 방향.
static func plan(slot: EnemyFxSet.Slot, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2,
		scale: float = 1.0, body: float = 0.0) -> Dictionary:
	var kind := int(d.kind)
	var line := kind == K.CHARGE or kind == K.THRUST or kind == K.PULL
	if slot == EnemyFxSet.Slot.WINDUP:  # 몸 둘레에 모이는 기운 (body = 몸 반지름, 0이면 데이터 크기)
		return {"strip": false, "pos": origin, "dir": aim, "fit": body * AURA_BODY_K}
	if slot == EnemyFxSet.Slot.STRIKE:
		if d.swept():  # 가로로 쓰는 띠: 칼이 가는 쪽으로 (12-24)
			var ax := d.long_axis(origin, aim)
			return {"strip": true, "a": ax[0], "b": ax[1], "w": float(ax[2])}
		if line:  # 찌르기·돌진·끌기: 판정 길을 따라 펼쳐지는 띠, 영웅 자리(예고 끝 겨눈 곳) 앞에서 멈춤 (영웅을 덮지 않게, 메인 12-10)
			var reach := d.length
			var to_target := (target - origin).dot(aim)
			if to_target > 0.0 and to_target < reach + STRIP_HERO_GAP:
				reach = maxf(to_target - STRIP_HERO_GAP, d.length * 0.25)
			return {"strip": true, "a": origin, "b": origin + aim * reach, "w": d.width * STRIP_WIDTH_K}
		if kind == K.CONE:  # 부채꼴 베기: 초승달이 겨눈 쪽에 (판정 부채꼴에 맞춤 — 세기는 겹·빛만, 크기는 그대로: keep_size)
			return {"strip": false, "pos": origin + aim * d.radius * FAN_CENTER_K, "dir": aim,
				"fit": d.radius * FAN_SIZE_K * 0.5, "keep_size": true}
		if kind == K.SHOOT:  # 쏘기: 총구 앞 자취 (부르는 쪽이 무기 끝을 origin으로 준다, 대장 틀 최소 크기 없음)
			return {"strip": false, "pos": origin, "dir": aim, "fit": 0.0, "muzzle": true}
		return {"strip": false, "pos": target if kind == K.SLAM else origin, "dir": aim, "fit": d.radius * scale}
	# 맞닿음: 내려찍기는 예고 자리, 충격파는 몸, 직선은 끝, 부채꼴은 겨눈 끝, 쏘기는 없음 (탄이 맞는 곳은 탄의 몫)
	if (kind == K.SLAM or kind == K.SHOCKWAVE) and d.radius <= 0.0:  # 판정 없는 내려찍기 (함께 터질 표시만): 터짐 없음
		return {}
	match kind:
		K.SLAM, K.SHOCKWAVE:
			return {"strip": false, "pos": target if kind == K.SLAM else origin, "dir": aim, "fit": d.radius}
		K.CONE:
			return {"strip": false, "pos": origin + aim * d.radius * 0.8, "dir": aim, "fit": 0.0}
		K.SHOOT:
			return {}
	return {"strip": false, "pos": origin + aim * d.length, "dir": aim, "fit": 0.0}


## 그림 하나를 계획대로 (fit이 0이면 데이터 크기 × 벌 배율). on_floor = 몸 아래 바닥 층(영웅 기술 그림 층)에.
## boost = 맞는 순간 세기 (EnemyFxSet.boost(): 단계 지금이면 1): 1보다 크면 크기 × boost, 한 겹 더, 빛 × boost (boosted).
static func play(v: SkillVfxData, p: Dictionary, scale: float, on_floor: bool = false, boost: float = 1.0,
		min_r: float = 0.0) -> void:
	var dec := ArtTrim.layer_or(floor_layer() if on_floor else layer())
	if v == null or p.is_empty() or dec == null:
		return
	var k := maxf(boost, 1.0)
	if bool(p["strip"]):
		StripWeight.draw(dec, boosted(v, k), p, BorrowedMoveLook.strip_w(p, k))
		return
	var fit := float(p["fit"])
	if fit <= 0.0 and v.fit_to_hit:
		fit = maxf(v.decal_size * scale * v.art_fill * 0.5, 0.0 if p.get("muzzle", false) else min_r)  # min_r: 대장 틀의 판정 없는 그림 최소 (BossFxFrame.free_size)
	# 판정에 맞춘 초승달(keep_size)은 크기 그대로 — 크게 하면 판정 밖 영웅을 덮는다 (Codex 12-13 대마도 두목). 겹·빛은 올림.
	var keep := bool(p.get("keep_size", false)) and fit > 0.0
	dec.burst(boosted(v, k, keep), p["pos"], p["dir"], 0, fit * (1.0 if keep else k))  # fit 0이면 데이터 크기 (boosted가 × k)
	if v.flip_cue:  # 여러 장 효과: 같은 자리·방향, 반지름 = 판정 맞춤 fit (스위치 '지금'이면 FlipbookFx.cue가 안 함)
		FlipbookFx.cue(v.flip_cue, 0, p["pos"], p["dir"], fit * (1.0 if keep else k) if fit > 0.0 else v.decal_size * k * 0.5)
	if v.stack:  # 뒤따르는 붓 그림 겹 (번쩍임·불똥·연기·바닥 자국, 시차, VfxStackData)
		var r := fit * (1.0 if keep else k) if fit > 0.0 else v.decal_size * k * v.art_fill * 0.5
		VfxStack.play(v.stack, dec, p["pos"], p["dir"], r)


static var _boosted := {}
## 맞는 순간 세기를 올린 그림 (한 번 만들어 둠): 한 겹 더 겹쳐 진하게, 빛 × k. 크기는 play가 fit × k.
## keep_size = 크기는 그대로 (판정에 맞춘 그림), 겹·빛만.
static func boosted(v: SkillVfxData, k: float, keep_size: bool = false) -> SkillVfxData:
	if v == null or k <= 1.0:
		return v
	var key := "%d:%.3f:%s:%s" % [v.get_instance_id(), k, keep_size, ArtTrim.pushing()]
	var kept: SkillVfxData = _boosted.get(key)
	if kept:
		if not ArtTrim.pushing(): BossBrush.like(kept, v)  # 밀어내기 그림은 그어지지 않고 온전히
		return kept
	var b := v.duplicate() as SkillVfxData
	if not ArtTrim.pushing(): BossBrush.like(b, v)
	b.decal_layers = maxi(v.decal_layers, 1) + (0 if ArtTrim.on() else 1)  # 손질한 그림은 한 장만 (12-23)
	b.glow = v.glow * k
	b.decal_size = v.decal_size * (1.0 if keep_size else k)
	_boosted[key] = b
	return b


## 지휘관 이펙트 층: 영웅 기술 그림(Feedback.decals)과 같은 VfxDecals를 하나 더, FxLayer 높이에 (적·영웅 몸 위).
## 기술 그림은 몸 아래로 내리지만(SkillArtLayer) 적 공격은 몸 위여야 보인다 (명량 구루시마는 갑판이 바닥 층을 덮음).
## 바닥 자국(VfxGround)은 그 안에서 늘 바닥 층. 비어 있으면 그리지 않는다 (그리기 호출 0).
const LAYER_META := &"enemy_attack_decals"


static func layer() -> VfxDecals:
	var f := Feedback.instance
	if f == null or f.fx == null:
		return null
	var kept := MetaRef.live(f, LAYER_META)
	if kept:
		return kept as VfxDecals
	var dec := VfxDecals.new(f.feel)
	dec.name = "EnemyAttackDecals"
	dec.paint_rank = BossBrush.rank()  # 대장 원소 붓 칠함 차례 (먹 → 색 → 빛), 들인 그림에만 쓰인다
	f.fx.add_child(dec)
	f.set_meta(LAYER_META, dec)
	return dec


## 몸 아래 바닥 층: 뛰어내려 찍는 적은 제 몸이 터짐 한가운데라, 위 층에 그리면 몸을 덮는다 (Codex 12-10 초충도 머구리 장군).
## 영웅 기술 그림과 같은 Feedback.decals (SkillArtLayer가 몸 아래로 내린 층). 없으면 위 층.
static func floor_layer() -> VfxDecals:
	var f := Feedback.instance
	return f.decals if f and f.decals else layer()


static func _fx_of(e: Enemy) -> EnemyFxSet:
	return e.data.attack_fx if e.data else null


## 예고 시작 (EnemyActions.on_windup).
static func windup(e: Enemy) -> void:
	var d := e.attack.data
	BossMoveName.show(e, d)  # 대장 기술 이름 붓글씨 (이름 있는 기술만)
	BossElementFx.windup(e); StrikeLead.arm(e)  # 대장 원소 칼끝 붓 띠 · 맞기 직전부터 그을 획 (35)
	if is_pilsal(e, d):
		BossPilsalSky.rise(e)  # 외침 없이 시작한 필살도 하늘 (12-16)
	var fx := EliteBrush.dressed(_fx_of(e), d)
	var v := null if CommanderBasic.is_basic(d) or BossElementFx.calm(e, fx, d) else pick(d, fx, EnemyFxSet.Slot.WINDUP)  # 평타·광폭 전: 몸 젖히는 동작이 예고 (몸 둘레 고리 없음)
	if v and (d.wake_stun_mult < 1.0 or PilsalThreat.hides_tell(e.attack)): v = null  # 깨우는 뿔은 몸 둘레 결도 없음 (고리로 읽힌다, 36). 답 못 한 '반드시 맞는' 칼: 예고 꾸밈 고리도 감춤 — 어둠이 대신 (boss-rush-match 12-17 규칙 ①, 종류 가리지 않음)
	var sc := _scale(e, fx)
	if v and BossElementFx.gather(e, fx, _tier_of(e, d, fx), sc) and not BossElementFx.keeps_art(fx):  # 대장 원소 예고 기운 (그림 그대로면 위에 더함)
		v = null
	if v:
		play(v, plan(EnemyFxSet.Slot.WINDUP, d, e.global_position, e.attack.target_point, e.attack.aim_dir, sc, _body(e)), sc)


## 대장 벌 등급 (보통 3단계 급, 어려움·지옥 4, 필살은 4).
static func _tier_of(e: Enemy, d: EnemyAttackData, fx: EnemyFxSet) -> int:
	var fr := frame_of(e.data, fx)
	return fr.tier(SkillGrowthData.mode, is_pilsal(e, d)) if fr else 0


## 타격(발사) 순간 (EnemyActions.on_attack_result, 몸이 돌진하기 전).
static func strike(e: Enemy) -> void:
	var d := e.attack.data
	PilsalCam.boss_strike(e, d); HardFx.strike(e, d)  # 필살 마지막 칼 당김 (PilsalCamData), 어려움의 하나 더
	if not StrikeLead.land(e, d): StrikeSnap.draw(e, d)  # 맞기 전부터 그어 둔 획이 있으면 그것 (35)
	SlamBeat.answer(e, d)

## 치는 그림 (판정·예고와 무관). 맞기 직전에 StrikeLead가 미리 부르기도 한다 — 맞는 틀에 할 일은 StrikeLead.at_hit로.
static func draw(e: Enemy, d: EnemyAttackData) -> void:
	if BossFrenzySkillFx.strike(e) or PushStrokeFx.strike(e, d) or BossElementFx.brush_band(e, d) or BladeCutFx.strike(e, d) or EliteBrush.strike(e, d) or FirePool.strike(e, d): return  # 광폭 새 기술: 제 붓 획만 (12-23)
	var fx := EliteBrush.dressed(_fx_of(e), d)
	var s := pick(d, fx, EnemyFxSet.Slot.STRIKE)
	var i := BossElementFx.donut_fit(pick(d, fx, EnemyFxSet.Slot.IMPACT), d, fx.boost() if fx else 1.0) if not ChargeFx.road_only else null  # 달리는 돌진의 터짐은 몸이 닿거나 설 때 (ChargeFx)
	if CommanderBasicFx.strike(e, d) and d.swept(): return  # 평타 = 엔진이 그리는 가는 한 획, 가까운 베기 = 입힘(skill_moves, 지금 꺼 둠) (12-23)
	if CommanderBasic.is_basic(d) or (s == null and i == null and not BossElementFx.on(fx)):  # 평타는 여기까지. 원소가 그림을 다 뺀 꼴도 원소 획은 긋는다
		return
	var origin := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	if d.kind == K.CONE or d.kind == K.SHOCKWAVE:
		origin = e.global_position
	elif d.kind == K.SHOOT:
		origin = EnemySprite.weapon_tip(e, String(d.anim), e.attack.aim_dir)
	var sc := _scale(e, fx)
	var fr := frame_of(e.data, fx)  # 대장 벌 틀 → 정예·중장 등급 틀 (12-17)
	var t := fr.tier(SkillGrowthData.mode, is_pilsal(e, d)) if fr else 0  # 필살은 보통에서도 4단계 급 (12-16)
	var boost := maxf(fx.boost() if fx else 1.0, FxWeightData.data().art_k(t))  # 낱장 그림도 등급만큼 (크기 + 한 겹)
	s = FxWeightData.data().art(BorrowedMoveLook.timed(fx, d, framed(s, fx, t, fr)), t)  # 무대 원소를 빌리는 정예·중장: 틀이 세운 시간에 move_time (12-22)
	i = FxWeightData.data().art(BorrowedMoveLook.timed(fx, d, framed(i, fx, t, fr)), t)
	if d.spawn_on_strike and fx:  # 세우기 수: 잔향·바닥 먹 없이 짧게 (세운 것이 보이게, EnemyFxSet.plant_decal_time)
		s = fx.planted(s)
		i = fx.planted(i)
	if fr and d.move_rank == EnemyAttackData.MoveRank.SIGNATURE:  # 간판 기술 치는 순간 = 영웅 발동 흔들림 (등급별)
		StrikeLead.at_hit(func() -> void: Feedback.shake(float(fr.ratio(t)["shake"])))
	if WindPassFx.snap(e, d, origin): return  # 활: 손에는 시위 바람만 (33)
	if BossElementFx.burst(e, d, fx): return  # 그림 없이 엔진이 그리는 터짐 (12-23)
	var art_under := fx != null and fx.art_under_bodies
	var sp := plan(EnemyFxSet.Slot.STRIKE, d, origin, e.attack.target_point, e.attack.aim_dir, sc)
	if art_under: sp.erase("keep_size")  # 몸 아래 큰 그림: 영웅 몸이 늘 위라 판정 맞춤 크기 묶음(keep_size)을 푼다 (영웅 기술 그림처럼)
	if s and s.at_body: sp.merge({"pos": origin, "fit": d.radius, "keep_size": true}, true)  # 온 둘레 부채꼴: 겨눈 쪽이 아니라 몸 가운데, 그림 끝 = 판정 끝 (12-23)
	if BossCallFx.is_call(d):  # 부르기 박자: 영웅 둘레가 아니라 대장 몸 둘레에 작게
		sp = BossCallFx.plan(e.global_position, e.attack.aim_dir, _body(e))
		s = BossCallFx.look(s)
	if fx and sp.has("w"):  # 띠 폭 배율 (쇠사슬처럼 굵은 그림)
		sp["w"] = float(sp["w"]) * fx.strip_width_k
	if fr: StripWeight.mark(sp, d, i, fx, t, fr.tier(0, is_pilsal(e, d)))  # 띠뿐인 당기기도 어려움에서 한 줄 더 (37)
	if BossElementFx.strike(e, d, fx, origin, t, sc) and BossElementFx.replaces_art(d) and not BossElementFx.keeps_art(fx):  # 대장 원소 붓 획 (스위치 '대장 원소' 새로)
		s = framed(BossElementFx.art(fx, d), fx, t, fr)  # 덩어리는 지금 그림의 바람판 (없으면 획만)
	elif s == null and BossElementFx.fills_slam(fx, d):  # 지금 그림이 빈 내려찍기: 원소 그림 (slam_art, 12-21 모용희)
		s = framed(BossElementFx.art(fx, d), fx, t, fr)
	s = BorrowedMoveLook.snug(fx, d, EnemyFxSet.Slot.STRIKE, s, sp)
	ArtTrim.wrap(fx, d, origin, e.attack, func() -> void: play(BossBrush.adopt(BossElementFx.drop_echo(fx, d, s, t), fx), sp, sc, art_under, boost, fr.free_radius(s, t) if fr and s else 0.0))  # 붓: 지금 그림이 그어지며
	BossFanFill.play(fx, d, BossBrush.adopt(s, fx), origin, e.attack.aim_dir, t, sc, boost, art_under)  # 와키 3연 옆 칸 채우기 (12-20)
	StrikeLead.at_hit(ArtTrim.wrap.bind(fx, d, origin, e.attack, func() -> void: BossLateMark.lay(fx, d, origin, e.attack.target_point, e.attack.aim_dir, i)), ArtTrim.moving(fx, d))  # 친 뒤 바닥 자국 (12-22 효과 볼륨)
	var ip := plan(EnemyFxSet.Slot.IMPACT, d, origin, e.attack.target_point, e.attack.aim_dir, sc)
	var own := lands_on_self(d)
	if own and fx and fx.landing and d.impact_vfx == null and move_pick(d, fx, EnemyFxSet.Slot.IMPACT) == null:
		i = fx.landing
	if own and not ip.is_empty():  # 몸 아래라 몸보다 넓게 (덩치 큰 머구리 장군은 판정 반지름보다 몸이 큼)
		ip["fit"] = maxf(float(ip["fit"]), _body(e)) * LANDING_K
	var under := own or art_under or (fx != null and fx.slam_under_bodies and d.kind == K.SLAM)
	i = BorrowedMoveLook.snug(fx, d, EnemyFxSet.Slot.IMPACT, i, ip)
	if i: BorrowedMoveLook.tip_scatter(fx, d, ip)
	BossRun.or_later(func() -> void: ArtTrim.wrap(fx, d, origin, e.attack, func() -> void: play(BossBrush.adopt(i, fx), ip, sc, under, boost, fr.free_radius(i, t) if fr and i else 0.0)), ip)  # 대장 돌진의 터짐은 몸이 닿을 때 (38)
	if fr and not d.spawn_on_strike and not BossElementFx.clears_donut(fx, d, i) and not BossElementFx.no_mark(fx, d):
		StrikeLead.at_hit(mark_telegraph.bind(FxWeightData.data().art(BossElementFx.mark(fx, fr), t), d, origin, e.attack.target_point, e.attack.aim_dir, fr.link_vfx(fx)))


## 예고 자리 자국 (대장 효과 새로 12-17): 빨강 예고가 꺼진 그 자리에 바닥 자국 (몸 아래 바닥 층) — 빈 땅이 남지 않게.
## 내려찍기 = 예고 자리, 충격파 = 몸, 부채꼴 = 부채꼴 가운데, 직선 = 길 따라 몇 장 (≤ MARK_LINE_MAX).
const MARK_LINE_MAX := 6
const MARK_BAND_K := 1.05  # 띠 자국 지름 ÷ 맞는 폭 (12-22: 1.7배로 넘치던 것)


## link = 몸↔바닥 잇는 붓 조각 (자국 처음·끝 자리에서만, 조각 수 상한).
static func mark_telegraph(m: SkillVfxData, d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2,
		link: SkillVfxData = null) -> void:
	var dec := floor_layer()
	if m == null or dec == null or dec.ground == null:
		return
	var spots := mark_spots(d, origin, target, aim)
	var fb := Feedback.instance
	for i in spots.size():
		var s: Dictionary = spots[i]
		dec.ground.mark(m, s["pos"], 0, float(s["r"]) * 2.0 * BossFxFrame.data().mark_k / m.ground_size)
		if link and fb and fb.skill_vfx and (i == 0 or i == spots.size() - 1):
			fb.skill_vfx.burst(link, s["pos"], Vector2.UP)


## 자국 자리 (순수, 시험용): [{pos, r}].
static func mark_spots(d: EnemyAttackData, origin: Vector2, target: Vector2, aim: Vector2) -> Array:
	match int(d.kind):
		K.SLAM:
			return [{"pos": target, "r": d.radius}] if d.radius > 0.0 else []
		K.SHOCKWAVE:
			return [{"pos": origin, "r": d.radius}] if d.radius > 0.0 else []
		K.CONE:
			return [{"pos": origin + aim * d.radius * 0.5, "r": d.radius * 0.6}]
		K.CHARGE, K.THRUST:
			var ax := d.long_axis(origin, aim)
			var n := clampi(int((ax[0] as Vector2).distance_to(ax[1]) / maxf(float(ax[2]) * 1.2, 1.0)), 1, MARK_LINE_MAX)
			return range(n).map(func(i: int) -> Dictionary:
				return {"pos": (ax[0] as Vector2).lerp(ax[1], (float(i) + 0.5) / float(n)), "r": float(ax[2]) * MARK_BAND_K * 0.5 / BossFxFrame.data().mark_k})
	return []


## 뛰어내려 제 몸이 예고 자리에 떨어지는 내려찍기 (맞닿음 터짐을 몸 아래 바닥에).
static func lands_on_self(d: EnemyAttackData) -> bool:
	return d.kind == K.SLAM and d.leap


static func _body(e: Enemy) -> float:
	return e.body_radius * EnemySprite.look(e)


## 그림 배율 = 벌 배율 × 덩치 (몸 반지름 / REF_BODY, 상·하한).
static func _scale(e: Enemy, fx: EnemyFxSet) -> float:
	var top := fx.frame.fresh_body_max if fx and fx.frame and fx.frame.fresh else BODY_SCALE_MAX  # 새로: 거인은 몸만큼
	return (fx.size_scale if fx else 1.0) * clampf(_body(e) / REF_BODY, BODY_SCALE_MIN, top)


## 단계 넘김 (BossPhases): 옛 붉은 인장(boss_phase_seal.png)이 떨어지던 자리에 그 우두머리 제 붓 그림 — 바닥 터짐을 몸 둘레에
## (사용자 12-14 '빨간 인장 덩어리': 빨강은 예고 전용, 붓 그림만). 그릴 그림이 없으면 false (부르는 쪽이 옛 인장).
static func phase_burst(e: Enemy) -> bool:
	var fx := _fx_of(e)
	var v := BossBrush.adopt(framed(BossElementFx.swap_any(fx, phase_vfx(fx)), fx), fx)
	if v == null:
		return false
	var p := {"strip": false, "pos": e.global_position, "dir": Vector2.RIGHT, "fit": _body(e) * PHASE_K}
	play(v, p, _scale(e, fx), fx.art_under_bodies or fx.slam_under_bodies, fx.boost())
	return true


## 단계 넘김 고리의 칠해진 반지름 = 몸 반지름 × 이 배율 (옛 인장 지름 180px 둘레, 몸 밖으로 번지게).
const PHASE_K := 2.6


## 단계 넘김 그림 고르기 (순수, 시험용): 벌의 phase → 영웅급 벌의 phase → 영웅급 충격파·내려찍기 → 뛰어내려 찍기 → 벌 충격파·내려찍기.
static func phase_vfx(fx: EnemyFxSet) -> SkillVfxData:
	if fx == null:
		return null
	if fx.phase:
		return fx.phase
	if fx.grade == EnemyFxSet.Grade.HERO and fx.hero and fx.hero.phase:
		return fx.hero.phase
	for k in [K.SHOCKWAVE, K.SLAM]:
		var h := fx.hero_slot(EnemyFxSet.Slot.IMPACT, k)
		if h:
			return h
	if fx.landing:
		return fx.landing
	for k in [K.SHOCKWAVE, K.SLAM]:
		var v := fx.get_slot(EnemyFxSet.Slot.IMPACT, k)
		if v:
			return v
	return null


## 우두머리 표시(BossMark)가 터질 때 (BossMarkData.top_vfx): 몸 위 층에, 원은 표시 반지름에 맞춰.
## source = 표시를 깐 우두머리 (그 벌의 맞는 순간 세기·영웅급 표시 그림).
static func mark(m: BossMarkData, pos: Vector2, dir: Vector2, source: Enemy = null, band_len: float = 0.0) -> void:
	if m == null or BossHitFx.marked(m, pos, dir, band_len, source if is_instance_valid(source) else null) or LaneBrush.land(source if is_instance_valid(source) else null, m, pos, dir, band_len):
		return
	var fx := _fx_of(source) if is_instance_valid(source) else null
	if m.shape == BossMarkData.Shape.BAND and BandMarkFx.fill(m, fx, source, pos, dir, band_len):  # 띠는 늘 띠를 채운다 (12-23)
		return
	var v := BossBrush.adopt(framed(BossElementFx.swap_any(fx, fx.swapped(fx.mark_vfx(m.top_vfx, m.hero_top_vfx))), fx), fx) if fx else m.top_vfx  # 영웅급이면 표시의 hero_top_vfx → 벌의 hero_mark
	if v == null or BossHitFx.instead(fx, fx.mark_vfx(m.top_vfx, m.hero_top_vfx) if fx else null, pos, m.radius):
		return
	var fit := m.radius if m.shape == BossMarkData.Shape.CIRCLE else 0.0
	play(v, {"strip": false, "pos": pos, "dir": dir, "fit": fit}, 1.0, m.top_floor, fx.boost() if fx else 1.0)


## 대장 틀(EnemyFxSet.frame)에 맞춘 사본 — 이번 난이도 등급 (보통 3단계 급, 어려움·지옥 4단계 급). 틀 없으면 그대로.
## t ≥ 0이면 그 등급 (필살 4단계 급). fr = 쓸 틀 (비면 벌 틀 — 정예·중장 등급 틀은 frame_of로 받아 넘긴다).
static func framed(v: SkillVfxData, fx: EnemyFxSet, t: int = -1, fr: BossFxFrame = null) -> SkillVfxData:
	if fr == null and fx:
		fr = fx.frame
	if v == null or fx == null or fr == null:
		return v
	return fr.staged_for(v, t if t >= 0 else fr.tier(), fx)


## 필살인가 (12-16): 필살 칸(move_rank PILSAL)이거나 우두머리 큰 박자 사슬 안의 공격.
static func is_pilsal(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null:
		return false
	if d.move_rank == EnemyAttackData.MoveRank.PILSAL:
		return true
	var b := BossBigBeat.of(e)
	return b != null and b.in_chain(d)


## 이 적의 틀: 벌에 걸린 틀(대장) → 등급 틀(정예·중장) → 없음 (졸병, 틀 없는 대장은 예전 그대로). BossFxFrame.of였던 것 (12-18 순환 끊기).
static func frame_of(d: EnemyData, fx: EnemyFxSet) -> BossFxFrame:
	if fx and fx.frame:
		return fx.frame
	return BossFxFrame.tier_frame(TierLookData.tier(d))
