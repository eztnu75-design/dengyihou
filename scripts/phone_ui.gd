extends CanvasLayer
## 手机界面（第五章解锁，购物与手机系统设计 v1）。
##
## 范围：联系人列表、与青梅的第一组聊天（脚本化推进：回复速度的时间戳
## 变化——秒回 → 隔日；一次「打字-删除」互动，未发出的
## 话置 msg_unsent_ch5_1 并存进草稿箱；发送选项含「已读不回」形态）、
## 草稿箱查看（S8 起全量：五章一条 + 六章四条 + 未寄出包裹）、兄弟/同学
## 的静态对话。不做自由输入、通话、相册（后续再议）。
##
## 网购（S8，状态机在 scripts/shop_system.gd，本脚本只渲染）：入口在
## 联系人列表的「网购」按钮，五章末（ch5_chat_done 后）解锁、六章全程
## 可用。五章只有按摩仪一件（可亲手下单）；六章另有收音机与「给她寄
## 点东西」的下单-取消循环。物流靠章节节拍推进，不用真实时间。
##
## 第六章聊天（S8 补「打字-删除」机会）：四位联系人的静态回望各带一次
## 发送/打字-删除二选一（CH6_CHOICES），删掉的置 msg_unsent_ch6_* 并进
## 草稿箱——与五章那条合计，E-E 的 unsent 机会共 6 处（见数值草案 v2）。
##
## 入口：街景右下角「手机」按钮，phone_unlocked 置位后才出现（导演与本脚本
## 都以该旗标为准，解锁前无入口）。聊天推进到「她明天上午走」的通知后置
## ch5_chat_done 并发 chat_finished 信号，导演据此进入对撞那天上午。
## 玩家移动锁定由导演按 panel_open 统一处理。

signal chat_finished

const STEP0_LOG: String = "—— 买手机那天 ——\n我：我买手机了，这个号。（14:02）\n青梅：呀，你也有手机了！（14:02）\n青梅：存好了。以后找你，方便了。（14:03）"
const STEP1_ADD: String = "\n\n—— 三天后 ——\n我：巷口那帮小孩还问，你什么时候再来教他们。（20:14）\n青梅：刚看见，这边事情多。（第二天 08:31）\n青梅：你替我跟他们说，好好读书。\n青梅：我弟秋天就上初中了，这阵子得意得很，张口闭口说自己是大人了。"
const CHOICE_A_ADD: String = "\n\n我：你什么时候回来？\n（已读，没有回复。）"
const CHOICE_B_ADD: String = "\n\n我：外头不比家里，照顾好自己。\n青梅：嗯，你也是。（第二天）"
const CHOICE_C_ADD: String = "\n\n（他打了一行字，看了一会儿，又一个字一个字删掉了。）"
const STEP3_ADD: String = "\n\n—— 今天 07:16 ——\n青梅：跟你说一声，明天上午的车，我去外地了。\n青梅：亲事，家里定下了。"
const DRAFT_TEXT: String = "我不想你走。"
const BROTHER_LOG: String = "—— 置顶 ——\n兄弟：车修好了，下回带你跑趟远的，兜风。\n我：行，你骑慢点。"
const CLASSMATE_LOG: String = "同学：录取了啊！请客请客。\n我：一定。开学前聚。"

# --- 第六章模式（ch6_open_done 置位后生效；第五章流程不受影响） ---
# 青梅的回复退化为节日群发、兄弟的对话框冻结在事故前最后一条——疏远与
# 停滞全在聊天记录本身里，不写旁白（购物与手机系统设计 v1「回复速度即关系」）。
const CH6_QINGMEI_LOG: String = "—— 大学那几年 ——\n青梅：我在这边挺好的，娃儿们也可爱。\n我：那就好。照顾好自己。\n\n—— 后来 ——\n青梅：【群发】新年快乐！祝您和家人身体健康，万事如意，心想事成。\n青梅：【群发】中秋快乐，阖家团圆，记得吃月饼。\n（这两年，她的消息只剩下节日群发。名单里几百个人，他是其中一个。）"
const CH6_BROTHER_LOG: String = "—— 置顶 ——\n兄弟：车修好了，下回带你跑趟远的，兜风。\n我：行，你骑慢点。\n\n（对话框停在这里。事故以后，再没有新消息进来。这条对话，他没删，也没取消置顶。）"
const CH6_PARTNER_LOG: String = "我：在吗？刚看到你消息。（秒回）\n她：（两个多小时后）刚看见。手机一直静音，没听见。\n我：没事，不急。\n（她看手机是定时的，他回消息是立刻的。这一点，两个人谁都没改。）"

