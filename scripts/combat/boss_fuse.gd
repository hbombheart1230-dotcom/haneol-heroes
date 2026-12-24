class_name BossFuse
extends RefCounted
## 디버프 FUSE 몸에 붙는 심지 (소다 광폭 29): 불붙은 심지가 두 번 감겨 붙는다. 손발은 그대로 쓰고, 내닫을 때마다 한 겹씩 풀려 두 번이면 떨어지며
## 대장이 비틀거린다. 다 타면 그 자리에서 터져 다친다. 봇·시험이 읽는 곳: left_loops() · burnt().

var d: BossDebuffData
var began := 0.0
var until := 0.0
var loops := 2
var broken := false
var blew := false
var _p: Player
var _view: BossFuseView


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	_p = p
	began = EnemyAttack.now_sec()
	until = began + secs
	loops = maxi(d.fuse_loops, 1)
	PlayerDash.cut(p)  # 붙는 순간 내닫던 것은 세지 않는다
	p.dash.charges = maxi(p.dash.charges, mini(loops, p.dash.max_charges))  # 떨쳐 낼 만큼은 늘 있다
	p.dash_started.connect(_on_dash)
	_view = MetaRef.live(e, BossDebuff.VIEW) as BossFuseView
	if _view:
		_view.stick(self, p)


func _on_dash(_dir: Vector2) -> void:
	if loops <= 0:
		return
	loops -= 1
	if is_instance_valid(_view):
		_view.shake_off(loops)


func left_loops() -> int:
	return loops


## 탄 몫 0~1.
func burnt() -> float:
	return clampf((EnemyAttack.now_sec() - began) / maxf(until - began, 0.01), 0.0, 1.0)


## 끝났으면 true.
func tick(_e: Enemy, p: Player) -> bool:
	if loops <= 0:
		broken = true
		return true
	if EnemyAttack.now_sec() >= until:
		blew = true
		return true
	return p.knock.active()


func clear(e: Enemy, p: Player) -> void:
	if is_instance_valid(_p) and _p.dash_started.is_connected(_on_dash):
		_p.dash_started.disconnect(_on_dash)
	if is_instance_valid(_view):
		_view.let_go(broken, blew)
	# 맞은 뒤 무적으로는 안 막힌다 (지옥의 내려찍기를 맞으면 터짐이 안 아프던 것, 독립 검토 12-24). 내닫는 중·기술 무적은 그대로 지킨다.
	if blew and p and not p.is_dead() and not p.is_dashing() and p.skill_invuln_left() <= 0.0 and not p.knock.invulnerable():
		p._take_hit(maxi(roundi(p.health.max * BossDebuffData.at(d.blast_frac, e.difficulty_mode)), 1), &"fire")
	if broken:
		BossDebuff.broke_free(e, d.break_reel)
