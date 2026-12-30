class_name HitRecord
extends RefCounted
## 맞은 기록의 판단 (순수 로직, 18.1 — 사용자 "'내가 왜 맞은 거지?' 느낌이 꽤 있는데"): 적의 예고를 틱마다 따라가다가
## 영웅이 맞으면 한 건(Dictionary)으로 묶는다 — 친 적·공격 종류·예고(바닥·소리·길이)·화면 안·가림·뒤쪽·영웅 상태·동시 맞음.
## 시뮬 계측(probe/blind-hits VsBlind)을 게임 쪽으로 옮긴 것. 읽기만 한다 (게임 동작 같음). 파일 쓰기는 HitRecordLog.

## 영웅 그림 반지름 (이 안, 영웅보다 위(뒤)에 선 적은 영웅 그림에 가림, 세계 px 짐작).
const UNDER_HERO := 34.0
## 앞(아래)에 그려지는 다른 적이 이 거리 안이면 가림.
const UNDER_ENEMY := 22.0
## 이 시간 안에 또 맞으면 동시 맞음.
const SWARM_T := 0.3
## 붐빔을 셀 때 영웅 둘레 (적 수)·예고 중인 적을 셀 거리.
const NEAR_R := 150.0
const TELL_R := 600.0
## 파일 칸 차례 (header와 line이 같은 차례). 18.3: 뒤에 붙인 칸 — row(hit 맞음 / dash 내닫기, HitRecordDash)·
## hero·ch(지금 남은 내닫기, 내닫기 줄은 쓴 뒤)·ch_max·ch_before(내닫기 줄만, 쓰기 전)·tell_s·tell_rank·tell_dist(내닫기 줄만:
## 가장 가까운 예고 중인 적의 예고까지 남은 초·급·거리). 31: insides (내닫기 줄만, HitRecordInside)·맨 뒤 ang (내닫기 줄만: dist 칸의 그 적 쪽과 내닫는 쪽 사이 각도, 0 = 적에게로, 180 = 적에게서). 앞 칸 차례는 그대로 (18.1 표 스크립트가 이름으로 읽음).
const COLUMNS := ["t", "wave", "dmg", "cause", "enemy", "rank", "kind", "tag", "ctr", "wind", "floor", "sfx",
	"vis0", "vis", "hid", "behind", "state", "multi", "dist", "lv", "near", "tells",
	"row", "hero", "ch", "ch_max", "ch_before", "tell_s", "tell_rank", "tell_dist", "insides", "ang",
	"x", "y", "zone", "note",  # 32: 영웅 자리·구역 번호 (내닫기·자리 줄), 자리 줄의 덧붙임 (HitRecordPos)
	"real"]  # 37: 맞음·내닫기·늦은 회피 줄의 실제 초 (real_cell). t는 게임 시간이라 맞는 순간 멈춤에 거의 안 흐른다: 맞고 몇 초에 내닫았나는 이 칸의 차로
## 12-28: 새 칸 없이 row=vital·dealt·end 줄 (HitRecordMore).
## 기록 판 번호 (머리줄 rec=). 2 (31): sfx = 0 소리 없음 · 1 제 소리 · 2 공통 예고음. 번호가 없는 옛 기록의 sfx 0은 '없음'이 아니라 '없음이거나 공통음' (모름).
const VERSION := 2
## 화면 꼬리표 (우리말): 원인 → 글자.
const TAGS := {&"contact": "몸통", &"arrow": "화살", &"poison": "장판", &"fire": "불길", &"mark": "우두머리 표시",
	&"lane": "함포", &"attack": "근접"}

## 적 → 이번(또는 마지막) 예고 {t0, total, vis, vis0, floor, sfx, hid, kind, a_ref, ctr}
var rec := {}
var _last_hurt := -10.0


