extends Node2D
## 第五章医院子场景导演（复用第四章医院整图 hospital_bg，本章是复查回访）。
##
## 进入后按对撞先行方向自动播对应节拍（对话在 dialogue/chapter5.dialogue），
## 播完置 ch5_hospital_done 并回街景枢纽：
##   先行医院 → ch5_hospital_full（陪母亲复查；察言 >= 5 注意到她把一句话
##     咽回去，置 ch5_mother_unspoken；不足只记得她睡了很久——v1.1 质地门槛）。
##   先行车站（晚到）→ ch5_hospital_late（复查已做完，母亲说没事，
##     并问出「今天是不是有人要走」）。

const DIALOGUE_PATH: String = "res://dialogue/chapter5.dialogue"
const STREET_SCENE: String = "res://scenes/act5_street.tscn"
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
	AudioDirector.set_ambience("hospital", 2)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	intro_card.visible = true
	player.input_locked = true
	await get_tree().create_timer(INTRO_SECONDS).timeout
	intro_card.visible = false
	intro_done = true
	if StoryState.get_flag("ch5_first", "") == "hospital":
		_play("ch5_hospital_full")
	else:
		_play("ch5_hospital_late")


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch5_hospital: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	StoryState.set_flag("ch5_hospital_done", true)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(STREET_SCENE)
