extends Node
## 手机仿真皮肤（P7）：纯表现层，挂在 PhoneLayer 下（节点名 PhoneSkin）。
##
## 职责边界：phone_ui.gd 的业务逻辑、旗标、ShopSystem 接口一律不碰——
## 本脚本只读它的公开状态（各视图可见性、chat_log 文本、_chat_step、
## round_mode），把同一批节点重新装扮成一部手机：外壳 + 状态栏 +
## 主屏图标（含未读角标）+ 聊天气泡 + 输入框打字-删除动画 + 网购卡片。
## 玩家点图标 = 转发对应逻辑按钮的 pressed 信号，行为与旧面板完全一致。
##
## 角标口径（聊天未读）：只认现有分段与已读状态，不新造剧情旗标。
## 已读进度存 UI 持久字段 ui_phone_seen_step（StoryState 旗标，随存档
## 走、开新周目随旗标清空；纯 UI 状态，非剧情旗标）：
##   - 六章模式或五章聊天已收束 → 0；
##   - 青梅聊天从未打开过 → +1（买手机那天的秒回段还没看）；
##   - 回合制且仍在第 0 步、隔日回段已到期（回合 ≥ 买机回合+1，上限
##     回合 21，与 phone_ui._seg2_round 同口径）而未推进 → +1。
## 打开青梅聊天即把 seen_step 记为当前步，角标随之清零。
## 草稿箱角标 = 已置位的没说出口条数（计数呈现非常驻未读，读后不清零）。
##
## 气泡解析：chat_log 的整段文本仍由 phone_ui 维护，本脚本按行解析成
## 气泡（我=右、对方=左、—— 分隔条、（）旁白居中）。新追加的对方消息
## 先过 0.7 秒「正在输入…」再落字；「（已读，没有回复。）」解析为已读
## 回执——先在我方气泡下亮出「已读」，停 1.1 秒再落「没有回复。」的
## 旁白，让玩家干等这一拍。打字-删除（置 unsent 旗标）时输入框里真的
## 把那句话打出来再逐字删掉，随后提示「已存入草稿箱」。

const UNSENT_FLAGS: Array = [
	"msg_unsent_ch5_1", "msg_unsent_ch6_brother", "msg_unsent_ch6_qingmei",
	"msg_unsent_ch6_classmate", "msg_unsent_ch6_partner", "msg_unsent_shop_gift",
]
## 打字-删除动画里真正打进输入框的那句话（表现层文案，与草稿条目同源）。
const UNSENT_TYPED_TEXT: Dictionary = {
	"msg_unsent_ch5_1": "我不想你走。",
	"msg_unsent_ch6_brother": "你醒了，咱们再去跑一趟远的。",
	"msg_unsent_ch6_qingmei": "巷口的黑板还在，就是字不是你的了。",
	"msg_unsent_ch6_classmate": "那个证，我今年一定去考。",
	"msg_unsent_ch6_partner": "有些事，我不知道怎么跟你开口。",
}
const OTHER_PREFIXES: Array = ["青梅：", "兄弟：", "同学：", "她："]
## 主屏图标纹理（接入步 2026-12-01：字形图标换成套美术，54×54 显示、
## 108 纹理 2:1 下采样；置灰走纹理切换——相册/设置常置灰、购物随
## 解锁态、备忘录随场景。素材 files/gen-art/phone-icons/，接入说明
## files/等以后-手机图标接入说明-2026-12-01.md）。
const ICON_TEX: Dictionary = {
	"chat": preload("res://assets/sprites/phone-icons/chat.png"),
	"chat_gray": preload("res://assets/sprites/phone-icons/chat_gray.png"),
	"shop": preload("res://assets/sprites/phone-icons/shop.png"),
	"shop_gray": preload("res://assets/sprites/phone-icons/shop_gray.png"),
	"draft": preload("res://assets/sprites/phone-icons/draft.png"),
	"draft_gray": preload("res://assets/sprites/phone-icons/draft_gray.png"),
	"memo": preload("res://assets/sprites/phone-icons/memo.png"),
	"memo_gray": preload("res://assets/sprites/phone-icons/memo_gray.png"),
	"album": preload("res://assets/sprites/phone-icons/album.png"),
	"album_gray": preload("res://assets/sprites/phone-icons/album_gray.png"),
	"settings": preload("res://assets/sprites/phone-icons/settings.png"),
	"settings_gray": preload("res://assets/sprites/phone-icons/settings_gray.png"),
}
const TYPING_SECONDS: float = 0.7
const RECEIPT_DELAY: float = 1.1

var _inited: bool = false
var _phone: CanvasLayer
var _panel: PanelContainer
var _status_time: Label
var _status_battery: Label
var _home_view: PanelContainer
var _home_clock: Label
var _home_date: Label
var _home_on: bool = false
var _was_panel_open: bool = false
var _icon_shop_btn: Button
var _badge_chat: Label
var _badge_drafts: Label
var _badge_button: Label
var _chat_scroll: ScrollContainer
var _bubble_box: VBoxContainer
var _input_box: LineEdit
var _toast: Label
var _draft_title: Label
var _shop_cards: Dictionary = {}

var _rendered_text: String = ""
var _rendered_title: String = ""
var _chat_was_visible: bool = false
var _items: Array = [] # 已落字的气泡条目 {kind,text,caption}
var _last_mine_col: VBoxContainer
var _has_receipt: bool = false

var _stage_queue: Array = [] # 待落字的条目（输入中/已读停顿共用一条队列）
var _stage_mode: String = "" # "" / "typing" / "receipt_wait"
var _stage_t: float = 0.0
var _typing_row: HBoxContainer
var _typing_label: Label
var _scroll_frames: int = 0

var _unsent_state: Dictionary = {} # flag -> bool（上帧快照，检出新增）
var _anim: Dictionary = {} # 打字-删除动画状态，空 = 无动画
var _toast_t: float = 0.0


# --- 对外查询（测试与调试用，均为只读） ---

func is_home_on() -> bool:
	return _home_on and _was_panel_open


func unread_count() -> int:
	if not _inited:
		return 0
	if not StoryState.get_flag("phone_unlocked", false):
		return 0
	return _compute_unread()


func draft_count() -> int:
	var n: int = 0
	for f: String in UNSENT_FLAGS:
		if StoryState.get_flag(f, false):
			n += 1
	return n


func bubble_items() -> Array:
	return _items.duplicate()


func has_receipt() -> bool:
	return _has_receipt


func is_typing() -> bool:
	return _stage_mode == "typing"


func is_animating_input() -> bool:
	return not _anim.is_empty()


# --- 初始化（首个 _process 帧执行：此时 phone_ui 的 @onready 已就绪） ---

