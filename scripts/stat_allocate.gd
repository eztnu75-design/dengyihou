extends Control
## 开局属性分配界面（骨架）：标题画面「开始」→ 本界面 → 确认 → 第一幕。
##
## 玩法（设计定案 2026-12-01）：开局一笔可自由分配点数（StatsSystem.ALLOCATION_POOL，
## 占位待调），四维 +/- 调整，剩余点数实时显示；可以不分完直接确认。
## 本界面直接读写 StatsSystem（标题画面进入前已由 SaveSystem.start_new_game 重置/继承），
## 确认后 StatsSystem 里的数值即为开局属性，界面与系统数值天然一致。
## 二周目继承口径（E6 定版，治评价报告 D1）：进场时的属性是「上周目的
## 底子」——不占新局的分配池逐点扣账，而是整体作下限：减点不能低于
## 底子（底子定死、不能洗点，与屏上「点数定了，不能改」同义）；剩余
## 点数 = max(0, 分配池 − 当前总值)，永不为负——底子总值已达/超过池
## 时剩余为 0、加减皆不可用，屏上以「上周目的底子，不用再分」明示；
## 底子总值不足池时，余下的点数仍可往上添到池满。
## UI 为基础控件 + 文字，无美术。

const FIRST_SCENE: String = "res://scenes/act1_street.tscn"
## 回合制去向（R1）：标题画面进分配前经 SaveSystem.next_after_allocate 指定，
## "round" → 回合街景；默认 "chapter" → 第一章（旧流程与既有测试口径不变）。
const ROUND_SCENE: String = "res://scenes/round_street.tscn"

## 四维的人话说明（E6，扩充方案 §6.6 第 1 层：分配屏把话说明白）。
const STAT_DESCS: Dictionary = {
	"察言": "看得出别人没说出口的话",
	"开口": "能把难说的话说出口",
	"奔波": "肯跑、赶得上",
	"积蓄": "手里留得住钱",
}
## 屏底说明（§6.6 第 1 层）：性子与点数的规矩一次说清。
const NOTE_TEXT: String = "有些话、有些事，性子到了才有。点数定了，不能改。"
## 成长三维说明（成长设计稿 §6.2 定版）：三维不进分配池，规则写在
## 明面上，免得玩家找第四个加号。
const GROWTH_NOTE_TEXT: String = "魅力、智力、心智不在这儿分。那是日子过出来的。"
## 继承局说明（§6.6 第 1 层为 D1 备的文案口径）：底子已满池时显示。
const NG_FULL_TEXT: String = "这是上周目的底子，不用再分。"
## 底子未满池时：底子在里头，余点可添。
const NG_PART_TEXT: String = "上周目的底子已经在里头了，剩下的点数，再往上添。"

var _value_labels: Dictionary = {} # stat_id -> Label
## 进场快照：继承来的底子（stat_id -> 值），减点的下限。一周目全 0。
var _base_stats: Dictionary = {}
var _note_label: Label
var _ng_label: Label
var _growth_note_label: Label

@onready var rows_box: VBoxContainer = %RowsBox
@onready var remaining_label: Label = %RemainingLabel
@onready var confirm_button: Button = %ConfirmButton


func _ready() -> void:
	for stat_id: String in StatsSystem.STAT_IDS:
		_base_stats[stat_id] = StatsSystem.get_stat(stat_id)
	_build_rows()
	_build_notes()
	StatsSystem.stats_changed.connect(_refresh)
	confirm_button.pressed.connect(_on_confirm_pressed)
	# 确认键是主行动：高 ≥64（FIX4a 尺寸规范）。
	confirm_button.custom_minimum_size = Vector2(0, 64)
	_refresh()


## 继承底子总值（一周目为 0）。
func base_total() -> int:
	var total: int = 0
	for stat_id: String in StatsSystem.STAT_IDS:
		total += int(_base_stats.get(stat_id, 0))
	return total


## 剩余点数永不为负（D1）：底子总值超过分配池时就是 0，不是负数。
func remaining_points() -> int:
	return maxi(0, StatsSystem.ALLOCATION_POOL - StatsSystem.total_allocated())


## 加一点：池已空或单维到上限时拒绝，返回是否成功。
func try_add(stat_id: String) -> bool:
	if remaining_points() <= 0:
		return false
	if StatsSystem.get_stat(stat_id) >= StatsSystem.STAT_MAX:
		return false
	StatsSystem.add_stat(stat_id, 1)
	return true


## 减一点：已到底子（继承值）或 0 时拒绝，返回是否成功。底子定死
## 不能洗点；一周目底子全 0，口径与原先一致。
func try_remove(stat_id: String) -> bool:
	if StatsSystem.get_stat(stat_id) <= int(_base_stats.get(stat_id, 0)):
		return false
	StatsSystem.add_stat(stat_id, -1)
	return true


