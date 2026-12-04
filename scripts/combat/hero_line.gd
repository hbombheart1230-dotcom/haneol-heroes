class_name HeroLine
extends RefCounted
## 영웅이 방금 친 줄 기술의 줄 (SkillDef.counter_tags "line": 순신 파도격·광개토 벽력돌파·사임당 발묵 …).
## SkillContext.strip이 그 줄을 그릴 때 적어 둔다 (기술마다 줄을 만드는 법이 달라도 그려지는 줄이 곧 친 줄).
## 노량 그림자 닌자 '물길 따라 던지기'가 읽는다 (MidAnswers). 영웅 노드 메타라 판마다 새로.

const META := &"hero_line"
const TAG := "line"


## 태그가 있는 기술이 a→b 줄을 그렸다.
static func note(who: Variant, d: SkillDef, a: Vector2, b: Vector2) -> void:  # 형 없음: 늦은 람다(광개토 벼락길)가 풀린 영웅을 넘겨도 인자 검사에서 멈추지 않게
	var p := MetaRef.valid(who) as Player
	if p == null or d == null or not (TAG in d.counter_tags) or a.distance_squared_to(b) < 1.0:
		return
	p.set_meta(META, [a, b, EnemyAttack.now_sec()])


## [a, b, 시각] 또는 빈 배열.
static func last(p: Player) -> Array:
	return p.get_meta(META, []) if p and is_instance_valid(p) else []
