class_name PurchaseBackend
extends RefCounted
## 구매 창구의 공통 모양. PurchaseService가 쓰고, 실제 Play(PlayPurchaseBackend)와 가짜(FakePurchaseBackend)가 채운다.

## 상품 정보를 받았다 (살 수 있음). price_text는 Play가 돌려준 가격 글 (모르면 "").
signal connected(price_text: String)
signal connect_failed(reason: String)
## 상품(값)만 받지 못했다. 스토어에는 닿아 있고 구매 조회와는 상관없다: 값과 사기 단추에만 영향.
signal details_failed(reason: String)
## Play가 알려 준 소유 여부 (복원·시작 때 조회). 조회에 성공했을 때만 보낸다.
signal ownership(owned: bool)
signal bought()
signal buy_failed(reason: String)
## 구매 조회가 답을 못 받았다 (소유는 그대로). 사기 실패와 따로: 구매 창 안내가 다르다.
signal query_failed(reason: String)
## 보류된 결제(통신사·현금 결제 등)가 있는지 바뀌었다. 있으면 다시 사지 않고 끝나기를 기다린다.
signal pending(on: bool)
## 확인(acknowledge)이 아직 안 된 구매 토큰 목록이 바뀌었다 (PurchaseService가 구매 저장에 남긴다).
signal unacked_changed(tokens: PackedStringArray)


## 연결 전에 한 번: 나무에 붙일 노드 등을 만든다 (host_node가 돌려준다).
func prepare(_product_id: String) -> void:
	pass


func start(_product_id: String) -> void:
	connect_failed.emit("구매를 지원하지 않습니다")


func buy() -> void:
	buy_failed.emit("구매를 지원하지 않습니다")


func restore() -> void:
	pass


## 지금 스토어에 닿아 있나 (상품만 못 받은 것과 아예 못 닿은 것을 가린다).
func reachable() -> bool:
	return false


## 보냈는데 아직 답이 안 온 구매 조회 수 (잃은 답도 센다).
func flying() -> int:
	return 0


## 나무에 붙여야 하는 노드가 있으면 (Play 플러그인의 BillingClient), 아니면 null.
func host_node() -> Node:
	return null
