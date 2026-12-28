class_name BossFrenzySkillFx
extends RefCounted
## 광폭 새 기술의 붓 획 (BossFrenzySkillData.line·fan·slam·ring, 사용자 12-23 '간지를 잊지 말라고'): 코드로 긋는 공용 획(ElementStrokeFx)을
## 판정 꼴에 꼭 맞춰 긋는다 — 몸은 원소색, 먹은 가는 테. 그림을 붙이지 않고, 고리 판정이 아니면 고리로 긋지 않는다. 겉모습만.
##   띠: 굵은 획 하나가 몸에서 띠 끝까지 지나가고 곁 획이 가장자리에서 뒤따름 · 원: 비스듬히 나란한 발톱 획 넷이 원을 채움
##   고리: 꼬리처럼 굵은 획 하나가 한 바퀴. 타마다 반대쪽으로 휘둘러 같은 그림이 되풀이되지 않는다.

## 곁 획: 가운데 획에서 떨어진 몫(띠 폭) · 굵기 몫 · 길이 몫 · 늦게 나옴(초).
const SIDE_OFF := 0.36
const SIDE_W := 0.34
const SIDE_LEN := 0.82
const SIDE_DELAY := 0.05
## 원을 채우는 나란한 획: 가운데에서 떨어진 몫(반지름) · 굵기 몫(반지름).
const CLAWS := [-0.2, 0.2, -0.6, 0.6]
const CLAW_W := 0.42
const CLAW_BOW := 0.14  # 발톱처럼 휘는 몫(반지름)
const CLAW_DELAY := 0.04
const CLAW_TURN := 1.05


## 친 순간 (EnemyAttackFx.strike가 맨 먼저 묻는다). 제 획을 그었으면 true — 그 대장의 평소 그림은 그리지 않는다.
static func strike(e: Enemy) -> bool:
	var d := e.attack.data
	if not BossFrenzySkill.is_move(d):
		return false
	if d.debuff and d.debuff.spread_width > 0.0:  # 바닥이 제 모습을 그린다 (WetDeck 물마루 · IceSheet 얼음 송곳)
		Feedback.shake(6.0)
		return true
	if d.debuff and d.debuff.burst:  # 시마즈 화약 연기 (29): 칼 획이 아니라 총구에서 터짐, 연기는 거기서 퍼진다
		if Feedback.instance and Feedback.instance.fx:
			FlowBurstFx.play(Feedback.instance.fx, d.debuff.burst, PowderSmoke.muzzle(e, d.debuff), e.attack.aim_dir, d.debuff.burst_r)
		Feedback.shake(7.0)
		return true
	var data := BossFrenzySkill.data_of(e)
	var s := data.stroke_for(int(d.kind)) if data else null
	var f := Feedback.instance
	var burnt := data != null and data.scar != null and int(d.kind) in [EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CONE]
	var gust := data != null and data.gale != null and int(d.kind) == EnemyAttackData.Kind.CHARGE
	if (s == null and not burnt and not gust) or f == null or f.fx == null:
		return false
	var fr := EnemyAttackFx.frame_of(e.data, e.data.attack_fx)
	var tier := fr.tier(SkillGrowthData.mode) if fr else 0
	if fr:
		Feedback.shake(float(fr.ratio(tier)["shake"]))
	var a := e.attack
	var side := 1.0 if int(d.get_meta(BossFrenzySkill.MARK, 0)) % 2 == 0 else -1.0
	var origin := a.aim_origin if a.aim_origin != Vector2.ZERO else e.global_position
	if data.plough and int(d.kind) == EnemyAttackData.Kind.CHARGE:  # 내닫는 몸이 눈을 갈아엎는다
		var w := SnowWake.lay(e.get_parent(), data.plough)
		if w:
			w.follow(e, a.aim_dir, d.charge_time + 0.05, d.width * 0.5, data.plough_big)
		return true
	if gust:
		GaleThrust.loose(e.get_parent(), data, origin, a.aim_dir, d.length, d.width)
		return true
	if burnt:  # 불칼이 벤 자리
		if int(d.kind) == EnemyAttackData.Kind.CONE:
			FireScar.cone(e.get_parent(), data, e.global_position, a.aim_dir, d.radius, d.angle_degrees, side)
		else:
			FireScar.thrust(e.get_parent(), data, origin, a.aim_dir, d.length, d.width)
		return true
	match int(d.kind):
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST:
			lane(f.fx, data, s, origin, a.aim_dir, d.length, d.width, side, tier)
		EnemyAttackData.Kind.CONE:
			ElementStrokeFx.cone(f.fx, s, e.global_position, a.aim_dir, d.radius, d.angle_degrees, side, tier)
		EnemyAttackData.Kind.SLAM:
			claws(f.fx, data, s, a.target_point, a.aim_dir, d.radius, side, tier)
		_:
			ElementStrokeFx.ring(f.fx, s, e.global_position, -a.aim_dir, d.radius, d.ring_inner, tier)
	return true


