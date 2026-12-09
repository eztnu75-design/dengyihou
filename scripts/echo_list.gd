extends Control
## 回响清单页（2026-12-01，路线图 S7）——结局之后的一页素净清单。
##
## 形态（《分支与因果设计 v1.1》定稿 +《多结局设计 v1》增补「结局」栏）：
## - 「你记得的」：已达成的回响条目，用平实的话写成；
## - 「没来得及知道的」：未达成的只留空条目与模糊题头，不写内容——
##   空条目本身即二周目钩子；
## - 「没说出口的」：草稿箱里没发出去的话；
## - 「结局」栏：已抵达的结局名与一句题头；
## - 角落以「x/16」小字呈现补全进度。无成就弹窗、无音效庆祝——克制。
##
## 数据全部来自 scripts/ending_system.gd 的条目池与当前 StoryState，
## 本脚本只负责排版。进入路径有二：结局尾声播完后自动到达；标题画面
## 「回响清单」按钮（仅已通关存档时出现，先读档恢复旗标再进入）。

const TITLE_SCENE: String = "res://scenes/main.tscn"

@onready var progress_label: Label = %ProgressLabel
@onready var remembered_label: Label = %RememberedLabel
@onready var missed_label: Label = %MissedLabel
@onready var unsent_label: Label = %UnsentLabel
@onready var ending_label: Label = %EndingLabel


func _ready() -> void:
	# 回响清单页全静默（P8，设计总口径 3②）：BGM 与环境床淡出至停，
	# 本页不播任何音效（沿用本文件既有「无音效庆祝——克制」口径）。
	AudioDirector.enter_silence()
	# 返回键入规范（FIX4a）：文案保留「回标题」（终局页口径，设计
	# §1.4），尺寸 ≥104×52、位置已在 tscn 排到页首。
	GameUI.style_button(%BackButton)
	%BackButton.custom_minimum_size = GameUI.SIZE_BACK_MIN
	%BackButton.pressed.connect(_on_back_pressed)
	var report: Dictionary = EndingSystem.echo_report()
	var remembered: Array = report["remembered"]
	var missed: Array = report["missed"]
	var unsent: Array = report["unsent"]
	remembered_label.text = "\n".join(remembered) if remembered.size() > 0 else "（这一回，你记住的不多。）"
	missed_label.text = "\n".join(missed) if missed.size() > 0 else "（没有了。该知道的，你都知道了。）"
	unsent_label.text = "\n".join(unsent) if unsent.size() > 0 else "（草稿箱是空的。）"
	progress_label.text = "%d / %d" % [int(report["count"]), int(report["total"])]
	# 计数口径小字（E6，扩充方案 §6.7 F7）：总数里含「没说出口的」
	# 的一条——它不在左栏出现、记在下面那一栏，两栏相加会对不上
	# 总数，先把话说在明处，免得玩家对着数字犯疑。
	var count_note := Label.new()
	count_note.name = "CountNoteLabel"
	count_note.text = "（这个数，把「没说出口的」里的一条也算在里头——它记在下面那一栏，不在左边的名单里。）"
	count_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	count_note.add_theme_font_size_override("font_size", 13)
	count_note.add_theme_color_override("font_color", GameUI.COLOR_MUTED)
	var vbox: Node = progress_label.get_parent()
	vbox.add_child(count_note)
	vbox.move_child(count_note, progress_label.get_index() + 1)
	var ending_id: String = String(StoryState.get_flag("ending_id", ""))
	if ending_id != "":
		ending_label.text = "结局 · %s\n%s" % [EndingSystem.ending_title(ending_id), EndingSystem.ending_tagline(ending_id)]
	else:
		ending_label.text = "（还没有走到结局。）"


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE)
