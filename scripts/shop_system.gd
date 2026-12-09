class_name ShopSystem
extends RefCounted
## 网购系统（2026-12-01，路线图 S8）——下单 → 物流 → 到货/退回的状态机。
##
## 底本：《购物与手机系统设计 v1》第四节。机制核心是**等待**：物流状态不按
## 真实时间走，靠游戏内节拍推进（第六章街景每个节拍对话结束时推进一格，
## 接线在 scripts/street_ch6.gd；本类只管状态与文本，UI 在 phone_ui.gd）。
## 货币即积蓄属性（StatsSystem），价格见数值草案 v2 定版表。
##
## 商品三件（全部回响向，不改事件——护栏）：
## - 按摩仪：给母亲订的。五章末手机自由时段可亲手下单（扣积蓄 2）；没下单
##   的，六章开场由 ensure_massager_order() 补挂（大学期间已下单、已付款，
##   不在六章重复扣款——最小适配，见数值草案 v2）。物流四行字走到
##   「无人签收 → 已退回」即终局，不配旁白（设计定稿，网购线唯一重击）。
## - 收音机（六章）：与四章当铺线呼应——当掉过收音机（ch4_pawned）的玩家
##   买回一台同款（质地不同：牌子型号一样，声音不一样了）；没当掉的走设计
##   原文：给植物人兄弟买一台放病房，护士说他可能听得见。到货即「放进
##   病房」节拍在本类的到货文本里完成（六章探望段已按三章旗标四态定稿，
##   不为此改动）。扣积蓄 2，只可买一次。
## S9 清理（2026-12-02，QA1 遗留 O3）：原 `shop_massager_paid` 旗标只写
## 不读（付款事实已由扣款动作本身与 shop_massager_ordered 表达），两处
## 写入已删除；旧存档里残留的该键无读取方、无害，随旗标整体重置消亡。
##
## - 寄给青梅的东西（六章）：下单-取消循环——订单建了又取消，取消原因
##   「地址有误」（她早搬了，他不知道新地址）。不付款、不扣积蓄；第一次
##   完整循环置 msg_unsent_shop_gift——这是「没发出去的话」的购物版，
##   计入结局 E-E 的 unsent 计数（见 ending_system.gd）。

# --- 价格（数值草案 v2 定版，单位：积蓄点） ---
const MASSAGER_PRICE: int = 2
const RADIO_PRICE: int = 2

## 按摩仪物流状态文本（下标 = step）。step 0 是下单未发货；设计定稿的
## 「物流四行字」是 step 1..4：已发货 → 派送中 → 无人签收 → 已退回。
const MASSAGER_LOG: Array = [
	"已下单，等待揽收。",
	"已发货。",
	"派送中。",
	"无人签收。包裹在驿站放了七天。",
	"已退回。",
]
const MASSAGER_STEP_MAX: int = 4

## 收音机物流（下标 = step）：0 下单 / 1 运输中 / 2 已送达。
const RADIO_LOG: Array = [
	"已下单。",
	"运输中。",
	"已送达。",
]
const RADIO_STEP_MAX: int = 2


# --- 按摩仪 ---

static func massager_ordered() -> bool:
	return bool(StoryState.get_flag("shop_massager_ordered", false))


static func massager_step() -> int:
	return int(StoryState.get_flag("shop_massager_step", 0))


## 玩家亲手下单（五章末/六章手机网购）：扣积蓄并置订单。已下单或积蓄
## 不足返回 false（UI 据此给提示，状态不变）。
static func order_massager() -> bool:
	if massager_ordered():
		return false
	if StatsSystem.get_stat("积蓄") < MASSAGER_PRICE:
		return false
	StatsSystem.add_stat("积蓄", -MASSAGER_PRICE)
	StoryState.set_flag("shop_massager_ordered", true)
	StoryState.set_flag("shop_massager_step", 0)
	return true


## 六章补挂订单（street_ch6 进入时调用）：五章没亲手下单的玩家，订单在
## 时间跳跃里已经存在（下单时她还在，款是大学期间付的，不再扣积蓄）。
static func ensure_massager_order() -> void:
	if massager_ordered():
		return
	StoryState.set_flag("shop_massager_ordered", true)
	StoryState.set_flag("shop_massager_step", 0)


