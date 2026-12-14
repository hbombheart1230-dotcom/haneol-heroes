class_name GgtTankOff
extends RefCounted
## 짝 측정 '전' (광개토 G안 12-13 조각 끄기): HH_AP_GGT_OFF=dash_rally_poise_smarts_after 중 (_로 이음 — 클라우드 hh_env가 쉼표로 나눔) 고른 것을 판마다 예전 값으로 (시험 판만, 게임 파일은 그대로).
## dash = 내닫기 충전 1.4초, rally = 되찾기 없음, poise = 안 밀림 없음, smarts = 고구려 전장 똑똑함 없음 (공통 값), after = 내닫기 끝 무적 없음 (네 영웅).
## 18.9 손맛 (12-14): skills = 1번·3타를 지금(20.1) 값으로, look = 2·3번 그림을 지금 값으로 (시험 스위치 '끔' 차례, TestToggles.force).
## HH_AP_GGT_QUAKE_R = 1번 반경 후보 (예: 180).
## 판 시작(_clocks) 때 공유 자원을 고친다 — 붙잡아 두지 않으면 판 사이에 풀려 파일 값으로 다시 읽히므로 _held에 쥔다.

const HERO := "res://data/heroes/gwanggaeto.tres"
const SMARTS := "res://data/stages/smarts/goguryeo.tres"

static var _held: Array = []


static func parts() -> PackedStringArray:
	return OS.get_environment("HH_AP_GGT_OFF").replace(" ", "").replace(",", "_").split("_", false)


static func apply_if_asked() -> void:
	var qr := OS.get_environment("HH_AP_GGT_QUAKE_R")
	if qr.is_valid_float():
		var gw := load(HERO) as HeroData
		_held.append(gw)
		gw.kit.tap.set("radius", qr.to_float())
	var off := parts()
	if off.is_empty():
		return
	if off.has("skills"):
		TestToggles.force(&"ggt189_skills", 1)
	if off.has("look"):
		TestToggles.force(&"ggt189_look", 1)
	var h := load(HERO) as HeroData
	var s := load(SMARTS) as StageSmartsData
	_held = [h, s]
	if off.has("dash"):
		h.dash_recharge_time = 1.4
	if off.has("rally"):
		h.rally = null
	if off.has("poise"):
		h.hurt_poise = null
	var da := DashAfterInvulnData.get_default()
	_held.append(da)
	da.enabled = not off.has("after")
	if off.has("smarts"):
		s.melee_tokens = 0
		s.ranged_keep_add = 0.0
		s.hunt_from = -1
