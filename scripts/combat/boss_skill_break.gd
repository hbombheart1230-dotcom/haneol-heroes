class_name BossSkillBreak
extends RefCounted
## 기술 무력화 (SkillBreakData, 틀에 skill_break가 걸린 우두머리만): 기술 타격이 무력화 게이지를 평타보다 크게 깎는다.
## 기술이 칠 때 (SkillContext.hit·기술 탄) 맞는 적에 기술 종류를 잠깐 붙이고 (mark → 피해 → clear), BossBreak.on_damage가
## 그 종류로 heavy_mult 대신 이 배율을 쓴다. 깎인 자리는 BossBreakBar가 한지빛 획 + 먹 방울로 잠깐 보인다.

enum Kind { NONE, SKILL, COUNTER, FULL }

## 지금 맞는 피해의 기술 종류 (mark~clear 사이만).
const KIND := &"skill_break_kind"
## 마지막으로 기술이 깎은 자리 [판 시각, 깎기 전 게이지 비율] (그림용).
const CUT := &"skill_break_cut"
## 시뮬 기록 [기술 맞음 수, 기술이 실제로 깎은 게이지 몫 합, 평타 맞음 수, 평타가 깎은 몫 합] (몫 = 게이지 비율 변화).
const STATS := &"skill_break_stats"


## 순수: 기술 칸(SkillCaster.Slot 값)과 다 모았는지로 종류.
static func kind_of(slot: int, full: bool) -> Kind:
	match slot:
		SkillCaster.Slot.COUNTER:
			return Kind.COUNTER
		SkillCaster.Slot.CHARGE:
			return Kind.FULL if full else Kind.SKILL
		SkillCaster.Slot.TAP, SkillCaster.Slot.DASH:
			return Kind.SKILL
	return Kind.NONE


## 순수: 종류별 배율 (평타 = 1). NONE이면 heavy_base (지금 규칙).
static func factor(d: SkillBreakData, kind: Kind, heavy_base: float) -> float:
	if d == null or kind == Kind.NONE:
		return heavy_base
	match kind:
		Kind.COUNTER:
			return d.counter_mult
		Kind.FULL:
			return d.full_charge_mult
	return d.mult


## 이 우두머리에 걸린 기술 무력화 (꺼졌거나 없으면 null). 시뮬 끄기 HH_SKILL_BREAK=0은 디버그 빌드만 읽는다.
static func data_of(e: Enemy) -> SkillBreakData:
	var f := BossFrame.of(e)
	var d := f.skill_break if f else null
	if d == null or not d.enabled:
		return null
	if OS.is_debug_build() and OS.get_environment("HH_SKILL_BREAK") == "0":
		return null
	return d


static func mark(en: Enemy, kind: int) -> void:
	if kind != Kind.NONE and en and is_instance_valid(en) and not en.is_queued_for_deletion():
		en.set_meta(KIND, kind)


static func clear(en: Enemy) -> void:
	if en and is_instance_valid(en) and en.has_meta(KIND):
		en.remove_meta(KIND)


static func pending(e: Enemy) -> Kind:
	return int(e.get_meta(KIND, Kind.NONE)) as Kind


## 받은 피해 하나가 실제로 깎은 몫 (BossBreak.on_damage, before = 깎기 전 게이지 비율): 기록 + 기술이면 그림 자리.
## 몫 = 깎기 전 − 뒤 비율 (창 밖·잠금으로 안 깎였으면 0, 체크 배율 포함, 깨졌으면 남은 몫 전부).
static func note(e: Enemy, kind: Kind, before: float, d: SkillBreakData) -> void:
	var cut_now := before if BossBreak.broken(e) else maxf(before - BossBreak.ratio(e), 0.0)
	var s: Array = e.get_meta(STATS, [0, 0.0, 0, 0.0])
	var i := 0 if kind != Kind.NONE else 2
	s[i] = int(s[i]) + 1
	s[i + 1] = float(s[i + 1]) + cut_now
	e.set_meta(STATS, s)
	if d and kind != Kind.NONE and cut_now >= d.min_cut and not BossBreak.broken(e):
		e.set_meta(CUT, [EnemyAttack.now_sec(), before])


## 그림: [깎기 전 비율, 지난 몫 0~1] 또는 [] (그릴 것 없음).
static func cut(e: Enemy) -> Array:
	var d := data_of(e)
	if d == null or not e.has_meta(CUT) or BossBreak.broken(e) or d.flash_time <= 0.0:
		return []
	var c: Array = e.get_meta(CUT)
	var t := (EnemyAttack.now_sec() - float(c[0])) / d.flash_time
	return [float(c[1]), t] if t >= 0.0 and t < 1.0 else []
