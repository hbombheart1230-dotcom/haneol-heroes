class_name BotPull
extends RefCounted
## 대장 이어치기 뒤 타가 내닫기를 읽혀 당겨진 셈 (12-26, BossFrameRead.aim). 읽기만 한다 — 움직임도 난수도 안 바꾼다. [bot] 줄 pull.
## tail = {"대장:공격#원래 예고(1/100초)|cut 또는 full|광폭이면 f": [나온 수, 맞은 수, 피해, 실제 예고 합, 원래 예고 합]}
##   cut = 원래보다 짧아진 뒤 타, full = 그대로인 뒤 타. 사격은 당겨지지 않으므로 뺀다.
## boss = 대장이 준 [맞은 수, 피해], fight = 대장이 살아 있는 동안 받은 모든 [맞은 수, 피해] (졸병·장판까지).

const EARLY := 0.05  ## 예고가 이만큼 넘게 남았으면 앞 타에 맞은 것이다 (초)

const SPEAR := "res://data/enemies/silla_spear.tres"  ## 사키노 (신라 구원 정예)
const WATCH := [&"silla_spear"]  ## 대장이 아니어도 뒤 타를 세는 적

## 재기 갈래 전용: 사키노 3단 찌르기 2·3타의 예고 (초, HH_SPEAR_TELL, 0 = 그대로). 피해·타 수·첫 타는 그대로.
static var SPEAR_S: float = float(OS.get_environment("HH_SPEAR_TELL"))
static var _spear: EnemyData = null  # 붙들고 있어야 게임도 바꾼 것을 쓴다

static var c := {}
static var _cur := {}  # 적 번호 → [예고 번호, 열쇠 또는 "", 맞았나]
static var _old := {}  # 적 번호 → 앞 예고의 것
static var _alive := false


static func reset() -> void:
	c = {"tail": {}, "boss": [0, 0], "fight": [0, 0]}
	_cur = {}
	_old = {}
	_alive = false
	prepare()


## 무대를 차리기 전에 (게임은 판 시작에 정예 자료를 베껴 두고 대장의 광폭 포효 때 그것을 부른다 — 뒤에 고치면 그 사본은 예전 0.45초).
static func prepare() -> void:
	if SPEAR_S > 0.0 and _spear == null:
		_spear = load(SPEAR)
		lengthen(_spear, SPEAR_S)


## 3단 찌르기의 둘째·셋째 타만 sec초로 (이미 더 길면 그대로).
static func lengthen(d: EnemyData, sec: float) -> void:
	for a in d.patterns:
		if a.draw_name == "3단 찌르기":
			var n := a.follow_up
			while n:
				n.windup = maxf(n.windup, sec)
				n = n.follow_up


## 순수: 셈 칸 이름.
static func key(boss: String, att: String, total: float, base: float, frenzy: bool) -> String:
	return "%s:%s#%d|%s|%s" % [boss, att, roundi(base * 100.0), "cut" if total < base - 0.01 else "full", "f" if frenzy else ""]


## 매 틱: 대장이 새 예고를 열었나.
static func watch(list: Array) -> void:
	if c.is_empty():
		reset()
	_alive = false
	for e: Enemy in list:
		if e.data == null or not (e.data.is_boss or e.data.id in WATCH):
			continue
		_alive = _alive or e.data.is_boss
		var a := e.attack
		if a == null or a.data == null or a.state != EnemyAttack.State.WINDUP:
			continue
		var id := e.get_instance_id()
		if _cur.has(id) and int(_cur[id][0]) == a.windup_serial:
			continue
		if _cur.has(id):
			_old[id] = _cur[id]
		var k := ""
		if a._chain_hit and not a.is_shoot():
			var m: Array = a.get_meta(BossFrameRead.PULLED, [-1, 0.0])
			var base: float = m[1] if int(m[0]) == a.windup_serial else a._windup_total  # 광폭·난이도로 짧아진 것은 당김이 아니다
			k = key(String(e.data.id), BotAttr.att_name(a.data), a._windup_total, base, BossFrenzy.on(e))
			var t: Array = (c["tail"] as Dictionary).get_or_add(k, [0, 0, 0, 0.0, 0.0])
			t[0] += 1
			t[3] += snappedf(a._windup_total, 0.001)
			t[4] += snappedf(base, 0.001)
		_cur[id] = [a.windup_serial, k, false]


## 영웅이 맞았다 (BotHitWhy.on_hit).
static func on_hit(src: Variant, cause: String, amount: int) -> void:
	if c.is_empty():
		reset()
	if _alive:
		_add(c["fight"], amount)
	if not is_instance_valid(src) or not src is Enemy or (src as Enemy).data == null:
		return
	if (src as Enemy).data.is_boss:
		_add(c["boss"], amount)
	if not cause in ["attack", "mark"]:
		return
	var a := (src as Enemy).attack
	var id := (src as Enemy).get_instance_id()
	var early := a != null and a.state == EnemyAttack.State.WINDUP and a.windup_left() > EARLY
	var r: Array = (_old if early else _cur).get(id, [])
	if r.is_empty() or String(r[1]) == "":
		return
	var t: Array = c["tail"][r[1]]
	t[1] += 0 if bool(r[2]) else 1
	t[2] += amount
	r[2] = true


static func _add(x: Array, amount: int) -> void:
	x[0] += 1
	x[1] += amount