## 틱마다: 예고 중인 적을 따라간다. view = 화면에 보이는 세계 사각형.
func tick(list: Array, p: Node2D, view: Rect2, now: float) -> void:
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null or e.data == null:
			continue
		var a := e.attack
		if a.state != EnemyAttack.State.WINDUP:
			continue
		var r: Dictionary = rec.get(e, {})
		var vis := view.has_point(e.global_position)
		if r.is_empty() or float(r["t0"]) < now - float(r["total"]) - 0.1 or r.get("a_ref") != a.data:
			r = {"t0": now, "total": a._windup_total if a._windup_total > 0.0 else a.data.windup, "vis": false, "vis0": vis,
				"floor": false, "sfx": sfx_code(a), "hid": false, "kind": String(EnemyAttackData.Kind.find_key(a.data.kind)).to_lower(),
				"a_ref": a.data, "ctr": _ctr(a)}
			rec[e] = r
		if e.has_meta(&"ctr_tag"):  # 반격 버릇은 예고 도중(재촉)에도 붙는다
			var tag := String(e.get_meta(&"ctr_tag"))
			e.remove_meta(&"ctr_tag")
			if r["ctr"] == "-":
				r["ctr"] = tag
			elif not String(r["ctr"]).split("+").has(tag):  # 재촉은 기 모으는 동안 틱마다 다시 붙는다
				r["ctr"] = "%s+%s" % [r["ctr"], tag]
		r["vis"] = bool(r["vis"]) or vis
		if vis:
			r["floor"] = bool(r["floor"]) or TellShowData.get_default().floor_visible(a, a.tell_level) or BossDebuff.keeps_tell(a)
		if not bool(r["hid"]):
			r["hid"] = hidden(e, p, list)
	if rec.size() > 3000:
		rec.clear()


## 예고 소리: 1 제 소리(공격에 적힌 것·지옥의 종류별), 2 공통 예고음(EnemyAIData.attack_sfx 기본값), 0 없음 (지옥은 제 소리가 없으면 0). EnemyActions가 예고를 열 때 고르는 차례와 같다.
static func sfx_code(a: EnemyAttack) -> int:
	if a.data.windup_sfx != &"" or TellShowData.get_default().windup_sfx_for(a.data, a.tell_level) != &"":
		return 1
	return 2 if EnemyActions.windup_sound(a.data, a.tell_level) != &"" else 0


## 영웅 그림 밑(영웅보다 위쪽, 가까이), 또는 앞(아래)에 그려지는 다른 적 밑.
static func hidden(e: Node2D, p: Node2D, list: Array) -> bool:
	if e.global_position.distance_to(p.global_position) <= UNDER_HERO and e.global_position.y <= p.global_position.y:
		return true
	for o in list:
		var n := o as Node2D
		if n != e and is_instance_valid(n) and n.global_position.y > e.global_position.y \
				and n.global_position.distance_to(e.global_position) <= UNDER_ENEMY:
			return true
	return false


## 앞질러 겨눔·늦게 치기 (예고 시작 때 정해짐).
static func _ctr(a: EnemyAttack) -> String:
	var t: PackedStringArray = []
	if a.shot_lead_k > 0.0 or a.lead_k > 0.0:
		t.append("lead")
	if a.late_hold > 0.0 and not a._chain_hit and not a.is_shoot():  # 이어치기 다음 타·사격은 실제로 안 늦춘다
		t.append("late")
	return "+".join(t) if not t.is_empty() else "-"


## 영웅 상태 (맞은 순간): 걷기 막힘(기술)·묶임·끌림·휘두르는 중 느림(배율/남은 초)·기 모으기·내닫기 끝·내닫기 없음.
static func state_of(p: Player) -> String:
	var t: PackedStringArray = []
	if p.walk_locked:
		t.append("walklock")
	if p.cc_guard and p.cc_guard.rooted():
		t.append("rooted")
	if p.cc_guard and p.cc_guard.pushing():
		t.append("pushed")  # 큰 한 방 밀림 (영웅 제어 B1) — 적 끌기·밀치기 기술(pulled)과 따로
	elif p.cc_guard and p.cc_guard.pulling():
		t.append("pulled")
	if p._swing_left > 0.0 and p._swing_mult < 0.95:
		t.append("slow%.2f/%.2fs" % [p._swing_mult, p._swing_left])
		if p.slow_own:
			t.append("swing")  # 제 평타·던지기 탓 (적이 느리게 한 것이 아님). 시간 몫은 framelog의 state 줄
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	if c and c.is_charging():
		t.append("charging")
	if p.dashed_within(0.3) and not p.is_dashing():
		t.append("dash_end")
	if p.dash and p.dash.charges <= 0:
		t.append("no_dash")
	return "+".join(t) if not t.is_empty() else "-"