func _process(delta: float) -> void:
	if not _inited:
		_init_skin()
		_inited = true
		return
	_poll_panel()
	_poll_views()
	_poll_chat()
	_poll_unsent(delta)
	_poll_stage(delta)
	_poll_toast(delta)
	_poll_scroll()


func _init_skin() -> void:
	_phone = get_parent() as CanvasLayer
	_panel = _phone.get_node("%PhonePanel") as PanelContainer
	var vbox: VBoxContainer = _panel.get_node("VBox") as VBoxContainer

	# 背景压暗（不拦截点击，行为与旧面板一致）。
	var dim := ColorRect.new()
	dim.name = "SkinDim"
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	_phone.add_child(dim)
	_phone.move_child(dim, _phone.get_node("%PhoneButton").get_index())
	dim.set_meta("skin_dim", true)
	_skin_dim = dim

	# 手机外壳：定宽定高居中、深色粗边圆角。
	_panel.offset_left = -212.0
	_panel.offset_top = -312.0
	_panel.offset_right = 212.0
	_panel.offset_bottom = 312.0
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.10, 0.12)
	frame.set_border_width_all(10)
	frame.border_color = Color(0.02, 0.02, 0.03)
	frame.set_corner_radius_all(30)
	frame.set_content_margin_all(12)
	frame.shadow_color = Color(0, 0, 0, 0.5)
	frame.shadow_size = 12
	_panel.add_theme_stylebox_override("panel", frame)
	vbox.add_theme_constant_override("separation", 6)
	(_panel.get_node("VBox/PhoneTitle") as Label).visible = false

	_theme_buttons(_panel)

	_build_status_bar(vbox)
	_build_home_bar(vbox)
	_build_home_view()
	_build_album_view()
	_build_settings_view()
	_build_chat_skin()
	_build_contacts_skin()
	_build_shop_skin()
	# DraftLog/ShopScroll 在 act5/act6 场景没有唯一名（既有 wart），走路径取。
	var draft_view: VBoxContainer = _phone.get_node("%DraftView")
	_draft_title = draft_view.get_node("DraftTitle") as Label
	(draft_view.get_node("DraftLog") as Label).custom_minimum_size = Vector2(0, 300)
	var shop_view0: VBoxContainer = _phone.get_node("%ShopView")
	(shop_view0.get_node("ShopScroll") as ScrollContainer).custom_minimum_size = Vector2(0, 230)

	for f: String in UNSENT_FLAGS:
		_unsent_state[f] = bool(StoryState.get_flag(f, false))


var _skin_dim: ColorRect


## 皮肤按钮统一样式（_theme_buttons 与皮肤自建按钮共用一份配方）。
func _skin_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.16, 0.19)
	normal.set_corner_radius_all(8)
	normal.set_content_margin_all(6)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.18, 0.21, 0.25)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.22, 0.26, 0.31)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.45, 0.49))


func _theme_buttons(root: Node) -> void:
	for node: Node in root.get_children():
		if node is Button:
			_skin_button(node as Button)
		_theme_buttons(node)


func _build_status_bar(vbox: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.name = "SkinStatusBar"
	bar.add_theme_constant_override("separation", 8)
	_status_time = Label.new()
	_status_time.name = "SkinStatusTime"
	_status_time.text = "14:03"
	_status_time.add_theme_font_size_override("font_size", 14)
	_status_time.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	bar.add_child(_status_time)
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp1)
	var notch := Panel.new()
	notch.custom_minimum_size = Vector2(84, 15)
	var notch_sb := StyleBoxFlat.new()
	notch_sb.bg_color = Color(0.02, 0.02, 0.03)
	notch_sb.set_corner_radius_all(7)
	notch.add_theme_stylebox_override("panel", notch_sb)
	bar.add_child(notch)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp2)
	var signal_label := Label.new()
	signal_label.text = "信号 4G"
	signal_label.add_theme_font_size_override("font_size", 13)
	signal_label.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	bar.add_child(signal_label)
	_status_battery = Label.new()
	_status_battery.name = "SkinStatusBattery"
	_status_battery.text = "电量 86%"
	_status_battery.add_theme_font_size_override("font_size", 13)
	_status_battery.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	bar.add_child(_status_battery)
	vbox.add_child(bar)
	vbox.move_child(bar, 0)


func _build_home_bar(vbox: VBoxContainer) -> void:
	var btn := Button.new()
	btn.name = "SkinHomeBar"
	btn.flat = true
	# 低-6：视觉细条不变，热区高度提到 28（原 16 点准难度高）。
	btn.custom_minimum_size = Vector2(0, 28)
	var pill := Panel.new()
	pill.custom_minimum_size = Vector2(120, 5)
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.75, 0.78, 0.82)
	pill_sb.set_corner_radius_all(2)
	pill.add_theme_stylebox_override("panel", pill_sb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.set_anchors_preset(Control.PRESET_CENTER)
	pill.position = Vector2(-60, -2)
	btn.add_child(pill)
	btn.pressed.connect(func() -> void: _home_on = true)
	vbox.add_child(btn)


func _make_badge(parent: Control, badge_name: String) -> Label:
	var badge := Label.new()
	badge.name = badge_name
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 12)
	badge.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.85, 0.20, 0.16)
	sb.set_corner_radius_all(9)
	badge.add_theme_stylebox_override("normal", sb)
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -22.0
	badge.offset_top = -7.0
	badge.offset_right = 0.0
	badge.offset_bottom = 13.0
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(badge)
	return badge