## 草稿箱全量条目（flag → 展示文本）：没发出去的话按置位先后无序排列，
## 与结局回响清单「没说出口的」栏同源（清单侧口径见 ending_system.gd）。
const DRAFT_ENTRIES: Array = [
	["msg_unsent_ch5_1", "【未发送】我不想你走。\n（给青梅的话，写好了，又删掉了。）"],
	["msg_unsent_ch6_brother", "【未发送】你醒了，咱们再去跑一趟远的。\n（给兄弟的话——他看不见。）"],
	["msg_unsent_ch6_qingmei", "【未发送】巷口的黑板还在，就是字不是你的了。\n（给青梅的话。）"],
	["msg_unsent_ch6_classmate", "【未发送】那个证，我今年一定去考。\n（给同学的话。）"],
	["msg_unsent_ch6_partner", "【未发送】有些事，我不知道怎么跟你开口。\n（给她的话。）"],
	["msg_unsent_shop_gift", "【未寄出】给她的包裹——地址是旧的，订单取消了。"],
]

## 第六章四位联系人的「发送 / 打字-删除」二选一（每人一次）。
## send = 真发出去（各有下文）；C = 打字-删除（置 unsent 旗标进草稿箱）。
const CH6_CHOICES: Dictionary = {
	"brother": {
		"done": "ch6_brother_msg_done", "unsent_flag": "msg_unsent_ch6_brother",
		"send_text": "我过得挺好", "send_add": "\n\n我：我过得挺好。\n（没有回复。也不会再有。）",
		"del_text": "（打字……）你醒了，咱们再去跑一趟远的。",
		"del_add": "\n\n（他打了一行字，看了很久，一个字一个字删掉了。）",
	},
	"qingmei": {
		"done": "ch6_qingmei_msg_done", "unsent_flag": "msg_unsent_ch6_qingmei",
		"send_text": "新年快乐，照顾好自己", "send_add": "\n\n我：新年快乐，照顾好自己。\n青梅：同乐。\n（是单独回的，还是群发里顺带的一条，看不出来。）",
		"del_text": "（打字……）巷口的黑板还在，就是字不是你的了。",
		"del_add": "\n\n（他打了一行字，看了很久，一个字一个字删掉了。）",
	},
	"classmate": {
		"done": "ch6_classmate_msg_done", "unsent_flag": "msg_unsent_ch6_classmate",
		"send_text": "有空再聚", "send_add": "\n\n我：有空再聚。\n同学：行，你定时间。\n（时间一直没定下来。）",
		"del_text": "（打字……）那个证，我今年一定去考。",
		"del_add": "\n\n（他打了一行字，看了很久，一个字一个字删掉了。）",
	},
	"partner": {
		"done": "ch6_partner_msg_done", "unsent_flag": "msg_unsent_ch6_partner",
		"send_text": "没事，刚忙完", "send_add": "\n\n我：没事，刚忙完。\n（她那边没动静。手机是静音的。回不回，看她什么时候看手机。）",
		"del_text": "（打字……）有些事，我不知道怎么跟你开口。",
		"del_add": "\n\n（输入框里的字停了很久。最后，他按了删除。）",
	},
}

