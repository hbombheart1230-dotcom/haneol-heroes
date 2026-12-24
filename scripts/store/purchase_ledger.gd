class_name PurchaseLedger
extends RefCounted
## 구매 상태 판정 (순수 로직, 플러그인·저장 없음). PlayPurchaseBackend가 Play 답을 넣고, 돌려준 결과대로 신호·확인을 한다.
## 설계: 노트 폴더 purchase_design_20-17.md. 진실은 Play 조회 답과 구매 갱신이고, owned는 그 마지막 결론(캐시)이다.
##
## 순서 바뀐 답 (플러그인 답에는 요청 번호가 없다):
##   in_flight = 보낸 조회 수 − 받은 답 수 (줄이기만 하고 0으로 되돌리지 않는다: 잃은 답·옛 연결의 답도 센다).
##   owned가 바뀔 때(구매 갱신으로 열림, 조회 답으로 열림·닫힘) 그때 날고 있던 조회 수만큼 fence를 둔다 (상한 없음:
##   옛 답은 그 수보다 많을 수 없다 — astra 코드 검토 12-20, 상한 3이면 네 번째 옛 답이 지나감).
##   그 뒤 owned와 반대되는 조회 답은 fence가 남아 있으면 버리고(옛 답일 수 있음) 다시 조회한다.
##   버릴 때마다 다시 묻으므로 진짜로 바뀐 상태(환불 등)는 fence+1번 조회 안에 반영된다 (잃은 답이 많으면 그만큼 늦음).
##   owned와 같은 답은 늘 받는다 (토큰·보류만 맞춤). 그래서 잃은 답이 있어도 막히지 않는다.
##   '없음' 답은 owned가 이미 false여도 담장을 세운다: 그 답보다 먼저 보낸 조회의 '가짐' 답이 뒤늦게 와 환불된 해금을 열지 않게.

const OK := 0
const PURCHASED := 1
const PENDING := 2
## 확인(acknowledge) 다시 하기 간격 (초): n번째 시도 뒤 기다림. 끝 값으로 계속 (실행 중이면 멈추지 않는다).
const ACK_DELAYS: Array[float] = [2.0, 8.0, 30.0, 120.0, 300.0]

var product: String = ""
var owned: bool = false
var waiting: bool = false
## 확인 안 된 토큰 → 시도 횟수.
var unacked: Dictionary = {}
## 이번 실행에서 확인에 성공한 토큰 (늦은 조회 답이 다시 확인하지 않게).
var acked_ok: Dictionary = {}
## 이번 실행의 구매 갱신으로 들어온 토큰: 같은 방향(가짐)의 옛 조회 답이 지우지 않는다 (확인 OK나 닫힘으로만 빠짐).
var fresh: Dictionary = {}
var in_flight: int = 0
var fence: int = 0


func _init(product_id: String = "", owned_now: bool = false) -> void:
	product = product_id
	owned = owned_now


func remember_unacked(tokens: PackedStringArray) -> void:
	for t in tokens:
		if t != "" and not unacked.has(t):
			unacked[t] = 0


func query_sent() -> void:
	in_flight += 1


## 조회 답. 돌려줌: {"kind": "error"|"stale"|"ok", "owned": bool, "changed": bool, "ack": Array, "requery": bool}.
func on_query(r: Dictionary) -> Dictionary:
	in_flight = maxi(in_flight - 1, 0)
	var p := _parse(r)
	if p.is_empty():
		return {"kind": "error", "owned": owned, "changed": false, "ack": [], "requery": false}
	var have: bool = p["have"]
	var before := owned
	if have != owned:
		if fence > 0:  # 바뀌기 전에 보낸 조회의 옛 답일 수 있다
			fence -= 1
			return {"kind": "stale", "owned": owned, "changed": false, "ack": [], "requery": true}
		_flip(have)
	elif not have:  # 닫힘을 다시 확인한 답 (환불 뒤·처음부터 없음): 그보다 먼저 보낸 조회의 옛 '가짐' 답이 다시 열지 못하게 (astra 20.17 빌드)
		fence = maxi(fence, in_flight)
	for t in unacked.keys():  # 믿은 답에 확인 안 된 채로 안 나온 토큰: 이미 확인됐거나 (없음이면) 환불·다른 계정
		if not p["unacked"].has(t) and (not have or not fresh.has(t)):
			unacked.erase(t)
	waiting = p["waiting"] and not have
	return {"kind": "ok", "owned": owned, "changed": owned != before, "ack": _acks_for(p["unacked"]), "requery": false}


