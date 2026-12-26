class_name HitRecordDash
extends RefCounted
## 맞은 기록의 내닫기 줄 (18.3 후보, 메인 12-07 — 난이도 세션이 사용자 기록과 봇을 같은 지표로 비교): 영웅이 내닫기를
## 쓸 때마다 한 줄 — 쓴 시각·영웅·남은 내닫기 수(쓰기 전/후)·가장 가까운 적 거리·가장 가까운 예고 중인 적의 예고까지
## 남은 초와 그 적의 급. 맞음 줄과 같은 파일·같은 칸(HitRecord.COLUMNS), 'row' 칸으로 가른다. 읽기만 한다 (게임 동작 같음).


## 급: 졸병 grunt · 정예 elite · 우두머리 boss.
static func rank_of(e: Enemy) -> String:
	if e == null or e.data == null:
		return "-"
	return "boss" if e.data.is_boss else ("elite" if e.data.is_elite else "grunt")


## 순수: 내닫는 쪽 dir과 적까지 to 사이 각도 (0~180도, 적과 겹쳤거나 방향이 없으면 빈칸).
static func angle(dir: Vector2, to: Vector2) -> Variant:
	return "" if dir.length_squared() < 0.0001 or to.length_squared() < 1.0 else roundi(rad_to_deg(absf(dir.angle_to(to))))


## 내닫기 한 번. p.dash_started 때 부른다 (그때는 이미 한 칸을 썼다: 쓰기 전 = 지금 + 1).
static func row(p: Player, now: float, wave: String, level: int, list: Array) -> Dictionary:
	var pp := p.global_position
	var near_d := INF
	var near_to := Vector2.ZERO
	var tell_d := INF
	var tell: Enemy = null
	var near := 0
	var tells := 0
	for o in list:
		var en := o as Enemy
		if en == null or not is_instance_valid(en) or en.data == null:
			continue
		var d := en.global_position.distance_to(pp)
		if d < near_d:
			near_d = d
			near_to = en.global_position - pp
		if d <= HitRecord.NEAR_R:
			near += 1
		if en.attack and en.attack.state == EnemyAttack.State.WINDUP:
			if d <= HitRecord.TELL_R:
				tells += 1
			if d < tell_d:
				tell_d = d
				tell = en
	var after: int = p.dash.charges if p.dash else 0
	var cap: int = p.dash.max_charges if p.dash else 0
	var h := {"row": "dash", "t": now, "wave": wave, "lv": level, "hero": String(p.hero.id) if p.hero else "-",
		"ch_before": after + 1, "ch": after, "ch_max": cap,
		"dist": roundi(near_d) if near_d < INF else "", "near": near, "tells": tells,
		"tell_s": "", "tell_rank": "-", "tell_dist": "", "enemy": "-", "kind": "-", "insides": HitRecordInside.cell(p, list),
		"ang": angle(p.get_dash_direction(), near_to), "x": roundi(pp.x), "y": roundi(pp.y)}
	if tell:
		h["tell_s"] = maxf(tell.attack.windup_left(), 0.0)
		h["tell_rank"] = rank_of(tell)
		h["tell_dist"] = roundi(tell_d)
		h["enemy"] = String(tell.data.id)
		h["kind"] = String(EnemyAttackData.Kind.find_key(tell.attack.data.kind)).to_lower() if tell.attack.data else "-"
	return h
