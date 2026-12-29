class_name BorrowedMoveLook
extends RefCounted
## 무대 원소를 빌리는 정예·중장의 기술 그림 색과 시간: BossElementFx에서 뗌 (30). 제 원소를 가진 대장은 그대로.

## 정예·중장 공용 기술 그림(MoveVfxTable) 색 띠 (12-22): 무대 원소를 빌리는 벌(제 원소 없음)이고 원소에 move_ramp가 있으면 그것,
## 아니면 군대 색(EnemyFxSet.move_ramp) 그대로.
static func move_ramp(fx: EnemyFxSet) -> VfxRamp:
	if fx == null:
		return null
	var el := _borrowed(fx)
	return el.move_ramp if el and el.move_ramp else fx.move_ramp


## 기술 그림 시간 배율 (빌린 무대 원소의 move_time, 서랍 번호마다, 없으면 1).
static func move_time_k(fx: EnemyFxSet, tag: StringName) -> float:
	var el := _borrowed(fx) if fx else null
	return el.move_time_k(tag) if el else 1.0


static func _borrowed(fx: EnemyFxSet) -> BossElementSet:
	return fx.element_set() if fx.element == null and BossElementFx.on(fx) else null


static var tints := {}  # 그림 → 띠 → 물들인 사본


## 그림을 띠로 물들인 사본 (한 번 만들어 둠). 그림·띠 자체를 열쇠로 (붙잡아 두니 id가 다시 쓰일 일 없음).
static func tint(v: SkillVfxData, ramp: VfxRamp) -> SkillVfxData:
	if v == null or ramp == null:
		return v
	var by_ramp: Dictionary = tints.get_or_add(v, {})
	var kept: SkillVfxData = by_ramp.get(ramp)
	if kept == null:
		kept = v.duplicate() as SkillVfxData
		kept.ramp = ramp
		by_ramp[ramp] = kept
	return kept


## 서랍 번호가 물들이지 않은 나머지 군대 그림 (찌르기·돌진 끝 터짐, 번호 없는 기술의 치는 그림): 빌린 원소가 tint_rest면 원소 띠.
## 예고 꾸밈·기술 제 그림(own)·원소가 갈아 끼운 그림(out ≠ v)·이미 물든 그림은 그대로 (12-27 메인 '끝 터짐에도 원소 띠').
static func rest(fx: EnemyFxSet, d: EnemyAttackData, slot: EnemyFxSet.Slot, v: SkillVfxData, out: SkillVfxData) -> SkillVfxData:
	if out == null or out != v or out.ramp != null or slot == EnemyFxSet.Slot.WINDUP or fx == null or d == null:
		return out
	if (d.strike_vfx if slot == EnemyFxSet.Slot.STRIKE else d.impact_vfx) != null:
		return out
	var el := _borrowed(fx)
	return tint(out, el.move_ramp) if el and el.tint_rest else out


static var _snug := {}


