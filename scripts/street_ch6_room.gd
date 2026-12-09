extends Node2D
## 第六章老屋子场景导演（新背景整图 room_bg：老屋——书桌、单人床、
## 窗台上的蓝搪瓷杯、角落的冰箱）。
##
## 进入后按旗标自动播：先整理遗物（ch6_passbook：存折与学费收据，
## 母亲钱线收口），再伴侣段（ch6_partner：回望确认式三选一，置
## ending_partner；伴侣精灵在伴侣段开始时出现），播完回街景枢纽
## （街景导演按 ch6_partner_done 恢复到手机回望阶段）。
## 读档/重演进入时已播过的段按旗标跳过（resume 口径同前章）。

const DIALOGUE_PATH: String = "res://dialogue/chapter6.dialogue"
const STREET_SCENE: String = "res://scenes/act6_street.tscn"
const INTRO_SECONDS: float = 1.2
const PARTNER_TEX_A: Texture2D = preload("res://assets/sprites/npc/partner_a.png")
const PARTNER_TEX_B: Texture2D = preload("res://assets/sprites/npc/partner_b.png")

var dialogue_active: bool = false
var intro_done: bool = false
var current_balloon: CanvasLayer = null
var dialogue_resource: DialogueResource
var _phase: int = 0  # 0 = 存折段，1 = 伴侣段，2 = 收束回街景
var _partner_tex_c: Texture2D = null  # 场景默认图 = C 许安（partner_idle）

@onready var player: CharacterBody2D = $Player
@onready var intro_card: CanvasLayer = %IntroCard
@onready var partner_sprite: Sprite2D = $PartnerSprite


func _ready() -> void:
	dialogue_resource = load(DIALOGUE_PATH)
	# 环境声/BGM（P8）：与回合制共用 AudioDirector 映射表（设计第三节）。
	AudioDirector.set_bgm_track("night")
	AudioDirector.set_ambience("room", 3)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	DialogueManager.mutated.connect(_on_dialogue_mutated)
	_partner_tex_c = partner_sprite.texture
	intro_card.visible = true
	player.input_locked = true
	partner_sprite.visible = false
	await get_tree().create_timer(INTRO_SECONDS).timeout
	intro_card.visible = false
	intro_done = true
	if not StoryState.get_flag("ch6_passbook_done", false):
		_phase = 0
		_play("ch6_passbook")
	elif not StoryState.get_flag("ch6_partner_done", false):
		_start_partner()
	else:
		_leave()


func _start_partner() -> void:
	_phase = 1
	_apply_partner_texture()
	partner_sprite.visible = true
	_play("ch6_partner")


## 伴侣选图（E8）：按 ending_partner 换独立形象（A 何静抱教案 /
## B 方宁短发 / C 许安沿用默认图 partner_idle）。段首旗标未置时
## 按现旗标选图（一周目为空 = C 图，与旧版呈现一致）；对话内
## 三选一置旗的瞬间经 mutated 信号换图。判定与文本零改。
func _apply_partner_texture() -> void:
	match String(StoryState.get_flag("ending_partner", "")):
		"A":
			partner_sprite.texture = PARTNER_TEX_A
		"B":
			partner_sprite.texture = PARTNER_TEX_B
		_:
			partner_sprite.texture = _partner_tex_c


func _on_dialogue_mutated(_mutation: Dictionary) -> void:
	if _phase == 1:
		_apply_partner_texture()


func _leave() -> void:
	_phase = 2
	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(STREET_SCENE)


func _play(title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(dialogue_resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现同前章：不达标的额外选项根本不显示（接线理由见 street.gd）。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("street_ch6_room: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	player.input_locked = true


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	if _phase == 0:
		await get_tree().create_timer(0.8).timeout
		if is_inside_tree():
			_start_partner()
	elif _phase == 1:
		_leave()
