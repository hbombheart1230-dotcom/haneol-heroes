class_name PurchaseBackend
extends RefCounted
## 구매 창구의 공통 모양. PurchaseService가 쓰고, 실제 Play(PlayPurchaseBackend)와 가짜(FakePurchaseBackend)가 채운다.

## 상품 정보를 받았다 (살 수 있음). price_text는 Play가 돌려준 가격 글 (모르면 "").
signal connected(price_text: String)
signal connect_failed(reason: String)
## Play가 알려 준 소유 여부 (복원·시작 때 조회). 조회에 성공했을 때만 보낸다.
signal ownership(owned: bool)
signal bought()
signal buy_failed(reason: String)


## 연결 전에 한 번: 나무에 붙일 노드 등을 만든다 (host_node가 돌려준다).
func prepare(_product_id: String) -> void:
	pass


func start(_product_id: String) -> void:
	connect_failed.emit("구매를 지원하지 않습니다")


func buy() -> void:
	buy_failed.emit("구매를 지원하지 않습니다")


func restore() -> void:
	pass


## 나무에 붙여야 하는 노드가 있으면 (Play 플러그인의 BillingClient), 아니면 null.
func host_node() -> Node:
	return null