var panel_open: bool = false
## 对话进行中（DialogueManager 信号跟踪，QA1）：对话中不开手机、
## 不显示手机按钮——原先手机面板能盖在事件对话上打开。
var _dialogue_active: bool = false
## 回合制模式（R4）：回合枢纽场景在 _ready 时置 true。聊天推进改按回合
## （段与段之间隔回合开放，见 _seg2_round / _seg3_round），网购解锁与
## 全量口径改按时期/回合判定。章节制场景（act5/act6）不置此标记，
## 行为与 S5/S8 原口径完全一致。
var round_mode: bool = false
var _chat_step: int = 0
var _chat_log_text: String = ""
var _current_view: String = "contacts"
var _ch6_choice_who: String = ""
var _ch6_extra: Dictionary = {}
var _shop_status: String = ""

@onready var phone_button: Button = %PhoneButton
@onready var phone_panel: PanelContainer = %PhonePanel
@onready var contacts_view: VBoxContainer = %ContactsView
@onready var chat_view: VBoxContainer = %ChatView
@onready var draft_view: VBoxContainer = %DraftView
@onready var shop_view: VBoxContainer = %ShopView
@onready var chat_title: Label = %ChatTitle
@onready var chat_log: Label = %ChatLog
@onready var chat_next_btn: Button = %ChatNextBtn
@onready var chat_choice_box: VBoxContainer = %ChatChoiceBox
@onready var draft_log: Label = %DraftLog
@onready var shop_btn: Button = %ShopBtn
@onready var shop_savings: Label = %ShopSavings
@onready var shop_log: Label = %ShopLog
@onready var shop_massager_btn: Button = %ShopMassagerBtn
@onready var shop_radio_btn: Button = %ShopRadioBtn
@onready var shop_gift_btn: Button = %ShopGiftBtn


func _ready() -> void:
	phone_panel.visible = false
	phone_button.visible = false
	# QA2-12：订单说明行是长句（如按摩仪下单成功那句），原先单行
	# 不换行、右半截冲出手机框；开自动换行让它在框内折行。
	shop_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DialogueManager.dialogue_started.connect(func(_r: DialogueResource) -> void: _dialogue_active = true)
	DialogueManager.dialogue_ended.connect(func(_r: DialogueResource) -> void: _dialogue_active = false)
	phone_button.pressed.connect(open_phone)
	%PhoneCloseBtn.pressed.connect(close_phone)
	%ContactQingmeiBtn.pressed.connect(func() -> void: _show_chat("qingmei"))
	%ContactBrotherBtn.pressed.connect(func() -> void: _show_chat("brother"))
	%ContactClassmateBtn.pressed.connect(func() -> void: _show_chat("classmate"))
	# 伴侣联系人按钮只存在于第六章场景（第五章场景无此节点，空守卫跳过）。
	var partner_btn: Node = get_node_or_null("%ContactPartnerBtn")
	if partner_btn != null:
		(partner_btn as Button).pressed.connect(func() -> void: _show_chat("partner"))
	%DraftsBtn.pressed.connect(_show_drafts)
	%ChatBackBtn.pressed.connect(_show_contacts)
	%DraftBackBtn.pressed.connect(_show_contacts)
	shop_btn.pressed.connect(_show_shop)
	%ShopBackBtn.pressed.connect(_show_contacts)
	shop_massager_btn.pressed.connect(_on_shop_massager)
	shop_radio_btn.pressed.connect(_on_shop_radio)
	shop_gift_btn.pressed.connect(_on_shop_gift)
	chat_next_btn.pressed.connect(_on_chat_next)
	%ChatChoiceABtn.pressed.connect(func() -> void: _on_chat_choice("A"))
	%ChatChoiceBBtn.pressed.connect(func() -> void: _on_chat_choice("B"))
	%ChatChoiceCBtn.pressed.connect(func() -> void: _on_chat_choice("C"))


func _process(_delta: float) -> void:
	# 解锁前无入口：按钮只在 phone_unlocked 后出现；对话中同样不出现（QA1）。
	if not panel_open:
		phone_button.visible = StoryState.get_flag("phone_unlocked", false) and not _dialogue_active


func open_phone() -> void:
	if _dialogue_active:
		return
	panel_open = true
	phone_panel.visible = true
	phone_button.visible = false
	_show_contacts()


