class_name PilsalTargetRules
extends RefCounted
## 필살 답 물체에 붙는 규칙 (12-17 소다 화약통): 난이도별 타 수 (지옥 두 번), 어려움부터 둘레에 번지는 불, 깨질 때 터짐 그림.
## BossPilsalAnswer.start가 답 물체를 세운 뒤 attach, 우두머리 틀마다 tick (영웅 불 피해). 규칙이 없는 답이면 아무것도 안 한다.

const HITS := &"pilsal_rule_hits"  # 남은 타 수 (답 물체 meta)
const HITS_MAX := &"pilsal_rule_hits_max"  # 처음 타 수 (남은 타 점 그림)
const LAST := &"pilsal_rule_last"  # 마지막으로 센 타 시각 (near_px 답)
const BREATH := 1.1  # 이만큼(초) 안 맞으면 숨을 돌림 (가장 느린 광개토 평타 0.58초의 두 배쯤)
const FIRE := &"pilsal_rule_fire"  # 불 시작 시각 (답 물체 meta)
const NEXT_BURN := &"pilsal_rule_next_burn"  # 영웅 다음 불 피해 시각 (우두머리 meta)


static func attach(w: Enemy, d: PilsalAnswerData, level: int) -> void:
	if d.target_z > 0:  # 우두머리·먹 연기 위에 (Codex v2 '통이 보스·연기에 묻힘')
		w.z_as_relative = false
		w.z_index = d.target_z
	var p := MetaRef.valid(w.target) as Player
	var hits := hits_for(d, level, p.hero.id if p and p.hero else &"")
	if hits > 1:  # 한 타로는 안 깨지게 체력을 넉넉히, 타 수로 센다
		w.health.max = 1000000
		w.health.current = w.health.max
		w.set_meta(HITS, hits)
		w.set_meta(HITS_MAX, hits)
		w.health.damaged.connect(_on_hit.bind(weakref(w), d.near_px))
	if level >= d.fire_from_level:
		w.set_meta(FIRE, EnemyAttack.now_sec())
		PilsalFireRing.make(w, d)
	if d.blast_art:
		w.health.died.connect(_on_died.bind(weakref(w), d))


## 순수 (시험): 난이도 단계의 타 수 (0 = 체력대로).
static func hits_for(d: PilsalAnswerData, level: int, hero: StringName = &"") -> int:
	if d.hits_by_hero.has(hero):
		return d.hits_by_hero[hero]
	if d.hits_by_level.is_empty():
		return 0
	return d.hits_by_level[clampi(level, 0, d.hits_by_level.size() - 1)]


## 순수 (시험): 불이 붙은 뒤 t초의 불 반지름.
static func fire_radius(d: PilsalAnswerData, t: float) -> float:
	return d.fire_px * clampf(t / maxf(d.fire_grow, 0.01), 0.0, 1.0)


## 순수: 영웅이 답 물체 곁인가 (near_px 0 = 어디서든).
static func close_enough(dist: float, near_px: float) -> bool:
	return near_px <= 0.0 or dist <= near_px


## 맞을 때마다 한 타: 체력은 그대로 두고 (기다란 막대 대신) 타 수를 센다, 다 차면 깨짐.
static func _on_hit(_entity: Node, _type: int, _amount: int, _inc: int, _mult: float, _applied: int, ref: WeakRef, near_px: float = 0.0) -> void:
	var w := ref.get_ref() as Enemy
	if w == null or not is_instance_valid(w) or w.health.is_dead():
		return
	var p := MetaRef.valid(w.target) as Player
	if not close_enough(p.global_position.distance_to(w.global_position) if p else INF, near_px):  # 멀리서 맞은 것은 안 셈
		w.health.current = w.health.max
		for c in w.get_children():
			if c is PilsalHornView:
				(c as PilsalHornView).too_far()
		return
	var now := EnemyAttack.now_sec()
	if near_px > 0.0 and now - float(w.get_meta(LAST, now)) > BREATH:  # 두고 갔다 오면 숨을 돌려 처음부터 (떠돌며 치는 손에 저절로 안 풀리게, 12-22 재니 광개토 7%)
		w.set_meta(HITS, int(w.get_meta(HITS_MAX, 1)))
	w.set_meta(LAST, now)
	var n := int(w.get_meta(HITS, 1)) - 1
	w.set_meta(HITS, n)
	if n <= 0:
		w.health.current = 0  # kill()을 부르지 않는다: 이 신호 뒤에 Health._damage가 스스로 died를 낸다 (부르면 두 번 쓰러짐, 백만 체력도 피해 숫자로 뜸)
	else:
		w.health.current = w.health.max  # 남은 타가 있으면 체력으로는 안 깨진다


static func _on_died(_entity: Node, ref: WeakRef, d: PilsalAnswerData) -> void:
	var w := ref.get_ref() as Enemy
	if w and is_instance_valid(w) and w.get_parent() and d.finish_art == null:  # 마무리 장면이 있으면 터짐은 우두머리에게서 한 번만
		PilsalKegBlast.play(w.get_parent(), w.global_position, d)


## 우두머리 틀마다 (BossPilsalAnswer.tick): 불 안의 영웅은 fire_tick초마다 fire_damage.
static func tick(e: Enemy, d: PilsalAnswerData, targets: Array) -> void:
	var p := MetaRef.valid(e.target) as Player
	if d == null or p == null or p.is_dead():
		return
	var now := EnemyAttack.now_sec()
	if now < float(e.get_meta(NEXT_BURN, 0.0)):
		return
	for w: Variant in targets:
		if not is_instance_valid(w) or (w as Enemy).health.is_dead() or not (w as Enemy).has_meta(FIRE):
			continue
		var we := w as Enemy
		var r := fire_radius(d, now - float(we.get_meta(FIRE)))
		if r > 0.0 and p.global_position.distance_to(we.global_position) < r:
			p._take_hit(d.fire_damage, &"pilsal_fire")
			e.set_meta(NEXT_BURN, now + d.fire_tick)
			return
