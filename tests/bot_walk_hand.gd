class_name BotWalkHand
extends RefCounted
## 걷는 손 (12-26, astra 봇 검토 2번): 걸어서 피할 때 엄지가 늘 정확하지는 않다. HH_BOT_WALKHAND=1일 때만, 비면 예전 그대로 (주사위도 안 굴린다).
## 예전: 스물네 방향을 진짜 판정으로 훑어 매 틱 다시 골라, 방향 오차도 고쳐 잡는 데 드는 시간도 없었다.
## 켜면 한 번 본 뒤 고른 방향을 hold초 그대로 쥔다. 그사이 예고가 돌거나 벗어났어도 모른다. 볼 때마다
##  - 끝까지의 거리를 틀리게 본다: 제 자리를 (진짜 거리 × edge)만큼 어긋나게 짐작하고 거기서 나갈 길을 고른다 (다 왔다고 잘못 서기도 한다),
## 끝을 이미 벗어났으면 틀리지 않는다 (밖에서 끝까지의 거리는 재지 않음): 나왔는데 아직 안이라고 믿는 일은 없다.
##  - 엄지가 dir도만큼 빗나간다 (표준편차).
## 값의 근거 (원문을 열어 봄, player_panel.md 32절):
##  dir  [약함] 화면 조이스틱을 안 보고 민 방향 오차의 가운데값 19도, 촉각 도움이 있으면 11도쯤 (그림 5에서 읽음, 12명, Shirane 2025) → 표준편차 28·16도. 폰은 가로·두 손.
##  edge [약함] 떨어진 두 자리를 견주는 오차: 똑바로 보면 거리의 1.7%, 눈 가장자리 5도 10%·10도 18% (Astle 2013). 게임 바닥의 끝을 짐작한 연구는 없음.
##  hold [짐작] 메인이 준 0.1~0.2초. 따라가기 연구의 고쳐 잡기는 1초에 두세 번(0.33~0.5초)이라 이 값은 사람보다 너그럽다 (Susilaradeya 2019).
## 걷기만 바꾼다. 내닫기 방향(aim_err)·걸을지 정하는 시간 짐작(walk_err)·바닥·그림자·고리에서 걷는 다른 부품은 그대로.

const AXES := {
	"wh_hold": [0.10, 0.20, -0.5, 0.0, 1.0],
	"wh_dir": [12.0, 28.0, -0.5, 0.0, 1.0],
	"wh_edge": [0.02, 0.18, -0.5, 0.0, 1.5],
}
const DIR_MAX := 75.0  ## 빗나감의 끝 (도): 위 그림의 수염 끝

static var ON: bool = BotVersion.ask("HH_BOT_WALKHAND") == "1"
## look 본 수 · early 아직 안인데 나왔다고 본 수 · go 걷기로 한 수 · off 그때 빗나간 각의 합 (도)
static var c := {"look": 0, "early": 0, "go": 0, "off": 0.0}


static func reset() -> void:
	c = {"look": 0, "early": 0, "go": 0, "off": 0.0}


static func add_axes(p: Dictionary, person: int) -> void:
	if ON:
		for k: String in AXES:
			p[k] = snappedf(BotPersona.axis_of(person, k, AXES[k]), 0.001)


## 이 예고를 걸어서 피하는 중인가 (걷기로 정했거나, 내닫기가 없어 걷는 중).
static func holds(inf: Dictionary) -> bool:
	return ON and inf.has("wh") and (inf["plan"] == "walk" or bool(inf.get("no_dash", false)))


## 순수: 제 자리를 어디로 짐작하나. gap = 끝까지의 진짜 거리, z = 표준정규 둘.
static func felt(pos: Vector2, gap: float, w: float, z: Vector2) -> Vector2:
	return pos + z * w * gap


## 순수: 엄지가 실제로 민 방향.
static func pushed(dir: Vector2, sd: float, z: float) -> Vector2:
	return dir.rotated(deg_to_rad(clampf(sd * z, -DIR_MAX, DIR_MAX)))


## 한 틱: "walk" 민 방향(inf.wh.dir)으로 계속 · "out" 나왔다고 믿음 · "none" 나갈 길이 안 보임. hold초마다만 다시 본다 (again이면 지금).
static func step(inf: Dictionary, a: EnemyAttack, pos: Vector2, others: Array, marks: Array, now: float, again := false) -> String:
	var h: Dictionary = inf.get("wh", {})
	if h.is_empty() or again or now >= float(h["until"]):
		h = look(inf["serial"], int(h.get("k", 0)), a, pos, others, marks)
		h["until"] = now + BotHands.f("wh_hold")
		inf["wh"] = h
	return h["act"]


## 한 번 보기: {"act", "dir", "k"}.
static func look(serial: Array, k: int, a: EnemyAttack, pos: Vector2, others: Array, marks: Array) -> Dictionary:
	var key: Array = serial + [k]
	var inside := a.contains(pos) or SimDodge._in_marks(marks, pos)
	var gap := float(BotWalkOut.find(a, pos, others, marks)["dist"]) if inside else 0.0
	if is_inf(gap):
		gap = BotWalkOut.MAX_DIST
	var me := felt(pos, gap, BotHands.f("wh_edge"), Vector2(BotRng.n(&"whx", key), BotRng.n(&"why", key)))
	c["look"] += 1
	if not a.contains(me) and not SimDodge._in_marks(marks, me):
		c["early"] += 1 if inside else 0
		return {"act": "out", "dir": Vector2.ZERO, "k": k + 1}
	var w := BotWalkOut.find(a, me, others, marks)
	if not bool(w["ok"]):
		return {"act": "none", "dir": Vector2.ZERO, "k": k + 1}
	var d := pushed(w["dir"], BotHands.f("wh_dir"), BotRng.n(&"whdir", key))
	c["go"] += 1
	c["off"] += absf(rad_to_deg((w["dir"] as Vector2).angle_to(d)))
	return {"act": "walk", "dir": d, "k": k + 1}