func _build_home_view() -> void:
	_home_view = PanelContainer.new()
	_home_view.name = "SkinHomeView"
	var wall := StyleBoxFlat.new()
	wall.bg_color = Color(0.13, 0.17, 0.22)
	wall.set_corner_radius_all(18)
	wall.set_content_margin_all(14)
	_home_view.add_theme_stylebox_override("panel", wall)
	_home_view.visible = false
	_phone.add_child(_home_view)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_home_view.add_child(vb)
	_home_clock = Label.new()
	_home_clock.name = "SkinHomeClock"
	_home_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_clock.add_theme_font_size_override("font_size", 38)
	_home_clock.add_theme_color_override("font_color", Color(0.94, 0.95, 0.96))
	vb.add_child(_home_clock)
	_home_date = Label.new()
	_home_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_date.add_theme_font_size_override("font_size", 14)
	_home_date.add_theme_color_override("font_color", Color(0.75, 0.79, 0.84))
	vb.add_child(_home_date)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	vb.add_child(grid)
	_icon_chat = _make_icon(grid, "SkinIconChat", "chat", "聊天")
	_badge_chat = _make_badge(_icon_chat, "SkinBadgeChat")
	_icon_shop_btn = _make_icon(grid, "SkinIconShop", "shop", "购物")
	_badge_shop = _make_badge(_icon_shop_btn, "SkinBadgeShop")
	_badge_shop.text = "新"
	_icon_drafts = _make_icon(grid, "SkinIconDrafts", "draft", "草稿箱")
	_badge_drafts = _make_badge(_icon_drafts, "SkinBadgeDrafts")
	_icon_memo = _make_icon(grid, "SkinIconMemo", "memo", "备忘录")
	# 相册/设置（E6 落地，扩充方案 §6.1/§6.2）：不再是常灰死胡同——
	# 买到手机即可用（手机本体要 phone_unlocked 才出现，图标无需再
	# 单独置灰）；视图由本皮层自建（见 _build_album_view /
	# _build_settings_view），数据只读旗标与 GameUI，不碰 phone_ui。
	_icon_album = _make_icon(grid, "SkinIconAlbum", "album", "相册")
	_icon_settings = _make_icon(grid, "SkinIconSettings", "settings", "设置")
	_icon_album.pressed.connect(_open_album)
	_icon_settings.pressed.connect(_open_settings)

	# 中-2：主屏直接放下手机的入口（原先被主屏覆盖层盖住的
	# %PhoneCloseBtn 在主屏上不可达，只能绕联系人列表关）。走与
	# 备忘录图标相同的转发口径：emit 逻辑按钮的 pressed，行为与
	# 既有放下路径完全一致，phone_ui.gd 不动。
	var close_btn := Button.new()
	close_btn.name = "SkinClosePhoneBtn"
	close_btn.text = "放下手机"
	close_btn.custom_minimum_size = Vector2(0, 52)
	_skin_button(close_btn)
	close_btn.pressed.connect(func() -> void:
		(_phone.get_node("%PhoneCloseBtn") as Button).pressed.emit())
	vb.add_child(close_btn)

	_icon_chat.pressed.connect(func() -> void: _home_on = false)
	_icon_shop_btn.pressed.connect(func() -> void:
		_home_on = false
		(_phone.get_node("%ShopBtn") as Button).pressed.emit())
	_icon_drafts.pressed.connect(func() -> void:
		_home_on = false
		(_phone.get_node("%DraftsBtn") as Button).pressed.emit())
	_icon_memo.pressed.connect(_on_memo_pressed)
	_icon_memo.disabled = not _scene_root_has_notebook()
	if _icon_memo.disabled:
		_icon_memo.set_meta("skin_note", "暂无")
		_icon_memo.icon = ICON_TEX["memo_gray"]

	# 街景手机按钮上的未读红点（关屏状态也能看见新消息）。
	_badge_button = _make_badge(_phone.get_node("%PhoneButton") as Button, "SkinButtonBadge")


var _icon_chat: Button
var _icon_drafts: Button
var _icon_memo: Button
var _icon_album: Button
var _icon_settings: Button
var _badge_shop: Label


## icon_key 对应 ICON_TEX 的键（"chat"/"shop"/...）；start_disabled 的
## 图标（相册/设置）建时即禁用并直接挂置灰纹理。tile 圆角已画进 PNG，
## 四态 stylebox 全用 StyleBoxEmpty——再叠色块会双层圆角（接入说明）。
func _make_icon(grid: GridContainer, icon_name: String, icon_key: String, label_text: String, start_disabled: bool = false) -> Button:
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override("separation", 3)
	cell.custom_minimum_size = Vector2(72, 0)
	var btn := Button.new()
	btn.name = icon_name
	btn.text = ""
	btn.custom_minimum_size = Vector2(54, 54)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.expand_icon = true
	btn.set_meta("icon_key", icon_key)
	var empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("disabled", empty)
	btn.add_theme_stylebox_override("focus", empty)
	if start_disabled:
		btn.disabled = true
		btn.icon = ICON_TEX[icon_key + "_gray"]
	else:
		btn.icon = ICON_TEX[icon_key]
	cell.add_child(btn)
	var name_label := Label.new()
	name_label.text = label_text
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", Color(0.90, 0.91, 0.93))
	cell.add_child(name_label)
	grid.add_child(cell)
	return btn


func _scene_root() -> Node:
	var n: Node = self
	while n.get_parent() != null and n.get_parent() != get_tree().root:
		n = n.get_parent()
	return n


func _scene_root_has_notebook() -> bool:
	return _scene_root().has_method("open_notebook")


func _on_memo_pressed() -> void:
	var root: Node = _scene_root()
	if not root.has_method("open_notebook"):
		return
	(_phone.get_node("%PhoneCloseBtn") as Button).pressed.emit()
	root.call_deferred("open_notebook")


