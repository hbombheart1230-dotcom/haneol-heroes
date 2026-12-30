class_name BotCue
extends RefCounted
## 봇 15의 귀와 끝 번쩍 (12-25 메인 "지옥에서 사람이 실제로 기대는 것"): 안 보이는 공격을 몸짓 · 예고 소리 · 치기 직전 번쩍 가운데 가장 먼저 알아챈 것으로 답한다.
## 보통은 바닥이 다 보여 여기를 안 지난다 (봇 14와 글자까지 같다).
##  소리: 예고가 열릴 때 난다. 자리가 없는 소리라 (AudioStreamPlayer, 화면 밖 것도 같은 크기) 누구 것인지는 눈으로 찾아야 한다.
##    → 정예·대장은 졸병 위로 크게 나니 늘 안다. 졸병은 종류별 소리(지옥)이고 보이는 예고가 그 하나뿐일 때만.
##    반응은 눈과 같은 뽑기를 따로 한 번 더 하고 0.04초 빠르게 [연구: 단순 반응은 소리가 빛보다 0.03~0.05초 빠르다]. 뜻을 아는 데 걸리는 낯섦 몫은 몸짓과 같다.
##  번쩍: 치기 flash_time초 전 (지옥 0.32 · 그밖 0.15). 무엇인지 고를 것 없이 '지금'이라는 뜻 → 그 사람의 몸짓 반응(가운데 0.25~0.45초)만, 낯섦 몫 없음. 몸이 숨은 뛰기는 번쩍이 안 보인다.
##    알아챈 뒤로는 언제 치는지를 더 안 틀린다. 놓친 예고도 번쩍이나 소리로 뒤늦게 안다 (잘못 짚은 것은 아님).
##  귀 없는 사람: 여덟 가운데 둘 [메인이 정한 수: 폰 소리를 끄고 하는 사람]. 실력이 +0.67과 −0.67로 마주 보는 1·2번이라 소리를 끈 것이 실력 차이로 섞이지 않는다.
##    화면 읽는 몫·놓침은 건드리지 않는다.

const DEAF := [1, 2, 5, 10, 13, 18]  ## 스물넷 가운데 여섯 (여덟 사람 0·1·2·3·20~23에서는 1·2번)
const EAR_FASTER := 0.04

static var c := {}


static func reset() -> void:
	c = {"body": 0, "sound": 0, "flash": 0, "mended": 0}


static func ears(i: int) -> bool:
	return not DEAF.has(i)


## 순수: 이 예고 소리를 이 적의 것으로 알아듣나 (rank = TellSound.Rank, own = 종류별 소리인가, tells = 지금 보이는 예고 수).
static func hears(ear: bool, silent: bool, rank: int, own: bool, tells: int) -> bool:
	if not ear or silent:
		return false
	return rank != TellSound.Rank.TROOP or (own and tells <= 1)


## 예고를 처음 본 순간 (BotPose.meet가 부른다): 소리·번쩍을 알아챌 때를 정해 둔다 (지금부터 몇 초 뒤, 못 하면 INF).
static func plan(e: Enemy, a: EnemyAttack, info: Dictionary, confuse: float, now: float, tells: int) -> void:
	if c.is_empty():
		reset()
	var s: Array = info["serial"]
	var pose := BotHands.f("pose_react")
	var own := TellShowData.get_default().windup_sfx_for(a.data, a.tell_level) != &""
	var silent := EnemyActions.windup_sound(a.data, a.tell_level) == &""  # 게임이 실제로 내는 것 (지옥은 따로 정한 소리만, 37)
	info["sound_at"] = INF
	var hear := hears(BotHands.f("ear") > 0.0, silent, TellSound.rank(e), own, tells)
	if hear and not BotHear.heard(a):
		hear = false
		BotHear.c["lost"] = int(BotHear.c.get("lost", 0)) + 1  # 앞 봇이 들은 것으로 치던, 안 난 소리
	if hear:
		var eye := BotRng.range_f(&"ear", s, float(BotHands.P["react"][0]), float(BotHands.P["react"][1]))
		info["sound_at"] = now + maxf(eye, pose + 0.1 * (BotRng.f(&"ear_pose", s) - 0.5)) - EAR_FASTER + confuse
	info["flash_react"] = pose + 0.1 * (BotRng.f(&"flash", s) - 0.5)


## 매 틱: 번쩍이 보인 때부터 재고, 가장 이른 알아챔으로 당긴다.
static func tick(e: Enemy, a: EnemyAttack, info: Dictionary, now: float) -> void:
	if not info.has("sound_at") or bool(info.get("misread", false)):
		return
	var flash := TellShowData.get_default().flash_time_for(a.tell_level, Enemy.ai_data().strike_flash_time)
	var shown := not BotSight.TRACK or bool(info.get("eye", true))
	if not shown and a.is_flashing(flash):
		BotSight.did("flash")
	if not info.has("flash_at") and a.is_flashing(flash) and shown and not EnemyLeap.is_hidden(e):
		info["flash_at"] = now + float(info["flash_react"])
	var best := first(float(info["sound_at"]), float(info.get("flash_at", INF)))
	if bool(info["missed"]):
		if now >= float(best[1]):
			info["missed"] = false
			info["notice"] = now
			info["cue"] = best[0]
			c["mended"] += 1
	elif float(best[1]) < float(info["notice"]):
		info["notice"] = float(best[1])
		info["cue"] = best[0]
	if now >= float(info["notice"]) and not bool(info["missed"]) and not info.has("cue_told"):
		info["cue_told"] = true
		c[info.get("cue", "body")] += 1


## 순수: 소리와 번쩍 가운데 이른 것 [이름, 때].
static func first(sound_at: float, flash_at: float) -> Array:
	return ["flash", flash_at] if flash_at < sound_at else ["sound", sound_at]


## 번쩍을 알아챘나 → 이제 치는 때는 안다.
static func timed(info: Dictionary, now: float) -> bool:
	return now >= float(info.get("flash_at", INF))
