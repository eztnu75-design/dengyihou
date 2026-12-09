class_name EndingSystem
extends RefCounted
## 结局系统（2026-12-01，路线图 S7）——六结局结算 + 回响清单数据 + 尾声文本。
##
## 底本：《多结局设计 v1》（结局矩阵/触发/优先级）+《分支与因果设计 v1.1》
## （回响清单形态与条目池）+《故事线总纲》（回响物件总表、母亲钱线留角）。
## 护栏：五大事件在每个结局中都已发生、无人被救——结局只差他后来的活法
## 与最后一帧画面；蓝搪瓷杯的最终落点是每个结局的签名。
##
## 结算优先级（多结局设计 v1 定稿）：
##   1. E-F「全记得」覆盖尾声：二周目 + 回响清单集满 16/16；
##   2. E-E「远行」先于 E-D 判定：全程开口低 + 没发出去的话达标；
##   3. E-D「摊子」：求职段选「回小镇」+ 积蓄达标 + 第五章走医院线；
##   4. 保底按 ending_partner 落 E-A / E-B / E-C，无失败结局。
## 结算入口 settle() 由第六章导演在章末调用（见 street_ch6.gd 接入点），
## 结果落 StoryState 旗标 ending_id / game_completed，随存档出入。
##
## 数值口径（S8 数值草案 v2 已校准定版，账目见 goal files
## 《等以后-数值草案-v2-2026-12-01.md》）：
## - E-E 的 UNSENT_MIN = 5 维持设计暂定值：S8 已把「打字-删除」机会从
##   1 处补到 6 处（五章青梅聊天 + 六章兄弟/青梅/同学/伴侣四处聊天 +
##   网购寄青梅的下单-取消循环），低开口路线集满 5 条有真实构造路线
##   验证（test-s8 R 组），E-E 真实可达，不再下调阈值。
## - E-D 的 ENDING_D_SAVINGS_MIN 由暂定 5 定版为 4：按 v2 收支账复算，
##   节俭的 D 路线终局积蓄为 5，留 1 点容错；买了刹车片或按摩仪的路线
##   终局为 3、落不到 D——「把钱花在别人身上」与「攒钱回乡」互斥，
##   与主题一致（详见数值草案 v2）。

# --- 门槛常量（S8 数值草案 v2 校准定版） ---

## E-D 积蓄达标线（设计语义：攒够盘下一间小铺面——尾声原文是「积蓄加上
## 借的一点」，故不必攒满全款；v2 复算定版 4，推导见数值草案 v2）。
const ENDING_D_SAVINGS_MIN: int = 4
## E-E 没发出去的话达标数（多结局设计 v1 暂定 ≥5；S8 补机会至 6 处后维持此值）。
const ENDING_E_UNSENT_MIN: int = 5
## E-E「全程开口低」上限：终局开口 ≤ 此值视为始终没开口——全游戏最低的
## 开口门槛是 3（第一章问脸色），≤2 即一次开口门槛都没迈过。
const ENDING_E_LOW_OPEN_MAX: int = 2

## 结局名（对外说法：6 个结局，5 常规 + 1 二周目隐藏）。
const ENDING_TITLES: Dictionary = {
	"A": "一半",
	"B": "不再疼",
	"C": "没事",
	"D": "摊子",
	"E": "远行",
	"F": "全记得",
}

## 结局栏题头（回响清单「结局」栏与尾声卡共用，极短一句）。
const ENDING_TAGLINES: Dictionary = {
	"A": "一半——留下来了，也没全留下来。",
	"B": "不再疼——封进箱子里的，就不再提了。",
	"C": "没事——问题不在她。",
	"D": "摊子——你回去了。",
	"E": "远行——你谁也没等。",
	"F": "全记得——你都记得。",
}

