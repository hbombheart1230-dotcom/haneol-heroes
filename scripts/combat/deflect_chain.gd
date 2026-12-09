class_name DeflectChain
extends RefCounted
## 튕겨내기 처치·사슬 (사용자 12-09 A, ArrowDeflectData 처치·사슬 칸): 되날린 탄이 졸병 쏜 적을 한 방에 쓰러뜨리고,
## 맞힌 자리에서 chain_radius 안의 다른 원거리 적에게 이어 날아간다 (이음마다 ArrowDeflect 하나 = 붓 획 하나). 맞은 적마다 휘청.
## 원거리 = 지금 공격(없으면 기본 공격)이 쏘기(SHOOT). 우두머리는 사슬 대상에서 뺀다 (무력화 게이지 규칙과 엮이지 않게).


static func is_ranged(en: Enemy) -> bool:
	if en == null or en.data == null:
		return false
	var a: EnemyAttackData = en.attack.data if en.attack and en.attack.data else en.data.attack
	return a != null and a.kind == EnemyAttackData.Kind.SHOOT


## 사슬 다음 대상: at에서 radius 안, 살아 있는 원거리 적 (우두머리·이미 맞은 것 빼고) 가운데 가장 가까운 것.
## 없고 melee면 근접 졸병 (정예·중간·세운 것·과녁 아닌 것 빼고) 가운데 가장 가까운 것. 없으면 null.
static func pick_next(list: Array, at: Vector2, radius: float, exclude: Array, melee: bool = false) -> Enemy:
	var best: Enemy = null
	var bd := radius
	var near_melee: Enemy = null
	var md := radius
	for x in list:
		if not is_instance_valid(x):
			continue
		var e := x as Enemy
		if e == null or e.is_queued_for_deletion() or exclude.has(e.get_instance_id()) or EnemyClones.is_decoy(e):  # 분신 가짜엔 안 튐
			continue
		if e.data == null or e.data.is_boss or e.health == null or not e.health.is_alive() or not e.data.auto_target:
			continue
		if e.phase_invuln > 0.0 or SpawnEntry.rising(e) or EnemyLeap.is_hidden(e):  # 못 맞는 적엔 안 튐 (독립 검토)
			continue
		var d := e.global_position.distance_to(at)
		if is_ranged(e):
			if d <= bd:
				bd = d
				best = e
		elif melee and not ArrowDeflect.is_hard(e) and e.data.move_speed > 0.0 and d <= md:
			md = d
			near_melee = e
	return best if best else near_melee


## 이 적에게 줄 피해: 졸병이고 grunt_kill이면 남은 체력 이상, 아니면 그대로.
static func damage_on(en: Enemy, dmg: int, d: ArrowDeflectData) -> int:
	if d.grunt_kill and not ArrowDeflect.is_hard(en) and en.health:
		return maxi(dmg, en.health.current)
	return dmg


## 맞힌 뒤: 졸병인데 (막기·배율로) 아직 살았으면 마저 쓰러뜨림, 살아 있으면 휘청.
static func after_hit(en: Enemy, from: Vector2, d: ArrowDeflectData) -> void:
	if not is_instance_valid(en) or en.health == null:
		return
	if d.grunt_kill and not ArrowDeflect.is_hard(en) and en.health.is_alive() and en.health.killable and en.phase_invuln <= 0.0:
		en.health.kill()  # 막기·배율을 거치지 않음 (damage는 정면 방패 배율로 남았다, 독립 검토); 무적 틈·죽지 않는 가짜는 그대로
	if not en.health.is_alive():
		return
	if ArrowDeflect.is_mid(en) or en.data.is_boss:  # 지휘관·우두머리는 묶지 않는다: 갑옷대로 그림만 움찔, 공격 안 끊김 (12-10 메인)
		if en.reaction:
			en.reaction.jolt(en.global_position - from)
		return
	var elite := ArrowDeflect.is_hard(en)  # 여기선 정예만 남음
	var sec := d.hard_stagger if elite and d.hard_stagger > 0.0 else d.chain_stagger
	if sec > 0.0:
		EnemyHits.parry_stagger(en, sec, 0.0, from, elite)  # 정예는 갑옷 넘어 실제로 묶임 (독립 검토)


## 다음 이음을 띄운다. 반환: 새 획 (이음이 없거나 대상이 없으면 null).
static func hop(prev: ArrowDeflect, hit: Enemy) -> ArrowDeflect:
	if prev.hops_left <= 0 or not prev.is_inside_tree() or prev.get_parent() == null:
		return null
	var ids: Array = prev.hit_ids.duplicate()
	ids.append(hit.get_instance_id())
	var next := pick_next(prev.get_tree().get_nodes_in_group(Enemy.GROUP), hit.global_position, prev.data.chain_radius, ids, prev.data.chain_melee)
	if next == null:
		return null
	var n := ArrowDeflect.new()
	n.data = prev.data
	n.ctx = prev.ctx
	n.shooter_ref = weakref(next)
	n.base_damage = prev.base_damage
	n.damage = ArrowDeflect.damage_for(prev.base_damage, next, prev.data)
	n.hops_left = prev.hops_left - 1
	n.hop_i = prev.hop_i + 1
	n.hit_ids = ids
	n.dir = (next.global_position - hit.global_position).normalized()
	prev.get_parent().add_child(n)
	n.global_position = hit.global_position
	return n