func close_phone() -> void:
	# QA2-02：五章青梅会话通知已读完（step>=4）时，关手机同样算收束——
	# 原先只有会话内「放下手机」按钮置位 ch5_chat_done，玩家用关闭/返回
	# 退出会永久卡在自由时段且零提示。
	_maybe_finish_ch5_chat()
	panel_open = false
	phone_panel.visible = false


## 五章青梅聊天收束（QA2-02）：通知读完后任一退出路径都完成阶段。
## 导演侧时段卡仍以「手机已放下」为门（street_ch5._process 查
## panel_open），此处只置位旗标+发信号，呈现时序不变。
func _maybe_finish_ch5_chat() -> void:
	if StoryState.get_flag("ch5_chat_done", false):
		return
	if _is_ch6_mode():
		return
	if _chat_step >= 4:
		_finish_ch5_chat()


func _finish_ch5_chat() -> void:
	StoryState.set_flag("ch5_chat_done", true)
	_persist_ch5_chat()
	chat_finished.emit()


func _show_view(view: String) -> void:
	_current_view = view
	contacts_view.visible = view == "contacts"
	chat_view.visible = view == "chat"
	draft_view.visible = view == "drafts"
	shop_view.visible = view == "shop"


## 网购入口是否开放。章节制：五章末（聊天收束后）解锁、六章全程可用。
## 回合制（R4，方案第二节/第五节）：时期二回合 21 起开放（本时期只卖
## 按摩仪），时期三全量——不再绑定聊天收束（一上午的对撞不等聊天）。
func _shop_open() -> bool:
	if round_mode:
		if not StoryState.get_flag("phone_unlocked", false):
			return false
		return RoundSystem.period == 3 \
			or (RoundSystem.period == 2 and RoundSystem.current_round >= 21)
	return _is_ch6_mode() or StoryState.get_flag("ch5_chat_done", false)


## 网购是否全量（收音机/茶叶可见）。章节制看六章模式；回合制看时期三。
func _shop_full() -> bool:
	if round_mode:
		return RoundSystem.period == 3
	return _is_ch6_mode()


func _show_contacts() -> void:
	# QA2-02：从会话点「← 返回」回联系人同样是退出路径，通知已读完即收束。
	_maybe_finish_ch5_chat()
	_show_view("contacts")
	# 伴侣联系人：第六章且已确认伴侣（ending_partner 已置）才出现在列表里。
	var partner_btn: Node = get_node_or_null("%ContactPartnerBtn")
	if partner_btn != null:
		(partner_btn as Button).visible = _is_ch6_mode() and StoryState.get_flag("ending_partner", "") != ""
	shop_btn.visible = _shop_open()


## 第六章模式：时间跳跃已发生（ch6_open_done），聊天记录换成六章状态。
func _is_ch6_mode() -> bool:
	return StoryState.get_flag("ch6_open_done", false)


## 聊天状态持久化（QA1 修复）：聊天进度原先只活在本实例变量里，
## 切场景/回标题再回来，五章聊天从第一步重播、六章做过的选择下文
## 从记录里消失（旗标与草稿箱却都在，几处口径互相矛盾）。改为每次
## 变更同步落 StoryState（随存档走、开新周目随旗标清空），实例变量
## 为空时从旗标恢复。
func _persist_ch5_chat() -> void:
	StoryState.set_flag("ch5_chat_step", _chat_step)
	StoryState.set_flag("ch5_chat_log", _chat_log_text)


func _ch6_extra_for(who: String) -> String:
	if _ch6_extra.has(who):
		return String(_ch6_extra[who])
	return String(StoryState.get_flag("ch6_extra_" + who, ""))


func _show_drafts() -> void:
	_show_view("drafts")
	var lines: Array = []
	for entry: Array in DRAFT_ENTRIES:
		if StoryState.get_flag(String(entry[0]), false):
			lines.append(String(entry[1]))
	draft_log.text = "\n\n".join(lines) if lines.size() > 0 else "（草稿箱是空的。）"