func _build_chat_skin() -> void:
	var chat_view: VBoxContainer = _phone.get_node("%ChatView")
	var chat_log: Label = _phone.get_node("%ChatLog")
	chat_log.visible = false
	chat_log.custom_minimum_size = Vector2.ZERO

	_chat_scroll = ScrollContainer.new()
	_chat_scroll.name = "SkinChatScroll"
	_chat_scroll.custom_minimum_size = Vector2(0, 205)
	_chat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bubble_margin := MarginContainer.new()
	bubble_margin.add_theme_constant_override("margin_left", 2)
	bubble_margin.add_theme_constant_override("margin_right", 12)
	bubble_margin.add_theme_constant_override("margin_top", 4)
	bubble_margin.add_theme_constant_override("margin_bottom", 4)
	bubble_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble_box = VBoxContainer.new()
	_bubble_box.name = "SkinBubbleBox"
	_bubble_box.add_theme_constant_override("separation", 8)
	_bubble_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble_margin.add_child(_bubble_box)
	_chat_scroll.add_child(bubble_margin)
	chat_view.add_child(_chat_scroll)
	chat_view.move_child(_chat_scroll, chat_log.get_index())

	_toast = Label.new()
	_toast.name = "SkinToast"
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 13)
	_toast.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	_toast.visible = false

	var input_row := HBoxContainer.new()
	input_row.name = "SkinInputRow"
	input_row.add_theme_constant_override("separation", 6)
	_input_box = LineEdit.new()
	_input_box.name = "SkinInputBox"
	_input_box.editable = false
	_input_box.placeholder_text = "说点什么…"
	_input_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_box.add_theme_font_size_override("font_size", 15)
	input_row.add_child(_input_box)
	var send_btn := Button.new()
	send_btn.text = "发送"
	send_btn.disabled = true
	input_row.add_child(send_btn)
	_theme_buttons(input_row)

	var choice_box: VBoxContainer = _phone.get_node("%ChatChoiceBox")
	chat_view.add_child(_toast)
	chat_view.move_child(_toast, choice_box.get_index() + 1)
	chat_view.add_child(input_row)
	chat_view.move_child(input_row, choice_box.get_index() + 2)

	# 联系人列表行高与左对齐（聊天应用的列表感）。行高 ≥52
	# （FIX4a 尺寸规范：列表行口径，含「放下手机」行）。
	var contacts: VBoxContainer = _phone.get_node("%ContactsView")
	for child: Node in contacts.get_children():
		if child is Button:
			(child as Button).custom_minimum_size = Vector2(0, 52)
			(child as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	# 子视图统一返回键 ≥104×52（FIX4a；文案「← 返回」与位置在
	# tscn 里已定版，皮层只补尺寸）。
	for back_name: String in ["%ChatBackBtn", "%DraftBackBtn", "%ShopBackBtn"]:
		(_phone.get_node(back_name) as Button).custom_minimum_size = Vector2(104, 52)


## 中-2（后半）：联系人视图纳入同一套皮——原先从子应用返回后露出
## 的是未皮肤化的整行按钮列表，与主屏/聊天/网购观感两套皮。最小
## 改法：加与网购「我的订单」同规格的标题行，各行按钮换成与网购
## 卡片同规格的行卡片（深底圆角、内边距）；行高 52 与左对齐已由
## _build_chat_skin 的联系人循环设定。「放下手机」行居中收尾。
## 纯表现层：按钮本体、信号与 phone_ui.gd 逻辑一律不动。
func _build_contacts_skin() -> void:
	var contacts: VBoxContainer = _phone.get_node("%ContactsView")
	var title := Label.new()
	title.name = "SkinContactsTitle"
	title.text = "联系人"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	contacts.add_child(title)
	contacts.move_child(title, 0)
	for child: Node in contacts.get_children():
		if child is Button:
			var btn := child as Button
			for state: String in ["normal", "hover", "pressed", "disabled"]:
				var sb := StyleBoxFlat.new()
				sb.bg_color = Color(0.13, 0.15, 0.18) if state in ["normal", "disabled"] else Color(0.17, 0.19, 0.23)
				sb.set_corner_radius_all(10)
				sb.content_margin_left = 12.0
				sb.content_margin_right = 12.0
				sb.content_margin_top = 6.0
				sb.content_margin_bottom = 6.0
				btn.add_theme_stylebox_override(state, sb)
	var close_btn: Button = _phone.get_node("%PhoneCloseBtn") as Button
	close_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_shop_skin() -> void:
	var shop_view: VBoxContainer = _phone.get_node("%ShopView")
	var orders_title := Label.new()
	orders_title.name = "SkinOrdersTitle"
	orders_title.text = "我的订单"
	orders_title.add_theme_font_size_override("font_size", 19)
	orders_title.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	var scroll: ScrollContainer = shop_view.get_node("ShopScroll")
	shop_view.add_child(orders_title)
	shop_view.move_child(orders_title, scroll.get_index())

	_cardify(shop_view, "%ShopMassagerBtn", "SkinCardMassager", Color(0.42, 0.33, 0.58))
	_cardify(shop_view, "%ShopRadioBtn", "SkinCardRadio", Color(0.58, 0.33, 0.33))
	_cardify(shop_view, "%ShopGiftBtn", "SkinCardGift", Color(0.33, 0.58, 0.40))


func _cardify(_shop_view: VBoxContainer, btn_unique: String, card_name: String, thumb_color: Color) -> void:
	# 按钮本身即卡片：高个头 + 左侧缩略色块（子节点，mouse 透传）。
	# 不重挂父节点——运行时 reparent 会丢唯一名注册（实测），而 phone_ui
	# 与全部既有断言都靠 % 唯一名定位这些按钮。
	var btn: Button = _phone.get_node(btn_unique)
	btn.custom_minimum_size = Vector2(0, 56)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.13, 0.15, 0.18) if state == "normal" else Color(0.17, 0.19, 0.23)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 62.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 6.0
		sb.content_margin_bottom = 6.0
		btn.add_theme_stylebox_override(state, sb)
	var thumb := Panel.new()
	thumb.name = card_name
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thumb_sb := StyleBoxFlat.new()
	thumb_sb.bg_color = thumb_color
	thumb_sb.set_corner_radius_all(7)
	thumb.add_theme_stylebox_override("panel", thumb_sb)
	thumb.anchor_left = 0.0
	thumb.anchor_top = 0.0
	thumb.anchor_right = 0.0
	thumb.anchor_bottom = 1.0
	thumb.offset_left = 5.0
	thumb.offset_top = 5.0
	thumb.offset_right = 51.0
	thumb.offset_bottom = -5.0
	btn.add_child(thumb)
	_shop_cards[card_name] = {"card": thumb, "btn": btn}


# --- 每帧轮询（只读逻辑状态，写表现状态） ---

## 低-7：手机与地图浮层互斥——开手机时若地图还开着先关地图，
## 免得手机面板叠在地图之上（章节场景无地图，has_method 守卫
## 跳过；关图走枢纽既有 close_map，与 QA1 守卫同口径）。
func _close_map_if_open() -> void:
	var root: Node = _scene_root()
	if root.has_method("close_map"):
		var map_panel: Node = root.get_node_or_null("%MapPanel")
		# MapPanel 是 CanvasLayer（非 CanvasItem），可见性走 get 读。
		if map_panel != null and bool(map_panel.get("visible")):
			root.call("close_map")


func _poll_panel() -> void:
	var open_now: bool = _panel.visible
	if open_now and not _was_panel_open:
		_home_on = true
		_rendered_text = ""
		_rendered_title = ""
		_close_map_if_open()
	_was_panel_open = open_now
	_skin_dim.visible = open_now
	# 回到主屏即收起相册/设置覆盖层（Home 条是唯一的返回路径）。
	if _home_on:
		_album_on = false
		_settings_on = false
	# 主屏/相册/设置覆盖层几何：状态栏以下、Home 条以上（三层同框）。
	if open_now and (_home_on or _album_on or _settings_on):
		var sb: Control = _panel.get_node("VBox/SkinStatusBar")
		var hb: Control = _panel.get_node("VBox/SkinHomeBar")
		var pr: Rect2 = _panel.get_global_rect()
		var top: float = sb.get_global_rect().end.y + 2.0
		var rect_pos := Vector2(pr.position.x + 8.0, top)
		var rect_size := Vector2(pr.size.x - 16.0, hb.get_global_rect().position.y - top - 4.0)
		_home_view.position = rect_pos
		_home_view.size = rect_size
		_album_view.position = rect_pos
		_album_view.size = rect_size
		_settings_view.position = rect_pos
		_settings_view.size = rect_size
	_home_view.visible = open_now and _home_on
	_album_view.visible = open_now and _album_on and not _home_on
	_settings_view.visible = open_now and _settings_on and not _home_on
	_refresh_status()
	_refresh_badges()


