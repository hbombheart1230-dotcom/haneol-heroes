class_name GrassPatchDraw
extends Node2D
## 풀숲 덩이 하나의 그림 (GrassHide가 덩이마다 하나씩 단다). 덩이마다 따로 그려 두면 영웅 곁 덩이만 다시 그리고
## 나머지는 그려 둔 그림 그대로 — 한 노드에 모두 그리던 때는 화면이 40px 옮길 때마다 보이는 풀잎을 전부 다시 그렸다
## (S20 지옥 무리 틀에서 풀숲 그리기 ~1.2ms, 끊김 12-07). 화면 밖 덩이는 엔진이 알아서 거른다. 그림은 GrassHide.draw_patch 그대로.

var grass: GrassHide
var index: int = 0
var _batch := InkBatch.new()


func _draw() -> void:
	if grass:
		grass.draw_patch(self, _batch, index)
