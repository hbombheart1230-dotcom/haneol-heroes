class_name HitRecordEvent
extends RefCounted
## 맞은 기록의 반격·패 줄 (22.1 후보, 메인 12-22): 맞음·내닫기 줄과 같은 파일·같은 칸(HitRecord.COLUMNS), 'row' 칸으로 가른다.
## 칸을 새로 늘리지 않는다 (맞음·내닫기 줄은 바이트까지 그대로). 읽기만 한다 (게임 동작 같음).
##  - row=counter: 반격 기술(SkillCaster.Slot.COUNTER)을 쓴 한 건. tag = ok(친 적이 있음, hits>0 — 게임의 '반격 성공'과 같은 기준)
##    또는 miss. 4영웅 모두 SkillCaster.skill_cast 한 길. dmg 칸 = 친 수.
##  - row=answer: 우두머리 필살 답 한 건 (HitRecordAnswer): tag 답 종류, enemy 우두머리, kind ok/part/miss, wind = 답 창이 열린 뒤 초.
##  - row=card: 패를 고른 한 건. tag = 패 id, kind = major(큰 변형)/pick(보통), lv = 그때 경지.


##  - row=late: 늦은 회피를 봐준 한 건 (LateDodge). tag = lived(죽을 뻔함)/ok, dmg = 되돌린 피해, enemy·kind = 친 적과 공격, wind = 맞은 뒤 초,
##    multi = 되돌린 대 수. ok면 같은 때의 맞음 줄이 앞에 그대로 있다 (그 피해는 되돌려졌다). lived면 체력을 깎기 전이라 맞음 줄이 없다.
static func late_row(p: Node, now: float, wave: String, level: int, info: Dictionary) -> Dictionary:
	var pl := p as Player
	return {"row": "late", "t": now, "wave": wave, "lv": level, "hero": String(pl.hero.id) if pl and pl.hero else "-",
		"tag": "lived" if info["lived"] else "ok", "dmg": info["dmg"], "enemy": info["enemy"], "kind": info["kind"],
		"wind": info["age"], "multi": info["hits"], "ch": pl.dash.charges if pl and pl.dash else 0, "real": HitRecord.real_cell()}


## 반격 한 건. hits = SkillCaster.skill_cast의 두 번째 값.
static func counter_row(p: Node, now: float, wave: String, level: int, hits: int) -> Dictionary:
	var pl := p as Player
	return {"row": "counter", "t": now, "wave": wave, "lv": level, "hero": String(pl.hero.id) if pl and pl.hero else "-",
		"tag": "ok" if hits > 0 else "miss", "dmg": maxi(hits, 0)}


## 패 한 건. SealChoice.chosen(u, major) 때.
static func card_row(p: Node, now: float, wave: String, level: int, u: UpgradeDef, major: bool) -> Dictionary:
	var pl := p as Player
	return {"row": "card", "t": now, "wave": wave, "lv": level, "hero": String(pl.hero.id) if pl and pl.hero else "-",
		"tag": String(u.id) if u else "-", "kind": "major" if major else "pick"}


## 필살 답 한 건 (HitRecordAnswer.step 의 한 항목). wind 칸 = 답 창이 열린 뒤 초, enemy = 우두머리 id, tag = 답 종류, kind = ok/part/miss.
static func answer_row(p: Node, now: float, wave: String, level: int, ev: Dictionary) -> Dictionary:
	var pl := p as Player
	return {"row": "answer", "t": now, "wave": wave, "lv": level, "hero": String(pl.hero.id) if pl and pl.hero else "-",
		"tag": ev["tag"], "enemy": ev["enemy"], "kind": ev["kind"], "wind": ev["secs"]}