## 回响清单条目池（17 条候选，集满线 16——见 ECHO_REQUIRED）。
## remembered = 已达成时「你记得的」栏的人话；missed = 未达成时
## 「没来得及知道的」栏只留的模糊题头（不写内容，空条目本身即二周目钩子）。
## msg_unsent_ch5_1 是「没说出口的」栏的条目，达成时正文进没说出口的栏
## （见 UNSENT_REMEMBERED），未达成时以 missed 题头计入空条目。
##
## 映射取舍（S8 校准后定版，推导见数值草案 v2）：
## - 第五章车站/医院是对撞二选一：ch5_no_future_said（车站说破）与
##   ch5_mother_unspoken（医院咽回去的话）同局互斥——S8 起两条**都入池**，
##   集满线仍为 16：走车站线集车站条、走医院线集医院条，任一路线都能在
##   一局内集满 16/16（两条构造路线均有断言证明，test-s8 R 组）；同局
##   至多集其一，故实际可达上限仍是 16，不会出现 17/16。
## - 第三章刹车片 ch3_brake_paid（积蓄 ≥5 门槛）仍未入池：按 v2 价格账
##   复算，集满线要求察言 ≥3（一章）+ 开口 ≥5（二章），开局 10 点池至多
##   给积蓄 2 点，三章菜单前积蓄可达上限为 3（开局 2 + 一章留摊 1），
##   够不到刹车片门槛 5——入池会使集满不可达。刹车片的回响已在第六章
##   探望段内完成（交警结论句）。维持现状，理由入数值草案 v2。
## missed_vague（E6，扩充方案 §6.7 F6）：记事本在时期一/二打开时
## 用的更模糊题头——事情还没发生，题头不许先剧透；时期三与回响
## 清单页仍用 missed 原题头。只供呈现层按时期取用，不进 echo_report。
const ECHO_ITEMS: Array = [
	{"flag": "ch1_medicine_seen", "remembered": "那板药，你早就看见了。", "missed": "那板药到底是什么", "missed_vague": "有些东西，没看清"},
	{"flag": "ch1_face_asked", "remembered": "她的脸色，你问出口了。", "missed": "她那阵子的脸色", "missed_vague": "有些变化，没留意"},
	{"flag": "ch1_box_seen", "remembered": "摊子底下的铁盒，你掂过它的分量。", "missed": "摊子底下那个铁盒", "missed_vague": "有些地方，没打开过"},
	{"flag": "ch2_book_seen", "remembered": "黑板后面藏着的书，你看见了。", "missed": "黑板后面藏着什么", "missed_vague": "有些东西，藏着没看见"},
	{"flag": "ch2_dream_known", "remembered": "当老师那句话，她说给你听了。", "missed": "她想做的那件事", "missed_vague": "有些心事，还不知道"},
	{"flag": "ch2_book_given", "remembered": "那本书，你递到了她手里。", "missed": "书包底的那本书", "missed_vague": "有些东西，没递出去"},
	{"flag": "ch3_silence", "remembered": "那晚你什么都没说，陪他修到深夜。", "missed": "那晚没说出口的话", "missed_vague": "有些夜晚，还没来"},
	{"flag": "zhou_backstory", "remembered": "老周年轻时的事，你听他说完了。", "missed": "老周年轻时的事", "missed_vague": "有些往事，没听人说起"},
	{"flag": "ch4_deposit_paid", "remembered": "押金，你凑齐了。", "missed": "住院的那笔押金", "missed_vague": "有些账，还没算清"},
	{"flag": "ch4_father_seen", "remembered": "糖葫芦那晚，你站在街对面，没有过去。", "missed": "那天晚上的街对面", "missed_vague": "有些人，只远远见过"},
	{"flag": "ch4_spoke_fear", "remembered": "怕变成他，你说破了。", "missed": "你最怕的那件事", "missed_vague": "有些怕，没说破"},
	{"flag": "ch5_no_future_said", "remembered": "「没有以后了」——她说给你听了，你替她记着。", "missed": "她在站台上说的话", "missed_vague": "有些地方，还没去"},
	{"flag": "ch5_mother_unspoken", "remembered": "她攥着化验单，把一句话咽了回去——那回，你看见了。", "missed": "她在病房里没说的话", "missed_vague": "有些话，她还没说"},
	{"flag": "ch5_board_seen", "remembered": "黑板上那四个字，你去看了。", "missed": "黑板上留的字", "missed_vague": "有些字，还没去看"},
	{"flag": "ch5_cup_packed", "remembered": "杯子，她塞进了你的行李。", "missed": "你行李里那只杯子", "missed_vague": "有些东西，还没收拾进行李"},
	{"flag": "money_line_complete", "remembered": "她的钱去了哪，你拼出了大半——剩下的，她带走了。", "missed": "她的钱去了哪", "missed_vague": "有些账，对不上"},
	{"flag": "msg_unsent_ch5_1", "remembered": "", "missed": "没发出去的话", "missed_vague": "有些话，停在半路"},
]