func _refresh_status() -> void:
	var t: String = _status_time_text()
	_status_time.text = t
	_home_clock.text = t
	_home_date.text = _home_date_text()
	_status_battery.text = "电量 63%" if _is_late() else "电量 86%"


func _is_late() -> bool:
	if bool(_phone.call("_is_ch6_mode")):
		return true
	if bool(_phone.get("round_mode")):
		return RoundSystem.period == 3
	return false


func _status_time_text() -> String:
	var log_text: String = (_phone.get_node("%ChatLog") as Label).text
	var re := RegEx.new()
	re.compile("（(\\d{1,2}:\\d{2})）")
	var matches: Array = re.search_all(log_text)
	if matches.size() > 0:
		return (matches[matches.size() - 1] as RegExMatch).get_string(1)
	var persisted: String = String(StoryState.get_flag("ch5_chat_log", ""))
	matches = re.search_all(persisted)
	if matches.size() > 0:
		return (matches[matches.size() - 1] as RegExMatch).get_string(1)
	return "21:07" if _is_late() else "14:03"


func _home_date_text() -> String:
	if bool(_phone.get("round_mode")):
		var period_names: Dictionary = {1: "时期一", 2: "时期二", 3: "时期三"}
		return "第 %d 回合 · %s" % [RoundSystem.current_round, String(period_names.get(RoundSystem.period, ""))]
	return "后来" if _is_late() else "夏天"


func _compute_unread() -> int:
	if bool(_phone.call("_is_ch6_mode")):
		return 0
	if StoryState.get_flag("ch5_chat_done", false):
		return 0
	var unread: int = 0
	var seen_step: int = int(StoryState.get_flag("ui_phone_seen_step", -1))
	if seen_step < 0:
		unread += 1
	if bool(_phone.get("round_mode")):
		var step: int = int(_phone.get("_chat_step"))
		var buy_round: int = int(StoryState.get_flag("phone_buy_round", RoundSystem.current_round))
		var seg2_round: int = mini(buy_round + 1, 21)
		if step == 0 and RoundSystem.current_round >= seg2_round:
			unread += 1
	return unread


func _refresh_badges() -> void:
	var unread: int = _compute_unread() if StoryState.get_flag("phone_unlocked", false) else 0
	_badge_chat.visible = unread > 0
	_badge_chat.text = str(unread)
	# 网购「新」角标（E6 §6.3）：解锁后未看过购物页时挂在购物图标
	# 上；手机按钮上的红点优先报聊天未读数，无未读时报「新」。
	var shop_new: bool = _shop_new()
	_badge_shop.visible = shop_new
	if unread > 0:
		_badge_button.visible = not _was_panel_open
		_badge_button.text = str(unread)
	elif shop_new:
		_badge_button.visible = not _was_panel_open
		_badge_button.text = "新"
	else:
		_badge_button.visible = false
	var drafts: int = draft_count()
	_badge_drafts.visible = drafts > 0
	_badge_drafts.text = str(drafts)
	if _draft_title != null:
		_draft_title.text = "草稿箱（%d）" % drafts if drafts > 0 else "草稿箱"
	_icon_shop_btn.disabled = not (_phone.get_node("%ShopBtn") as Button).visible
	_icon_shop_btn.icon = ICON_TEX["shop_gray"] if _icon_shop_btn.disabled else ICON_TEX["shop"]
	for key: String in _shop_cards:
		var entry: Dictionary = _shop_cards[key]
		(entry["card"] as Control).visible = (entry["btn"] as Button).visible


## 网购是否处于「新解锁未看」状态（E6 §6.3）：与聊天未读同一套
## ui_phone_seen_* 持久字段口径，不新增剧情旗标。时期二部分开放与
## 时期三全量开放各报一次新——看过全量前的购物页不算看过全量。
func _shop_new() -> bool:
	if not StoryState.get_flag("phone_unlocked", false):
		return false
	if not bool(_phone.call("_shop_open")):
		return false
	if bool(_phone.call("_shop_full")):
		return not StoryState.get_flag("ui_phone_seen_shop_full", false)
	return not StoryState.get_flag("ui_phone_seen_shop", false)


func _poll_views() -> void:
	# 在青梅聊天里停留即记已读（六章模式是回望，不记）。
	var chat_view: VBoxContainer = _phone.get_node("%ChatView")
	if chat_view.visible and _was_panel_open and not _home_on:
		if not bool(_phone.call("_is_ch6_mode")) and not StoryState.get_flag("ch5_chat_done", false):
			if String((_phone.get_node("%ChatTitle") as Label).text) == "青梅":
				var step: int = int(_phone.get("_chat_step"))
				if step > int(StoryState.get_flag("ui_phone_seen_step", -1)):
					StoryState.set_flag("ui_phone_seen_step", step)
	# 在购物页停留即记已看（E6 §6.3）：「新」角标随之消失；全量
	# 开放后第一次进购物页另记 full 已看。
	var shop_view: VBoxContainer = _phone.get_node("%ShopView")
	if shop_view.visible and _was_panel_open and not _home_on:
		if not StoryState.get_flag("ui_phone_seen_shop", false):
			StoryState.set_flag("ui_phone_seen_shop", true)
		if bool(_phone.call("_shop_full")) \
				and not StoryState.get_flag("ui_phone_seen_shop_full", false):
			StoryState.set_flag("ui_phone_seen_shop_full", true)


# --- 聊天气泡渲染 ---

func _poll_chat() -> void:
	var chat_view: VBoxContainer = _phone.get_node("%ChatView")
	var visible_now: bool = chat_view.visible and _was_panel_open and not _home_on
	if visible_now and not _chat_was_visible:
		_rendered_text = "" # 进聊天先整段重绘（历史不走输入中演出）
		_rendered_title = ""
	_chat_was_visible = visible_now
	if not visible_now:
		return
	var title: String = (_phone.get_node("%ChatTitle") as Label).text
	var text: String = (_phone.get_node("%ChatLog") as Label).text
	if title != _rendered_title:
		_full_render(title, text)
		return
	if text == _rendered_text:
		return
	if _rendered_text != "" and text.begins_with(_rendered_text):
		var chunk: String = text.substr(_rendered_text.length())
		_rendered_text = text
		_stage_append(_parse(chunk))
	else:
		_full_render(title, text)


