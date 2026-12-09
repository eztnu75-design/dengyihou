extends Area2D
class_name Interactable
## 可互动点：玩家进入范围后置 player_inside，场景导演脚本据此显示提示并触发互动。
##
## 本节点只报「地点」（spot_id），不决定播哪段对话——同一地点在不同章节阶段
## 触发不同节拍（如早点摊先后是支摊 / 来电 / 留摊分支），映射由导演脚本维护。

## 地点标识：breakfast（早点摊）/ repair（修车摊）/ alley（巷口）
@export var spot_id: String = ""

var player_inside: bool = false


func _ready() -> void:
	add_to_group("interactables")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_inside = false
