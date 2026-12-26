class_name FoePairWide
extends RefCounted
## 협공의 폭 넓히기 (메인 12-26, FoePairData.ambush_wide·herd_wide): 피해·예고 길이는 그대로, 폭만 난이도의 배율로. 예고 그림도 그 폭으로 뜬다.
## 걷거나 내닫기 한 번으로 나갈 자리가 없으면 그 협공은 원래 폭이다 — 떠 있는 다른 예고까지 함께 본다.

const WALK := 0.75  # 치면서 걷는 빠르기의 몫
const REACT := 0.35  # 예고를 보고 움직이기까지 (초)
const CLEAR := 10.0  # 도형에서 떨어질 여유 (px)

var pairs: FoePairs
## 셈: wide 넓힘 · tight 나갈 자리가 없어 원래 폭 · trap 넓힌 예고가 뜬 뒤 보니 나갈 자리 없음 · hit 넓힌 공격이 맞힘.
var counts := {"wide": 0, "tight": 0, "trap": 0, "hit": 0}
var _now := false  # 지금 고른 협공 공격이 넓힌 것
var _kept := false  # 넓히려다 원래 폭으로 둔 것


func _init(p: FoePairs) -> void:
	pairs = p


## e가 칠 협공 공격: 넓힌 것, 나갈 자리가 없으면 원래 폭.
func pick(src: EnemyAttackData, e: Enemy, hero: Node2D, wides: PackedFloat32Array) -> EnemyAttackData:
	_now = false
	_kept = false
	var k := wides[clampi(e.difficulty_mode, 0, wides.size() - 1)] if not wides.is_empty() else 1.0
	var p := hero as Player
	if k <= 1.0 or p == null:
		return pairs._sized(src, e)
	var d := pairs._sized(src, e, k)
	var a := EnemyAttack.new(d)
	LandingRead._nail(a, e.global_position, p.global_position)
	_now = leaves(p, [[a, TellShowData.get_default().windup_for(d, e.attack.tell_level), REACT]] + _tells())
	_kept = not _now
	return d if _now else pairs._sized(src, e)


## 협공 예고가 막 떴다: 세고, 넓힌 것은 진짜 도형으로 다시 본다 (다시 보기는 시뮬에서만).
func shown(p: Player) -> void:
	counts.wide += int(_now)
	counts.tight += int(_kept)
	_kept = false
	if _now and p and GameTime.clock.is_valid():
		counts.trap += int(not leaves(p, _tells()))


func struck(e: Enemy) -> void:
	counts.hit += int(_now and e.attack.last_hit and e.attack.data.has_meta(FoePairs.MINE))
	_now = false


## 영웅이 이 예고들을 걷거나 내닫기 한 번으로 다 피할 수 있나. 묶여 있으면 아님.
func leaves(p: Player, tells: Array) -> bool:
	if p.cc_guard.rooted() or p.cc_guard.pulling() or p.hinder.walk_blocked():
		return false
	var dash := PlayerDash.reach_now(p) if p.dash == null or p.dash.charges > 0 else 0.0
	return FoePairRoom.can_leave(pairs.sp, p.global_position, p.move_speed * WALK * PlayerMove.slow_factor(p), tells, CLEAR, dash)


func _tells() -> Array:
	var out: Array = []
	for c in pairs.sp.get_children():
		var o := c as Enemy
		if o and FoePairs._alive(o) and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
			out.append([o.attack, CommanderSpacing.strike_in(o.attack), 0.0])
	return out
