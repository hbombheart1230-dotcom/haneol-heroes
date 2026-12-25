class_name BotTwoBoss
extends RefCounted
## 대장이 둘 이상일 때 (적장 사냥) 봇이 누구를 상대하나 (12-26 넓히기, HH_BOT_TWO=1. 비움 = 예전 그대로).
## 그 전 봇: 늘 목록의 마지막 대장만 봤다 — 다른 대장이 코앞이어도 지나쳐 가고, 다른 대장의 광폭 고리·사슬·바닥은 아예 못 봤다.
## 이제: 1) 나를 붙잡은 대장 2) 광폭 고리가 내 곁까지 온 대장 3) 발밑 바닥을 깐 대장 (모두 봇의 피하기 부품이 대장 하나만 받으므로 급한 쪽을 준다)
##   4) 급한 일이 없으면 칠 대장: 가까운 쪽, 잘하는 사람은 체력이 적게 남은 쪽을 더 쳐 준다. 자주 안 바꾼다 (tb_look초마다, STICK px 넘게 나을 때만).
## 알아채는 시간은 부품들이 저마다 굴린다 (BotRingLeave·BotDebuffOut·BotFloorOut). 대장이 하나면 아무것도 안 바꾼다.
## 값은 모두 [짐작]이고 이김 수에 맞추지 않았다.

const AXES := {
	"tb_look": [0.6, 2.0, -0.5, 0.0, 1.0],   # 누구를 칠지 다시 보는 사이 (초)
	"tb_weak": [0.0, 300.0, 0.5, 0.0, 1.0],  # 체력 한 줄 차이를 거리 몇 px로 치나
}
const STICK := 80.0

static var ON: bool = OS.get_environment("HH_BOT_TWO") == "1"
static var c := {}
static var _aim_id := 0
static var _look := -INF
static var _n := 0
static var _last := 0


static func reset() -> void:
	c = {"two_s": 0.0, "held": 0, "ring": 0, "floor": 0, "aim": 0}
	_aim_id = 0
	_look = -INF
	_n = 0
	_last = 0


static func add_axes(p: Dictionary, who: int) -> void:
	if ON:
		for k: String in AXES:
			p[k] = snappedf(BotPersona.axis_of(who, k, AXES[k]), 0.001)


## 순수: 칠 대장 번호. ds = 거리, hs = 남은 체력 몫, cur = 지금 상대 (-1 없음), weak = 체력 한 줄을 몇 px로.
static func pick(ds: PackedFloat32Array, hs: PackedFloat32Array, cur: int, weak: float) -> int:
	var best := -1
	var low := INF
	for i in ds.size():
		var s := ds[i] + hs[i] * weak - (STICK if i == cur else 0.0)
		if s < low:
			low = s
			best = i
	return best


## 이 틱의 대장 (둘 넘게 살아 있고 켰을 때만 바꾼다). last = 예전 봇의 고름.
static func boss_of(bosses: Array[Enemy], last: Enemy, p: Player, now: float) -> Enemy:
	if not ON or bosses.size() < 2:
		return last
	if c.is_empty():
		reset()
	c["two_s"] += BotDecision.DT
	var at := p.global_position
	var out: Enemy = null
	var why := ""
	if p.has_meta(BotDebuffOut.HELD):
		for b in bosses:
			if out == null and b.has_meta(BotDebuffOut.RUN) and BotDebuffOut.kind_of(b.get_meta(BotDebuffOut.RUN) as Object) != "":
				out = b
				why = "held"
	if out == null:
		var near := INF
		for b in bosses:
			var r := BotRingLeave.ring_r(b)
			var d := b.global_position.distance_to(at)
			if (r > 0.0 or BossFrenzyRoar.roaring(b)) and d < near and d < r + p.body_radius + BotRingLeave.FAR + 60.0:
				near = d
				out = b
				why = "ring"
	if out == null:
		for b in bosses:
			var f := BotFloorOut.field_of(b)
			if out == null and f != null and f.has_method(&"covers") and bool(f.call(&"covers", at)):
				out = b
				why = "floor"
	if out == null:
		out = _target(bosses, at, now)
		why = "aim"
	if out.get_instance_id() != _last:
		_last = out.get_instance_id()
		c[why] += 1
	return out


static func _target(bosses: Array[Enemy], at: Vector2, now: float) -> Enemy:
	var cur := -1
	var ds := PackedFloat32Array()
	var hs := PackedFloat32Array()
	for i in bosses.size():
		var b := bosses[i]
		if b.get_instance_id() == _aim_id:
			cur = i
		ds.append(b.global_position.distance_to(at))
		hs.append(float(b.health.current) / maxf(float(b.health.max), 1.0) if b.health else 1.0)
	if cur >= 0 and now < _look:
		return bosses[cur]
	_n += 1
	_look = now + BotHands.f("tb_look") * BotRng.range_f(&"tb_look", [_n], 0.7, 1.3)
	var i := pick(ds, hs, cur, BotHands.f("tb_weak"))
	_aim_id = bosses[i].get_instance_id()
	return bosses[i]
