class_name HardHit
extends RefCounted
## 단단한 적을 큰 타로 맞힐 때의 묵직함 (HeroData.hard_hit, 비면 아무것도 안 함). 평타 3타(MeleeStrike)·기술 명중(SkillContext.hit)이 부른다.
## 피해·기절은 건드리지 않는다. 판단(is_hard)은 순수 함수라 시험에서 직접 부른다.

static var _last_ms: int = -100000


## 정예·중간 우두머리·우두머리.
static func is_hard(en: Enemy) -> bool:
	return en != null and en.data != null and (en.data.is_elite or en.data.is_boss or en.data.boss_feel != null)


## 이 영웅이 칠 때 중간 우두머리 개별 멈춤 배율 (-1 = 공용 EnemyAIData 값).
static func mid_freeze_of(p: Player) -> float:
	if p == null or not is_instance_valid(p) or p.hero == null or p.hero.hard_hit == null:
		return -1.0
	return p.hero.hard_hit.mid_freeze_scale


## 맞힘 한 번. 반환: 단단한 적이라 처리했는지 (묵직함 자체는 gap 안에 한 번).
static func on_hit(p: Player, en: Enemy, from: Vector2) -> bool:
	var d: HardHitData = p.hero.hard_hit if p and p.hero else null
	if d == null or not is_hard(en) or not is_instance_valid(en):
		return false
	if not fires(GameTime.now_ms(), d.gap):
		return true  # gap 안 거듭 맞힘: 묵직함은 한 번 (밀침·먹 튐·멈춤 모두 — 여러 번 치는 기술이 정예를 계속 밀지 않게)
	if d.push_px > 0.0 and (en.launch == null or not en.launch.active()):  # 큰 기술의 크게 날리기를 덮어 짧게 만들지 않게
		ComboSteps.push_out(en, from, d.push_px, 0.0)
	if d.vfx:
		Feedback.vfx_burst(d.vfx, en.global_position, en.global_position - from, 0)
	if d.sfx != &"" and Feedback.instance:
		Feedback.instance.play(d.sfx, 0.0)
	if d.stop > 0.0 and p.is_inside_tree():
		GameTime.stop(p.get_tree(), d.stop, d.stop_scale, 0.0, false, 0.0, &"hard_hit")
	return true


## gap초가 지났으면 이번에 건다 (시계가 뒤로 가면 = 새 판·시뮬 씨앗, 새로 셈). 순수 계산이라 시험에서 직접 부른다.
static func fires(now: int, gap: float) -> bool:
	if now < _last_ms or now - _last_ms >= int(gap * 1000.0):
		_last_ms = now
		return true
	return false


## 판이 바뀔 때 (시험·시뮬).
static func reset() -> void:
	_last_ms = -100000