## 打开某个联系人的对话。青梅走脚本化推进；兄弟/同学为静态回响（只读）。
## 第六章模式下三人（含伴侣）均为静态回响，并置对应查看旗标供六章导演收束。
func _show_chat(who: String) -> void:
	_show_view("chat")
	chat_choice_box.visible = false
	_ch6_choice_who = ""
	if _is_ch6_mode():
		chat_next_btn.visible = false
		match who:
			"qingmei":
				chat_title.text = "青梅"
				chat_log.text = CH6_QINGMEI_LOG
				StoryState.set_flag("ch6_qingmei_mass_seen", true)
			"brother":
				chat_title.text = "兄弟"
				chat_log.text = CH6_BROTHER_LOG
				StoryState.set_flag("ch6_brother_frozen_seen", true)
				# 门槛 M-5b（G4，成长设计稿 §2）：心智 ≥5 的回望
				# 质地——翻到冻结的对话框，他这回什么都没打，只
				# 是停了很久才划走。纯显示层追加：不置任何
				# unsent / done 旗标、不进 _ch6_extra 持久层，与
				# E-E 的 unsent 计数严格隔离（断言锁）。回合制限
				# 回合 29 的回望语境；章节制心智恒 0、永不触发。
				if StatsSystem.get_stat("mind") >= 5 \
						and (not round_mode or RoundSystem.current_round >= 29):
					chat_log.text += "\n\n（这一回，他在这一页停了很久。手指在输入框上方悬了一会儿，最后一个字也没打，把这一页慢慢划走了。）"
			"partner":
				chat_title.text = "后来的那个人"
				chat_log.text = CH6_PARTNER_LOG
			_:
				chat_title.text = "同学"
				chat_log.text = CLASSMATE_LOG
		chat_log.text += _ch6_extra_for(who)
		_maybe_show_ch6_choices(who)
		return
	match who:
		"qingmei":
			chat_title.text = "青梅"
			if _chat_log_text == "":
				# 先从持久旗标恢复（跨场景/读档回来接着聊，QA1）。
				_chat_step = int(StoryState.get_flag("ch5_chat_step", 0))
				_chat_log_text = String(StoryState.get_flag("ch5_chat_log", ""))
				if _chat_log_text == "":
					_chat_log_text = STEP0_LOG
					_chat_step = 0
			chat_log.text = _chat_log_text
			_refresh_qingmei_controls()
		"brother":
			chat_title.text = "兄弟"
			chat_log.text = BROTHER_LOG
			chat_next_btn.visible = false
		"classmate":
			chat_title.text = "同学"
			chat_log.text = CLASSMATE_LOG
			chat_next_btn.visible = false


## 回合制聊天分段开放回合（R4，方案第五节：回复速度改按回合推进）。
## 买手机回合记在 phone_buy_round（回合导演置位）：秒回段在买机当回合，
## 隔日回段在 +1 回合，三选一段在 +2 回合；上限回合 21（对撞回合内仍可
## 补完，unsent 机会不丢）。章节制不走这两个函数。
func _seg2_round() -> int:
	var buy_round: int = int(StoryState.get_flag("phone_buy_round", RoundSystem.current_round))
	return mini(buy_round + 1, 21)


func _seg3_round() -> int:
	var buy_round: int = int(StoryState.get_flag("phone_buy_round", RoundSystem.current_round))
	return mini(buy_round + 2, 21)


## 当前步的推进按钮是否被回合门控（仅回合制、仅前两步）。
func _chat_gated() -> bool:
	if not round_mode:
		return false
	match _chat_step:
		0:
			return RoundSystem.current_round < _seg2_round()
		1:
			return RoundSystem.current_round < _seg3_round()
	return false


func _refresh_qingmei_controls() -> void:
	if StoryState.get_flag("ch5_chat_done", false):
		chat_next_btn.visible = false
		chat_choice_box.visible = false
		return
	match _chat_step:
		0:
			chat_next_btn.visible = true
			chat_next_btn.text = "（几天后）"
			chat_choice_box.visible = false
		1:
			chat_next_btn.visible = true
			chat_next_btn.text = "给她发消息"
			chat_choice_box.visible = false
		2:
			chat_next_btn.visible = false
			chat_choice_box.visible = true
			(%ChatChoiceBBtn as Button).visible = true
		3:
			chat_next_btn.visible = true
			chat_next_btn.text = "（后来）"
			chat_choice_box.visible = false
		4:
			chat_next_btn.visible = true
			chat_next_btn.text = "放下手机"
			chat_choice_box.visible = false
	# 回合制门控：未到开放回合时按钮置灰并明示（她还没回，不是故障）。
	if _chat_gated():
		chat_next_btn.disabled = true
		chat_next_btn.text = "（还没有新消息）"
	else:
		chat_next_btn.disabled = false