## 맞은 한 건. cause = HitLog.last, src = HitLog.src, list = 지금 적들. ch = 맞은 순간 남은 내닫기 (-1이면 지금 값).
func hit(p: Player, amount: int, cause: StringName, src: Object, now: float, wave: String, level: int, view: Rect2,
		list: Array, ch := -1) -> Dictionary:
	var e: Enemy = src as Enemy if is_instance_valid(src) else null
	var r: Dictionary = rec.get(e, {}) if e else {}
	var multi := now - _last_hurt <= SWARM_T
	_last_hurt = now
	var pp := p.global_position
	var to_src := (e.global_position - pp) if e else Vector2.ZERO
	var behind := to_src.length() > 1.0 and p.facing.length() > 0.1 and p.facing.normalized().dot(to_src.normalized()) < -0.5
	var near := 0
	var tells := 0
	for o in list:
		var en := o as Enemy
		if en == null or not is_instance_valid(en) or en.data == null:
			continue
		if en.global_position.distance_to(pp) <= NEAR_R:
			near += 1
		if en.attack and EnemyArt.telling(en) and en.global_position.distance_to(pp) <= TELL_R:
			tells += 1
	var rank := HitRecordDash.rank_of(e)
	var ctr := String(r.get("ctr", "-"))
	return {"t": now, "wave": wave, "dmg": amount, "cause": String(cause), "enemy": String(e.data.id) if e and e.data else "-",
		"rank": rank, "kind": String(r.get("kind", "-")), "tag": tag_of(cause, ctr, e != null and not view.has_point(e.global_position)),
		"ctr": ctr, "wind": float(r.get("total", 0.0)), "floor": int(r.get("floor", false)), "sfx": int(r.get("sfx", 0)),
		"vis0": int(r.get("vis0", false)), "vis": int(r.get("vis", false)), "hid": int(r.get("hid", false)), "behind": int(behind),
		"state": state_of(p), "multi": int(multi), "dist": roundi(to_src.length()), "lv": level, "near": near, "tells": tells,
		"dir": to_src.normalized() if e else Vector2.ZERO, "row": "hit", "hero": String(p.hero.id) if p.hero else "-",
		"ch": ch if ch >= 0 else (p.dash.charges if p.dash else 0), "ch_max": p.dash.max_charges if p.dash else 0}


## 화면 꼬리표: 원인 (반격 버릇이면 '반격'), 친 적이 지금 화면 밖이면 ' · 화면 밖'.
static func tag_of(cause: StringName, ctr: String, offscreen: bool) -> String:
	var t: String = TAGS.get(cause, "맞음")
	if ctr.contains("punish") or ctr.contains("dash_end"):
		t = "반격"
	return t + (" · 화면 밖" if offscreen else "")


## 실제 초 (LateDodge가 재는 손 시계: 트리 멈춤만 빼고 흐른다). 차이만 뜻이 있다.
static func real_cell() -> String:
	return "%.3f" % float(LateDodge._now()[0])


static func header() -> String:
	return ",".join(COLUMNS)


## 파일 한 줄 (COLUMNS 차례, 쉼표 구분 — 꼬리표의 쉼표·공백 없음).
static func line(h: Dictionary) -> String:
	var out: PackedStringArray = []
	for k: String in COLUMNS:
		var v: Variant = h.get(k, "")
		out.append(("%.2f" % v) if v is float else str(v).replace(",", ";"))
	return ",".join(out)