## 구매 갱신(지금 산 것). 돌려줌: {"kind": "bought"|"pending"|"none"|"error", "ack": Array}.
func on_update(r: Dictionary) -> Dictionary:
	var p := _parse(r)
	if p.is_empty():
		return {"kind": "error", "ack": []}
	if p["have"]:
		if not owned:
			_flip(true)
		waiting = false
		for t in p["unacked"]:
			fresh[t] = true
		return {"kind": "bought", "ack": _acks_for(p["unacked"])}
	if p["waiting"]:
		waiting = not owned
		return {"kind": "pending", "ack": []}
	return {"kind": "none", "ack": []}


## 확인 답. 토큰이 없는 답은 무엇을 확인했는지 몰라 아무것도 지우지 않는다 (다음 조회가 맞춘다).
## 실패는 따로 하지 않는다: 보낼 때 건 다시 하기(ack_due)가 답이 없거나 실패한 것을 같이 맡는다.
func on_ack(r: Dictionary) -> void:
	var tok := str(r.get("purchase_token", r.get("token", "")))
	if tok != "" and int(r.get("response_code", -1)) == OK:
		unacked.erase(tok)
		acked_ok[tok] = true


## 확인을 보낸다: 시도 횟수를 올리고, 다시 하기까지 기다릴 초를 돌려준다.
func ack_sent(token: String) -> float:
	var n := int(unacked.get(token, 0)) + 1
	unacked[token] = n
	return ACK_DELAYS[mini(n - 1, ACK_DELAYS.size() - 1)]


## 기다린 뒤: 그 시도 뒤로 새 시도가 없고 아직 확인 안 됐으면 다시 보낼 때.
func ack_due(token: String, attempt: int) -> bool:
	return unacked.has(token) and int(unacked[token]) == attempt


func tokens() -> PackedStringArray:
	return PackedStringArray(unacked.keys())


func _flip(have: bool) -> void:
	owned = have
	fence = in_flight  # 지금 날고 있는 조회의 답은 바뀌기 전 상태일 수 있다


func _acks_for(seen: Dictionary) -> Array:
	var out: Array = []
	for t in seen:
		if not acked_ok.has(t):
			out.append(t)
	return out


## 답 사전을 읽는다: {"have", "waiting", "unacked": {토큰: true}}. 모양이 틀리면 {} (오류로 본다, 소유를 바꾸지 않음).
func _parse(r: Dictionary) -> Dictionary:
	if product == "":
		return {}  # 무엇을 찾는지 모르면 '없음'이라고 하지 않는다
	if int(r.get("response_code", -1)) != OK or not (r.get("purchases") is Array):
		return {}
	var have := false
	var wait := false
	var seen := {}
	for p in r["purchases"]:
		if not (p is Dictionary):
			return {}
		var ids: Variant = p.get("product_ids")  # 기기에서는 Java String[] → PackedStringArray, 시험은 Array
		if not (ids is PackedStringArray or ids is Array) or ids.is_empty():
			return {}
		if not (product in ids):
			continue
		var tok := str(p.get("purchase_token", ""))
		if tok == "":
			return {}
		match int(p.get("purchase_state", -1)):
			PURCHASED:
				have = true
				if not bool(p.get("is_acknowledged", false)):
					seen[tok] = true
			PENDING:
				wait = true
			_:
				return {}  # 모르는 상태: 판단하지 않는다
	return {"have": have, "waiting": wait, "unacked": seen}
