extends "res://tools/sim/game_autopilot.gd"
## 넓게 재기 (12-26 봇 넓히기): 한 프로세스에서 전장 여럿 × 영웅 여럿을 차례로. 한 번도 안 잰 칸 (원정 36칸)을 싸게 훑는다.
## HH_COV_STAGES = 전장 id들 (- 로, 비면 열둘) · HH_AP_HERO = 영웅들 (- 로, 비면 넷) · HH_COV_AWAY=1이면 제 전장은 건너뜀.
## 나머지 (씨앗·손·난이도)는 game_autopilot 그대로. 한 프로세스 = 한 사람 (HH_BOT_LIST + HH_BOT_PER)이고, 짝 견줌은 같은 차례끼리만.
## 40분에 잘릴 수 있다: 전장마다 [cov] 줄을 내니 빠진 칸이 보인다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


static func names(env: String, all: Array) -> Array:
	var v := OS.get_environment(env)
	return all if v == "" else Array(v.split("-", false))


## 열두 전장 (영웅 넷의 전장 목록 차례) — id → 주인 영웅.
static func homes() -> Dictionary:
	var out := {}
	for h: String in HEROES:
		for slot in (load("res://data/heroes/%s.tres" % h) as HeroData).campaign.slots:
			out[String(slot.id)] = h
	return out


func _run() -> void:
	if plan().has("learned"):
		SimDodge.LEARNED = bool(plan()["learned"])
	var home := homes()
	var seeds: Array = plan().get("seeds", _list("HH_AP_SEEDS", [11]))
	var misses: Array = plan().get("miss", _list("HH_AP_MISS", [0.0]))
	for id: String in names("HH_COV_STAGES", home.keys()):
		_stage = id
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		for h: String in names("HH_AP_HERO", HEROES):
			if OS.get_environment("HH_COV_AWAY") == "1" and home.get(id, "") == h:
				continue
			await _hero_runs(st, StageSim.hero_of(st, h), seeds, misses)
			print("[cov] %s %s %s done" % [BotHands.RAW, id, h])
	print("[vs-game] done")
	if current_scene:
		current_scene.queue_free()
	await _wait(5)
	BossSim.reset_globals()
	quit(1 if _det_bad > 0 or RushAp.wrong_diff > 0 else 0)