func _on_chat_next() -> void:
	if StoryState.get_flag("ch5_chat_done", false):
		return
	if _chat_gated():
		return
	match _chat_step:
		0:
			_chat_log_text += STEP1_ADD
			_chat_step = 1
			# 消息提示音（P8）：她的新消息段落落下时响（与 P7 角标同触发点）。
			AudioDirector.play_sfx("msg_ding")
		1:
			_chat_step = 2
		3:
			_chat_log_text += STEP3_ADD
			_chat_step = 4
			# 同上：她发来的出发通知落下时响。
			AudioDirector.play_sfx("msg_ding")
		4:
			# 通知读完：聊天线收束，导演进入对撞那天上午。
			_finish_ch5_chat()
			_show_contacts()
			return
	_persist_ch5_chat()
	chat_log.text = _chat_log_text
	_refresh_qingmei_controls()


## 第六章静态回望的一次性二选一：未做过的人才出选项（发送/打字-删除）。
func _maybe_show_ch6_choices(who: String) -> void:
	if not CH6_CHOICES.has(who):
		return
	var cfg: Dictionary = CH6_CHOICES[who]
	if StoryState.get_flag(String(cfg["done"]), false):
		return
	_ch6_choice_who = who
	(%ChatChoiceABtn as Button).text = String(cfg["send_text"])
	(%ChatChoiceBBtn as Button).visible = false
	(%ChatChoiceCBtn as Button).text = String(cfg["del_text"])
	chat_choice_box.visible = true


func _apply_ch6_choice(choice: String) -> void:
	var cfg: Dictionary = CH6_CHOICES[_ch6_choice_who]
	var add: String = ""
	if choice == "C":
		StoryState.set_flag(String(cfg["unsent_flag"]), true)
		add = String(cfg["del_add"])
	elif choice == "A":
		# 六章回望里的发送同样只给一下发送音（P8）；打字-删除走皮肤打字声。
		AudioDirector.play_sfx("msg_send")
		add = String(cfg["send_add"])
	else:
		return
	_ch6_extra[_ch6_choice_who] = _ch6_extra_for(_ch6_choice_who) + add
	StoryState.set_flag("ch6_extra_" + _ch6_choice_who, String(_ch6_extra[_ch6_choice_who]))
	chat_log.text += add
	StoryState.set_flag(String(cfg["done"]), true)
	_ch6_choice_who = ""
	chat_choice_box.visible = false


func _on_chat_choice(choice: String) -> void:
	if _is_ch6_mode() and _ch6_choice_who != "":
		_apply_ch6_choice(choice)
		return
	if _chat_step != 2:
		return
	match choice:
		"A":
			# 发送音只给「按下发送」这一下（P8）。CHOICE_A_ADD 里跟着的是
			# 已读回执——回执之后不配任何声音（静默点①），此处显式不调
			# msg_ding，防后人顺手补上。
			AudioDirector.play_sfx("msg_send")
			_chat_log_text += CHOICE_A_ADD
		"B":
			AudioDirector.play_sfx("msg_send")
			_chat_log_text += CHOICE_B_ADD
		"C":
			# 打字-删除：话没发出去，置旗标并存进草稿箱（数字版「以后再说」）。
			# 打字声由 phone_skin 的输入框动画驱动（set_typing_active），不在此响。
			_chat_log_text += CHOICE_C_ADD
			StoryState.set_flag("msg_unsent_ch5_1", true)
	_chat_step = 3
	_persist_ch5_chat()
	chat_log.text = _chat_log_text
	_refresh_qingmei_controls()


