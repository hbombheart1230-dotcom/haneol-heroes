class_name BossCallFx
extends RefCounted
## 부르기·세우기 박자(피해 0, 판정 없음, 졸병이나 방패를 냄)의 그림 (12-22 메인 '판정이 없는데 짙은 효과'): 예전엔 맞는 기술처럼
## 영웅 둘레에 크게 터졌다. 이제 부른 대장 몸 둘레에 작고 짧게 한 장 — 신호로만 보이게. 겉모습만.

const BODY_K := 1.5
const TIME := 0.3

static var _made := {}


static func is_call(d: EnemyAttackData) -> bool:
	return d != null and d.kind == EnemyAttackData.Kind.SLAM and d.spawn_on_strike != null and d.radius <= 0.0 \
			and d.damage <= 0 and d.marks == null and d.strike_vfx != null


## 놓을 자리: 대장 몸 가운데, 몸 반지름 × BODY_K.
static func plan(at: Vector2, aim: Vector2, body: float) -> Dictionary:
	return {"strip": false, "pos": at, "dir": aim, "fit": body * BODY_K, "keep_size": true}


## 한 장만: 조각·튀는 알갱이·뒤따르는 겹·바닥 자국 없음, 몸 크기에 못박음.
static func look(v: SkillVfxData) -> SkillVfxData:
	if v == null:
		return null
	var out: SkillVfxData = _made.get(v)
	if out == null:
		out = v.duplicate() as SkillVfxData
		out.fit_to_hit = true
		out.fit_exact = true
		out.fit_uncapped = true
		out.decal_time = TIME
		out.decal_layers = 1
		out.piece_count = 0
		out.count = 0
		out.ground_time = 0.0
		out.glow = 0.0
		out.stack = null
		_made[v] = out
	return out
