class_name HeroThreat
extends RefCounted
## 영웅 큰 기술 자리 다리 (메인 12-10, 19.2 적장 머리): 큰 기술(counter_tags "big")을 쓰는 순간 기술 자리·남은 시간을 영웅에 적는다.
## 적장은 매 틀 자리를 훑지 않고 이 기록(시각·중심·반지름·끝 시각) 하나만 본다 (HeroCues처럼 시각 기록, CPU 가볍게).
## 자리 크기는 기술 자료의 이름 있는 값에서 (radius·range·length…), 없으면 기본값. 판정이 아니라 '적이 보는 크기'.

const AREA := &"hero_threat_area"
const RADIUS_KEYS: Array[StringName] = [&"radius", &"range", &"length", &"reach_px"]
const TIME_KEYS: Array[StringName] = [&"duration", &"linger", &"cut_time"]
const DEFAULT_RADIUS := 220.0
const DEFAULT_TIME := 0.6


## SkillFlow.cast (HeroCues.note_cast 옆): 영웅 본인의 큰 기술만.
static func note(who: Variant, d: SkillDef) -> void:
	var p := MetaRef.valid(who) as Player
	if p == null or d == null or not ("big" in d.counter_tags) or p.has_meta(&"ally_hero"):
		return
	var now := EnemyAttack.now_sec()
	p.set_meta(AREA, [now, p.global_position, radius_of(d), now + time_of(d)])


## [쓴 시각, 중심, 반지름, 끝 시각] 또는 빈 배열.
static func area(p: Player) -> Array:
	return p.get_meta(AREA, []) if p and is_instance_valid(p) else []


## 순수: 기술 자료에서 자리 반지름.
static func radius_of(d: Resource) -> float:
	for k in RADIUS_KEYS:
		var v: Variant = d.get(k)
		if v is float and v > 0.0:
			return v
	return DEFAULT_RADIUS


## 순수: 기술 자료에서 자리 남는 시간 (Vector2 값이면 긴 쪽).
static func time_of(d: Resource) -> float:
	for k in TIME_KEYS:
		var v: Variant = d.get(k)
		if v is float and v > 0.0:
			return v
		if v is Vector2 and (v as Vector2).y > 0.0:
			return (v as Vector2).y
	return DEFAULT_TIME