func _full_render(title: String, text: String) -> void:
	_rendered_title = title
	_rendered_text = text
	_stage_queue.clear()
	_stage_mode = ""
	_hide_typing()
	_items.clear()
	_has_receipt = false
	_last_mine_col = null
	for child: Node in _bubble_box.get_children():
		child.queue_free()
	for item: Dictionary in _parse(text):
		_commit_item(item)
	_scroll_frames = 12


func _parse(text: String) -> Array:
	var out: Array = []
	for raw_line: String in text.split("\n"):
		var line: String = raw_line.strip_edges()
		if line == "":
			continue
		if line.begins_with("——"):
			out.append({"kind": "divider", "text": line, "caption": ""})
			continue
		if line == "（已读，没有回复。）":
			out.append({"kind": "receipt", "text": "", "caption": ""})
			continue
		if line.begins_with("（"):
			out.append({"kind": "note", "text": line, "caption": ""})
			continue
		var kind: String = ""
		var rest: String = ""
		if line.begins_with("我："):
			kind = "mine"
			rest = line.substr(2)
		else:
			for prefix: String in OTHER_PREFIXES:
				if line.begins_with(prefix):
					kind = "other"
					rest = line.substr(prefix.length())
					break
		if kind == "":
			out.append({"kind": "note", "text": line, "caption": ""})
			continue
		var caption: String = ""
		# 行首时间括注（她：（两个多小时后）……）。
		if rest.begins_with("（"):
			var close_idx: int = rest.find("）")
			if close_idx > 0:
				var inner: String = rest.substr(1, close_idx - 1)
				if inner.length() <= 8 and (inner.contains("后") or inner.contains(":") or inner.contains("天") or inner == "秒回"):
					caption = inner
					rest = rest.substr(close_idx + 1)
		# 行尾时间戳（……。（14:02））。
		if rest.ends_with("）") and rest.contains("（"):
			var open_idx: int = rest.rfind("（")
			var inner: String = rest.substr(open_idx + 1, rest.length() - open_idx - 2)
			if inner.contains(":") or inner.contains("天") or inner == "秒回":
				caption = inner
				rest = rest.substr(0, open_idx)
		out.append({"kind": kind, "text": rest, "caption": caption})
	return out


func _stage_append(new_items: Array) -> void:
	if new_items.is_empty():
		return
	# 对方消息先进「正在输入…」；已读回执先进停顿；其余直接落字。
	var has_other: bool = false
	for item: Dictionary in new_items:
		if String(item["kind"]) == "other":
			has_other = true
	if has_other and _stage_mode == "":
		_stage_mode = "typing"
		_stage_t = 0.0
		_show_typing()
	for item: Dictionary in new_items:
		_stage_queue.append(item)
	if not has_other and _stage_mode == "":
		_flush_stage()


func _poll_stage(delta: float) -> void:
	if _stage_mode == "typing":
		_stage_t += delta
		if _typing_label != null:
			var dots: int = 1 + int(_stage_t * 2.4) % 3
			_typing_label.text = "•".repeat(dots)
		if _stage_t >= TYPING_SECONDS:
			_stage_mode = ""
			_hide_typing()
			_flush_stage()
	elif _stage_mode == "receipt_wait":
		_stage_t += delta
		if _stage_t >= RECEIPT_DELAY:
			_stage_mode = ""
			_flush_stage()


func _flush_stage() -> void:
	while not _stage_queue.is_empty():
		var item: Dictionary = _stage_queue[0]
		if String(item["kind"]) == "receipt":
			# 已读先亮出来，「没有回复。」的旁白停一拍再落（干等演出）。
			_stage_queue.pop_front()
			_commit_receipt(false)
			_stage_queue.push_front({"kind": "note", "text": "（没有回复。）", "caption": ""})
			_stage_mode = "receipt_wait"
			_stage_t = 0.0
			break
		_stage_queue.pop_front()
		_commit_item(item)
	_scroll_frames = 12


func _show_typing() -> void:
	_hide_typing()
	_typing_row = HBoxContainer.new()
	_typing_row.name = "SkinTyping"
	_typing_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.93, 0.94)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", sb)
	_typing_label = Label.new()
	_typing_label.text = "•"
	_typing_label.add_theme_font_size_override("font_size", 16)
	_typing_label.add_theme_color_override("font_color", Color(0.45, 0.47, 0.50))
	panel.add_child(_typing_label)
	_typing_row.add_child(panel)
	_bubble_box.add_child(_typing_row)
	_scroll_frames = 12


func _hide_typing() -> void:
	if _typing_row != null and is_instance_valid(_typing_row):
		_typing_row.queue_free()
	_typing_row = null
	_typing_label = null


func _commit_item(item: Dictionary) -> void:
	var kind: String = String(item["kind"])
	if kind == "receipt":
		_commit_receipt(true)
		return
	_items.append(item)
	match kind:
		"divider", "note":
			var label := Label.new()
			label.text = String(item["text"])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", 12 if kind == "divider" else 13)
			label.add_theme_color_override("font_color", Color(0.62, 0.66, 0.71))
			_bubble_box.add_child(label)
		"mine", "other":
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_END if kind == "mine" else BoxContainer.ALIGNMENT_BEGIN
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 2)
			var panel := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.55, 0.78, 0.42) if kind == "mine" else Color(0.93, 0.93, 0.94)
			sb.set_corner_radius_all(10)
			sb.set_content_margin_all(8)
			panel.add_theme_stylebox_override("panel", sb)
			var label := Label.new()
			label.text = String(item["text"])
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.add_theme_font_size_override("font_size", 15)
			label.add_theme_color_override("font_color", Color(0.10, 0.12, 0.08) if kind == "mine" else Color(0.13, 0.14, 0.15))
			var est: float = clampf(24.0 + float(String(item["text"]).length()) * 15.0, 44.0, 248.0)
			label.custom_minimum_size = Vector2(est, 0)
			panel.add_child(label)
			col.add_child(panel)
			var caption: String = String(item["caption"])
			if caption != "":
				var cap := Label.new()
				cap.text = caption
				cap.add_theme_font_size_override("font_size", 12)
				cap.add_theme_color_override("font_color", Color(0.60, 0.64, 0.69))
				cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if kind == "mine" else HORIZONTAL_ALIGNMENT_LEFT
				col.add_child(cap)
			row.add_child(col)
			_bubble_box.add_child(row)
			if kind == "mine":
				_last_mine_col = col


