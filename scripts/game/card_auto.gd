class_name CardAuto
extends RefCounted
## 곁 모드에서 고를 패가 한 장뿐이면 (범위가 끝에 닿아 다른 패가 뽑기에서 빠진 뒤) 고르는 창 없이 바로 익히고
## 영웅 머리 위에 알림만 띄운다 (메인 12-23). 보통 전장은 늘 창을 띄운다 (CardFree.on일 때만).

const LIFE := 1.4
const COLOR := Color(0.98, 0.85, 0.45)


## 한 장뿐이면 익히고 true (RunOffers.on_upgrade_chosen이 다음 패로 이어 간다). 아니면 false (창을 띄운다).
static func take(m: Node, choices: Array, major: bool) -> bool:
	if not CardFree.on or choices.size() != 1 or choices[0] == null:
		return false
	var u: UpgradeDef = choices[0]
	said(m, u)
	RunOffers.on_upgrade_chosen(m, u, major)
	return true


## 알림 글 (시험): "익힘: 패 이름".
static func line(u: UpgradeDef) -> String:
	return "%s: %s" % [Loc.t("익힘"), Loc.t(u.title)]


static func said(m: Node, u: UpgradeDef) -> void:
	var fb := Feedback.instance
	var p := MetaRef.valid(m.get("player")) as Node2D
	if fb and fb.fx and p:
		fb.fx.add_label(p.global_position + Vector2(0, -90), line(u), COLOR, -1, LIFE)
