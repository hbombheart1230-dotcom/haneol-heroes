class_name StrikeSnap
extends RefCounted
## 맞는 틀의 그림 시계 둘 (36, StrikeLeadData.snaps·linger). 판정·예고는 그대로, 놓인 그림의 나이만 만진다.
##   한 번에 터지기 (draw): 큰 내려찍기(갈다합 도끼)는 미리 긋지 않고 맞는 틀에 제 크기·제 진하기로 다 떠 있다 — 숨은 SlamBeat, 벌어짐은 ArtMotionData.
##   더 머물기 (rest): 마르기 시작을 그만큼 늦춘다. 미리 그은 그림이 맞은 뒤 일찍 부서지지 않게 (오시와케 징 둘째 물결).


## 치는 그림 (EnemyAttackFx.strike).
static func draw(e: Enemy, d: EnemyAttackData) -> void:
	if not StrikeLeadData.snaps(e, d):
		EnemyAttackFx.draw(e, d)
		return
	var had := {}
	for l in StrikeLead.layers():
		had[l] = l._items.size()
	EnemyAttackFx.draw(e, d)
	for l in StrikeLead.layers():
		for i in range(mini(int(had.get(l, 0)), l._items.size()), l._items.size()):
			full(l._items[i], StrikeLeadData.linger_of(e, d))
	_ground(e, d)


## 땅이 받는다: 그림과 같은 재료(눈·얼음)의 조각이 튀고 화면이 한 번 눌린다. 바닥 흙 터짐(SlamBeat)은 흰 갈라짐을 덮어서 안 쓴다.
static func _ground(e: Enemy, d: EnemyAttackData) -> void:
	var g := GroundHitFx.shared()
	if g == null or d.follow_up != null:
		return
	g.hit(StrikeLeadData.data().snap_floor, e.attack.target_point, minf(d.radius, 170.0), true, null, FxWeightData.data().width(2) if SkillGrowthData.mode > 0 else 1.0)
	Feedback.shake_to(SlamBeat.SHAKE[clampi(SlamBeat.rank(e), 0, 2)])


## 나타나는 동안을 건너뛰고 맞는 틀부터 온전히. 맞은 뒤에 머무는 시간은 그대로 + rest초.
static func full(it: Dictionary, rest: float) -> void:
	var skip := maxf((it["data"] as SkillVfxData).decal_fade_in, 0.0)
	it["t"] = skip
	it["early"] = skip
	it["rest"] = rest
	it["life"] = float(it["life"]) + skip + rest


## 미리 그은 획을 넘긴 바로 뒤 (StrikeLead): 이 기술의 그림 겹(시차로 뒤따른 겹까지)이 secs초 더 머문 뒤에 마른다.
static func rest(e: Enemy, d: EnemyAttackData) -> void:
	var secs := StrikeLeadData.linger_of(e, d)
	if secs <= 0.0 or d.impact_vfx == null:
		return
	for l in StrikeLead.layers():
		for it: Dictionary in l._items:
			if (it["data"] as SkillVfxData).decal != d.impact_vfx.decal or it.has("rest"):
				continue
			if not it.has("early"):
				if float(it["t"]) > StrikeLead.LEAD + 0.02:
					continue
				it["early"] = it["t"]  # 시차로 늦게 놓인 겹도 맞은 때부터 센다
				it["life"] = float(it["life"]) + float(it["t"])
			it["rest"] = secs
			it["life"] = float(it["life"]) + secs