func _commit_receipt(with_note: bool) -> void:
	_has_receipt = true
	_items.append({"kind": "receipt", "text": "已读", "caption": ""})
	if _last_mine_col != null:
		var label := Label.new()
		label.name = "SkinReceipt"
		label.text = "已读"
		label.add_theme_font_size_override("font_size", 12)
		label.add_theme_color_override("font_color", Color(0.60, 0.64, 0.69))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_last_mine_col.add_child(label)
	if with_note:
		var note := Label.new()
		note.text = "（没有回复。）"
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", Color(0.62, 0.66, 0.71))
		_bubble_box.add_child(note)
	_scroll_frames = 12


func _poll_scroll() -> void:
	if _scroll_frames > 0 and _chat_scroll != null and _chat_scroll.visible:
		_scroll_frames -= 1
		_chat_scroll.scroll_vertical = int(_chat_scroll.get_v_scroll_bar().max_value)


# --- 打字-删除动画 + 草稿提示 ---

func _poll_unsent(delta: float) -> void:
	var changed_flag: String = ""
	for f: String in UNSENT_FLAGS:
		var now: bool = bool(StoryState.get_flag(f, false))
		if now and not bool(_unsent_state.get(f, false)):
			changed_flag = f
		_unsent_state[f] = now
	if changed_flag != "" and UNSENT_TYPED_TEXT.has(changed_flag):
		var chat_view: VBoxContainer = _phone.get_node("%ChatView")
		if chat_view.visible and _was_panel_open and not _home_on:
			_anim = {"text": String(UNSENT_TYPED_TEXT[changed_flag]), "phase": "type", "t": 0.0, "shown": 0}
			# 打字声（P8）：打字-删除演出全程由 AudioDirector 循环供声，
			# 动画结束（del 相位走完）时在下方关停。
			AudioDirector.set_typing_active(true)
	if _anim.is_empty():
		return
	_anim["t"] = float(_anim["t"]) + delta
	var text: String = String(_anim["text"])
	var total: int = text.length()
	match String(_anim["phase"]):
		"type":
			var n: int = mini(total, int(float(_anim["t"]) / 0.045))
			_input_box.text = text.substr(0, n)
			if n >= total:
				_anim["phase"] = "hold"
				_anim["t"] = 0.0
		"hold":
			if float(_anim["t"]) >= 0.55:
				_anim["phase"] = "del"
				_anim["t"] = 0.0
		"del":
			var left: int = maxi(0, total - int(float(_anim["t"]) / 0.03))
			_input_box.text = text.substr(0, left)
			if left <= 0:
				_anim.clear()
				AudioDirector.set_typing_active(false)
				_input_box.text = ""
				_toast.text = "已存入草稿箱"
				_toast.visible = true
				_toast.modulate = Color(1, 1, 1, 1)
				_toast_t = 1.6


func _poll_toast(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.6:
			_toast.modulate = Color(1, 1, 1, clampf(_toast_t / 0.6, 0.0, 1.0))
		if _toast_t <= 0.0:
			_toast.visible = false


# --- 相册（E6，扩充方案 §6.1）：由空壳变内容 ---

## 照片卡全部由既有旗标派生（不新增旗标）：拍没拍过由旗标决定，
## 未拍的位置留空位。缩略图不用新画的「照片图」——是游戏里真实
## 存在过的场景图裁切（AtlasTexture 区域，纹理 1728×648 坐标）。
## 母亲没有照片条目：翻遍相册没有一张她，不写明，让玩家自己发现。
const ALBUM_ENTRIES: Array = [
	{"flag": "gain_ch5_job", "tex": "res://assets/sprites/scene/county_bg.png",
		"region": Rect2(400, 200, 480, 270),
		"caption": "打工的店门口。办卡那天，店员给拍的，糊了。"},
	{"flag": "ch5_farewell", "tex": "res://assets/sprites/scene/station_bg.png",
		"region": Rect2(650, 110, 560, 300),
		"caption": "站台。她上车前。隔得远，看不清脸。"},
	{"flag": "ch6_visit_done", "tex": "res://assets/sprites/scene/hospital_bg.png",
		"region": Rect2(330, 170, 540, 290),
		"caption": "病房窗台的钥匙。去看他的时候拍的。钥匙还在窗台上。"},
	{"flag": "game_completed", "tex": "res://assets/sprites/scene/room_bg.png",
		"region": Rect2(520, 140, 520, 300),
		"caption": "落灰的杯子。还在老屋的窗台上。"},
]
const ALBUM_EMPTY_TEXT: String = "（还没有这张照片。）"

var _album_on: bool = false
var _album_view: PanelContainer
var _album_box: VBoxContainer
var _settings_on: bool = false
var _settings_view: PanelContainer
var _set_speed_btns: Dictionary = {} # float -> Button
var _set_volume_slider: HSlider
var _set_fullscreen_btn: Button
var _set_mute_btn: Button
var _set_partner_note: Label


# --- 对外查询（测试与调试用，均为只读） ---

func album_is_open() -> bool:
	return _album_on and _was_panel_open and not _home_on


func settings_is_open() -> bool:
	return _settings_on and _was_panel_open and not _home_on


func album_taken_count() -> int:
	var n: int = 0
	for entry: Dictionary in ALBUM_ENTRIES:
		if StoryState.get_flag(String(entry["flag"]), false):
			n += 1
	return n


## 每张照片卡的已拍状态（池序，与 ALBUM_ENTRIES 一一对应）。
func album_card_taken() -> Array:
	var out: Array = []
	for entry: Dictionary in ALBUM_ENTRIES:
		out.append(bool(StoryState.get_flag(String(entry["flag"]), false)))
	return out


func shop_new_active() -> bool:
	return _inited and _shop_new()


func _overlay_view(view_name: String) -> PanelContainer:
	var view := PanelContainer.new()
	view.name = view_name
	var wall := StyleBoxFlat.new()
	wall.bg_color = Color(0.13, 0.17, 0.22)
	wall.set_corner_radius_all(18)
	wall.set_content_margin_all(14)
	view.add_theme_stylebox_override("panel", wall)
	view.visible = false
	_phone.add_child(view)
	return view


func _overlay_title(parent: VBoxContainer, title_name: String, text: String) -> void:
	var title := Label.new()
	title.name = title_name
	title.text = text
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(0.91, 0.92, 0.93))
	parent.add_child(title)


func _build_album_view() -> void:
	_album_view = _overlay_view("SkinAlbumView")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_album_view.add_child(vb)
	_overlay_title(vb, "SkinAlbumTitle", "相册")
	var scroll := ScrollContainer.new()
	scroll.name = "SkinAlbumScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_album_box = VBoxContainer.new()
	_album_box.name = "SkinAlbumBox"
	_album_box.add_theme_constant_override("separation", 12)
	_album_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_album_box)


func _open_album() -> void:
	_settings_on = false
	_album_on = true
	_home_on = false
	_refresh_album()