## 集满线：候选池 17 条（车站/医院互斥对各占一条），任一路线一局集满为 16。
const ECHO_REQUIRED: int = 16

## 没说出口的栏：草稿箱里的话（与 phone_ui.gd 的 DRAFT_TEXT 同源，此处为清单页口径）。
const UNSENT_REMEMBERED: String = "「我不想你走。」——给青梅的话，打出来，又删了。"

## S8 补的「打字-删除」节点（不占回响条目数，只进没说出口的栏与 E-E 计数）：
## 六章四处聊天 + 网购寄青梅的未寄出包裹。flag → 清单页「没说出口的」栏文本。
const UNSENT_EXTRA: Array = [
	{"flag": "msg_unsent_ch6_brother", "text": "「你醒了，咱们再去跑一趟远的。」——给兄弟的话，他看不见。"},
	{"flag": "msg_unsent_ch6_qingmei", "text": "「巷口的黑板还在，就是字不是你的了。」——给青梅的话，没发。"},
	{"flag": "msg_unsent_ch6_classmate", "text": "「那个证，我今年一定去考。」——给同学的话，打完就删了。"},
	{"flag": "msg_unsent_ch6_partner", "text": "「有些事，我不知道怎么跟你开口。」——给她的话，停在了输入框里。"},
	{"flag": "msg_unsent_shop_gift", "text": "给她的包裹——地址是旧的，订单建了又取消。（没寄出去的东西）"},
]


## 是否二周目+（与各章「另一边」页的判定口径一致）。
static func is_new_game_plus() -> bool:
	return SaveSystem.run_count >= 2 or SaveSystem.new_game_plus


## 草稿箱计数：全部 msg_unsent_* 旗标中已置位的个数（E-E 判定与清单共用）。
static func unsent_count() -> int:
	var n: int = 0
	for key: String in StoryState.to_dict().keys():
		if key.begins_with("msg_unsent_") and bool(StoryState.get_flag(key, false)):
			n += 1
	return n


## 回响清单达成数（候选 17 条中已达成的条数；同局上限 16，E-F 集满
## 判定以 echo_total() 为准）。
static func echo_count() -> int:
	var n: int = 0
	for item: Dictionary in ECHO_ITEMS:
		if bool(StoryState.get_flag(String(item["flag"]), false)):
			n += 1
	return n


static func echo_total() -> int:
	return ECHO_REQUIRED


## 回响清单页数据：记得的（人话）/ 没来得及知道的（模糊题头）/ 没说出口的。
static func echo_report() -> Dictionary:
	var remembered: Array = []
	var missed: Array = []
	var unsent: Array = []
	for item: Dictionary in ECHO_ITEMS:
		var flag: String = String(item["flag"])
		if bool(StoryState.get_flag(flag, false)):
			if flag == "msg_unsent_ch5_1":
				unsent.append(UNSENT_REMEMBERED)
			else:
				remembered.append(String(item["remembered"]))
		else:
			missed.append(String(item["missed"]))
	# S8 补的没发出去的话：不占条目数，只进「没说出口的」栏。
	for extra: Dictionary in UNSENT_EXTRA:
		if bool(StoryState.get_flag(String(extra["flag"]), false)):
			unsent.append(String(extra["text"]))
	return {
		"remembered": remembered,
		"missed": missed,
		"unsent": unsent,
		"count": echo_count(),
		"total": echo_total(),
	}