## 띠 하나: 굵은 획 + 등급만큼 곁 획. 곁 획도 띠 안에만.
static func lane(parent: Node, k: BossFrenzySkillData, s: ElementStrokeData, origin: Vector2, aim: Vector2, length: float, width: float, side: float, tier: int) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	for i in s.strokes(tier):
		var w := width if i == 0 else width * SIDE_W
		var at := side * (1.0 if i % 2 == 1 else -1.0)
		var fx := full(parent, k, s, origin, aim, length * (1.0 if i == 0 else SIDE_LEN), w, side if i == 0 else at)
		if fx == null:
			return out
		if i > 0:
			fx.global_position += aim.normalized().orthogonal() * width * SIDE_OFF * at
			fx.delay = SIDE_DELAY * i
		out.append(fx)
	if not out.is_empty():
		ElementDustFx.along(parent, s, out[0], tier)
	return out


## 원 하나: 겨눈 쪽에서 비스듬히 나란한 획 넷 (발톱처럼) — 가장자리 획은 현 길이만큼 짧아 원 밖으로 안 나간다.
static func claws(parent: Node, k: BossFrenzySkillData, s: ElementStrokeData, at: Vector2, aim: Vector2, radius: float, side: float, tier: int) -> Array[ElementStrokeFx]:
	var out: Array[ElementStrokeFx] = []
	var dir := (aim.normalized() if aim != Vector2.ZERO else Vector2.DOWN).rotated(CLAW_TURN * side)  # 비스듬히: 큰 몸에 가려지지 않고 양옆으로 나온다
	for i in CLAWS.size():
		var off: float = CLAWS[i] * side
		var half := radius * chord(absf(off) + CLAW_W * 0.25)
		var fx := full(parent, k, s, at + dir.orthogonal() * off * radius - dir * half, dir, half * 2.0, radius * CLAW_W, side)
		if fx == null:
			return out
		fx.twist_amp = radius * CLAW_BOW * side
		fx.delay = CLAW_DELAY * i
		out.append(fx)
	ElementDustFx.along(parent, s, out[0], tier)
	return out


## 칠해진 데가 폭 width를 꽉 채우는 곧은 획 (side = 그림을 뒤집는 쪽).
static func full(parent: Node, k: BossFrenzySkillData, s: ElementStrokeData, from: Vector2, aim: Vector2, length: float, width: float, side: float) -> ElementStrokeFx:
	var w := width * k.band_fill
	var fx := ElementStrokeFx.band(parent, s, from, aim, length, w)
	if fx:
		fx.side = side
		fx.global_position -= aim.normalized().orthogonal() * side * w * k.band_shift
	return fx


## 순수: 반지름 1인 원에서 가운데로부터 off 떨어진 줄의 반 길이.
static func chord(off: float) -> float:
	return sqrt(maxf(1.0 - off * off, 0.0))
