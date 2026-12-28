class_name FoldCamera
extends Node
## 멈춘 채(패 고르기·쉼·결과 화면) 폴드를 접거나 펴면 카메라도 멈춰 있어 전장이 옛 화면 자리에 남았다가, 풀리는 순간 한 번에 튀었다 (12-29).
## 화면 크기가 바뀌면 멈춘 동안에도 카메라 자리를 바로 새 화면에 맞춘다. 싸우는 동안은 카메라가 스스로 한다.


static func attach(m: Node) -> void:
	var f := FoldCamera.new()
	f.name = "FoldCamera"
	m.add_child(f)


func _ready() -> void:
	get_tree().root.size_changed.connect(_on_size)


func _exit_tree() -> void:
	get_tree().root.size_changed.disconnect(_on_size)


func _on_size() -> void:
	var cam := get_viewport().get_camera_2d()
	if get_tree().paused and cam:
		cam.force_update_scroll()
