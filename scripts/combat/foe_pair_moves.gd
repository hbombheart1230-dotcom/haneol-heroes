class_name FoePairMoves
extends RefCounted
## 협공 공격을 그 적의 사본으로 만들고, 친 뒤 제 공격으로 되돌린다 (FoePairs). 친 뒤 회복 중이거나 돌진 몸이 아직 달리면 끝날 때까지 미룬다:
## 자료가 먼저 바뀌면 달리던 몸은 충돌만 꺼진 채 영웅을 지나가고 (ChargeRun), 찌른 몸은 다른 공격의 끝 동작으로 바뀐다 (EnemySprite).
## 회복이 끝날 때 적이 스스로 다음 공격을 고르면 되돌릴 것이 없다.

## 미룬 것을 이만큼 (초) 지켜본다: 그사이 다른 바꿔 끼우기가 협공 공격을 다시 돌려놓아도 혼자 나가지 않게.
const KEEP := 3.0

var _wait: Array[Array] = []  # [적 id, 되돌릴 공격, 협공 공격, 남은 초]
var _made := {}


## 협공 공격을 그 적의 피해 배율로 (난이도·사냥 칸: StatBands가 그 적의 공격에 적어 둔 배율 — 다른 공격과 같은 길).
func sized(src: EnemyAttackData, e: Enemy) -> EnemyAttackData:
	var own: EnemyAttackData = e.attack.patterns[0] if not e.attack.patterns.is_empty() else e.attack.data
	var k := float(own.get_meta(StatBands.BAND, 1.0)) if own else 1.0
	# 지옥: 열두 대장의 이 동작은 내려치기·돌기라 곧은 찌르기로 안 읽힌다 → 대장의 찌르기 띠만 바닥에 보인다 (본편·사냥 모두)
	var shown := src.kind == EnemyAttackData.Kind.THRUST and e.data.is_boss and TellShowData.get_default().no_floor(e.attack.tell_level)
	var key := [src, k, shown]
	if not _made.has(key):
		var c := src.duplicate() as EnemyAttackData
		c.damage = roundi(src.damage * k)
		c.floor_shown = src.floor_shown or shown
		c.set_meta(FoePairs.MINE, true)
		_made[key] = c
	return _made[key]


## e를 was로. was가 없거나 이미 다른 공격이면 그대로.
func give(e: Enemy, was: EnemyAttackData) -> void:
	var a := e.attack
	if was == null or a == null or a.state == EnemyAttack.State.WINDUP:
		return
	if a.state == EnemyAttack.State.RECOVER and a.data.has_meta(FoePairs.MINE):
		_wait.append([e.get_instance_id(), was, a.data, KEEP])
	elif a.data.has_meta(FoePairs.MINE):
		AttackSwap.restore(a, was)


func tick(delta: float) -> void:
	for i in range(_wait.size() - 1, -1, -1):
		var w := _wait[i]
		w[3] -= delta
		var e := instance_from_id(w[0]) as Enemy
		if e == null or not FoePairs._alive(e) or e.attack == null:
			_wait.remove_at(i)
			continue
		var a := e.attack
		if a.data == w[2]:
			if a.state == EnemyAttack.State.READY:
				AttackSwap.restore(a, w[1])
				_wait.remove_at(i)
		elif w[3] <= 0.0:
			_wait.remove_at(i)