## 치는 그림을 판정 크기로 묶은 사본 (빌린 원소의 snug): 계획 p에 keep_size를 켜고, 그림·겹은 붓 커지기를 안 쓴다 (KEEP_SIZE).
## 찌르기·돌진 끝 터짐은 판정이 없어 띠 폭에 맞춘다. 판정 없는 다른 그림(총구 등)은 그대로.
static func snug(fx: EnemyFxSet, d: EnemyAttackData, slot: EnemyFxSet.Slot, v: SkillVfxData, p: Dictionary) -> SkillVfxData:
	var el := _borrowed(fx) if fx else null
	if el == null or v == null or p.is_empty():
		return v
	if bool(p.get("strip", false)):  # 띠는 어느 전장이든: 중장의 세기(hit_boost)가 폭까지 키워 몸통이 판정의 1.3배였다 — 겹·빛만 세게 (메인 12-27)
		p["keep_size"] = true
		return v
	if not el.snug:
		return v
	if d.ring_inner > 0.0 and v.donut_out > 0.0:  # 도넛 고리는 donut_fit이 이미 세기까지 셈해 판정 끝에 맞췄다
		return v
	var tip := slot == EnemyFxSet.Slot.IMPACT and d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]
	if tip:
		p["fit"] = d.width * el.tip_k
	elif slot == EnemyFxSet.Slot.IMPACT and EnemyAttackFx.lands_on_self(d) and d.radius > 0.0:
		p["fit"] = d.radius
	if float(p.get("fit", 0.0)) <= 0.0:
		return v
	if v.donut_out > 0.0 and not tip:  # 꽉 찬 원 판정에 고리 그림 (신라 무당): 그림 여백만큼 작아 보이지 않게 고리 바깥이 판정 끝에
		p["fit"] = float(p["fit"]) / v.donut_out
	p["keep_size"] = true
	var k := el.tip_time if tip else 1.0
	var long := el.thrust_long if tip and d.kind == EnemyAttackData.Kind.THRUST else 1.0
	var key := [v, k, long]
	var out: SkillVfxData = _snug.get(key)
	if out == null:
		out = _kept(v, k)
		out.decal_long = long
		if v.stack:
			out.stack = v.stack.duplicate() as VfxStackData
			var ls: Array[SkillVfxData] = []
			for l in v.stack.layers:
				ls.append(_kept(l, k) if l else null)  # 잔향·바닥 먹은 안 늘인다: 오래 남는 것이 맞는 길 밖에 남지 않게 (검토 12-28)
			out.stack.layers = ls
			var z := PackedFloat32Array()
			for x in v.stack.sizes:
				z.append(minf(x, 1.0))
			out.stack.sizes = z
			var dl := PackedFloat32Array()  # 끝 터짐은 잔향·바닥 먹의 시차도 같이 줄인다 (꺼졌다 다시 뜨지 않게)
			for x in v.stack.delays:
				dl.append(x * k)
			out.stack.delays = dl
		_snug[key] = out
	return out


## 끝 터짐과 함께 밖으로 튀는 조각·금 (BossElementSet.tip_hits). snug 뒤에 부른다 (크기 = 그때 정해진 fit).
static func tip_scatter(fx: EnemyFxSet, d: EnemyAttackData, p: Dictionary) -> void:
	var el := _borrowed(fx) if fx else null
	if el == null or not el.snug or p.is_empty() or not d.kind in [EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]:
		return
	for i in el.tip_hits.size():
		StrikeLead.at_hit(BossHitFx.play.bind(el.tip_hits[i], p["pos"], float(p["fit"]) * (el.tip_hit_k[i] if i < el.tip_hit_k.size() else 1.0)))  # 맞는 틀에 (37)


## 띠 폭: 세기만큼 굵게, 판정에 묶은 띠(snug)는 그대로 (겹·빛만).
static func strip_w(p: Dictionary, k: float) -> float:
	return float(p["w"]) * (1.0 if p.get("keep_size", false) else k)


static func _kept(v: SkillVfxData, k: float) -> SkillVfxData:
	var o := _scaled(v, k)
	o.set_meta(BossElementSet.KEEP_SIZE, true)
	o.fit_to_hit = true
	return o


static var _timed := {}


## 무대 원소를 빌리는 정예·중장 기술 그림 시간 (12-22 효과 볼륨): 틀(BossFxFrame)이 세운 본 그림·잔향·바닥 먹의 시간과 시차에
## move_time 배율 (그 공격의 서랍 번호). 크기·판정·예고는 그대로. 1이면 그대로 (한 번 만들어 둠).
static func timed(fx: EnemyFxSet, d: EnemyAttackData, v: SkillVfxData) -> SkillVfxData:
	if v == null or d == null:
		return v
	var k := move_time_k(fx, d.move_tag)
	if k == 1.0:
		return v
	var key := [v, k]
	var out: SkillVfxData = _timed.get(key)
	if out == null:
		out = _scaled(v, k)
		if v.stack:
			out.stack = v.stack.duplicate() as VfxStackData
			var ls: Array[SkillVfxData] = []
			for l in v.stack.layers:
				ls.append(_scaled(l, k) if l else null)
			out.stack.layers = ls
			var dl := PackedFloat32Array()
			for x in v.stack.delays:
				dl.append(x * k)
			out.stack.delays = dl
		_timed[key] = out
	return out


static func _scaled(v: SkillVfxData, k: float) -> SkillVfxData:
	var o := v.duplicate() as SkillVfxData
	for f in ["decal_time", "strip_time", "ground_time"]:
		o.set(f, float(o.get(f)) * k)
	return o