func _build_rows() -> void:
	for stat_id: String in StatsSystem.STAT_IDS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)

		var name_label := Label.new()
		name_label.text = stat_id
		name_label.custom_minimum_size = Vector2(72, 0)
		name_label.add_theme_font_size_override("font_size", 24)
		row.add_child(name_label)

		var minus_button := Button.new()
		# 半角 +/-：全角字形（U+FF0B/U+FF0D）不在游戏字体内，真机上
		# 显示成豆腐块（2026-12-02 真机截图实证），桌面同修。
		minus_button.text = "-"
		# 分配 +/- ≥64×56（FIX4a 尺寸规范；真机首轮截图误触风险项）。
		minus_button.custom_minimum_size = Vector2(64, 56)
		minus_button.add_theme_font_size_override("font_size", 24)
		minus_button.pressed.connect(func() -> void: try_remove(stat_id))
		row.add_child(minus_button)

		var value_label := Label.new()
		value_label.text = "0"
		value_label.custom_minimum_size = Vector2(48, 0)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value_label.add_theme_font_size_override("font_size", 24)
		row.add_child(value_label)
		_value_labels[stat_id] = value_label

		var plus_button := Button.new()
		plus_button.text = "+"
		plus_button.custom_minimum_size = Vector2(64, 56)
		plus_button.add_theme_font_size_override("font_size", 24)
		plus_button.pressed.connect(func() -> void: try_add(stat_id))
		row.add_child(plus_button)

		# 人话说明（§6.6 第 1 层）：行内末尾小字，说清这个维度管什么。
		# 挂行内而非 RowsBox 直下：F4A 组按 RowsBox 子节点逐行取
		# get_child(1)/(3) 查 −/+ 键尺寸，说明若成行会打断该口径。
		var desc_label := Label.new()
		desc_label.name = "Desc_" + stat_id
		desc_label.text = String(STAT_DESCS.get(stat_id, ""))
		desc_label.add_theme_font_size_override("font_size", 14)
		desc_label.add_theme_color_override("font_color", GameUI.COLOR_MUTED)
		desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(desc_label)

		rows_box.add_child(row)


## 屏底两行说明：规矩行常驻；继承行只在二周目（底子非空）时出现，
## 插在 RowsBox 与 RemainingLabel 之间（VBox 顺序即视觉顺序）。
func _build_notes() -> void:
	var vbox: VBoxContainer = rows_box.get_parent() as VBoxContainer
	_note_label = Label.new()
	_note_label.name = "AllocNoteLabel"
	_note_label.text = NOTE_TEXT
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_label.add_theme_font_size_override("font_size", 16)
	_note_label.add_theme_color_override("font_color", GameUI.COLOR_MUTED)
	vbox.add_child(_note_label)
	vbox.move_child(_note_label, rows_box.get_index() + 1)
	_ng_label = Label.new()
	_ng_label.name = "AllocNgLabel"
	_ng_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ng_label.add_theme_font_size_override("font_size", 16)
	_ng_label.add_theme_color_override("font_color", GameUI.COLOR_ACCENT_LIGHT)
	vbox.add_child(_ng_label)
	vbox.move_child(_ng_label, rows_box.get_index() + 2)
	_growth_note_label = Label.new()
	_growth_note_label.name = "AllocGrowthNoteLabel"
	_growth_note_label.text = GROWTH_NOTE_TEXT
	_growth_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_growth_note_label.add_theme_font_size_override("font_size", 16)
	_growth_note_label.add_theme_color_override("font_color", GameUI.COLOR_MUTED)
	vbox.add_child(_growth_note_label)
	vbox.move_child(_growth_note_label, rows_box.get_index() + 3)


func _refresh() -> void:
	for stat_id: String in StatsSystem.STAT_IDS:
		(_value_labels[stat_id] as Label).text = str(StatsSystem.get_stat(stat_id))
	remaining_label.text = "剩余可分配点数：%d" % remaining_points()
	# 继承行：底子非空才出现；满池与未满池两种说法（见文件头口径）。
	if _ng_label != null:
		var base: int = base_total()
		_ng_label.visible = base > 0
		if base > 0:
			_ng_label.text = NG_FULL_TEXT if base >= StatsSystem.ALLOCATION_POOL else NG_PART_TEXT


func _on_confirm_pressed() -> void:
	if SaveSystem.next_after_allocate == "round":
		get_tree().change_scene_to_file(ROUND_SCENE)
	else:
		get_tree().change_scene_to_file(FIRST_SCENE)
