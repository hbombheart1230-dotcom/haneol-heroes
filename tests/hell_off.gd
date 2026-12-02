class_name HellOff
extends RefCounted
## 측정 전용 (메인 2026-12-03 "무엇이 지옥 우두머리를 세게 만드는지"): 지옥에서 켜지는 것을 하나씩 끈다.
## HH_HELL_OFF=쉼표 목록 (시험이 off 를 바꿔 가며 쓴다). 게임 코드는 안 바꾼다 — 시뮬이 우두머리 데이터 사본·스포너 값을 고친다.
##   draw   어려움·지옥 무작위 기술 뽑기 (BossDraw 뽑기 0)
##   extra  지옥 단계 하나 더 (BossFeelData.extra_phase)
##   follow 똑똑함 이어치기 (BossFeelData.smarts_follow)
##   levels 간판 기술 난이도판 (BossLevels 보통판)
##   smarts 똑똑함 단계 난이도 덤 (difficulty_level·중간 우두머리 성질을 보통 몫으로)
##   tell   예고 보이기·짧아짐 (TellShowData 지옥 = 보통)
##   bighit 큰 한 방 띠 (BigHitData 지옥 = 보통)
##   roar   광폭 외침 부르기 수 (BossFrenzyData.mid_by_level 지옥 = 보통)
##   mode   고른 난이도 전체를 보통으로 (tell·bighit·roar·지옥 전용 성질 hell_only 모두)

static var off: PackedStringArray = _env()
static var _saved := {}


static func _env() -> PackedStringArray:
	var out := PackedStringArray()
	for x in OS.get_environment("HH_HELL_OFF").split(",", false):
		out.append(x.strip_edges())
	return out


static func has(k: String) -> bool:
	return off.has(k)


## 스포너 difficulty_mode (mode면 보통).
static func mode(level: int) -> int:
	return 0 if has("mode") else level


## 똑똑함 단계 (smarts면 보통 난이도의 단계).
static func smarts(s: BossSim) -> int:
	if not has("smarts"):
		return s.smarts()
	var l := SmartsLadder.get_default()
	return l.smarts(0, s.map_step, s.expedition) if l else 0


## 뽑기·지옥 단계·이어치기·외침 부르기를 끈 우두머리 사본 + BossDraw.apply (게임과 같은 차례).
static func draw(boss: EnemyData, sd: int, s: BossSim) -> EnemyData:
	var b := boss
	if b.boss_feel and (has("draw") or has("follow") or has("roar")):
		b = boss.duplicate() as EnemyData
		b.boss_feel = boss.boss_feel.duplicate() as BossFeelData
		if has("draw"):
			b.boss_feel.draw_pool = null
		if has("follow"):
			b.boss_feel.smarts_follow = null
		if has("roar") and b.boss_feel.frenzy and b.boss_feel.frenzy.mid_by_level.size() > 0:
			var f := b.boss_feel.frenzy.duplicate() as BossFrenzyData
			var m := f.mid_by_level
			for i in m.size():
				m[i] = m[0]
			f.mid_by_level = m
			b.boss_feel.frenzy = f
	var mode_for_extra := 0 if has("extra") else s.level  # 원래 부름과 같게 (s.level)
	return BossDraw.apply(b, sd, -1, smarts(s), mode_for_extra)


static func levels(level: int) -> int:
	return 0 if has("levels") else level


## 판 앞: 예고 보이기·큰 한 방 띠의 지옥 칸을 보통 칸으로 (공용 데이터라 restore로 되돌린다).
static func patch_shared() -> void:
	restore()
	if has("tell"):
		var ts := TellShowData.get_default()
		_saved["tell"] = ts.mode_by_level
		var m := ts.mode_by_level
		for i in m.size():
			m[i] = m[0]
		ts.mode_by_level = m
	if has("bighit"):
		var bd: BigHitData = BigHit.DATA
		_saved["bighit"] = [bd.frac_low_by_level, bd.frac_high_by_level]
		bd.frac_low_by_level = _flat(bd.frac_low_by_level)
		bd.frac_high_by_level = _flat(bd.frac_high_by_level)


static func restore() -> void:
	if _saved.has("tell"):
		TellShowData.get_default().mode_by_level = _saved["tell"]
	if _saved.has("bighit"):
		var bd: BigHitData = BigHit.DATA  # 상수에 바로 넣으면 구문 오류
		bd.frac_low_by_level = _saved["bighit"][0]
		bd.frac_high_by_level = _saved["bighit"][1]
	_saved.clear()


static func _flat(a: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate()
	for i in out.size():
		out[i] = out[0] if out.size() > 0 else 0.0
	return out