## 按当前旗标重建照片卡列表：已拍 = 场景裁切 + 一句说明；未拍 =
## 同尺寸空位（拍没拍过是信息，位置先占住）。
func _refresh_album() -> void:
	for child: Node in _album_box.get_children():
		_album_box.remove_child(child)
		child.queue_free()
	for i: int in ALBUM_ENTRIES.size():
		var entry: Dictionary = ALBUM_ENTRIES[i]
		var card := VBoxContainer.new()
		card.name = "SkinAlbumCard%d" % i
		card.add_theme_constant_override("separation", 4)
		if StoryState.get_flag(String(entry["flag"]), false):
			var atlas := AtlasTexture.new()
			atlas.atlas = load(String(entry["tex"])) as Texture2D
			atlas.region = entry["region"]
			var photo := TextureRect.new()
			photo.name = "SkinAlbumPhoto"
			photo.texture = atlas
			photo.custom_minimum_size = Vector2(352, 150)
			photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			card.add_child(photo)
			var caption := Label.new()
			caption.name = "SkinAlbumCaption"
			caption.text = String(entry["caption"])
			caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			caption.add_theme_font_size_override("font_size", 13)
			caption.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
			card.add_child(caption)
		else:
			var empty := PanelContainer.new()
			empty.name = "SkinAlbumEmpty"
			empty.custom_minimum_size = Vector2(352, 150)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.09, 0.11, 0.14)
			sb.set_border_width_all(1)
			sb.border_color = Color(0.25, 0.29, 0.34)
			sb.set_corner_radius_all(8)
			empty.add_theme_stylebox_override("panel", sb)
			var lab := Label.new()
			lab.text = ALBUM_EMPTY_TEXT
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lab.add_theme_font_size_override("font_size", 13)
			lab.add_theme_color_override("font_color", Color(0.50, 0.55, 0.60))
			empty.add_child(lab)
			card.add_child(empty)
		_album_box.add_child(card)


# --- 设置（E6，扩充方案 §6.2）：接现成系统，不新造 ---

func _build_settings_view() -> void:
	_settings_view = _overlay_view("SkinSettingsView")
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_settings_view.add_child(vb)
	_overlay_title(vb, "SkinSettingsTitle", "设置")

	var speed_label := Label.new()
	speed_label.text = "文字速度"
	speed_label.add_theme_font_size_override("font_size", 15)
	speed_label.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
	vb.add_child(speed_label)
	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 8)
	vb.add_child(speed_row)
	var speed_defs: Array = [[0.5, "慢", "SkinSetSpeedSlow"], [1.0, "常", "SkinSetSpeedNormal"], [2.0, "快", "SkinSetSpeedFast"]]
	for def: Array in speed_defs:
		var value: float = float(def[0])
		var btn := Button.new()
		btn.name = String(def[2])
		btn.text = String(def[1])
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(72, 44)
		_skin_button(btn)
		btn.pressed.connect(func() -> void:
			GameUI.set_text_speed(value)
			_refresh_settings())
		speed_row.add_child(btn)
		_set_speed_btns[value] = btn

	var volume_label := Label.new()
	volume_label.text = "主音量"
	volume_label.add_theme_font_size_override("font_size", 15)
	volume_label.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
	vb.add_child(volume_label)
	_set_volume_slider = HSlider.new()
	_set_volume_slider.name = "SkinSetVolume"
	_set_volume_slider.min_value = 0.0
	_set_volume_slider.max_value = 100.0
	_set_volume_slider.step = 1.0
	_set_volume_slider.custom_minimum_size = Vector2(0, 36)
	_set_volume_slider.value_changed.connect(func(v: float) -> void:
		GameUI.set_volume(v / 100.0))
	vb.add_child(_set_volume_slider)

	_set_fullscreen_btn = Button.new()
	_set_fullscreen_btn.name = "SkinSetFullscreen"
	_set_fullscreen_btn.custom_minimum_size = Vector2(0, 48)
	_skin_button(_set_fullscreen_btn)
	_set_fullscreen_btn.pressed.connect(func() -> void:
		GameUI.set_fullscreen(not GameUI.fullscreen)
		_refresh_settings())
	vb.add_child(_set_fullscreen_btn)

	var mute_label := Label.new()
	mute_label.text = "静音"
	mute_label.add_theme_font_size_override("font_size", 15)
	mute_label.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
	vb.add_child(mute_label)
	var mute_desc := Label.new()
	mute_desc.text = "只关消息声和打字声，音乐和环境声照常。"
	mute_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mute_desc.add_theme_font_size_override("font_size", 13)
	mute_desc.add_theme_color_override("font_color", Color(0.55, 0.60, 0.65))
	vb.add_child(mute_desc)
	_set_mute_btn = Button.new()
	_set_mute_btn.name = "SkinSetMute"
	_set_mute_btn.custom_minimum_size = Vector2(0, 48)
	_skin_button(_set_mute_btn)
	_set_mute_btn.pressed.connect(func() -> void:
		GameUI.set_sfx_muted(not GameUI.sfx_muted)
		_refresh_settings())
	vb.add_child(_set_mute_btn)

	# C 线小字（§6.2）：她的手机永远静音——仅 C 线伴侣置位后出现，
	# 玩家亲手拨这个开关时被轻轻点一下。不点名、不解释。
	_set_partner_note = Label.new()
	_set_partner_note.name = "SkinSetPartnerNote"
	_set_partner_note.text = "她的手机，好像一直是静音。"
	_set_partner_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_partner_note.add_theme_font_size_override("font_size", 13)
	_set_partner_note.add_theme_color_override("font_color", Color(0.55, 0.60, 0.65))
	_set_partner_note.visible = false
	vb.add_child(_set_partner_note)

	# 与暂停菜单同源：那边改了，这边打开时读到的也是新值。
	GameUI.settings_changed.connect(_refresh_settings)
	_refresh_settings()


func _open_settings() -> void:
	_album_on = false
	_settings_on = true
	_home_on = false
	_refresh_settings()


func _refresh_settings() -> void:
	if _set_speed_btns.is_empty():
		return
	for value: Variant in _set_speed_btns:
		(_set_speed_btns[value] as Button).set_pressed_no_signal(
			is_equal_approx(GameUI.text_speed, float(value)))
	_set_volume_slider.set_value_no_signal(GameUI.volume * 100.0)
	_set_fullscreen_btn.text = "全屏：开" if GameUI.fullscreen else "全屏：关"
	_set_mute_btn.text = "静音：开" if GameUI.sfx_muted else "静音：关"
	_set_partner_note.visible = String(StoryState.get_flag("ending_partner", "")) == "C"