# --- 网购（S8）：状态机在 ShopSystem，本节只渲染与转发点击 ---

func _show_shop() -> void:
	_show_view("shop")
	_refresh_shop()


func _refresh_shop() -> void:
	shop_savings.text = "积蓄：%d" % StatsSystem.get_stat("积蓄")
	var ch6: bool = _shop_full()
	shop_radio_btn.visible = ch6
	shop_gift_btn.visible = ch6
	if ShopSystem.massager_ordered():
		shop_massager_btn.disabled = true
		shop_massager_btn.text = "按摩仪（已下单）"
	else:
		shop_massager_btn.disabled = false
		shop_massager_btn.text = "按摩仪（积蓄 -%d）——给母亲订的" % ShopSystem.MASSAGER_PRICE
	if ch6:
		if ShopSystem.radio_ordered():
			shop_radio_btn.disabled = true
			shop_radio_btn.text = "收音机（已送达）" if ShopSystem.radio_delivered() else "收音机（在路上）"
		else:
			shop_radio_btn.disabled = false
			shop_radio_btn.text = "收音机（积蓄 -%d）" % ShopSystem.RADIO_PRICE
		shop_gift_btn.text = "给她寄点东西（老家的茶叶）" + ("（取消过 %d 次）" % ShopSystem.gift_cycles() if ShopSystem.gift_cycles() > 0 else "")
	shop_log.text = _compose_shop_log()


func _compose_shop_log() -> String:
	var parts: Array = []
	if _shop_status != "":
		parts.append(_shop_status)
	if ShopSystem.massager_ordered():
		var lines: Array = ["【订单】按摩仪——给母亲订的。"]
		for l: String in ShopSystem.massager_log_lines():
			lines.append("· " + l)
		if ShopSystem.massager_finished():
			lines.append("（包裹退回了。他没有去问退款的事。）")
		parts.append("\n".join(lines))
	if _shop_full() and ShopSystem.radio_ordered():
		var rlines: Array = ["【订单】收音机"]
		rlines.append("· " + String(ShopSystem.RADIO_LOG[ShopSystem.radio_step()]))
		if ShopSystem.radio_delivered():
			rlines.append(ShopSystem.radio_note())
			# R4：到货晚于探望时落点改老屋（方案第五节挂点变更）。
			var place_line: String = ShopSystem.radio_place_line()
			if place_line != "":
				rlines.append(place_line)
		parts.append("\n".join(rlines))
	if parts.is_empty():
		return "（网购刚开通。想买的东西，他在搜索框里打了又删。）"
	return "\n\n".join(parts)


func _on_shop_massager() -> void:
	if ShopSystem.order_massager():
		AudioDirector.play_sfx("shop_order")
		_shop_status = "下单成功。她腰不好，提过一回，又说不用。他没跟她说。"
	elif ShopSystem.massager_ordered():
		_shop_status = "已经下过单了。"
	else:
		_shop_status = "积蓄不够。他把页面关了，又打开，最后还是没下单。"
	_refresh_shop()


func _on_shop_radio() -> void:
	if ShopSystem.order_radio():
		AudioDirector.play_sfx("shop_order")
		if StoryState.get_flag("ch4_pawned", false):
			_shop_status = "下单成功。当铺里那台让人买走了，这一台，一模一样。"
		else:
			_shop_status = "下单成功。给兄弟订的，病房里放着，他可能听得见。"
	elif ShopSystem.radio_ordered():
		_shop_status = "已经下过单了。"
	else:
		_shop_status = "积蓄不够。他把页面关了，又打开，最后还是没下单。"
	_refresh_shop()


func _on_shop_gift() -> void:
	var n: int = ShopSystem.gift_cycle()
	if n == 1:
		_shop_status = "订单建好了。收货地址填的还是她从前那个。付钱之前，他停住了。\n取消订单。原因，他选了「地址有误」。\n（她早搬了。新地址，他不知道。）"
	else:
		_shop_status = "他又把订单建了一遍。地址还是那个旧的。\n取消。原因还是「地址有误」。（第 %d 次了。）" % n
	_refresh_shop()
