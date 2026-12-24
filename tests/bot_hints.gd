class_name BotHints
extends RefCounted
## 봇 14 (12-24, 사용자 "어려움 지옥에서는 안내 빠지는 것도 감안해야 된다"): 디버프 풀기와 필살의 답을 '아는가'가 안내가 보이나 · 몇 번 겪었나 · 그림만으로 읽히나로 정해진다.
##  1) 안내 글이 떴고 읽었으면 (read_p) 안다.  2) 아니면 기억: 겪을 때마다 learn 몫씩 배운다 = 1 − (1 − learn)^겪은 수.  3) 그림만 보고 알아차림 = READ (읽힘 점수 ÷ 10).
##  셋 다 아니면 헷갈린다: hesitate초 × (1 − 읽힘) 동안은 하던 대로 한다 (= 틀린 것: 걷고 친다). 그 뒤 이것저것 해 보다 알게 되거나, 화살촉이 뜨면 그때 안다.
## 안내가 보이나는 게임의 정책(HintRule.ask, 29)을 그대로 묻는다 — 정책이 바뀌면 봇도 따라간다. 없는 빌드(28)는 보통의 규칙 = 늘 보임, 어려움·지옥은 29의 표를 옮긴 것 (TABLE).
## 겪은 수: 어려움·지옥은 보통에서 이긴 사람이 온다 → PRIOR번에서 시작 [짐작]. 어려움부터 나오는 뽑기 기술(draw_name)만 0번.
## 바닥에 까는 디버프는 BotFloorOut. 값은 모두 [짐작], 읽힘 점수만 잰 것 (그림만 본 agent 넷 — 사람이 아님).

const AXES := {
	"learn": [0.35, 0.8, 0.5, 0.0, 1.0],       # 한 번 겪고 다음에 기억할 몫 [짐작]
	"hesitate": [0.8, 2.5, -0.5, 0.0, 1.0],    # 모를 때 헤매는 초 [짐작]
}
const PRIOR := 2
## HH_BOT_MEM=<수>: 어려움·지옥에 올 때 '몸에 밴' 횟수 (기억 셈만, 안내 정책의 '처음인가'는 PRIOR 그대로 = 이 기기에서 이미 봤다). 기본 PRIOR.
## 0 = 보통에서는 글을 보고 따라 했을 뿐 하나도 기억 못 함 → 안내가 빠지는 몫의 위 끝. 2면 거의 다 기억해 안내가 빠져도 판이 같다 (12-25 명량 지옥 16판 중 15).
static var MEM: int = int(OS.get_environment("HH_BOT_MEM")) if OS.get_environment("HH_BOT_MEM") != "" else PRIOR
## 디버프 종류 → 그림만으로 알아차릴 몫 (노트 boss_debuffs_29/readability_12.md의 두 점수 평균 ÷ 10). DRAG·CAGE는 제 화살촉 그림이 있는 채로 잰 점수.
const READ := {"GRAB": 0.1, "FLING": 0.1, "BLIND": 0.42, "FUSE": 0.4, "SWALLOW": 0.45, "GRASS": 0.5, "TETHER": 0.45, "WET": 0.62, "STICKY": 0.75, "DRAG": 0.85, "CAGE": 0.9}
const READ_PILSAL := 0.2  ## 필살의 답을 그림만 보고 [짐작 — 잰 것이 없음]
const ARROWS: Array[String] = ["TETHER", "FLING", "GRAB", "FUSE", "DRAG", "CAGE"]
const POLICY := "res://scripts/combat/hint_rule.gd"
## 29 정책을 옮긴 것: 난이도 → [글이 늘 뜨나, 필살 글이 늘 뜨나, 겪은 기술의 화살촉을 기다리는 초 (−1 = 안 뜸, 처음이면 어디서나 바로)].
const TABLE := [[true, true, 0.0], [false, true, 0.5], [false, false, -1.0]]
const WAIT_PART := 0.4  # 짧게 묶는 것은 그 시간의 이 몫까지만 기다림
const ARROW_IN := 0.1

static var FULL: bool = OS.get_environment("HH_BOT_GUIDE") == "full"
static var _met := {}
static var c := {}


static func reset() -> void:
	_met = {}
	c = {"n": 0, "word": 0, "mem": 0, "pic": 0, "lost": 0, "arrow": 0, "lost_s": 0.0}