## 未达成条目的模糊题头（池序，与 echo_report 的 missed 一一对应）：
## 记事本在时期一/二时取用（F6 时期渐显）；清单页与时期三不用。
static func missed_vague_titles() -> Array:
	var out: Array = []
	for item: Dictionary in ECHO_ITEMS:
		if not bool(StoryState.get_flag(String(item["flag"]), false)):
			out.append(String(item["missed_vague"]))
	return out


## 结局结算：按优先级返回结局 id（"A".."F"），不写旗标（落旗标见 settle）。
static func resolve_ending() -> String:
	# 1. E-F 隐藏结局覆盖尾声（二周目 + 清单集满）。
	if is_new_game_plus() and echo_count() >= echo_total():
		return "F"
	# 2. E-E 先判（设计意图：从不让任何人靠近的人，不会回到摊子前站着）。
	if unsent_count() >= ENDING_E_UNSENT_MIN and StatsSystem.get_stat("开口") <= ENDING_E_LOW_OPEN_MAX:
		return "E"
	# 3. E-D 条件结局：回小镇 + 积蓄达标 + 五章医院线，三线合流。
	if bool(StoryState.get_flag("ch6_return_home", false)) \
			and StatsSystem.get_stat("积蓄") >= ENDING_D_SAVINGS_MIN \
			and bool(StoryState.get_flag("ch5_hospital", false)):
		return "D"
	# 4. 保底：按伴侣选择落 A/B/C（未置位时按推荐主线 C），无失败结局。
	var partner: String = String(StoryState.get_flag("ending_partner", "C"))
	if partner in ["A", "B", "C"]:
		return partner
	return "C"


## 结算并落旗标：ending_id（结局 id）/ game_completed（已通关）。
## 由第六章导演在章末落盘前调用；重复调用结果一致（由当前旗标决定）。
static func settle() -> String:
	var ending_id: String = resolve_ending()
	StoryState.set_flag("ending_id", ending_id)
	StoryState.set_flag("game_completed", true)
	return ending_id


static func ending_title(ending_id: String) -> String:
	return String(ENDING_TITLES.get(ending_id, ""))


static func ending_tagline(ending_id: String) -> String:
	return String(ENDING_TAGLINES.get(ending_id, ""))


