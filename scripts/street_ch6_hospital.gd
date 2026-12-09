extends Node2D
## 第六章医院子场景导演（复用第四章医院整图 hospital_bg，本章是探望）。
##
## 进入后自动播探望段（对话在 dialogue/chapter6.dialogue 的 ch6_visit：
## 兄弟已是植物人，只以现状呈现、不演事故；摩托钥匙挂在床头；台词按
## 第三章旗标三态回收——沉默陪修 / 换过刹车片 / 劝过 / 回摊），
## 播完回街景枢纽（街景导演按 ch6_visit_done 恢复到下一阶段）。

const DIALOGUE_PATH: String = "res://dialogue/chapter6.dialogue"
const STREET_SCENE: String = "res://scenes/act6_street.tscn"
const INTRO_SECONDS: float = 1.2

var dialogue_active: bool = false
var intro_done: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource

@onready var player: CharacterBody2D = $Player
@onready var intro_card: CanvasLayer = %IntroCard


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("hospital")
	AudioDirector.set_ambience("hospital", 3)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	intro_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(INTRO_SECONDS).timeout
	intro_card.visible = false
	intro_done = true
	_play("ch6_visit")


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch6_hospital: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(STREET_SCENE)
