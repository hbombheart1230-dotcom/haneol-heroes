class_name PilsalHindrance
extends RefCounted
## 필살 원소 길막기의 순수 박자·방향 (PilsalHindranceData). 노드·시간 없이 시험한다. 몸에 거는 것은 PilsalHindranceRun.

enum Phase { NONE, TELL, GUST, LULL }


## 답 창 열림에서 t초 뒤의 박자.
static func phase(d: PilsalHindranceData, t: float) -> Phase:
	if d == null or t < d.tell_at:
		return Phase.NONE
	if gust_index(d, t) >= 0:
		return Phase.GUST
	if t >= d.last_end():
		return Phase.NONE
	return Phase.TELL if t < first_gust(d) or _re_telling(d, t) else Phase.LULL


## t초에 부는 돌풍 번호 (없으면 -1).
static func gust_index(d: PilsalHindranceData, t: float) -> int:
	for i in d.gust_count():
		if t >= d.gust_at[i] and t < d.gust_at[i] + d.gust_len[i]:
			return i
	return -1


static func first_gust(d: PilsalHindranceData) -> float:
	var t := INF
	for i in d.gust_count():
		t = minf(t, d.gust_at[i])
	return t


static func _re_telling(d: PilsalHindranceData, t: float) -> bool:
	for i in d.gust_count():
		if t >= d.gust_at[i] - d.re_tell and t < d.gust_at[i]:
			return true
	return false


## 바람 쪽 (단위 벡터): 지키는 자리(사슬) → 영웅. 영웅이 사슬 쪽으로 오지 못하게 민다 (12-22: 우두머리 → 영웅으로 불면 사슬로 밀어 답을 도움).
## 고른 난이도 mode ≥ follow_level이고 이번 창에 내닫았으면 내닫는 쪽을 거스르는 쪽으로 최대 follow_deg 돈다.
static func wind_dir(d: PilsalHindranceData, guard: Vector2, hero: Vector2, dash_dir: Vector2, mode: int) -> Vector2:
	var base := (hero - guard).normalized() if hero.distance_squared_to(guard) > 1.0 else Vector2.DOWN
	if mode < d.follow_level or dash_dir.length_squared() < 0.0001:
		return base
	var want := -dash_dir.normalized()
	var turn := clampf(base.angle_to(want), -deg_to_rad(d.follow_deg), deg_to_rad(d.follow_deg))
	return base.rotated(turn)


## 설계 공통 규칙 (시험): 맥 ≤ 0.9초, 사이 틈 ≥ 0.5초, 마지막 틈(마지막 돌풍 끝 ~ 창 끝) ≥ 1.0초, 창 끝 0.3초 전엔 걷힘.
static func fair(d: PilsalHindranceData, window: float) -> bool:
	var n := d.gust_count()
	if n == 0:
		return true
	for i in n:
		if d.gust_len[i] > 0.9 + 0.0001:
			return false
		if i > 0 and d.gust_at[i] - (d.gust_at[i - 1] + d.gust_len[i - 1]) < 0.5 - 0.0001:
			return false
	return window - d.last_end() >= 1.0 - 0.0001 and d.last_end() <= window - 0.3