static func on() -> bool:
	return BotHands.P.has("learn")


## 게임의 정책에 묻는다 (없으면 표).
## HH_BOT_GUIDE=full: 어느 난이도에서나 보통의 안내로 (같은 봇·같은 씨앗에서 '안내가 빠지는 것'만 가르는 짝).
static func ask(level: int, id: String, met: int, held: float, held_for: float = INF) -> Dictionary:
	if FULL:
		level = 0
	if ResourceLoader.exists(POLICY):
		return (load(POLICY) as GDScript).call(&"ask", level, id, met, held, held_for)
	return table_ask(level, id, met, held, held_for)


static func table_ask(level: int, id: String, met: int, held: float, held_for: float = INF) -> Dictionary:
	var r: Array = TABLE[clampi(level, 0, 2)]
	if id.get_slice("/", 1).begins_with("PILSAL_"):
		return {"word": met <= 0 or bool(r[1]), "arrow": 0.0}
	var wait := minf(float(r[2]), held_for * WAIT_PART)
	var arrow := 1.0 if met <= 0 or wait == 0.0 else (0.0 if wait < 0.0 else clampf((held - wait) / ARROW_IN, 0.0, 1.0))
	return {"word": met <= 0 or bool(r[0]), "arrow": arrow}


## 판 밖에서 겪고 온 수.
static func prior(e: Enemy, d: EnemyAttackData = null) -> int:
	return PRIOR if on() and e != null and e.difficulty_mode > 0 and (d == null or d.draw_name == "") else 0


## 순수: 기억하고 있을 몫.
static func memory(learn: float, met: int) -> float:
	return 1.0 - pow(1.0 - clampf(learn, 0.0, 1.0), maxi(met, 0))


## 순수: 어떻게 아나 → [까닭, 알게 되는 초]. rolls = 글·기억·그림 (0~1), arrow_at = 화살촉이 뜨는 초 (INF = 안 뜸).
static func judge(word: bool, read_p: float, mem: float, pic: float, rolls: Array, read_s: float, lost_s: float, arrow_at: float) -> Array:
	if float(rolls[1]) < mem:
		return ["mem", 0.0]
	if word and float(rolls[0]) < read_p:
		return ["word", read_s]
	if float(rolls[2]) < pic:
		return ["pic", read_s]
	return ["arrow", arrow_at] if arrow_at < lost_s else ["lost", lost_s]


## 이 기술을 만났다: 알게 되기까지 (초, react는 부르는 쪽이 더한다). what = 디버프 종류 이름 또는 "PILSAL_…", read_s = 글을 읽는 시간, held_for = 디버프가 묶는 시간.
static func meet(e: Enemy, what: String, d: EnemyAttackData, read_s: float, held_for: float = INF) -> float:
	if c.is_empty():
		reset()
	var id := (String(e.data.id) if e.data else "") + "/" + what
	var met := int(_met.get(id, prior(e, d)))
	_met[id] = met + 1
	var known := met - prior(e, d) + (MEM if prior(e, d) > 0 else 0)
	c["n"] += 1
	var serial := [hash(id), met]
	var pic := READ_PILSAL if what.begins_with("PILSAL_") else float(READ.get(what, 0.4))
	var at := INF
	if ARROWS.has(what):
		for i in 31:  # 2초 안에서 화살촉이 절반 넘게 뜨는 첫 때
			var held := i / 15.0
			if at == INF and float(ask(e.difficulty_mode, id, met, held, held_for)["arrow"]) > 0.5:
				at = held
	var out := judge(bool(ask(e.difficulty_mode, id, met, 0.0)["word"]), BotProfile.read_p(), memory(BotHands.f("learn"), known), pic,
		[BotRng.f(&"hint_word", serial), BotRng.f(&"hint_mem", serial), BotRng.f(&"hint_pic", serial)], read_s, BotHands.f("hesitate") * (1.0 - pic) if not what.begins_with("PILSAL_") else INF, at)  # 필살의 답은 해 보다 알 수 있는 것이 아니라 그 창에서는 끝까지 모른다
	c[out[0]] += 1
	c["lost_s"] += float(out[1]) if out[0] in ["lost", "arrow"] and is_finite(out[1]) else 0.0
	return float(out[1])