## 当前已走到的物流行（step 1..4 对应设计四行字；step 0 只回下单行）。
static func massager_log_lines() -> Array:
	var lines: Array = []
	var step: int = massager_step()
	for i in range(0, step + 1):
		lines.append(String(MASSAGER_LOG[i]))
	return lines


static func massager_finished() -> bool:
	return massager_ordered() and massager_step() >= MASSAGER_STEP_MAX


# --- 收音机 ---

static func radio_ordered() -> bool:
	return bool(StoryState.get_flag("shop_radio_bought", false))


static func radio_step() -> int:
	return int(StoryState.get_flag("shop_radio_step", 0))


static func radio_delivered() -> bool:
	return radio_ordered() and radio_step() >= RADIO_STEP_MAX


static func order_radio() -> bool:
	if radio_ordered():
		return false
	if StatsSystem.get_stat("积蓄") < RADIO_PRICE:
		return false
	StatsSystem.add_stat("积蓄", -RADIO_PRICE)
	StoryState.set_flag("shop_radio_bought", true)
	StoryState.set_flag("shop_radio_step", 0)
	return true


## 收音机的两态文本（当铺线呼应 / 设计原文），下单与到货共用口径。
static func radio_note() -> String:
	if bool(StoryState.get_flag("ch4_pawned", false)):
		return "当铺里那台，早让人买走了。这一台是网上订的——牌子一样，型号一样。就是声音，听着不太一样了。"
	return "给兄弟订的。到货了放病房里，声音开得小小的。护士说，他可能听得见。"


## 收音机到货的落点（R4 按回合制改造方案第五节变更挂点）：到货发生在
## 第六章探望（ch6_visit_done）之前 → 随身带去病房（病房版，即 radio_note
## 的原口径）；到货时探望已经过了 → 改放老屋（老屋版）。落点在到货那一
## 刻由 advance_logistics 记进 shop_radio_homebound（true = 老屋版），
## 旗标 shop_radio_delivered 本身不变。
static func radio_homebound() -> bool:
	return bool(StoryState.get_flag("shop_radio_homebound", false))


## 老屋版落点行（病房版为空串——radio_note 已含病房口径）。
static func radio_place_line() -> String:
	if radio_delivered() and radio_homebound():
		return "（到货晚了一步——探望已经过了。这一台，他最后摆在了老屋里，挨着窗台。）"
	return ""


# --- 寄给青梅的东西：下单-取消循环 ---

static func gift_cycles() -> int:
	return int(StoryState.get_flag("shop_gift_cycles", 0))


## 完成一次「建单 → 填旧地址 → 取消（地址有误）」循环，返回循环次数。
## 第一次循环置 msg_unsent_shop_gift（没发出去的包裹，与草稿箱同类）。
static func gift_cycle() -> int:
	var n: int = gift_cycles() + 1
	StoryState.set_flag("shop_gift_cycles", n)
	if n == 1:
		StoryState.set_flag("msg_unsent_shop_gift", true)
	return n


# --- 物流推进（节拍驱动） ---

## 推进一格：按摩仪与收音机的在途订单各走一步（到顶即止）。
## 章节制下由第六章街景导演在每个节拍对话结束时调用；回合制下（R4）
## 由回合导演在每个回合结束时调用（物流在时间里走、不在地点里走，
## 方案第五节）。收音机到货时置 shop_radio_delivered，并按到货时点
## 记落点（探望前 = 病房版 / 探望后 = 老屋版，见 radio_homebound）。
static func advance_logistics() -> void:
	if massager_ordered() and massager_step() < MASSAGER_STEP_MAX:
		StoryState.set_flag("shop_massager_step", massager_step() + 1)
	if radio_ordered() and radio_step() < RADIO_STEP_MAX:
		StoryState.set_flag("shop_radio_step", radio_step() + 1)
		if radio_step() >= RADIO_STEP_MAX \
				and not bool(StoryState.get_flag("shop_radio_delivered", false)):
			StoryState.set_flag("shop_radio_delivered", true)
			StoryState.set_flag("shop_radio_homebound",
				bool(StoryState.get_flag("ch6_visit_done", false)))