## 六个结局的尾声页（文本主导，按页推进；杯子的最终落点即各结局签名）。
## E-F 最后一页是蒸汽定格页：导演侧对该页多停留 3 秒才出继续按钮。
static func epilogue_pages(ending_id: String) -> Array:
	var pages: Array = []
	match ending_id:
		"A":
			pages = [
				"后来，他留在了这座城里。\n工作还是那份工作，日子不咸不淡地过。",
				"她教语文。开家长会那天，他请了半天假，站在教室后门外头，\n看她的背影在黑板前面走来走去。",
				"他买的包子还热着，放在窗台上。\n等散了会，包子凉了，没人吃。他拿起来，自己咬了一口。",
				"那只蓝搪瓷杯，还立在老屋的窗台上。\n他每个月回去一趟，擦一擦灰，再放回去。",
			]
		"B":
			pages = [
				"后来，他们搬了次家。她指挥，他动手，\n箱子一个一个封好，码在门口。",
				"最后剩下一只蓝搪瓷杯。他找了三层报纸，一层一层裹好，\n才放进箱子。她问：「一个杯子，至于吗。」\n他说：「至于。」",
				"新家收拾停当那晚，她煮了面，两个人坐在纸箱中间吃。\n她说，这回，咱好好过。他点点头。",
				"疼这个东西，封进箱子里，好像就不再疼了。\n只是夜里醒来，他偶尔会想起，箱子底下，还压着些什么。",
			]
		"C":
			pages = [
				"后来的日子，是好日子。她哪儿都好，街坊都说他有福气。",
				"有天夜里，两个人说了几句不咸不淡的话。\n她说：「没事。」翻身先睡了。\n他坐在阳台上，坐到天亮。",
				"天蒙蒙亮，他下楼，去街口的早点摊买了两个包子。\n摊子不是从前那个摊子了，蒸笼的汽，一样往上冒。",
				"回家时她刚醒。他把包子放在桌上，说，趁热吃。她说好。\n厨房窗台上，那只蓝搪瓷杯洗得干干净净。\n昨晚临睡前，他顺手洗的。",
			]
		"D":
			pages = [
				"他回了小镇。积蓄加上借的一点，盘下了街口一间小铺面，\n就在老周修车摊的隔壁。老周说，回来也好。",
				"支起蒸笼那天，他才发现，母亲当年的手脚，他都记得：\n面怎么醒，火怎么看，包子怎么摆。",
				"一个清晨，蒸笼的汽正往上冒。一个背书包的小孩站在摊子\n前头，捏着几枚硬币，数了又数，说，叔叔，差两毛。",
				"他摆摆手：「先吃。长大了再说。」\n话一出口，他自己愣了一下。\n台面上，那只蓝搪瓷杯立着，他给孩子倒了杯热水。",
				"那天收摊，他在摊子后头坐了很久。汽散了，街静了。\n他想，有些话，原来是要站到这个位置上，才说得出来的。",
			]
		"E":
			pages = [
				"曾经有过一个人。哪儿都说得过去，就是没留住。\n后来再想起来，他连一句挽留的话都没说出口过。\n打出来又删掉的，倒是不少。",
				"他辞了工作。行李不多，一个箱子。\n收拾到最后，他把那只蓝搪瓷杯裹好，\n塞进箱子最底层，压在冬衣下头。",
				"走那天是清早。车站广播响起来的时候，\n他拖着箱子往里走，忽然回头看了一眼。",
				"身后是进站的人流，一张张陌生的脸。\n没有人。",
			]
		"F":
			pages = [
				"他请了一天假。起得很早，天还没全亮。\n出门之前，他把窗台上那只蓝搪瓷杯擦干净，\n揣进了外套口袋里。",
				"先去的是摊子旧址。铺面换了人家，卖的是文具。\n他在门口站了一会儿。蒸笼的汽，是没有的了。",
				"巷口立着一块新黑板，字写得还嫩，是新一茬孩子。\n他伸手碰了碰板擦，又收回来。",
				"修车摊的牌子还在，老周的徒弟在里头忙。他没进去。\n医院门口，他停了停，没有进去。\n车站，他在站台上坐了一会儿，看一趟车开走。",
				"最后，他去了街口的早点摊，买了两个包子。\n一个自己吃。另一个，他放在对面的空位上，摆得很正。\n杯子掏出来，放在空位那一侧的桌边。",
				"蒸笼的汽往上冒，一缕，一缕。\n他看着那汽，没有动。\n汽散之前，谁也没有说话。",
			]
	# 房东线尾声分版（E4，扩充方案 §3.6）：只改呈现——见过房东
	# （landlord_met）时在尾页（签名页）之前插入房东一行，按走向
	# 三版；没见过则页数与原文逐字不变。判定本体（settle/resolve）
	# 不读此旗标、零触碰。
	if bool(StoryState.get_flag("landlord_met", false)) and pages.size() >= 2:
		pages.insert(pages.size() - 1, landlord_epilogue_line(ending_id))
	return pages


## 房东尾声行（E4）：D 退租回乡 / E 退租远行 / 其余续租留城。
static func landlord_epilogue_line(ending_id: String) -> String:
	match ending_id:
		"D":
			return "走之前，他去还了出租屋的钥匙。房东站在门口，把屋里东西数了一遍，一样没少，说：路上慢些。"
		"E":
			return "退租那天，房东来收钥匙，在屋里转了一圈，说，你这人，住得干净。押金她一分没扣，全退了。"
		_:
			return "房租还是那个数。房东把收据递给他，说，下个月的，不急。她每个月都这么说。"
	return ""
