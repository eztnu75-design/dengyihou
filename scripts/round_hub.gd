extends Node2D
## 回合制枢纽导演（R1，2026-12-01）——场景 scenes/round_street.tscn。
##
## 底本：《等以后-回合制改造方案-2026-12-01.md》。一圈的形状：
##   回合开始（触发检查/地图速览）→ 自由安排（移动/行动扣体力）
##   → 结束回合（结算 + 小结卡）→ 下一回合。
## 硬约束：A 自由行动不产出账本外属性/积蓄（只给文本与 free_count_* 计数）；
## B 触发事件演出不占体力（序幕节拍全程不扣体力，扣费只发生在 travel_to
## 与自由行动）；C 文本平移（序幕与分支直接播 dialogue/chapter1.dialogue
## 原段，一字不改；新写的只有 round_free.dialogue 的框架占位短句）。
##
## R1 范围：回合 1 的触发 = 第一章序幕平移（铁盒 → 支摊 → 老周 → 来电，
## 节拍顺序与 street.gd 完全一致）；时间取舍改为自由安排里的两个事件行动
## （留摊 = 早点摊处行动，20 体力；去巷口 = 移动 10 + 行动 20）；
## ch1_done 在回合 1 结束时置位（方案第二节口径），听说句进小结卡。
## 回合 2–3 为自由回合（同行动集）。旧章节导演（street.gd 等）保留共存，
## 入口在标题画面。
##
## R2 增补（时期一前半，回合 2–7）：回合 4 二章事件链接入——地区到达型
## 触发（窗口 4–5），顺序选择由「本窗口内先触发哪一边」决定（先巷口 =
## 讲题全程 ch2_teach_full、先回家 = 母亲包子 ch2_home_first，另一边随后
## 以收尾版补齐），两边齐后巷口开放主对话 ch2_main，播完置 ch2_done；
## 整窗口（回合 4）没开始，回合 5 开始时强制触发（先回家版，方案顺延
## 规则）。事件播 chapter2.dialogue 原段不改字（约束 C），演出不扣体力
## （约束 B），顺序与旗标口径与 street_ch2.gd 逐条一致。药店自回合 2 起
## 改为老街常驻行动（开货架 10 体力，购买逻辑平移 street_ch2：价格、
## 一次性旗标、积蓄校验全同；方案第二节「回合 2–3 系统教学：药店货架
## 开放」口径——方案第五节「回合 4 起常驻」与之有出入，按触发表口径
## 取回合 2，差异已在 README 标注）。
##
## N2 增补（药店迁址，2026-12-03）：药店自老街早点摊迁至县城医院
## 大门旁新点位 county_pharmacy（用户 2026-12-03 新口径，推翻 FIX4d
## 「药店不迁」定版；养成设计稿 §1.2）——面板改走 N1 购买面板组件
## （标题「县医院门口的药店」、三件补图标），货架三件的价格/旗标/
## 回款/互斥口径一字不动（buy_item 仍是唯一购买结算点）；旧 ShopCard
## 面板退役。章节制本轮不迁（street_ch2 药店保留老街原位，负例锁）。
## 记事本自回合 4 起明面化：速览提示
## 点名 + HUD 按钮显示「记得的 x/16」。「另一边 · 二」在 ch2_done 所在
## 回合的小结之后出现（NG+ 条件不变）。
##
## 地区呈现：老街/巷口共用本街景（不同落点）；学校/县城为简景占位
## （SimpleView，方案第四节口径，美术待后续）。街景内步行不改变地区状态，
## 地区只经地图切换——站在别的片区的互动点前会提示先从地图前往。
##
## R4 增补（时期二、三，回合 17–30）：时期二——回合 17 录取（回合开始
## 型）、打工累计买手机（县城行动计数，达标后下回合开始触发，回合 19
## 保底）、手机聊天按回合推进（门控在 phone_ui）、老周关摊（回合 21
## 进老街自动播，整回合没进老街则回合末以听说口径置位）、回合 21 对撞
## （时刻型：县城内子场所——车站/医院两处整图呈现，进场即判定：到达
## 顺序 → 时刻（本回合已耗体力 ≥70 判车已开）→ 质地（奔波/察言门槛在
## 对话内），五象限落点见 _arrive_collision_end）、回合 22 黑板留字
## （巷口到达型；回合结束未达则拦截补播）与行李（回合结束拦截自动
## 播），回合 22 末置 ch5_done；网购物流已在 end_round 按回合推进
## （R1 接线），按摩仪回合 23 开始补挂。时期三——回合 23 开场（回合
## 开始型，地区消毒到城里）、回合 24/25 城里到达型（简景行动）、回合
## 26–28 老家到达型（回乡 60 体力；老周与黑板同回合串联、探望进医院
## 子场所自动播、老屋子场所内衬折→伴侣连播）、回合 29 手机回望（手机
## 六章模式既有）、回合 30 结束置 ch6_done（结算与去向见下 R5 段）。
## 子场所（place_override）：车站/医院/老屋是地区内的整图
## 呈现，进出不扣体力（地区内移动 0 的口径），地区状态不变。

## R5 增补（结局与二周目接线，R 系列收官）：回合 30 结束在 end_round
## 内先置 ch6_done、随即调 EndingSystem.settle() 结算（判定本体与章节制
## 共用、一字未改：优先级 F > E > D > 伴侣 A/B/C，阈值常量同口径），
## ending_id / game_completed 随终态一并落盘；小结看完（NG+ 先过
## 「另一边 · 六」三变体）→ 结局尾声分页卡（EndingCard，尾声文本与
## E-F 末页 3 秒定格平移 street_ch6.gd）→ 回响清单页（echo_list 场景，
## 与标题「回看」入口共用）→ 标题。标题对 v3 通关档另有「继承属性 ·
## 二周目」入口（title_screen.gd），开 NG+ 后回合 1 起重走、「另一边」
## 一~六仍落各回合小结之后（落点与条件 R1–R4 已定，R5 复核全通）。

## P3 增补（环境 NPC）：枢纽场景挂 AmbientNpcs 节点（无 preset），
## _apply_region_visuals 按呈现模式 + 时期调 set_hub_context 选密度：
## 街景时期一 5 人 / 时期二 4 人 / 时期三 2 人（人越来越少也是叙事）；
## 医院 2→1 人、车站 5 人成组、老屋与简景为空。氛围层与玩法零耦合。

const CHAPTER1_DIALOGUE: String = "res://dialogue/chapter1.dialogue"
const CHAPTER2_DIALOGUE: String = "res://dialogue/chapter2.dialogue"
const CHAPTER3_DIALOGUE: String = "res://dialogue/chapter3.dialogue"
const CHAPTER4_DIALOGUE: String = "res://dialogue/chapter4.dialogue"
const CHAPTER5_DIALOGUE: String = "res://dialogue/chapter5.dialogue"
const CHAPTER6_DIALOGUE: String = "res://dialogue/chapter6.dialogue"
const FREE_DIALOGUE: String = "res://dialogue/round_free.dialogue"
const TITLE_SCENE: String = "res://scenes/main.tscn"
const ECHO_LIST_SCENE: String = "res://scenes/echo_list.tscn"
## 伴侣独立形象（E8）：A 何静 / B 方宁；C 许安沿用场景默认图。
const PARTNER_TEX_A: Texture2D = preload("res://assets/sprites/npc/partner_a.png")
const PARTNER_TEX_B: Texture2D = preload("res://assets/sprites/npc/partner_b.png")
## E-F 尾声最后一页的定格时长（秒，平移 street_ch6.gd 定稿）。
const ENDING_F_HOLD_SECONDS: float = 3.0

## 药店价格（与 street_ch2.gd / 数值草案 v2 一致，货币即积蓄）。
const MED_PRICE: int = 2
const BOOK_PRICE: int = 1
const STOCK_PRICE: int = 1

## 零花钱补给制（N1，养成设计稿 §2.1）：时期一五个发放点，母亲把
## 零花钱「给到 3」——实发额 = max(0, 3 − 当前积蓄)，只抬地板、
## 不抬天花板（定额制会击穿集满互斥与 E-D 互斥，论证见设计稿）；
## 时期二/三停发。结算落点与进货回款同口径（回合开始段、落盘前），
## 幂等靠 RoundSystem.allowance_given 逐点记账。
const ALLOWANCE_ROUNDS: Array[int] = [2, 5, 8, 11, 14]
const ALLOWANCE_TARGET: int = 3
## 零花钱呈现（设计稿 §2.1）：回合 2 首发给短段，其后各点一句；
## 实发 0 时不播句、不浮字——他攒着没花，她这次就没给，这件事
## 不必被系统说出来。支摊帮得多（支摊计数 ≥3）后轮换句换一版
## （只换文案、公式一字不动，设计稿 §5 第 2 项裁定）。
const ALLOWANCE_FIRST_LINE: String = "出摊前，母亲把零花钱塞进他书包侧兜里，塞完又按了按。她说，晌午买瓶水喝，剩下的自己收着。说完就去掀蒸笼盖，蒸汽一下子涌出来。"
const ALLOWANCE_LINES: Dictionary = {
	5: "书包侧兜里又有了零花钱，不多，够晌午在校门口转一圈。",
	8: "母亲把零花钱给他到三，多的没有。她说，花完了再说。",
	11: "零花钱还是给到三。她最近咳嗽，塞钱的时候手有点抖，他没提这事。",
	14: "侧兜里的钱又是三。母亲说，考完请你吃顿好的，这句她说了好几回了。",
}
const ALLOWANCE_LINE_STALL: String = "母亲说摊上这阵子忙，多拿点，晌午买水喝。零花钱给到三，比平时沉一点。"
## 零食自吃（N1，养成设计稿 §3.3 受控修订）：健康 +3 走健康恢复
## 统一口径（≤20 时 ×1.5 在恢复函数内处理）；零食绝不回体力
## （spent 由体力派生、喂对撞判定）。吃东西行动 10 体力、每回合
## ≤1 次（round_flags 的 snack_eaten 把守）。
const SNACK_HEALTH_RESTORE: int = 3
const SNACK_STAMINA_COST: int = 10
## 读书（G4，养成设计稿 §3.3）：背包「读」一次 10 体力、每本读
## 2 次读完；读完智力 +1（I10/I11），全程书籍贡献封顶 +2。读书
## 不回健康、不动其他任何数值（与零食口径分开）。
const BOOK_READ_STAMINA_COST: int = 10
const BOOK_READS_TO_FINISH: int = 2
const BOOK_INTELLECT_CAP: int = 2

## 养成物品定版表（N1，养成设计稿 §2.3 价格表 / §3.2）：本步价格
## 全表 1 点（「一块钱的世界」）。kind 三类——snack 零食（可重复、
## 自吃接健康口径）/ book 养成书籍（一次性；本步只上架与登记入
## 包，读的接线与智力 I10/I11 入账归 G4）/ gift 礼物（一次性；本
## 步可买不可送，短描占位，送礼接线归 N4/G5）。origin 为背包面
## 的来历句，buy_name 为小结购买行的短名，bought 为购买反馈句。
## icon 路径与美术规格见设计稿 §4（24×24 / ≤48 色 / 描边定版色）。
const ITEM_DEFS: Dictionary = {
	"latiao": {"name": "辣条", "kind": "snack", "price": 1, "once": false,
		"desc": "一包辣条，油汪汪的。", "origin": "校门口买的，揣在书包侧兜里。",
		"buy_name": "一包辣条", "bought": "买了一包辣条，塞进书包侧兜。",
		"icon": "res://assets/sprites/items/item_latiao.png"},
	"tang": {"name": "橘子糖", "kind": "snack", "price": 1, "once": false,
		"desc": "玻璃罐里装着的橘子糖。", "origin": "校门口买的，纸包着。",
		"buy_name": "一包橘子糖", "bought": "买了一包橘子糖，糖纸在兜里响。",
		"icon": "res://assets/sprites/items/item_tang.png"},
	"qishui": {"name": "汽水", "kind": "snack", "price": 1, "once": false,
		"desc": "一瓶汽水，瓶盖还没起。", "origin": "校门口买的，凉的。",
		"buy_name": "一瓶汽水", "bought": "买了一瓶汽水，瓶身一层水汽。",
		"icon": "res://assets/sprites/items/item_qishui.png"},
	"book_sanwen": {"name": "散文集", "kind": "book", "price": 1, "once": true,
		"desc": "一本旧散文集，书页发黄。", "origin": "校门口买的，自己的书。",
		"buy_name": "一本散文集", "bought": "买了本散文集，夹在课本中间。",
		"icon": "res://assets/sprites/items/item_book_sanwen.png"},
	"book_xiti": {"name": "习题册", "kind": "book", "price": 1, "once": true,
		"desc": "一本习题册，题排得密。", "origin": "校门口买的，写完一页是一页。",
		"buy_name": "一本习题册", "bought": "买了本习题册，封面卷了边。",
		"icon": "res://assets/sprites/items/item_book_xiti.png"},
	"book_heding": {"name": "合订本", "kind": "book", "price": 1, "once": true,
		"desc": "杂志合订本，厚厚一册。", "origin": "校门口买的，能看好些天。",
		"buy_name": "一本合订本", "bought": "买了本合订本，沉甸甸的。",
		"icon": "res://assets/sprites/items/item_book_heding.png"},
	"gift_tousheng": {"name": "头绳", "kind": "gift", "price": 1, "once": true,
		"desc": "送人的东西。", "origin": "校门口买的，没拆封。",
		"buy_name": "一条头绳", "bought": "买了条头绳，收在书包最里层。",
		"icon": "res://assets/sprites/items/item_gift_tousheng.png"},
	"gift_mingxinpian": {"name": "明信片", "kind": "gift", "price": 1, "once": true,
		"desc": "送人的东西。", "origin": "校门口买的，背面还空着。",
		"buy_name": "一张明信片", "bought": "买了张明信片，背面还没写字。",
		"icon": "res://assets/sprites/items/item_gift_mingxinpian.png"},
	# 药店剧情三件（N2 迁址入购买面板）：kind=plot——不进 items 登记，
	# 持有态读 StoryState 旗标（flag），购买走 buy_item 唯一结算点
	# （价格/一次性/互斥/回款口径与 R2 老货架逐字同）。图标 §4 补做。
	"med": {"name": "贵药", "kind": "plot", "price": 2, "once": true,
		"flag": "shop_bought_med", "desc": "一板好药，价钱不低。",
		"icon": "res://assets/sprites/items/item_med.png"},
	"book": {"name": "师范招考书", "kind": "plot", "price": 1, "once": true,
		"flag": "shop_book_bought", "desc": "师范招考的书，给她看的。",
		"icon": "res://assets/sprites/items/item_book.png"},
	"stock": {"name": "摊用进货", "kind": "plot", "price": 1, "once": true,
		"flag": "shop_stocked", "desc": "面粉和鸡蛋，摊上用的。",
		"icon": "res://assets/sprites/items/item_stock.png"},
	# 宠物（N3，养成设计稿 §1.3/§2.3）：kind=pet——不进 items 登记，
	# 持有态读 RoundSystem.pet，购买走 buy_store_item 的宠物分支
	# （扣积蓄 → 写 pet，一次落定）；二选一、单局一只，买定其一
	# 另一只锁定（行态见 _make_store_row）。图标即宠物精灵本体。
	"pet_cat": {"name": "狸花猫", "kind": "pet", "price": 2, "once": true,
		"pet_kind": "cat", "desc": "一只狸花猫，尾巴尖是白的。",
		"buy_name": "一只狸花猫", "bought": "把狸花猫抱回了家，纸箱里垫了件旧毛衣。",
		"icon": "res://assets/sprites/pets/pet_cat.png"},
	"pet_dog": {"name": "土狗", "kind": "pet", "price": 2, "once": true,
		"pet_kind": "dog", "desc": "一只小土狗，耳朵耷拉着。",
		"buy_name": "一只土狗", "bought": "把小土狗领回了家，它一路跟着脚后跟。",
		"icon": "res://assets/sprites/pets/pet_dog.png"},
	# 宠物用品（N3，养成设计稿 §2.3/§3.3）：kind=petsupply——进
	# items 登记；粮一包一次性、买后置 pet_food_bought（喂食段
	# 换版开关）；小鱼干可重复买、持有 ≥1 即生效不消耗（逗猫段
	# 换版）。无宠物时两行锁定（先定猫狗，见 _make_store_row）。
	"pet_food": {"name": "粮一包", "kind": "petsupply", "price": 1, "once": true,
		"desc": "一包粮，店主按你养的称。",
		"origin": "宠物店买的，靠墙放着。",
		"buy_name": "一包粮", "bought": "买了包粮，店主多抓了一把，塞在袋口。",
		"icon": "res://assets/sprites/items/item_pet_food.png"},
	"pet_fish": {"name": "小鱼干", "kind": "petsupply", "price": 1, "once": false,
		"desc": "晒干的小鱼，逗猫使的。",
		"origin": "宠物店买的，油纸包着。",
		"buy_name": "一包小鱼干", "bought": "买了包小鱼干，油纸包得严实。",
		"icon": "res://assets/sprites/items/item_pet_fish.png"},
	# 城里货单（N5，养成设计稿 §1.4/§2.3）：与校门口货单只共用面
	# 板组件、不共用货单——成人气五件，全 1 点。方便面/火腿肠是
	# 零食（kind=snack，自吃走既有零食口径）；杂志 kind=magazine
	# ——不是 book：不挂背包「读」按钮、不入智力账（设计稿 §3.3
	# 「杂志无数值」写死）；润唇膏 kind=gift 但不进 GIFT_DEFS——
	# 伴侣不在好感名单（§3.4 伴侣注记），只作持有物，购买零好感。
	"fangbianmian": {"name": "方便面", "kind": "snack", "price": 1, "once": false,
		"desc": "一袋方便面，干吃也行。",
		"origin": "城里小卖部买的，放在柜子里。",
		"buy_name": "一袋方便面", "bought": "买了袋方便面，塞进柜子里。",
		"icon": "res://assets/sprites/items/item_fangbianmian.png"},
	"huotui": {"name": "火腿肠", "kind": "snack", "price": 1, "once": false,
		"desc": "一根火腿肠，剥开就能吃。",
		"origin": "城里小卖部买的，揣在兜里。",
		"buy_name": "一根火腿肠", "bought": "买了根火腿肠，揣进口袋里。",
		"icon": "res://assets/sprites/items/item_huotui.png"},
	"mag_wenxue": {"name": "文学杂志", "kind": "magazine", "price": 1, "once": true,
		"desc": "新到的一期文学杂志。",
		"origin": "城里小卖部买的，晚上翻两页。",
		"buy_name": "一本文学杂志", "bought": "买了本文学杂志，封面还没拆。",
		"icon": "res://assets/sprites/items/item_mag_wenxue.png"},
	"mag_shenghuo": {"name": "生活杂志", "kind": "magazine", "price": 1, "once": true,
		"desc": "讲过日子的生活杂志。",
		"origin": "城里小卖部买的，垫在桌角。",
		"buy_name": "一本生活杂志", "bought": "买了本生活杂志，顺手摆在桌上。",
		"icon": "res://assets/sprites/items/item_mag_shenghuo.png"},
	"gift_runchun": {"name": "润唇膏", "kind": "gift", "price": 1, "once": true,
		"desc": "一支润唇膏，冬天用的。",
		"origin": "城里小卖部买的，没拆封。",
		"buy_name": "一支润唇膏", "bought": "买了支润唇膏，放在外套口袋里。",
		"icon": "res://assets/sprites/items/item_gift_runchun.png"},
}
## 商店定版表（N1，养成设计稿 §1.0/§3.1）：购买面板四店共用一个
## 组件，换货单与标题即成店。N2 补药店一行；宠物店（N3）、城里
## 小卖部（N5）各自往本表补行、组件不动。
const STORE_DEFS: Dictionary = {
	"kiosk": {
		"title": "校门口的小卖部",
		"flavor": "校门口的小卖部，玻璃罐里装着糖，罐口压着一张算错的账。",
		"goods": ["latiao", "tang", "qishui", "book_sanwen", "book_xiti",
			"book_heding", "gift_tousheng", "gift_mingxinpian"],
	},
	# 药店（N2 迁址，养成设计稿 §1.2）：货架三件原样平移，变的只有
	# 入口点位、面板标题与图标（§4）；开面板问候语在 open_store 内
	# 按店分发（平移老货架原句）。
	"pharmacy": {
		"title": "县医院门口的药店",
		"flavor": "县医院门口的药店，柜台擦得发亮，药味先迎出来。",
		"goods": ["med", "book", "stock"],
	},
	# 宠物店（N3，养成设计稿 §1.3）：县城街面新点位、简景子面板
	# 同健身房先例（进出不新增地区状态）；货单 = 猫/狗二选一 +
	# 宠物用品两件。买定宠物后重开面板，店主一句「它挺好的吧」
	# 走 open_store 的状态行（纯文本行、无行动）。
	"petshop": {
		"title": "县城的宠物店",
		"flavor": "县城的宠物店，笼子擦得干净，门口的水碗满着。",
		"goods": ["pet_cat", "pet_dog", "pet_food", "pet_fish"],
	},
	# 城里小卖部（N5，养成设计稿 §1.4）：不新开点位、不新造店主
	# ——货架直接挂杨丽华的既有 NPC 点位，与她的攀谈行并列；商
	# 店与好感互不读（购买不涨 favor，断言锁）。
	"cityshop": {
		"title": "城里的小卖部",
		"flavor": "城里的小卖部，货架不高，东西码得齐齐整整，账本压在算盘底下。",
		"goods": ["fangbianmian", "huotui", "mag_wenxue",
			"mag_shenghuo", "gift_runchun"],
	},
}

## 「另一边」页面文本（平移各章场景内定稿，一字不改；键为页号）。
const OTHER_SIDE_PAGES: Dictionary = {
	1: {"title": "另一边 · 一", "body": "她把那板药往围裙兜底按了按，又按了按。\n看了一眼他的背影。\n这孩子，什么都往肚子里咽。\n像她。"},
	2: {"title": "另一边 · 二", "body": "他走后，她把黑板后面那本书抽了出来。\n摸了摸封面，又塞回去。\n动作很快，像怕谁看见——\n其实没人看她。"},
	3: {"title": "另一边 · 三", "body": "出发前，他蹲在摩托旁边很久。\n最后拍了拍车座，说了句：\n争点气。"},
	4: {"title": "另一边 · 四", "body": "那天夜里，老周回到家，把工具箱底的钱都拿出来，数了一遍。\n数完，他又放回去一半。\n不是舍不得——钱给得太多，她知道了，不肯要。"},
	5: {"title": "另一边 · 五", "body": "车开了以后，她把脸转向窗外，巷口那个方向。\n她没哭，她在数电线杆。\n一根，又一根，数着数着，睡着了。"},
	6: {"title": "另一边 · 六", "body": ""},
}
## 「另一边 · 六」正文按伴侣三线分版（平移 street_ch6.gd 定稿，一字不改）。
const OTHER_SIDE_6_BODIES: Dictionary = {
	"A": "她见过他站在教室后门外的样子，也见过他书包里那本书。\n她早就知道，自己有时候像一个人。\n她决定不问那个人是谁。",
	"B": "她脾气直，什么话都当面说。\n只有一件事她从没问过：那只搪瓷杯，为什么谁都不能碰。\n她决定不问了。日子，还得往前过。",
	"C": "她什么都好，也什么都看得出来。\n她早就知道，他心里有一块地方，自己进不去。\n她决定不问了——不是原谅，是选了另一种过法。",
}
## 五章小结听说句与钩子（平移 street_ch5.gd 定稿，按对撞先行边分流）。
const CH5_HEARSAY_STATION_FIRST: String = "（医院那边，复查已经做完了。母亲坐在长椅上，说：没事。）"
const CH5_HOOK_STATION_FIRST: String = "车开出很远了，他还站在站台上。"
const CH5_HEARSAY_HOSPITAL_FIRST: String = "（车站那边，他到底没赶上。她在黑板上，给孩子们留了字。）"
const CH5_HOOK_HOSPITAL_FIRST: String = "医院走廊的长椅，坐了一会儿，就凉了。"
const CH5_HEARSAY_ZHOU: String = "（老周把摊子关了，去陪住院的老伴了——这事，他是听街坊说的。）"
## 六章收束句（平移 street_ch6.gd 的钩子定稿）。
const CH6_HOOK_LINE: String = "「以后」这个词，他现在听见，心里会先顿一下。"
## 二章事件链完成的回合小结收尾句（平移 street_ch2.gd 的 END_LINE）。
const CH2_END_LINE: String = "巷口的粉笔灰味儿，还留在他的袖口上。"
## 三、四章小结句（平移 street_ch3.gd / street_ch4.gd 的听说句与钩子）。
const CH3_HEARSAY_STALL: String = "（兄弟那晚修车到深夜，他是后来听老周说的——那晚，他先回了摊上。）"
const CH3_HEARSAY_OTHER: String = "（摊子那边的备料，他是后来听母亲随口提的——那晚，他没回摊上。）"
const CH3_HOOK_LINE: String = "电话挂断之后，夜还很长。"
const CH4_HEARSAY_FATHER: String = "（这一夜借钱的路上，他撞见了那个人。这件事，他谁都没提。）"
const CH4_HEARSAY_PAID: String = "（押金是当场交齐的。这一夜，他没出门，也没欠下谁的人情。）"
const CH4_HOOK_LINE: String = "「等你考上大学，妈就享福了。」——她说完，自己先笑了。"

const HEARSAY_A: String = "（巷口那边的讲题声，他是后来听街坊说起的——那天早上，他没去。）"
const HEARSAY_B: String = "（摊子那边的忙乱，他是后来听母亲随口提的——那天早上，他不在。）"
const HEARSAY_NONE: String = "（摊边的忙乱和巷口的讲题声，他后来都只是听说——那天早上，他哪边都没顾上。）"
const HOOK_LINE: String = "那板药到底是什么，他没问出口。"
## 三章链半途挡住四章链时的小结/预告指向（QA1 遗留 O2，P5 落地，
## 用户 2026-12-01 21:54 拍板「小结给指向」）：只给一句话指路——
## 先了结修车摊那一夜的事；不改任何触发/顺延判定，不剧透后续。
const CH3_POINTER_LINE: String = "（修车摊那边还有事没了结——先去把那一夜的事处理完，后头的事才好接着来。）"
## 送书未遂的小结回响（E6，扩充方案 §6.6 第 3 层）：买过书、没递
## 出去、开口不足时，挂在 ch2_done 所在回合的小结末尾——当时不懂，
## 后来回望才懂；只呈现，不改任何判定与旗标。
const CH2_BOOK_SUMMARY_LINE: String = "（书还在包底。他把拉链又往紧里拉了拉。）"
## 苏阳线收束听说句（E4，扩充方案 §3.2）：回合 26–29 回乡回合的
## 小结专属一条——考上县高中、给姐姐打了电话；只给攒过这条线的
## 玩家（suyang_stage ≥1），播一次即销（suyang_news_heard）。
const SUYANG_NEWS_LINE: String = "（听说苏阳考上了县里的高中，还给姐姐打了个电话。她让他好好读，他说知道了。）"
## 宠物小结句（N3，养成设计稿 §3.5）：时期一小结听说位借句，
## 专属句不入轮换池、全期至多 2 次（pet_news_count 把守，防腻）。
const PET_NEWS_LINES: Dictionary = {
	"cat": "（小狸把饭桌底下当了窝，妈往桌子底下多扫了一眼，转身又去忙蒸笼了。）",
	"dog": "（阿黄睡在门口，听见妈回来，尾巴在地上扫了两下。）",
}
## 时期三巷口点位专属题头（E4，扩充方案 §3.4）：新黑板的远景——
## 只换标签/题头文案，不新开场景、不给任务（孩子线的克制口径）。
const ALLEY_TITLE_P3: String = "巷口 · 新黑板"
## 网购解锁的小结行（E6，扩充方案 §6.3）：时期二解锁（回合 21）与
## 时期三全量开放（回合 23）各出现一次，文案为方案原文。
const SHOP_UNLOCK_SUMMARY_LINE: String = "（手机里多了个买东西的应用。他点开看了一眼又关了——暂时没什么要买的。）"
## 环境听说句池（E2，按时期分池 6/5/5 + 洗牌袋轮换：袋内不重复、
## 抽完重洗，顺序由时期+轮次确定性种子生成，见 _ambient_hearsay）。
## 时期三池不含「老周媳妇炖汤」——五章老周已关摊、母亲线已收束，
## 该句在时期三与 canon 冲突（扩充方案 §6.5 指认），仅留时期一池。
const HEARSAY_POOLS: Dictionary = {
	1: [
		"（老周的摊子今天收得早，听说他媳妇给他炖了汤。）",
		"（巷口的黑板上添了新题，孩子们放学了还围在那儿。）",
		"（街口的桂花开了，没人提，他闻到了。）",
		"（隔壁卖豆浆的大姐把摊子往里挪了半尺，说街口宽敞些，推车好过。）",
		"（巷口那棵槐树落了一地花，扫街的说今年开得早。）",
		"（学校门口的小卖部换了新招牌，赊账的本子还是旧的那本。）",
	],
	2: [
		"（医院走廊的长椅上总睡着人，护士路过时脚步都放轻了。）",
		"（车站广播说晚点是常事，拎着行李的人听完又坐下了。）",
		"（连着下了三天雨，早点摊的棚布换了块新的，颜色不一样了。）",
		"（听说厂里招暑假工，名额不多，去晚了就没有了。）",
		"（巷口的黑板擦得很干净，只在角落留了一道旧粉笔印。）",
	],
	3: [
		"（工资条他看了两遍，数字没错，就是留不下什么。）",
		"（房东把楼道灯换了，说电费各家平摊，写在了一张纸上贴在门后。）",
		"（合租的人夜里回来得很晚，热水壶总是他先烧好的那一壶。）",
		"（末班车收车早，他跑过两回，第三回学乖了，看着表出门。）",
		"（街口的桂花开了又谢，他这回连闻到的那一下都没停脚。）",
	],
}

## 到达型特殊事件的作用域（E3）：待播事件只在这些行动 id 被选时
## 抢先播出（均为同街景/同地区的文本行动，事件行动与进出子场所不抢，
## 保证主线链的菜单门控与触发顺序分毫不动）。
const ARRIVAL_SCOPES: Dictionary = {
	"evt_01": ["help_stall", "help_stall_summer", "homework", "oldstreet_stand"],
	"evt_10": ["school_study", "school_chat"],
	"evt_11": ["help_stall", "help_stall_summer", "homework", "oldstreet_stand", "zhou_chat", "repair_help", "repair_look", "home_study"],
	"evt_22": ["help_stall", "help_stall_summer", "homework", "oldstreet_stand", "zhou_chat", "repair_help", "repair_look", "home_study"],
	"evt_27": ["oldstreet_stand", "repair_look", "visit3", "visit3_radio", "room_sit", "room_sit_after"],
	"evt_28": ["alley_sit"],
	# E4 支线可玩化：老周拍 3（看摊半天）作用域同 evt_11；苏阳拍 3
	# （问问题）挂巷口文本行动；房东拍 2 挂城里文本/打工行动（拍 1
	# 为出租屋楼下攀谈行动，不走待播槽，见 FREE_ACTIONS city_home）。
	"evt_31": ["help_stall", "help_stall_summer", "homework", "oldstreet_stand", "zhou_chat", "repair_help", "repair_look", "home_study"],
	"evt_32": ["teach_watch", "teach_watch_summer", "teach_help", "alley_sit"],
	"landlord_grace": ["city_walk", "resume_apply", "resume_after", "p3_job"],
}

## 操作情境提示文案（FIX8 主线引导，设计稿 §2）：每条只在首次相
## 关情境出现一次（guide_tip_<id> 旗标落盘），二周目整体不出。
const GUIDE_TIPS: Dictionary = {
	"move": "点按地面就能走过去；走到亮着的牌子跟前，点它就能做事。",
	"map": "去别的地方在这里选：路上要花体力，图上标的是从这儿出发的价。",
	"end": "体力见底了：点右上角「结束回合」，或者回床上、出租屋休息，一样进下一回合。",
	"notebook": "记事本里有三页：记得的事、买来的东西、遇见的人。",
	"store": "买东西花积蓄；买过的东西收在记事本「东西」页里，用的时候去那儿点。",
	"phone": "手机里能聊天、能网购；有些消息，看了也未必回得出口。",
}

## 主线目标派生输入旗标清单（FIX13 兜底刷新）：与 guide_objective()
## 及其链 helper（_ch2/_ch3/_ch4_chain_active 与各 *_done）实际读取的
## 旗标逐一对账（F13 静态断言以源码抽取对账本清单 ⊇ 实读集）。清单
## 内旗标经 StoryState.set_flag 变更即触发目标行即时刷新（见
## _on_story_flag_changed），消灭「置位在接播/提前 return 之前、刷新
## 被推迟一整段」一类延迟；_on_dialogue_ended 落尾刷新保留为第二道。
const OBJECTIVE_INPUT_FLAGS: Array = [
	"ch1_branch",
	"ch2_done", "ch2_teach_done", "ch2_home_done",
	"ch3_done", "ch3_meet_done", "qingmei_brother_met", "zhou_backstory",
	"ch3_egg_done",
	"ch4_done", "ch4_pack_done", "ch4_item", "ch4_doctor_done",
	"ch4_deposit_paid", "ch4_brother_done",
	"phone_unlocked", "job_work_count",
	"ch5_first", "ch5_board_seen",
	"ch6_job_done", "ch6_dinner_done", "ch6_zhou_done", "ch6_board6_seen",
	"ch6_visit_done", "money_line_complete", "ending_partner",
]

enum Mode { PROLOGUE, FREE, SUMMARY, OTHER_SIDE, ENDING }
enum Beat { STALL, LAOZHOU, PHONE }

## 自由行动表（方案第五节 R1 最小集；cost 为体力，kind: text/event/rest）。
## segments 为 round_free.dialogue 段名（E2 起 3 段轮换，按 free_count_<id>
## 计数取段、确定性顺序）；计数达标时先改播特殊事件段（E3，见
## _count_storylet_for）；high_segments/high_stat/high_min：属性达标时
## 改播加料段（如察言≥5 的闲话）。
## FIX11 再平衡（2026-12-05，审计表 hidden_files/fix11-dialogue-audit.md）：
## 无任何回报挂点的纯氛围行动（homework/oldstreet_stand/repair_look/
## box_look）cost 定版为 0；其余可重复行动在回报来源耗尽且轮换段看完
## 后由 _action_exhausted 动态免扣（字典 cost 不变）。
const FREE_ACTIONS: Dictionary = {
	"breakfast": [
		{"id": "branch_a", "name": "留下来帮母亲收摊", "cost": 20, "kind": "event"},
		{"id": "help_stall", "name": "帮母亲支摊", "cost": 20, "kind": "text", "segments": ["free_stall_help_1", "free_stall_help_2", "free_stall_help_3"]},
		{"id": "help_stall_summer", "name": "帮母亲支摊", "cost": 20, "kind": "text", "segments": ["free_stall_summer_1", "free_stall_summer_2", "free_stall_summer_3"]},
		{"id": "homework", "name": "在摊边写作业", "cost": 0, "kind": "text", "segments": ["free_homework_1", "free_homework_2", "free_homework_3"]},
		{"id": "neighbor_help", "name": "帮邻摊卸一回货", "cost": 20, "kind": "supplement"},
		{"id": "ch3_egg", "name": "回摊上看看", "cost": 0, "kind": "ch3_event"},
		{"id": "oldstreet_stand", "name": "在老街站一会儿", "cost": 0, "kind": "text", "segments": ["free_oldstreet_1", "free_oldstreet_2", "free_oldstreet_3"]},
	],
	"repair": [
		{"id": "ch3_meet", "name": "看看那辆摩托", "cost": 0, "kind": "ch3_event"},
		{"id": "ch3_zhou", "name": "听老周说说话", "cost": 0, "kind": "ch3_event"},
		{"id": "ch6_zhou", "name": "去看看老周", "cost": 0, "kind": "ch6_event"},
		{"id": "zhou_chat", "name": "听老周闲聊", "cost": 10, "kind": "text", "segments": ["free_zhou_chat_1", "free_zhou_chat_3", "free_zhou_chat_4"], "high_segments": ["free_zhou_chat_2"], "high_stat": "察言", "high_min": 5},
		{"id": "repair_help", "name": "给修车摊打下手", "cost": 20, "kind": "text", "segments": ["free_repair_help_1", "free_repair_help_2", "free_repair_help_3"]},
		{"id": "repair_look", "name": "去修车摊看看", "cost": 0, "kind": "text", "segments": ["free_repair_look_1", "free_repair_look_2", "free_repair_look_3"]},
	],
	"alley": [
		{"id": "branch_b", "name": "听她讲完这道题", "cost": 20, "kind": "event"},
		{"id": "ch2_teach", "name": "听她讲题", "cost": 0, "kind": "ch2_event"},
		{"id": "ch2_main", "name": "跟她说说话", "cost": 0, "kind": "ch2_event"},
		{"id": "ch3_alley", "name": "去巷口看看", "cost": 0, "kind": "ch3_event"},
		{"id": "ch5_board", "name": "看看黑板", "cost": 0, "kind": "ch5_event"},
		{"id": "ch6_board", "name": "看看黑板", "cost": 0, "kind": "ch6_event"},
		{"id": "teach_watch", "name": "看青梅讲题", "cost": 20, "kind": "text", "segments": ["free_teach_watch_1", "free_teach_watch_2", "free_teach_watch_3"]},
		{"id": "teach_watch_summer", "name": "看青梅讲题", "cost": 20, "kind": "text", "segments": ["free_teach_summer_1", "free_teach_summer_2", "free_teach_summer_3"]},
		{"id": "teach_help", "name": "帮着讲一道题", "cost": 20, "kind": "text", "segments": ["free_teach_help_1", "free_teach_help_2", "free_teach_help_3"]},
		{"id": "alley_sit", "name": "在巷口坐一会儿", "cost": 10, "kind": "text", "segments": ["free_alley_sit_1", "free_alley_sit_2", "free_alley_sit_3"]},
	],
	"home": [
		{"id": "ch2_home", "name": "回家看看", "cost": 0, "kind": "ch2_event"},
		{"id": "ch3_phone", "name": "接深夜的电话", "cost": 0, "kind": "ch3_event"},
		{"id": "enter_room", "name": "进老屋看看", "cost": 0, "kind": "enter_room"},
		{"id": "enter_homein", "name": "回家坐坐", "cost": 0, "kind": "enter_homein"},
		# 训练·劈柴挑水（G2，成长设计稿 §3.2/§4.4）：时期三老家家
		# 点位新增——体力 20、上限 +4、每回合限 1 次、与器械共盖
		# 260。时期一/二同点位在场，必须显式按 period 关（可用性
		# 函数 train_chop 分支），不靠地区表兜底。
		{"id": "train_chop", "name": "劈柴挑水", "cost": 20, "kind": "train", "inc": 4, "round_limit": 1, "segments": ["free_train_chop_1", "free_train_chop_2", "free_train_chop_3"]},
		# 陪陪它（N3，养成设计稿 §1.3）：时期二 homein 不开放、时
		# 期三宠物在老家——两期的喂/逗由家点位菜单承接（文本呈
		# 现，不新开场景）；与 homein 内行动共用每回合各限 1 次
		# 的把守（round_flags pet_fed/pet_played）与轮换计数。
		{"id": "pet_care_feed", "name": "喂它", "cost": 10, "kind": "pet", "pet_act": "feed"},
		{"id": "pet_care_play", "name": "逗它", "cost": 10, "kind": "pet", "pet_act": "play"},
		{"id": "rest", "name": "回屋休息（结束本回合）", "cost": 0, "kind": "rest"},
	],
	# 家里（FIX4c，设计 §3.1）：老街内子场所 homein 的五点位。温书
	# 自老街「家」菜单迁入书桌（id/费用/段数不变）；睡一觉/热饭的
	# health_restore 与 RoundSystem 的 SLEEP/MEAL(_ALONE) 常量同值，
	# 经 do_action 统一结算点走 restore_health 兑现（白名单 §2.4）。
	"homein_door": [
		{"id": "exit_homein", "name": "出门（回老街）", "cost": 0, "kind": "exit_place"},
		# 喂它/逗它（N3，养成设计稿 §1.3）：时期一宠物在家——狗在
		# 门口、猫在饭桌下，两个落点各挂一份（同一行动两处可达，
		# 每回合各限 1 次共用把守）；互动不产任何数值（断言锁）。
		{"id": "pet_feed", "name": "喂它", "cost": 10, "kind": "pet", "pet_act": "feed"},
		{"id": "pet_play", "name": "逗它", "cost": 10, "kind": "pet", "pet_act": "play"},
	],
	"homein_box": [
		{"id": "box_look", "name": "看看铁盒", "cost": 0, "kind": "text", "segments": ["free_home_box_1", "free_home_box_2", "free_home_box_3"]},
	],
	"homein_bed": [
		{"id": "sleep", "name": "睡一觉", "cost": 20, "kind": "text", "segments": ["free_home_sleep_1"], "health_restore": 18},
		{"id": "rest", "name": "回屋休息（结束本回合）", "cost": 0, "kind": "rest"},
	],
	"homein_table": [
		{"id": "hot_meal", "name": "吃顿热饭", "cost": 10, "kind": "text", "segments": ["free_home_meal_mother"], "health_restore": 8},
		{"id": "hot_meal_alone", "name": "吃顿热饭", "cost": 10, "kind": "text", "segments": ["free_home_meal_alone"], "health_restore": 5},
		{"id": "pet_feed", "name": "喂它", "cost": 10, "kind": "pet", "pet_act": "feed"},
		{"id": "pet_play", "name": "逗它", "cost": 10, "kind": "pet", "pet_act": "play"},
	],
	"homein_desk": [
		{"id": "home_study", "name": "温书", "cost": 10, "kind": "text", "segments": ["free_home_study_1", "free_home_study_2", "free_home_study_3"]},
	],
	"office": [
		{"id": "ch4_doctor", "name": "去护士站问问", "cost": 0, "kind": "ch4_event"},
		{"id": "ch4_borrow", "name": "想想押金的办法", "cost": 0, "kind": "ch4_event"},
	],
	"bench": [
		{"id": "ch4_brother", "name": "在走廊里等等", "cost": 0, "kind": "ch4_event"},
		{"id": "hospital_sit", "name": "在走廊坐一会儿", "cost": 10, "kind": "text", "segments": ["free_hospital_sit_1", "free_hospital_sit_2", "free_hospital_sit_3"]},
		{"id": "exit_hospital", "name": "离开医院（回街面）", "cost": 0, "kind": "exit_place"},
	],
	"ward": [
		{"id": "ch4_ward", "name": "进病房看看她", "cost": 0, "kind": "ch4_event"},
		{"id": "hospital_visit", "name": "探视母亲", "cost": 20, "kind": "text", "segments": ["free_hospital_visit_1", "free_hospital_visit_2", "free_hospital_visit_3"]},
		{"id": "hospital_care_cup", "name": "陪护一晚", "cost": 30, "kind": "text", "segments": ["free_hospital_care_cup", "free_hospital_care_cup_2"]},
		{"id": "hospital_care_passbook", "name": "陪护一晚", "cost": 30, "kind": "text", "segments": ["free_hospital_care_passbook", "free_hospital_care_passbook_2"]},
		{"id": "hospital_care_coat", "name": "陪护一晚", "cost": 30, "kind": "text", "segments": ["free_hospital_care_coat", "free_hospital_care_coat_2"]},
		{"id": "visit3", "name": "探望（事件外）", "cost": 20, "kind": "text", "segments": ["free_visit3_1", "free_visit3_2", "free_visit3_3"]},
		{"id": "visit3_radio", "name": "探望（事件外）", "cost": 20, "kind": "text", "segments": ["free_visit3_radio", "free_visit3_radio_2", "free_visit3_radio_3"]},
	],
	# FIX4d 场景化（设计 §3.2）：学校三点位——行动自简景键迁入，
	# id/费用/段数不变；校门口「站一会儿」为新文本行动（10 体力）。
	"school_building": [
		{"id": "school_study", "name": "自习", "cost": 20, "kind": "text", "segments": ["free_school_study_1", "free_school_study_2", "free_school_study_3"]},
	],
	"school_yard": [
		{"id": "school_chat", "name": "找同学说话", "cost": 10, "kind": "text", "segments": ["free_school_chat_1", "free_school_chat_2", "free_school_chat_3"]},
		# 训练·跑圈（G2，成长设计稿 §3.2/§4.1）：操场既有点位新增
		# 行动——体力 20、上限 +4、每回合限 2 次、一期阶段盖 140。
		# kind=train 走训练专用结算（不可垫付硬门槛/阶段盖/train_settle
		# 唯一写入口），段子三段轮换与自由行动同框架。
		{"id": "train_run", "name": "去操场跑两圈", "cost": 20, "kind": "train", "inc": 4, "round_limit": 2, "segments": ["free_train_run_1", "free_train_run_2", "free_train_run_3"]},
	],
	"school_gate": [
		{"id": "school_stand", "name": "站一会儿", "cost": 10, "kind": "text", "segments": ["free_school_stand_1", "free_school_stand_2", "free_school_stand_3"]},
		# 小卖部（N1，养成设计稿 §1.1）：校门口点位加商店行——开
		# 面板 = 点位行动 10 体力，面板内购买不再扣体力（§1.0 共用
		# 规则）；店主是无名功能性人物，不进好感名单、无对话段。
		{"id": "kiosk", "name": "去小卖部看看", "cost": 10, "kind": "kiosk"},
	],
	# FIX4d 场景化（设计 §3.3）：县城四点位——行动自简景键迁入，
	# id/费用/段数不变。
	"county_job": [
		{"id": "job_work", "name": "暑假打工", "cost": 30, "kind": "job"},
		# 训练·搬货（G2，成长设计稿 §3.2/§4.2）：与 job_work 并列
		# 两行分账——打工是打工（计数/健康 −3 既有口径），搬货是
		# 搬货（训练：体力 20、上限 +4、每回合限 2 次、健康 −2 走
		# 白名单、二期阶段盖 180）；菜单与段子都把两件事分清。
		{"id": "train_carry", "name": "帮店里搬货", "cost": 20, "kind": "train", "inc": 4, "round_limit": 2, "note": "帮着搬，不算工钱", "segments": ["free_train_carry_1", "free_train_carry_2", "free_train_carry_3"]},
	],
	"county_station": [
		{"id": "enter_station", "name": "去车站", "cost": 0, "kind": "enter_station"},
	],
	"county_hospital": [
		{"id": "enter_hospital", "name": "去医院", "cost": 0, "kind": "enter_hospital"},
	],
	# 药店（N2 迁址，养成设计稿 §1.2）：县城医院大门旁临街新点位，
	# 自老街早点摊菜单迁来（FIX4d「药店不迁」定版被用户 2026-12-03
	# 新口径推翻，留痕于此）。开面板 = 点位行动 10 体力，面板内购
	# 买走 buy_item 结算（与小卖部共用开架口径，kind=kiosk + store
	# 分发）；点位独立于医院大门点位显示——时期一医院呈现（回合
	# 12–15）期间并入医院呈现点位表（落位见 _sync_pharmacy_spot）。
	"county_pharmacy": [
		{"id": "pharmacy", "name": "去药店看看", "cost": 10, "kind": "kiosk", "store": "pharmacy"},
	],
	# 宠物店（N3，养成设计稿 §1.3）：县城街面新点位（打工店与街
	# 面之间空档，判定区与既有点位逐对零重叠，量测见 n3-progress）；
	# 开面板 = 点位行动 10 体力（四店共用口径 §1.0），面板内购买
	# 走 buy_store_item 唯一结算点（kind=kiosk + store 分发）。
	"county_petshop": [
		{"id": "petshop", "name": "去宠物店看看", "cost": 10, "kind": "kiosk", "store": "petshop"},
	],
	"county_street": [
		{"id": "county_stroll", "name": "逛县城", "cost": 10, "kind": "text", "segments": ["free_county_stroll_1", "free_county_stroll_2", "free_county_stroll_3"]},
	],
	"station": [
		{"id": "station_sit", "name": "在站台坐一会儿", "cost": 10, "kind": "text", "segments": ["free_station_sit_1", "free_station_sit_2", "free_station_sit_3"]},
		{"id": "exit_station", "name": "离开车站（回县城街面）", "cost": 0, "kind": "exit_place"},
	],
	"hospitalgate": [
		{"id": "enter_hospital_gate", "name": "去医院看看", "cost": 0, "kind": "enter_hospital"},
	],
	"room": [
		{"id": "room_sit", "name": "在屋里坐坐", "cost": 10, "kind": "text", "segments": ["free_room_sit_1", "free_room_sit_3", "free_room_sit_4"]},
		{"id": "room_sit_after", "name": "在屋里坐坐", "cost": 10, "kind": "text", "segments": ["free_room_sit_2", "free_room_sit_5", "free_room_sit_6"]},
		{"id": "exit_room", "name": "出门（回老街）", "cost": 0, "kind": "exit_place"},
	],
	# FIX4e 场景化（设计 §3.4）：城里五点位——行动自简景键迁入，
	# id/费用/段数不变。出租屋是城里菜单内的 rest 行动、无独立子
	# 场所入口（老屋子场所属老家），回出租屋休息落出租屋楼下点位
	# 即唯一入口，不另造 enter 行动（无双入口双状态）。
	"city_home": [
		{"id": "rest_city", "name": "回出租屋休息（结束本回合）", "cost": 0, "kind": "rest"},
		# 房东线拍 1（E4）：房东就住对门楼，楼下可攀谈一次（kind
		# landlord 专属分支置 landlord_met 后行动消失）；落点即 FIX4e
		# 预留的出租屋楼下。定版修正留痕：原「到达抢先播」与 E3 城里
		# 计数序列同域冲突（实测 E3 组 4 败），改主动攀谈（简报口径
		# 「可主动去找」+ FIX4k NPC 攀谈先例），见 e4-progress。
		{"id": "landlord_talk", "name": "跟楼下的房东说话", "cost": 10, "kind": "landlord"},
	],
	# 打工地店面（设计 §3.4/§5 定版）：兼职工资行动的唯一入口
	# （E5 时期三经济闭环）。FIX4e 的占位行动 city_job_look（店还
	# 在装修、未招工）随 E5 正式版退役（留痕于 test-e5 文件头）。
	# 兼职口径（扩充方案 §5.2 + 设定卡 E1 定版）：回合 24–29 开
	# 放、每回合限 1 次（gain_p3job_<回合>）、体力 30、积蓄 +2，
	# 同回合结束结算房租 −2 对冲（净额恒 0）；额外健康 −4 走
	# RoundSystem.HEALTH_COST_PART_TIME_JOB（FIX4 §2.3 接口）。
	"city_job": [
		{"id": "p3_job", "name": "去打工地帮工", "cost": 30, "kind": "p3job", "note": "工钱当天结，房租月底划", "segments": ["free_p3job_1", "free_p3job_2", "free_p3job_3"]},
	],
	"city_fair": [
		{"id": "ch6_job", "name": "去招聘会看看", "cost": 0, "kind": "ch6_event"},
		{"id": "resume_apply", "name": "投简历、等消息", "cost": 20, "kind": "text", "segments": ["free_resume_1", "free_resume_3", "free_resume_4"]},
		{"id": "resume_after", "name": "投简历、等消息", "cost": 20, "kind": "text", "segments": ["free_resume_2", "free_resume_5", "free_resume_6"]},
	],
	"city_dinner": [
		{"id": "ch6_dinner", "name": "去赴同学的约", "cost": 0, "kind": "ch6_event"},
	],
	"city_street": [
		{"id": "city_walk", "name": "在城里走走", "cost": 10, "kind": "text", "segments": ["free_city_walk_1", "free_city_walk_2", "free_city_walk_3"]},
	],
	# 健身房（G3，成长设计稿 §4.3）：城里第六点位，落在街面最左
	# 临街门面（职工健身房招牌门脸，改图脚本 process_g3_gym_sign.py；
	# 选位量测见 g3-progress）。简景子面板以点位菜单承载：氛围一句
	# （gym_look，0 体力文本）+ 器械训练 + 关菜单即离开——进出 0
	# 体力、地区恒城里、不新增地区状态。费用口径写死（§4.3）：零
	# 积蓄接口，不收费不发钱，叙事为打工地帮工的福利卡（文案落点
	# free_gym_look_1 与行动 note）。器械与 G2 三行动同通道：体力
	# 30、上限 +6、每回合限 2 次、健康 −3 走白名单唯一结算点、不可
	# 垫付、健康 ≤20 锁定、与劈柴共盖 260。
	"city_gym": [
		{"id": "gym_look", "name": "在健身房里看看", "cost": 0, "kind": "text", "segments": ["free_gym_look_1"]},
		{"id": "train_gym", "name": "器械训练", "cost": 30, "kind": "train", "inc": 6, "round_limit": 2, "note": "帮工的福利卡，不花钱", "segments": ["free_train_gym_1", "free_train_gym_2", "free_train_gym_3"]},
	],
	# 场景专属 NPC（FIX4k）：每点位一条聊天行动（10 体力，轻行动档），
	# 选段口径（时期×到访+软门槛 deep）见 NPC_DEFS 与 _npc_pick_segment。
	"npc_tofu": [
		{"id": "npc_tofu_talk", "name": "跟孙桂芳说话", "cost": 10, "kind": "npc", "npc": "tofu"},
	],
	"npc_wu": [
		{"id": "npc_wu_talk", "name": "跟吴奶奶说话", "cost": 10, "kind": "npc", "npc": "wu"},
	],
	"npc_qin": [
		{"id": "npc_qin_talk", "name": "跟秦大爷说话", "cost": 10, "kind": "npc", "npc": "qin"},
	],
	"npc_jiang": [
		{"id": "npc_jiang_talk", "name": "跟蒋老师说话", "cost": 10, "kind": "npc", "npc": "jiang"},
	],
	"npc_zheng": [
		{"id": "npc_zheng_talk", "name": "跟郑秀英说话", "cost": 10, "kind": "npc", "npc": "zheng"},
	],
	"npc_feng": [
		{"id": "npc_feng_talk", "name": "跟冯兰说话", "cost": 10, "kind": "npc", "npc": "feng"},
	],
	"npc_guo": [
		{"id": "npc_guo_talk", "name": "跟郭晓梅说话", "cost": 10, "kind": "npc", "npc": "guo"},
	],
	"npc_ma": [
		{"id": "npc_ma_talk", "name": "跟马长顺说话", "cost": 10, "kind": "npc", "npc": "ma"},
	],
	"npc_zhu": [
		{"id": "npc_zhu_talk", "name": "跟朱阿姨说话", "cost": 10, "kind": "npc", "npc": "zhu"},
	],
	"npc_yang": [
		{"id": "npc_yang_talk", "name": "跟杨姐说话", "cost": 10, "kind": "npc", "npc": "yang"},
		# 城里小卖部货架（N5，养成设计稿 §1.4）：攀谈行之外加一行
		# 「看看货架」——开面板 = 点位行动 10 体力（四店共用口径），
		# 面板内购买走 buy_store_item 唯一结算点；买东西不涨好感。
		{"id": "city_shop", "name": "看看货架", "cost": 10, "kind": "kiosk", "store": "cityshop"},
	],
	"npc_shen": [
		{"id": "npc_shen_talk", "name": "跟沈建平说话", "cost": 10, "kind": "npc", "npc": "shen"},
	],
}

## 场景专属 NPC 定义（FIX4k）：place = 呈现模式（与 _place_mode 同
## 口径）；pools = 各开放时期的段池（[初见, 再访, 熟络…]，段名即
## round_free.dialogue 的 title）；gate_stat = 「问得深」deep 段的
## 软门槛属性（≥NPC_GATE_MIN 改播一次）。阶段只由时期+到访决定，
## 不产钱/属性/物品（约束 A）；计数旗标 npc_<id>、npc_<id>_p<时期>、
## npc_<id>_deep 经 StoryState 入 v3 存档 flags（增量键向后兼容）。
const NPC_GATE_MIN: int = 3
const NPC_DEFS: Dictionary = {
	"tofu": {"place": "street", "gate_stat": "开口", "pools": {
		1: ["npc_tofu_p1_first", "npc_tofu_p1_again", "npc_tofu_p1_warm1", "npc_tofu_p1_warm2"],
		2: ["npc_tofu_p2_first", "npc_tofu_p2_again", "npc_tofu_p2_warm1"]}},
	"wu": {"place": "street", "gate_stat": "察言", "pools": {
		1: ["npc_wu_p1_first", "npc_wu_p1_again", "npc_wu_p1_warm1", "npc_wu_p1_warm2"],
		2: ["npc_wu_p2_first", "npc_wu_p2_again", "npc_wu_p2_warm1"]}},
	"qin": {"place": "school", "gate_stat": "开口", "pools": {
		1: ["npc_qin_p1_first", "npc_qin_p1_again", "npc_qin_p1_warm1", "npc_qin_p1_warm2", "npc_qin_p1_warm3"]}},
	"jiang": {"place": "school", "gate_stat": "察言", "pools": {
		1: ["npc_jiang_p1_first", "npc_jiang_p1_again", "npc_jiang_p1_warm1", "npc_jiang_p1_warm2", "npc_jiang_p1_warm3"]}},
	"zheng": {"place": "county", "gate_stat": "察言", "pools": {
		1: ["npc_zheng_p1_first", "npc_zheng_p1_again", "npc_zheng_p1_warm1"],
		2: ["npc_zheng_p2_first", "npc_zheng_p2_again", "npc_zheng_p2_warm1"]}},
	"feng": {"place": "county", "gate_stat": "开口", "pools": {
		2: ["npc_feng_p2_first", "npc_feng_p2_again", "npc_feng_p2_warm1", "npc_feng_p2_warm2", "npc_feng_p2_warm3"]}},
	"guo": {"place": "hospital", "gate_stat": "开口", "pools": {
		1: ["npc_guo_p1_first", "npc_guo_p1_again", "npc_guo_p1_warm1"],
		2: ["npc_guo_p2_first", "npc_guo_p2_again"],
		3: ["npc_guo_p3_first", "npc_guo_p3_again", "npc_guo_p3_warm1"]}},
	"ma": {"place": "hospital", "gate_stat": "察言", "pools": {
		1: ["npc_ma_p1_first", "npc_ma_p1_again", "npc_ma_p1_warm1"],
		2: ["npc_ma_p2_first", "npc_ma_p2_again", "npc_ma_p2_warm1"]}},
	"zhu": {"place": "station", "gate_stat": "察言", "pools": {
		2: ["npc_zhu_p2_first", "npc_zhu_p2_again", "npc_zhu_p2_warm1", "npc_zhu_p2_warm2", "npc_zhu_p2_warm3"]}},
	"yang": {"place": "city", "gate_stat": "开口", "pools": {
		3: ["npc_yang_p3_first", "npc_yang_p3_again", "npc_yang_p3_warm1", "npc_yang_p3_warm2", "npc_yang_p3_warm3"]}},
	"shen": {"place": "city", "gate_stat": "察言", "pools": {
		3: ["npc_shen_p3_first", "npc_shen_p3_again", "npc_shen_p3_warm1", "npc_shen_p3_warm2", "npc_shen_p3_warm3"]}},
}
## 好感度（G5，成长设计稿 §8）：13 人名单与账本在 RoundSystem
## （FAVOR_PEOPLE / favor），本节是来源接线与呈现口径。六类来源
## （§8.3）：A 阶段推进（总谈次 1/2/3 各 +2，阶段旗标的账面影子）/
## B 深聊达成 +3 / C 帮忙里程碑 +3（逐人挂既有 free_count）/ D 支线
## 节拍（仅老周/苏阳）/ E 时期回访 +2/期 / 交心段 +3（L3 解锁段
## 播完结算）；外加养成稿 §3.4 的 F 礼物 +2（N4，见 GIFT 段）。
## 防刷三条写死：重复攀谈 0 分（只认来源点）、只在当面涨（听说/
## 聊天提及不给）、全部来源旗标幂等。不衰减、不产数值、判定零读。
## C 源逐人挂点（§8.3 表）：豆腐=支摊合计≥4 / 吴=看讲题合计≥3 /
## 秦=校门口站≥3 / 蒋=自习≥4 / 郑=时期二攀谈≥3（看报口径，与冯
## 错开）/ 冯=逛县城≥4 / 郭=陪护合计≥2 / 马=医院坐≥3 / 朱=站台
## 坐≥3 / 杨=城里走走≥3 / 沈=投简历合计≥3。老周无 C 源；苏阳无
## A/C 源，其 D 源三拍 = 三章链初见 +3（favor_d_suyang_meet，
## §8.3 总供给 8 的差额落点，见 g5-progress 留痕）+ evt_32 +3 +
## evt_32 深版 +2，合计 8、L2 见顶（孩子口径）。
## 心事摘录（人物页 L3 解锁行「她说过的话」，与心事段同源一句）。
const FAVOR_HEART_LINES: Dictionary = {
	"tofu": "她说，守的不是摊子，是这条街上的人情。",
	"wu": "她说，坐在巷口，心里有个盼头，日子就过得下去。",
	"qin": "他说，没考上的娃回来打声招呼，他能记到现在。",
	"jiang": "她说，学生肯多读点书，她批本子批到多晚都成。",
	"zheng": "她说，这条街看着热闹，就是留不住年轻人。",
	"feng": "她说，卖票的时候，她总多说一句一路平安。",
	"guo": "她说，家属先稳住了，病人才有主心骨。",
	"ma": "他说，陪护的人老得快，可心里有个主心骨。",
	"zhu": "她说，走了的人就不常回来了，她都记着脸。",
	"yang": "她说，这楼里的人来来去去，她把账都记清爽了。",
	"shen": "他说，名字写工整点，别让哪个名字先被潦草对待了。",
	"zhou": "他说，人这一辈子，少等。",
	"suyang": "他说，等他长大了，也要像姐姐那样站在黑板前面。",
}
## 礼物对口表（N4，养成设计稿 §3.4）：物品 → 可送对象。橘子糖是
## 吃食、通用 13 人；头绳只合年轻女性（吴/郭/冯/杨）；明信片只
## 合会写字、会回信的人（蒋/沈/郑）。不对口就不显示送礼行（源头
## 防错送，不做送错婉拒戏）。小鱼干是宠物用品、不作礼物。
const GIFT_DEFS: Dictionary = {
	"tang": ["tofu", "wu", "qin", "jiang", "zheng", "feng", "guo",
		"ma", "zhu", "yang", "shen", "zhou", "suyang"],
	"gift_tousheng": ["wu", "guo", "feng", "yang"],
	"gift_mingxinpian": ["jiang", "shen", "zheng"],
}
## 赠礼段（按物品分段，旁白体——收礼人由当面语境自明，不点名）。
const GIFT_SEGMENTS: Dictionary = {
	"tang": "favor_gift_tang",
	"gift_tousheng": "favor_gift_tousheng",
	"gift_mingxinpian": "favor_gift_mingxinpian",
}

## 街景互动点所属片区（地区只经地图切换，步行跨片区不改地区状态）。
## station 是县城地区的子场所、hospitalgate/room 是老家地区的子场所入口
## 与本体——子场所呈现由 place_override 切换，地区归属不变。
const SPOT_REGION: Dictionary = {
	"breakfast": "laojie", "repair": "laojie", "home": "laojie", "alley": "xiang",
	"office": "county", "bench": "county", "ward": "county",
	"station": "county", "hospitalgate": "laojia", "room": "laojia",
	"homein_door": "laojie", "homein_box": "laojie", "homein_bed": "laojie",
	"homein_table": "laojie", "homein_desk": "laojie",
	"school_building": "school", "school_yard": "school", "school_gate": "school",
	"county_job": "county", "county_station": "county",
	"county_hospital": "county", "county_street": "county",
	"county_pharmacy": "county", "county_petshop": "county",
	"city_home": "city", "city_job": "city", "city_fair": "city",
	"city_dinner": "city", "city_street": "city", "city_gym": "city",
	"npc_tofu": "laojie", "npc_wu": "xiang",
	"npc_qin": "school", "npc_jiang": "school",
	"npc_zheng": "county", "npc_feng": "county",
	"npc_guo": "county", "npc_ma": "county", "npc_zhu": "county",
	"npc_yang": "city", "npc_shen": "city",
}
const SPOT_TITLES: Dictionary = {
	"breakfast": "早点摊", "repair": "修车摊 · 老周", "alley": "巷口 · 小黑板", "home": "家",
	"office": "护士站 · 缴费", "bench": "走廊长椅", "ward": "病房",
	"station": "车站 · 站台", "hospitalgate": "县医院", "room": "老屋",
	"homein_door": "家 · 门口", "homein_box": "床头柜 · 铁盒", "homein_bed": "床",
	"homein_table": "饭桌", "homein_desk": "书桌",
	"school_building": "教学楼门口", "school_yard": "操场", "school_gate": "校门口",
	"county_job": "打工店门口", "county_station": "车站入口",
	"county_hospital": "医院大门", "county_street": "街面",
	"county_pharmacy": "药店", "county_petshop": "宠物店",
	"city_home": "出租屋楼下", "city_job": "打工地", "city_fair": "招聘会",
	"city_dinner": "饭店门口", "city_street": "街面", "city_gym": "职工健身房",
	"npc_tofu": "豆腐摊 · 孙桂芳", "npc_wu": "巷口 · 吴奶奶",
	"npc_qin": "校门口 · 秦大爷", "npc_jiang": "教学楼 · 蒋老师",
	"npc_zheng": "报刊亭 · 郑秀英", "npc_feng": "车站入口 · 冯兰",
	"npc_guo": "护士站 · 郭晓梅", "npc_ma": "走廊长椅 · 马长顺",
	"npc_zhu": "站台 · 朱阿姨", "npc_yang": "小卖部 · 杨丽华",
	"npc_shen": "招聘会 · 沈建平",
}
## 热点 → 标签节点（FIX4a）：底板化与触发描边、浮层互斥都走这张表。
const SPOT_LABEL_NODES: Dictionary = {
	"breakfast": "BreakfastLabel", "repair": "RepairLabel", "alley": "AlleyLabel",
	"home": "HomeLabel", "hospitalgate": "HospitalGateLabel",
	"office": "OfficeLabel", "bench": "BenchLabel", "ward": "WardLabel",
	"station": "StationLabel", "room": "RoomLabel",
	"homein_door": "HomeInDoorLabel", "homein_box": "HomeInBoxLabel",
	"homein_bed": "HomeInBedLabel", "homein_table": "HomeInTableLabel",
	"homein_desk": "HomeInDeskLabel",
	"school_building": "SchoolBuildingLabel", "school_yard": "SchoolYardLabel",
	"school_gate": "SchoolGateLabel",
	"county_job": "CountyJobLabel", "county_station": "CountyStationLabel",
	"county_hospital": "CountyHospitalLabel", "county_street": "CountyStreetLabel",
	"county_pharmacy": "CountyPharmacyLabel", "county_petshop": "CountyPetshopLabel",
	"city_home": "CityHomeLabel", "city_job": "CityJobLabel",
	"city_fair": "CityFairLabel", "city_dinner": "CityDinnerLabel",
	"city_street": "CityStreetLabel", "city_gym": "CityGymLabel",
	"npc_tofu": "NpcTofuLabel", "npc_wu": "NpcWuLabel",
	"npc_qin": "NpcQinLabel", "npc_jiang": "NpcJiangLabel",
	"npc_zheng": "NpcZhengLabel", "npc_feng": "NpcFengLabel",
	"npc_guo": "NpcGuoLabel", "npc_ma": "NpcMaLabel",
	"npc_zhu": "NpcZhuLabel", "npc_yang": "NpcYangLabel",
	"npc_shen": "NpcShenLabel",
}
const STREET_NODE_NAMES: Array[String] = [
	"BgSprite", "StreetArt", "BlackboardSprite", "BlackboardText", "BlackboardMathText", "BlackboardLastText", "MotherSprite", "StallSprite",
	"LaozhouSprite", "QingmeiSprite", "BrotherSprite", "MotorcycleSprite",
	"BreakfastLabel", "RepairLabel", "AlleyLabel", "HomeLabel", "HospitalGateLabel",
	"BreakfastStall", "RepairStall", "AlleySpot", "HomeSpot", "HospitalSpot",
	"NpcTofuSprite", "NpcWuSprite", "NpcTofuLabel", "NpcWuLabel",
	"NpcTofuSpot", "NpcWuSpot",
]
const HOSPITAL_NODE_NAMES: Array[String] = [
	"HospitalBgSprite", "HospitalBrotherSprite", "HospitalMotherSprite", "BrotherWardSprite",
	"OfficeLabel", "BenchLabel", "WardLabel",
	"OfficeSpot", "BenchSpot", "WardSpot",
	"NpcGuoSprite", "NpcMaSprite", "NpcGuoLabel", "NpcMaLabel",
	"NpcGuoSpot", "NpcMaSpot",
]
## 子场所呈现节点（R4）：车站整图（青梅立绘单独管理，不在此列切换）/
## 老屋整图（伴侣立绘单独管理）。
const STATION_NODE_NAMES: Array[String] = [
	"StationBgSprite", "StationLabel", "StationSpot",
	"NpcZhuSprite", "NpcZhuLabel", "NpcZhuSpot",
]
const ROOM_NODE_NAMES: Array[String] = [
	"RoomBgSprite", "RoomLabel", "RoomSpot",
]
## 家里子场所呈现节点（FIX4c）：整图 + 五点位标签/热点。
const HOMEIN_NODE_NAMES: Array[String] = [
	"HomeInBgSprite",
	"HomeInDoorLabel", "HomeInBoxLabel", "HomeInBedLabel",
	"HomeInTableLabel", "HomeInDeskLabel",
	"HomeInDoorSpot", "HomeInBoxSpot", "HomeInBedSpot",
	"HomeInTableSpot", "HomeInDeskSpot",
]
## 学校街景呈现节点（FIX4d）：整图（平面、深度带关）+ 三点位。
const SCHOOL_NODE_NAMES: Array[String] = [
	"SchoolBgSprite",
	"SchoolBuildingLabel", "SchoolYardLabel", "SchoolGateLabel",
	"SchoolBuildingSpot", "SchoolYardSpot", "SchoolGateSpot",
	"NpcQinSprite", "NpcJiangSprite", "NpcQinLabel", "NpcJiangLabel",
	"NpcQinSpot", "NpcJiangSpot",
]
## 县城街景呈现节点（FIX4d）：整图（平面）+ 四点位。医院大门点位
## 的显隐另有口径（时期二才出现，_refresh_story_visuals county 支）。
const COUNTY_NODE_NAMES: Array[String] = [
	"CountyBgSprite",
	"CountyJobLabel", "CountyStationLabel",
	"CountyHospitalLabel", "CountyStreetLabel", "CountyPetshopLabel",
	"CountyJobSpot", "CountyStationSpot",
	"CountyHospitalSpot", "CountyStreetSpot", "CountyPetshopSpot",
	"NpcZhengSprite", "NpcFengSprite", "NpcZhengLabel", "NpcFengLabel",
	"NpcZhengSpot", "NpcFengSpot",
]
## 城里街景呈现节点（FIX4e）：整图（平面、冷调）+ 五点位。
const CITY_NODE_NAMES: Array[String] = [
	"CityBgSprite",
	"CityHomeLabel", "CityJobLabel", "CityFairLabel",
	"CityDinnerLabel", "CityStreetLabel", "CityGymLabel",
	"CityHomeSpot", "CityJobSpot", "CityFairSpot",
	"CityDinnerSpot", "CityStreetSpot", "CityGymSpot",
	"NpcYangSprite", "NpcShenSprite", "NpcYangLabel", "NpcShenLabel",
	"NpcYangSpot", "NpcShenSpot",
]

var mode: int = Mode.FREE
var beat: int = Beat.STALL
## 攀谈菜单头好感绘制格（FIN，_ready 内建、挂 ActionTitle 下一行）。
var _menu_favor_bar: FavorBar = null
var box_view_active: bool = false
var intro_done: bool = false
var dialogue_active: bool = false
var current_balloon: CanvasLayer = null
## 当前对话的来路：beat（序幕节拍）/ branch（分支事件行动）/ free（自由行动短文本）。
var dialogue_kind: String = ""
## 刚播的 kind=text 自由行动 id（FIX13）：自由段播完时 dialogue_kind
## 只剩 "free"，讲题收口结算据此认行动；do_action 入口清空、文本
## 分支落点前赋值，被事件段抢播（storylet）时保持空、不结算。
var _pending_free_action_id: String = ""
var actions_done_this_round: int = 0
var _preview_pending: bool = false
var _ended_round: int = 0
var _other_side_pending: bool = false
## 待播的「另一边」页号（0 = 无；1 = 回合 1 后；2 = ch2_done 所在回合后）。
var _other_side_id: int = 0
## 本回合内刚播完 ch2_main（end_round 据此定小结与「另一边 · 二」）。
var _ch2_done_this_round: bool = false
## 本回合内刚播完三/四章事件链（end_round 据此定小结与「另一边 · 三/四」）。
var _ch3_done_this_round: bool = false
var _ch4_done_this_round: bool = false
## 三章链尾座机由「结束回合」拦截触发时，播完要接着完成这次结束回合。
var _phone_end_pending: bool = false
## 子场所呈现覆盖（R4）："" = 按地区模式呈现；"station" / "hospital" /
## "room" = 地区内整图子场所（车站/医院/老屋）；"homein" = 家里
## （FIX4c，老街内、时期一）。进出不扣体力、不改地区。
var place_override: String = ""
## 回合 22 黑板/行李由「结束回合」拦截触发时，播完接着完成这次结束回合。
var _board_end_pending: bool = false
var _luggage_end_pending: bool = false
## 老周关摊在回合开始播出时为 true（播完补开地图速览；途中到达播出不补）。
## 对撞晚到版已播标记（G4 M4 结算用）：_arrive_collision_end 选段
## 时置位，晚到段播完在 _on_dialogue_ended 消费并清零。
var _collision_late_played: bool = false
var _zhou_at_start: bool = false
## 回合 21 结束时老周关摊未被目击、本次小结走听说口径。
var _zhou_hearsay: bool = false
## 本回合刚置 ch5_done（回合 22 末，「另一边 · 五」落点判定用）。
var _ch5_done_this_round: bool = false
## 购买面板状态（N1）：四店共用 store_open 一记（N2 起药店同走本
## 面板，旧 ShopCard 的 shop_open 随面板退役）。面板互斥走
## _sync_overlay_visibility 同口径。
var store_open: bool = false
var _store_id: String = ""
## 零花钱待呈现行（N1）：结算置位、回合速览带出后即清；仅内存态
## （钱已落盘，行丢了也只是少看一句，不影响账）。
var _allowance_note: String = ""
## 记事本是否压在小结卡上打开（QA2-08）：打开时藏小结、关闭恢复。
var _notebook_over_summary: bool = false
## 小结推进闩锁（FIX10 QA3-02 加固）：_on_next_round_pressed 一次
## 小结只许推进一次，防双信号/双击/兜底与正常 pressed 同帧双发；
## 每次小结显示时复位。
var _summary_advancing: bool = false
## 药店到达提示待呈现行（N2）：首次到达县城时置位、随地图提示行
## 带出后即清；仅内存态（旗标 pharmacy_hint_seen 已落盘，行丢了
## 也只是少看一句）。
var _pharmacy_note: String = ""
## 药店点位双落位（N2）：县城呈现走街面中段（医院大门右侧临街铺
## 面）；时期一医院呈现（回合 12–15）并入医院点位表、落大门外左
## 端。两落位的标签偏移同式（点位上方），仅锚点 x 不同。
const PHARMACY_POS_COUNTY := Vector2(830, 410)
const PHARMACY_POS_HOSPITAL := Vector2(120, 410)
const PHARMACY_LABEL_OFF_MIN := Vector2(-64, -114)
const PHARMACY_LABEL_OFF_MAX := Vector2(64, -90)
## 本回合购买登记（N1）：买入短名列，end_round 汇进小结增量行
## （「买了一包辣条。」式逐件汇总，与实值对账）；回合开始拍快照
## 时随 _reset_delta_baseline 清空。
var _round_purchases: Array[String] = []
## 本回合好感来源明细（FIX11）：npc_id → {来源标签: 实增}，只由
## _gain_favor 在真的入账时记（与浮字同点），小结增量行在同人多源
## 时拆分呈现（QA2 观察项「好感 +7 拆分不可见」的处理）；随
## _reset_delta_baseline 清空，不入存档（呈现量）。
var _round_favor_detail: Dictionary = {}
## 记事本当前页（N1）：false = 记事正文 / true = 「东西」背包面。
var _notebook_items_page: bool = false
## 回合 30 已收束（ch6_done 已置、回合不再推进）：小结后（NG+ 先过
## 「另一边 · 六」）接结局尾声与回响清单（R5，见 _begin_ending）。
var _final_round: bool = false
## 结局尾声分页状态（R5）：ending_id 在 end_round 结算时定下。
var ending_id: String = ""
var ending_pages: Array = []
var ending_page: int = 0
var _ending_show_token: int = 0
## 完整告别演出期间车站青梅立绘可见（呈现管理用，段落播完即清）。
var _station_qingmei_visible: bool = false
var _partner_tex_c: Texture2D = null  # PartnerSprite 场景默认图 = C 许安
var _phone_was_open: bool = false
## 主线引导呈现节点（FIX8）：_ready 代码建（与 MenuFavorBar 同先例，
## 不动 tscn）——目标行挂 RoundHUD 顶栏下方、提示条同层居中。
var _guide_objective_label: Label = null
var _guide_toast: Label = null
var _guide_toast_hide_msec: int = 0
## 到达型特殊事件待播槽（E3）：回合开始/旅行到达时按条件置入，
## 玩家下一次做同域文本/打工行动时先播它（行动本身不消耗、不计数），
## 回合结束未播则作罢（窗口由回合范围守住）。仅内存态，不入存档。
var _arrival_pending: String = ""
var _arrival_region: String = ""
## 跨区点按待接续点位（FIX12）：点街景里别片区的点位触发衔接出行
## 时记下目标 spot_id，travel_to 落点完成后消费一次、自动打开其行
## 动菜单（玩家最初的意图）。仅内存态，不入存档；地图路径不写此
## 槽，两路互不干扰。
var _pending_spot_after_travel: String = ""
## 本回合是否到过老家（E4 苏阳收束听说判定用）：回合开始按所在
## 地区初始化、travel_to 到老家时置真。仅内存态，不入存档。
var _laojia_touched: bool = false
## 手机型特殊事件待播（E3 evt_29）：时期三回合 29 首次打开手机时置入，
## 下一次文本/打工行动前播出。
var _phone_evt_pending: bool = false
## rest 类行动待结算标记（FIX4b）：do_action 置位、end_round 在落盘前
## 消费——恢复落在结束回合结算内；被链尾/回合 22 拦截改道时标记留存，
## 真正结算的那次 end_round 才消费（频次口径：rest 本身即回合终局）。
var _rest_pending: bool = false
var _health_flash_tween: Tween = null
var _health_fill: StyleBoxFlat = null
## 小结增量行框架（G1，成长设计稿 §9.2-2②）：回合开始时拍一份
## 数值快照（七维 + 健康），end_round 结算后与实值逐项对账生成
## 增量行。框架先接七维与健康；体力上限（G2）与好感（G5）后续
## 在 _summary_delta_line 内按同一口径追加，不另起通道。
var _round_start_stats: Dictionary = {}
var _round_start_health: int = 100
## 小结增量行的体力上限快照（G2）：回合开始拍，end_round 对账出
## 「体力上限 +N」（§9.2-2 增量行覆盖训练上限）。
var _round_start_stamina_max: int = 100
## 小结增量行的好感快照（G5）：回合开始拍 favor 全账，end_round
## 对账出「好感 孙桂芳 +3」逐人增量（§9.2-2 覆盖好感全部来源）。
var _round_start_favor: Dictionary = {}
## 记事本当前页（G5 人物页扩）：0 正文 / 1 东西（背包面）/ 2 人物。
## _notebook_items_page 保留为旧口径镜像（= 页 == 1），N1/N3 断言
## 与既有调用点不改。
var _notebook_page: int = 0

## 健康条三档色（FIX4b §2.5/§2.6）：常态暗红、乏时暗黄、撑不住正红。
const HEALTH_COLOR_NORMAL: Color = Color(0.659, 0.290, 0.227)  # #A84A3A
const HEALTH_COLOR_TIRED: Color = Color(0.690, 0.541, 0.180)  # 暗黄 #B08A2E
const HEALTH_COLOR_CRITICAL: Color = Color(0.753, 0.153, 0.153)  # 正红 #C02727

## 健康过低锁定的重活（FIX4b §2.6）：健康 0–20「撑不住」时置灰 +
## 旁注「身子骨吃不消」；基础路径（回家/睡觉类/rest/结束回合）永不锁。
## 时期三兼职（p3_job）随 E5 落地补入本集（§2.6 定版清单第四项）。
const HEALTH_LOCKED_ACTIONS: Array[String] = [
	"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat",
	"job_work", "neighbor_help", "p3_job",
	# 训练四行动（G2 §0.2）：健康 ≤20 一并锁定；器械归 G3 落点，
	# id 先入集（train_gym），与白名单映射同批预置。
	"train_run", "train_carry", "train_chop", "train_gym",
]
## 小结质地句（FIX4b §2.5）：健康 21–50 时随小结呈现，只呈现不判定。
const SUMMARY_TIRED_LINE: String = "他走路比平时慢了些。"

## 热点标签节点缓存与描边状态（FIX4a，见 SPOT_LABEL_NODES）。
var _hotspot_labels: Dictionary = {}
var _highlight_state: Dictionary = {}

var chapter_dialogue: DialogueResource
var ch2_dialogue: DialogueResource
var ch3_dialogue: DialogueResource
var ch4_dialogue: DialogueResource
var ch5_dialogue: DialogueResource
var ch6_dialogue: DialogueResource
var free_dialogue: DialogueResource

@onready var player: CharacterBody2D = $Player
@onready var ambient: AmbientNpcs = $AmbientNpcs
@onready var prompt_label: Label = $PromptLayer/InteractPrompt
@onready var hud_round_label: Label = %RoundLabel
@onready var hud_region_label: Label = %RegionLabel
@onready var hud_stamina_label: Label = %StaminaLabel
@onready var hud_stamina_bar: ProgressBar = %StaminaBar
@onready var hud_health_label: Label = %HealthLabel
@onready var hud_health_bar: ProgressBar = %HealthBar
## 四维属性顶栏呈现（FIX5）：RowStats 行常驻，_refresh_hud 随 stats_changed 刷新。
@onready var hud_stats_label: Label = %StatsLabel
@onready var hud_health_note: Label = %HealthNote
@onready var end_round_button: Button = %EndRoundButton
@onready var map_panel: CanvasLayer = %MapPanel
@onready var map_title: Label = %MapTitle
@onready var map_hint: Label = %MapHint
@onready var map_stamina: Label = %MapStamina
@onready var map_canvas: MapCanvas = %MapCanvas
@onready var map_note: Label = %MapNote
@onready var action_panel: CanvasLayer = %ActionPanel
@onready var action_title: Label = %ActionTitle
@onready var action_list: VBoxContainer = %ActionList
@onready var summary_card: CanvasLayer = %SummaryCard
@onready var summary_title: Label = %SummaryTitle
@onready var summary_key: Label = %SummaryKey
@onready var summary_hearsay: Label = %SummaryHearsay
@onready var summary_health: Label = %SummaryHealth
@onready var summary_delta: Label = %SummaryDelta
@onready var summary_ledger: Label = %SummaryLedger
@onready var summary_status: Label = %SummaryStatus
@onready var next_round_button: Button = %NextRoundButton
@onready var notebook_panel: CanvasLayer = %NotebookPanel
@onready var notebook_body: Label = %NotebookBody
@onready var notebook_count: Label = %NotebookCount
@onready var simple_view: CanvasLayer = %SimpleView
@onready var simple_title: Label = %SimpleTitle
@onready var simple_flavor: Label = %SimpleFlavor
@onready var simple_actions: VBoxContainer = %SimpleActions
@onready var other_side_card: CanvasLayer = %OtherSideCard
@onready var ending_card: CanvasLayer = %EndingCard
@onready var ending_title: Label = %EndingTitle
@onready var ending_body: Label = %EndingBody
@onready var ending_next_button: Button = %EndingNextButton
@onready var notebook_button: Button = %NotebookButton
@onready var blackboard_text: Label = %BlackboardText
@onready var blackboard_math_text: Label = %BlackboardMathText
@onready var blackboard_last_text: Label = %BlackboardLastText
## 手机层（phone_ui.gd 实例，无 class_name，动态访问其脚本成员）。
@onready var phone_layer: Node = $PhoneLayer
@onready var transition_card: CanvasLayer = %TransitionCard
## 购买面板（N1）与记事本背包面（N1）节点。
@onready var store_panel: CanvasLayer = %StorePanel
@onready var store_title: Label = %StoreTitle
@onready var store_flavor: Label = %StoreFlavor
@onready var store_rows: VBoxContainer = %StoreRows
@onready var store_savings: Label = %StoreSavings
@onready var store_status: Label = %StoreStatus
@onready var notebook_scroll: ScrollContainer = %NotebookScroll
@onready var notebook_items_scroll: ScrollContainer = %NotebookItemsScroll
@onready var notebook_items_list: VBoxContainer = %NotebookItemsList
@onready var notebook_main_tab: Button = %NotebookMainTab
@onready var notebook_items_tab: Button = %NotebookItemsTab
@onready var notebook_people_tab: Button = %NotebookPeopleTab
@onready var notebook_people_scroll: ScrollContainer = %NotebookPeopleScroll
@onready var notebook_people_list: VBoxContainer = %NotebookPeopleList


func _ready() -> void:
	chapter_dialogue = load(CHAPTER1_DIALOGUE)
	ch2_dialogue = load(CHAPTER2_DIALOGUE)
	ch3_dialogue = load(CHAPTER3_DIALOGUE)
	ch4_dialogue = load(CHAPTER4_DIALOGUE)
	ch5_dialogue = load(CHAPTER5_DIALOGUE)
	ch6_dialogue = load(CHAPTER6_DIALOGUE)
	free_dialogue = load(FREE_DIALOGUE)
	# 手机切回合制口径（聊天按回合推进、网购按时期/回合解锁，R4）。
	phone_layer.set("round_mode", true)
	DialogueManager.dialogue_started.connect(_on_dialogue_started)
	DialogueManager.dialogue_ended.connect(_on_dialogue_ended)
	# 体力条样式（安卓核查低-3）：原先未配样式、是引擎默认浅灰药丸，
	# 与深色顶栏不搭。按 GameUI 规范配深底 + 珐琅蓝填充，文字保留。
	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = GameUI.COLOR_PANEL
	stamina_bg.set_corner_radius_all(4)
	var stamina_fill := StyleBoxFlat.new()
	stamina_fill.bg_color = GameUI.COLOR_ACCENT
	stamina_fill.set_corner_radius_all(4)
	hud_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	hud_stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	# 健康条（FIX4b）：暗红 #A84A3A 与体力条珐琅蓝分色，底走同一面板
	# 深色；填充色随健康三档切换在 _refresh_hud 里换（21–50 暗黄、
	# 0–20 正红），样式盒留引用供换色。
	var health_bg := StyleBoxFlat.new()
	health_bg.bg_color = GameUI.COLOR_PANEL
	health_bg.set_corner_radius_all(4)
	_health_fill = StyleBoxFlat.new()
	_health_fill.bg_color = HEALTH_COLOR_NORMAL
	_health_fill.set_corner_radius_all(4)
	hud_health_bar.add_theme_stylebox_override("background", health_bg)
	hud_health_bar.add_theme_stylebox_override("fill", _health_fill)
	hud_health_note.add_theme_color_override("font_color", HEALTH_COLOR_CRITICAL)
	# --- FIX4a 移动端 UI 规范落地（设计 §1，只动呈现） ---
	# HUD 按钮 ≥64×56、统一 GameUI 样式（禁用态双通道拉开）。
	for hud_name: String in ["MapButton", "NotebookButton", "EndRoundButton"]:
		var hud_btn: Button = get_node("%" + hud_name) as Button
		GameUI.style_button(hud_btn)
		hud_btn.custom_minimum_size = Vector2(64, 56)
	# 面板统一返回键：文案/尺寸走 GameUI.style_back_button，位置已在
	# tscn 里排到各面板容器首位（左上角口径）。
	for back_name: String in ["MapCloseButton", "NotebookCloseButton", "ActionCloseButton", "StoreLeaveButton"]:
		GameUI.style_back_button(get_node("%" + back_name) as Button)
	# 商店买入键是主行动：高 64 在 _make_store_row 内按行设定（N1/N2
	# 共用组件口径，禁用=已买/积蓄不足，走统一禁用态）。
	# 流程卡主按钮 ≥64、次级 ≥52。
	for flow_btn: Button in [next_round_button, %OtherSideButton, %TransitionButton, ending_next_button]:
		GameUI.style_button(flow_btn)
		flow_btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	GameUI.style_button(%SummaryNotebookButton)
	%SummaryNotebookButton.custom_minimum_size = Vector2(0, GameUI.SIZE_ROW_H)
	# 热点标签底板化：枢纽自管（带 hotspot_plate 标记，GameUI 的
	# 场景挂钩跳过），触发描边由 _refresh_hotspot_highlight 维护。
	for spot_id: String in SPOT_LABEL_NODES.keys():
		var lbl: Label = get_node_or_null(String(SPOT_LABEL_NODES[spot_id])) as Label
		if lbl != null:
			lbl.set_meta("hotspot_plate", true)
			_hotspot_labels[spot_id] = lbl
			GameUI.style_hotspot_label(lbl, false)
	# 攀谈菜单头好感绘制格（FIN）：FavorBar 插在 ActionTitle 下一行，
	# 居中、默认隐藏；open_action_menu 按在场人物档位喂值显隐，赠礼
	# 候选人菜单等非人物题头场合保持隐藏（open_gift_chooser 关它）。
	_menu_favor_bar = FavorBar.new()
	_menu_favor_bar.name = "MenuFavorBar"
	_menu_favor_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_favor_bar.visible = false
	var action_vbox: Container = action_title.get_parent() as Container
	action_vbox.add_child(_menu_favor_bar)
	action_vbox.move_child(_menu_favor_bar, action_title.get_index() + 1)
	# 主线引导节点（FIX8）：目标行（顶栏下方左对齐、右界避开健康旁
	# 注 x596）与操作提示条（居中、自动隐、不挡输入）代码建入
	# RoundHUD 层；内容由 _refresh_hud 与 _guide_tip 喂，见引导节。
	var hud_layer: CanvasLayer = get_node("RoundHUD") as CanvasLayer
	_guide_objective_label = Label.new()
	_guide_objective_label.name = "GuideObjective"
	_guide_objective_label.add_theme_font_size_override("font_size", 15)
	_guide_objective_label.add_theme_color_override("font_color", GameUI.COLOR_TEXT)
	_guide_objective_label.add_theme_stylebox_override("normal", GameUI.title_plate_style())
	_guide_objective_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_guide_objective_label.offset_left = 10.0
	_guide_objective_label.offset_top = 104.0
	_guide_objective_label.offset_right = 590.0
	_guide_objective_label.offset_bottom = 134.0
	_guide_objective_label.clip_text = true
	_guide_objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(_guide_objective_label)
	_guide_toast = Label.new()
	_guide_toast.name = "GuideToast"
	_guide_toast.add_theme_font_size_override("font_size", 16)
	_guide_toast.add_theme_color_override("font_color", GameUI.COLOR_TEXT)
	_guide_toast.add_theme_stylebox_override("normal", GameUI.title_plate_style())
	_guide_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_guide_toast.offset_left = -390.0
	_guide_toast.offset_right = 390.0
	_guide_toast.offset_top = 142.0
	_guide_toast.offset_bottom = 196.0
	_guide_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_guide_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_guide_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guide_toast.visible = false
	hud_layer.add_child(_guide_toast)
	# 菜单题头实底板（FIX6f U5）：地图/行动/商店/记事本题头 Label
	# 本人加 normal 样式盒底板（顶栏同口径），字号/文案/对齐不变；
	# 不动树结构——F4A 返回键同父序位与各组 % 题头查找口径不变。
	for title_lbl: Label in [action_title, store_title, map_title,
			get_node("NotebookPanel/Center/VBox/NotebookTitle") as Label]:
		_style_menu_title(title_lbl)
	# 行动菜单点 Dim 处关闭（与菜单内提示行「点按其它地方可以先不选」
	# 同口径；按钮路径不变）。
	(action_panel.get_node("Dim") as ColorRect).gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventMouseButton and event.is_pressed():
				close_action_menu())
	RoundSystem.stamina_changed.connect(_refresh_hud)
	RoundSystem.round_changed.connect(_refresh_hud)
	RoundSystem.region_changed.connect(_refresh_hud)
	RoundSystem.health_changed.connect(_refresh_hud)
	# 主线目标派生输入变更即刷新（FIX13 兜底钩子）：旗标在对话段内
	# do 置位或 ended 前段置位时，目标行不再等接播段播完/落尾刷新。
	if not StoryState.flag_changed.is_connected(_on_story_flag_changed):
		StoryState.flag_changed.connect(_on_story_flag_changed)
	# 四维属性变化即时刷新顶栏（FIX5：积蓄增减等不再等回合信号捎带）。
	# 只连轻量标签刷新——全量 _refresh_hud 会连带 _refresh_story_visuals，
	# 对话中途加点触发它会抢先按未置位旗标刷掉黑板文字等呈现（RT2 实证）。
	if not StatsSystem.stats_changed.is_connected(_refresh_stats_label):
		StatsSystem.stats_changed.connect(_refresh_stats_label)
	RoundSystem.health_padded.connect(_on_health_padded)
	%MapButton.pressed.connect(func() -> void: open_map(false))
	map_canvas.region_pressed.connect(_on_map_button)
	map_canvas.region_denied.connect(_on_map_denied)
	%NotebookButton.pressed.connect(open_notebook)
	end_round_button.pressed.connect(end_round)
	%MapCloseButton.pressed.connect(close_map)
	%ActionCloseButton.pressed.connect(close_action_menu)
	%NotebookCloseButton.pressed.connect(close_notebook)
	%SummaryNotebookButton.pressed.connect(open_notebook)
	next_round_button.pressed.connect(_on_next_round_pressed)
	%OtherSideButton.pressed.connect(_on_other_side_pressed)
	ending_next_button.pressed.connect(_on_ending_next_pressed)
	%TransitionButton.pressed.connect(_on_transition_pressed)
	# 购买面板与记事本页签（N1）：书包摘要行点入背包面、页签双向切换。
	%StoreLeaveButton.pressed.connect(close_store)
	%StorePackButton.pressed.connect(_on_store_pack_pressed)
	GameUI.style_button(%StorePackButton)
	%StorePackButton.custom_minimum_size = Vector2(0, GameUI.SIZE_ROW_H)
	GameUI.style_button(notebook_main_tab)
	GameUI.style_button(notebook_items_tab)
	GameUI.style_button(notebook_people_tab)
	notebook_main_tab.pressed.connect(func() -> void: _notebook_show_items_page(false))
	notebook_items_tab.pressed.connect(func() -> void: _notebook_show_items_page(true))
	notebook_people_tab.pressed.connect(func() -> void: _notebook_show_people_page())
	store_panel.visible = false
	notebook_items_scroll.visible = false
	notebook_items_tab.visible = false
	notebook_people_scroll.visible = false
	notebook_people_tab.visible = false
	map_panel.visible = false
	action_panel.visible = false
	summary_card.visible = false
	notebook_panel.visible = false
	other_side_card.visible = false
	ending_card.visible = false
	transition_card.visible = false
	# 黑板拼音在二章讲题段播过后保持可见（平移 street_ch2 口径）。
	blackboard_text.visible = bool(StoryState.get_flag("ch2_teach_done", false))
	# 回合 1 且第一章未完成 → 先播序幕触发；否则直接自由安排。
	if RoundSystem.current_round == 1 and not bool(StoryState.get_flag("ch1_done", false)):
		mode = Mode.PROLOGUE
		beat = Beat.STALL
	else:
		mode = Mode.FREE
		_preview_pending = true
	_sanitize_region()
	_laojia_touched = RoundSystem.region == "laojia"
	_refresh_arrival_pending()
	_apply_region_visuals(true)
	_refresh_hud()
	# 章节时代旗标的好感同步先进场落账（QA2 观察组）：继承档带着
	# 章节制旗标（如苏阳初见）进回合制时，D 源好感原先要等第一次
	# 对话结束才同步，会被首回合小结算作「本回合 +3」——来源对
	# 玩家不可见。进场先同步、再拍增量基线快照，这笔账归存档
	# 底子、不冒充本回合所得（同步幂等，后续对话结束照常调用）。
	_favor_sync_beats()
	_reset_delta_baseline()
	intro_done = true
	_update_input_lock()
	if _preview_pending and mode == Mode.FREE:
		_preview_pending = false
		# 回合开始结算与顺延/开始型触发优先于速览：回合 9 回款、三章链
		# 顺延强制、四章链开场收拾东西、回合 16 高考过场；R4 起再接
		# 录取、买手机、六章开场与老周关摊（回合开始播出版）。
		_settle_stock_if_due()
		_settle_allowance_if_due()
		if _maybe_force_ch3():
			pass
		elif _maybe_start_ch4_pack():
			pass
		elif _maybe_force_ch2():
			pass
		elif _maybe_show_gaokao():
			pass
		elif _maybe_play_admit():
			pass
		elif _maybe_buy_phone():
			pass
		elif _maybe_play_ch6_open():
			pass
		elif _maybe_play_zhou_at_start():
			pass
		elif _maybe_play_landlord_grace():
			pass
		else:
			open_map(true)


## 题头底板（FIX6f U5）：给面板题头 Label 本人加实底 normal
## 样式盒（与热点标签同 idiom，顶栏同口径 GameUI.
## title_plate_style）。不包裹、不改父子与序号：曾试
## PanelContainer 包裹，reparent 使题头唯一名注册失效（E4/N2
## 组 %ActionTitle/%StoreTitle 查找落空、组中途中止）且 F4A
## 返回键「同父且在题头之前」序位断言失效，故定版为样式盒。
func _style_menu_title(label: Label) -> void:
	if label == null:
		return
	label.add_theme_stylebox_override("normal", GameUI.title_plate_style())


func _process(_delta: float) -> void:
	# 手机面板开合 → 输入锁同步（phone_ui 无开合信号，逐帧对齐，口径同 street_ch5）。
	var phone_open_now: bool = phone_layer != null and bool(phone_layer.get("panel_open"))
	if phone_open_now != _phone_was_open:
		_phone_was_open = phone_open_now
		_update_input_lock()
		# 引导提示（FIX8）：首次打开手机出 phone 条（一次性）。
		if phone_open_now:
			_guide_tip("phone")
		# 手机型特殊事件（E3 evt_29）：时期三回合 29 首次打开手机 →
		# 置待播槽，下一次文本/打工行动前播出（不挡手机本身的操作）。
		if phone_open_now and RoundSystem.period == 3 \
				and RoundSystem.current_round == 29 \
				and not bool(StoryState.get_flag("evt_29", false)):
			_phone_evt_pending = true
	# 引导提示条到期自隐 + 无天然入口的两条提示在此轮询触发
	# （FIX8）：move = 回合 1 首次进入自由安排；end = 体力首次见底。
	if _guide_toast != null and _guide_toast.visible \
			and Time.get_ticks_msec() >= _guide_toast_hide_msec:
		_guide_toast.visible = false
	if intro_done and not dialogue_active and mode == Mode.FREE:
		if RoundSystem.current_round == 1:
			_guide_tip("move")
		if RoundSystem.stamina <= 20 and RoundSystem.stamina > 0:
			_guide_tip("end")
	# 面板互斥呈现每帧对齐（FIX4a）：开/关任一浮层的路径很多，统一
	# 在此处收口，避免漏挂某个开关点。
	_sync_overlay_visibility()
	if not intro_done or dialogue_active or _any_panel_open() or mode != Mode.PROLOGUE and mode != Mode.FREE:
		prompt_label.visible = false
		return
	var spot := _current_interactable()
	if spot != null:
		prompt_label.text = GameUI.interact_prompt_text()
		prompt_label.visible = true
		return
	# 站在别的片区的互动点前（FIX12）：点按/按 E 已改为直接衔接
	# 出行（_travel_to_foreign_spot），提示行同步给出去向与费用、
	# 去不了给原因，不再是「先在地图上前往」的死胡同弱提示（诊
	# 断实证：主线目标 + 事件高亮双重指向下玩家在此卡住）。
	if _place_visible() and _foreign_spot() != null:
		prompt_label.text = _foreign_prompt_text(_foreign_spot())
		prompt_label.visible = true
		return
	prompt_label.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		_try_interact()


## FIX10（QA3-02 加固，根因未定位下的事件投递兜底）：云端两轮真机
## 式游玩（QA2/QA3）共约 10 次小结里 3 次「下一回合」鼠标点按无响
## 应、键盘恒可解；FIX10 专项加压 42 次同口径点按（空回合/对话先
## 行/记事本覆小结/NG+ 另一边待播四型）0 复现，静态审计连接单次、
## 无 guard、层级干净——根因未定位。此处在 GUI 派发之前（_input）
## 做释放兜底：小结可见、未推进、左键释放落在按钮矩形内、且视口
## GUI 悬停控件正是该按钮（暂停菜单等覆盖层盖住时悬停不是它，
## 天然不误触）→ 直调 handler。正常 pressed 随后到达由
## _summary_advancing 闩锁去重。触屏经 emulate_mouse 同路径受益。
func _input(event: InputEvent) -> void:
	if _summary_advancing or not summary_card.visible:
		return
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT or mb.pressed:
		return
	if not next_round_button.get_global_rect().has_point(mb.position):
		return
	if get_viewport().gui_get_hovered_control() != next_round_button:
		return
	_on_next_round_pressed()


# --- 输入锁：对话/任一面板/小结期间锁玩家 ---

func _any_panel_open() -> bool:
	return map_panel.visible or action_panel.visible or notebook_panel.visible \
		or summary_card.visible or other_side_card.visible or ending_card.visible \
		or store_panel.visible or transition_card.visible \
		or (phone_layer != null and bool(phone_layer.get("panel_open")))


## 放下手机（phone_ui 的 close_phone 动态调用；未打开时无副作用）。
func _close_phone() -> void:
	if phone_layer != null and bool(phone_layer.get("panel_open")):
		phone_layer.call("close_phone")


func _update_input_lock() -> void:
	player.input_locked = dialogue_active or _any_panel_open() \
		or mode == Mode.SUMMARY or mode == Mode.OTHER_SIDE or mode == Mode.ENDING \
		or not _place_visible()


# --- 序幕节拍（回合 1 触发，平移 street.gd 口径，演出不扣体力） ---

func _beat_title_for(spot_id: String) -> String:
	match beat:
		Beat.STALL:
			if spot_id != "breakfast":
				return ""
			return "ch1_box" if not StoryState.get_flag("ch1_box_seen", false) else "ch1_stall"
		Beat.LAOZHOU:
			return "ch1_laozhou" if spot_id == "repair" else ""
		Beat.PHONE:
			return "ch1_phone" if spot_id == "breakfast" else ""
	return ""


## 互动点与当前地区是否相属：子场所（医院整图）呈现时，护士站/长椅/
## 病房三点随当前地区走（时期一属县城、时期三属老家）；时期三的老家
## 地区是老街与巷口合并呈现（同一张街景图），两片区的点位同属老家。
func _spot_matches_region(spot_id: String) -> bool:
	if place_override == "hospital" and spot_id in ["office", "bench", "ward", "npc_guo", "npc_ma"]:
		return true
	if place_override == "homein" and spot_id in [
			"homein_door", "homein_box", "homein_bed", "homein_table", "homein_desk"]:
		return true
	if RoundSystem.period == 3 and RoundSystem.region == "laojia" \
			and String(SPOT_REGION.get(spot_id, "")) in ["laojie", "xiang"]:
		return true
	return String(SPOT_REGION.get(spot_id, "")) == RoundSystem.region


func _current_interactable() -> Interactable:
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot == null or not spot.player_inside:
			continue
		if mode == Mode.PROLOGUE:
			if _beat_title_for(spot.spot_id) != "":
				return spot
		elif mode == Mode.FREE and _place_visible():
			if _spot_matches_region(spot.spot_id) \
					and FREE_ACTIONS.has(spot.spot_id):
				return spot
	return null


func _foreign_spot() -> Interactable:
	for node in get_tree().get_nodes_in_group("interactables"):
		var spot := node as Interactable
		if spot != null and spot.player_inside and FREE_ACTIONS.has(spot.spot_id) \
				and not _spot_matches_region(spot.spot_id):
			return spot
	return null


## 目标地区当下能否出发（FIX12）：与地图节点四态派生同口径——须
## 是本时期地区、未锁定、有直达路线且体力（含健康垫付）付得起。
## 实际结算仍走 travel_to 单一入口，本函数只管出发前的呈现与分流。
func _region_travelable(region_id: String) -> bool:
	if region_id == "" or not RoundSystem.regions_for_period().has(region_id):
		return false
	if RoundSystem.region_locked(region_id):
		return false
	var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
	return cost >= 0 and RoundSystem.can_afford(cost)


## 去不了的原因句（FIX12）：与地图被拒 _on_map_denied 同口径（锁
## 定原文 / 无路线 / 体力差额），跨区点按被拒与提示行共用此派生。
func _travel_denied_text(region_id: String) -> String:
	var def: Dictionary = RoundSystem.region_def(region_id)
	var rname := String(def.get("name", region_id))
	if RoundSystem.region_locked(region_id):
		return "%s · %s（去不了）" % [rname, String(def.get("lock_note", "未开放"))]
	var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
	if cost < 0:
		return "这回合去不了%s。" % rname
	return "体力不够——去%s要 %d 体力，现在只有 %d。" % [rname, cost, RoundSystem.stamina]


## 跨区点位的互动提示文案（FIX12）：可出发 → 去向 + 费用；不可
## 出发 → 被拒原因句。_process 每帧派生，与 _travel_to_foreign_
## spot 的出发/被拒行为一一对应。
func _foreign_prompt_text(spot: Interactable) -> String:
	var region_id := String(SPOT_REGION.get(spot.spot_id, ""))
	if region_id == "":
		return ""
	if _region_travelable(region_id):
		var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
		var rname := String(RoundSystem.region_def(region_id).get("name", region_id))
		return "（去%s · %d 体力）" % [rname, cost] if cost > 0 else "（去%s）" % rname
	return "（%s）" % _travel_denied_text(region_id)


## 点跨区点位 = 衔接出行（FIX12，诊断方案 A）：玩家点街景里别片
## 区的点位（或站在其前按 E）时，不再走过去干站着——把这次互动
## 解释为出行意图：结算与地图点图逐项等价（同走 travel_to：扣
## 费/健康垫付/锁定/可达判定单一入口，不弹二次确认，与 MAP2
## 「点节点即走」同 canon）；出发前浮字明示费用；到达后消费待
## 接续槽、自动打开被点点位的行动菜单。去不了时不出发不扣费，
## 原因经浮字给出（与 _on_map_denied 同口径）。
func _travel_to_foreign_spot(spot_id: String) -> void:
	var region_id := String(SPOT_REGION.get(spot_id, ""))
	if region_id == "" or region_id == RoundSystem.region:
		return
	if not _region_travelable(region_id):
		GameUI.push_float_text(_travel_denied_text(region_id))
		return
	var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
	if cost > 0:
		var rname := String(RoundSystem.region_def(region_id).get("name", region_id))
		GameUI.push_float_text("去%s · %d 体力" % [rname, cost])
	_pending_spot_after_travel = spot_id
	if not travel_to(region_id):
		_pending_spot_after_travel = ""
		return
	_consume_pending_spot()


## 落点后接续被点点位（FIX12）：到达对话（如回合 21 进老街的老
## 周关摊）或任何面板在场时不抢戏，槽位直接作罢；地区/菜单判定
## 与玩家手动到达后互动完全同口径。
func _consume_pending_spot() -> void:
	var spot_id := _pending_spot_after_travel
	_pending_spot_after_travel = ""
	if spot_id == "":
		return
	if dialogue_active or _any_panel_open() or mode != Mode.FREE:
		return
	if not _spot_matches_region(spot_id) or not FREE_ACTIONS.has(spot_id):
		return
	open_action_menu(spot_id)


func _try_interact() -> void:
	if dialogue_active or not intro_done or _any_panel_open():
		return
	if mode == Mode.PROLOGUE:
		var target := _current_interactable()
		if target == null:
			# 无节拍但站在别片区点位前（FIX12）：与 FREE 同口径衔
			# 接出行——序幕期间地图本就可旅行，此路与之等价；节拍
			# 仍在老街等他回来（到达开菜单限 FREE，本路不接续）。
			var foreign_p := _foreign_spot()
			if foreign_p != null:
				_travel_to_foreign_spot(foreign_p.spot_id)
			return
		var title := _beat_title_for(target.spot_id)
		if title == "":
			return
		if title == "ch1_box":
			box_view_active = true
		dialogue_kind = "beat"
		_play(chapter_dialogue, title)
	elif mode == Mode.FREE and _place_visible():
		var target := _current_interactable()
		if target != null:
			open_action_menu(target.spot_id)
			return
		# 本区无可互动点、但站在别片区的点位前（FIX12）：点按到达
		# 合成的 interact 与按 E 同路到此——衔接出行，不再静默。
		var foreign := _foreign_spot()
		if foreign != null:
			_travel_to_foreign_spot(foreign.spot_id)


func _play(resource: DialogueResource, title: String) -> void:
	current_balloon = DialogueManager.show_dialogue_balloon(resource, title)
	_configure_balloon(current_balloon)


## 软门槛呈现与 street.gd 同口径：不达标的额外选项直接不显示。
func _configure_balloon(balloon: CanvasLayer) -> void:
	var menu: Node = balloon.get_node_or_null("Balloon/CenterContainer/ResponsesMenu")
	if menu != null:
		menu.set("hide_failed_responses", true)
	else:
		push_warning("round_hub: 未找到气泡的回应菜单，软门槛选项将以置灰方式显示")


func _on_dialogue_started(_resource: DialogueResource) -> void:
	dialogue_active = true
	_update_input_lock()


func _on_dialogue_ended(_resource: DialogueResource) -> void:
	dialogue_active = false
	current_balloon = null
	_update_input_lock()
	# 支线节拍好感同步（G5 D 源）：对话本体置的旗标在此转好感
	# （幂等，与本函数后续分支互不干扰）。
	_favor_sync_beats()
	if box_view_active:
		box_view_active = false
		dialogue_kind = ""
		return
	match dialogue_kind:
		"beat":
			match beat:
				Beat.STALL:
					beat = Beat.LAOZHOU
				Beat.LAOZHOU:
					beat = Beat.PHONE
				Beat.PHONE:
					# 序幕演完，进入本回合的自由安排，并给一次地图速览。
					mode = Mode.FREE
					_refresh_hud()
					open_map(true)
		"ch2_teach_full":
			complete_ch2_teach("full")
		"ch2_teach_brief":
			complete_ch2_teach("brief")
		"ch2_home_first", "ch2_home_after":
			StoryState.set_flag("ch2_home_done", true)
		"ch2_forced_home":
			# 顺延强制触发播完先回家段，补上本回合的地图速览再开始安排。
			StoryState.set_flag("ch2_home_done", true)
			open_map(true)
		"ch2_main":
			StoryState.set_flag("ch2_done", true)
			_ch2_done_this_round = true
			# 送书未遂即时补丁（E6 §6.6 第 3 层）：买过书却没能递出去
			# （开口不足）时，主对话后隔一拍接播三行旁白，让锁成为
			# 人物而非系统；接播口径仿 ch6_partner 的 deferred 模式，
			# 不在 dialogue_ended 信号内同步开新气泡。
			if _book_unsaid_due():
				dialogue_kind = "ch2_book_unsaid_pending"
				_start_book_unsaid_deferred()
				return
		"ch3_meet":
			StoryState.set_flag("ch3_meet_done", true)
			_refresh_story_visuals()
		"ch3_egg":
			StoryState.set_flag("ch3_egg_done", true)
		"ch3_phone":
			StoryState.set_flag("ch3_done", true)
			_ch3_done_this_round = true
			_refresh_story_visuals()
			if _phone_end_pending:
				_phone_end_pending = false
				dialogue_kind = ""
				end_round()
				return
		"ch4_pack":
			StoryState.set_flag("ch4_pack_done", true)
			_refresh_story_visuals()
			open_map(true)
		"ch4_doctor":
			StoryState.set_flag("ch4_doctor_done", true)
			_refresh_story_visuals()
		"ch4_borrow":
			StoryState.set_flag("ch4_doctor_done", true)
			_refresh_story_visuals()
		"ch4_brother":
			StoryState.set_flag("ch4_brother_done", true)
			_refresh_story_visuals()
		"ch4_ward":
			StoryState.set_flag("ch4_done", true)
			_ch4_done_this_round = true
			# 成长接线（G4 §1.5）：M3「债是自己借的」——四章借钱线
			# 走老周支且整线走完（病房段收束 = 线的终点）时心智 +1；
			# 直付线不给（钱能解决的不算心智），同学家长/当铺两支
			# 同为借钱但设计点名只挂老周支（ch4_father_seen 同线）。
			if String(StoryState.get_flag("ch4_borrow_from", "")) == "zhou":
				_gain_growth("mind", "gain_mind_loan")
			_refresh_story_visuals()
		"ch5_admit", "ch5_phone_buy":
			# 回合开始型演出播完，补开本回合地图速览再开始安排。
			open_map(true)
		"ch6_open":
			# 成长接线（G4 §1.5）：M5「回来面对空屋」——回合 23 开
			# 场段是主线必经，心智保底 +1 在此落（保底两点之一）。
			_gain_growth("mind", "gain_mind_open")
			open_map(true)
		"ch5_zhou":
			_refresh_story_visuals()
			if _zhou_at_start:
				_zhou_at_start = false
				open_map(true)
		"ch5_farewell":
			StoryState.set_flag("ch5_station_done", true)
			_station_qingmei_visible = false
			# 成长接线（G4 §1.5）：M4「晚到也站得住」——对撞任一端
			# 晚到版播完时心智 +1（早到完整版不给，那是奔波的场面）。
			if _collision_late_played:
				_collision_late_played = false
				_gain_growth("mind", "gain_mind_late")
			_refresh_story_visuals()
		"ch5_hospital_seg":
			StoryState.set_flag("ch5_hospital_done", true)
			if _collision_late_played:
				_collision_late_played = false
				_gain_growth("mind", "gain_mind_late")
		"ch5_blackboard":
			_refresh_story_visuals()
			if _board_end_pending:
				_board_end_pending = false
				dialogue_kind = ""
				end_round()
				return
		"ch5_luggage":
			if _luggage_end_pending:
				_luggage_end_pending = false
				dialogue_kind = ""
				end_round()
				return
		"ch6_passbook":
			# 存折 → 伴侣连播（老屋子场所内的顺序与间隔：隔一拍再接，
			# 伴侣立绘在伴侣段开始时出现，平移 street_ch6_room 的
			# 定时接续口径，不在 dialogue_ended 信号内同步开新气泡）。
			dialogue_kind = "ch6_partner_pending"
			_start_partner_deferred()
			return
		"ch6_job":
			# 成长接线（G4 §1.3）：C5「招聘会上被人记住」——招聘会
			# 事件段走完，魅力 +1（与段内 I8 行测智力各结各账）。
			_gain_growth("charm", "gain_charm_fair")
			_refresh_story_visuals()
		"ch6_dinner":
			# 成长接线（G4 §1.3）：C4「同学饭局接得上话」——饭局
			# 段走完，魅力 +1。
			_gain_growth("charm", "gain_charm_dinner")
			_refresh_story_visuals()
		"ch6_visit":
			# 成长接线（G4 §1.5/§1.6）：M6「病房里坐得住」——探视
			# 段收敛点与既有察言 +1 同点双挂（全稿唯一双挂：察言结
			# 「看见钥匙」，心智结「坐到了探视结束」），主线必经、
			# 心智保底 +1 在此落（保底两点之二）。
			_gain_growth("mind", "gain_mind_visit")
			_refresh_story_visuals()
		"ch6_partner", "ch6_zhou", "ch6_blackboard":
			_refresh_story_visuals()
		"storylet":
			# E4：事件段播完后，支线专属呈现（苏阳/房东精灵）即时按
			# 新旗标刷新出场；其余视觉在地区切换/回合开始时刷新。
			_refresh_e4_visuals()
		"branch", "free", "supplement":
			pass
	# 讲题收口结算（FIX13）：链窗口内把自由项「看青梅讲题/帮着讲
	# 一道题」的段子播完——叙事上那道题已经讲完——同样经统一入口
	# 结算（此前 kind=text 只计 free_count、永不置位，用户实锤卡点）。
	# 被到达/计数事件段抢播时 dialogue_kind 为 storylet、不在此列；
	# 链窗口外（时期二同名行动等）不结算、维持纯自由行动。
	if dialogue_kind == "free" \
			and _pending_free_action_id in ["teach_watch", "teach_help"] \
			and _ch2_chain_active() and not _ch2_teach_done():
		complete_ch2_teach(
			"watch" if _pending_free_action_id == "teach_watch" else "help")
	_pending_free_action_id = ""
	# 目标行同源刷新（FIX12）：事件段播完置的旗标会改 guide_
	# objective() 的下一句（讲题播完应从「去巷口，听她讲完那道
	# 题」变成「回家看看」/「跟她把话说完」），但多数 dialogue_
	# kind 分支此前不调 _refresh_hud，0 体力事件播完不触发任何
	# 已连刷新信号，目标行停在旧文案（诊断实测 f07–f09）。在此
	# 统一收口：凡落到函数尾的分支一律刷新一次（_refresh_hud
	# 幂等，含高亮重派生）；提前 return 的分支或接播新段、或
	# end_round 自带刷新，不在此列。全量排查留痕：本函数即回合
	# 制唯一的 dialogue_ended 收口（_ready 单次 connect），章节
	# 制无目标行、不涉。
	_refresh_hud()
	dialogue_kind = ""


# --- 二章事件链（R2：回合 4 到达型触发，窗口 4–5，顺序即到达顺序） ---

## 事件链进行中：回合 4 起、主对话未播完。窗口只管「开始」——回合 5
## 开始时仍未开始则强制触发；一旦开始，两边补齐与主对话不设回合上限。
func _ch2_chain_active() -> bool:
	return RoundSystem.period == 1 and RoundSystem.current_round >= 4 \
		and not bool(StoryState.get_flag("ch2_done", false))


func _ch2_teach_done() -> bool:
	return bool(StoryState.get_flag("ch2_teach_done", false))


## 二章讲题完成统一入口（FIX13 收口）：事件本体（full/brief）与链
## 窗口内自由项（看青梅讲题/帮着讲一道题）演的是同一节拍——叙事上
## 题讲完了，系统就经此一口结算 ch2_teach_done，禁止各分支散写、
## 禁止重复结算（teach_done 把守，结算后事件项随可用性关闭、自由
## 项回归纯自由行动）。属性点按路径口径补记、每点全程仅得一次：
## - full / watch：gain_ch2_teach_full 察言账 +1（full 本体已在段内
##   入账，此处为同旗标幂等兜底，恒不双记）；
## - help：gain_ch2_teach_help 奔波账 +1，与 gain_ch2_home_first 互斥
##   （先占者得点，后来者只结叙事——chapter2.dialogue 的 home_first
##   守卫已同步认本旗标，章节制从不置本旗标、行为不变）；
## - brief：本体无点，只结叙事。
## 自由项先结时讲题边即「先到的一边」：顺序未定则记 ch2_order=
## "alley"，回家边随后播 after 版（与事件本体顺序定版同口径）。
func complete_ch2_teach(source: String) -> void:
	if _ch2_teach_done():
		return
	StoryState.set_flag("ch2_teach_done", true)
	if source in ["watch", "help"] \
			and String(StoryState.get_flag("ch2_order", "")) == "":
		StoryState.set_flag("ch2_order", "alley")
	match source:
		"full", "watch":
			if not bool(StoryState.get_flag("gain_ch2_teach_full", false)):
				StatsSystem.add_stat("察言", 1)
				StoryState.set_flag("gain_ch2_teach_full", true)
		"help":
			if not bool(StoryState.get_flag("gain_ch2_teach_help", false)) \
					and not bool(StoryState.get_flag("gain_ch2_home_first", false)):
				StatsSystem.add_stat("奔波", 1)
				StoryState.set_flag("gain_ch2_teach_help", true)
	_refresh_hud()


func _ch2_home_done() -> bool:
	return bool(StoryState.get_flag("ch2_home_done", false))


func _ch2_started() -> bool:
	return _ch2_teach_done() or _ch2_home_done()


## 窗口顺延强制触发（方案第六节）：回合 5 起进入回合时事件链仍未开始，
## 改为回合开始型——母亲喊他先回家（ch2_home_first），顺序记为 home。
## 返回是否已强制触发（调用方据此跳过本次地图速览，速览在段末补开）。
func _maybe_force_ch2() -> bool:
	if RoundSystem.period != 1 or RoundSystem.current_round < 5:
		return false
	if bool(StoryState.get_flag("ch2_done", false)) or _ch2_started():
		return false
	StoryState.set_flag("ch2_order", "home")
	dialogue_kind = "ch2_forced_home"
	_play(ch2_dialogue, "ch2_home_first")
	return true


## 播二章事件段（chapter2.dialogue 原段平移）：先到的一边定顺序并播
## 完整版，后到的一边播收尾版；主对话在两边齐后于巷口开放。
## 顺序置位口径与 street_ch2.gd 一致（导演置 ch2_order，加点在对话内）。
func _play_ch2_event(action_id: String) -> void:
	match action_id:
		"ch2_teach":
			blackboard_text.visible = true
			if String(StoryState.get_flag("ch2_order", "")) == "":
				StoryState.set_flag("ch2_order", "alley")
				dialogue_kind = "ch2_teach_full"
				_play(ch2_dialogue, "ch2_teach_full")
			else:
				dialogue_kind = "ch2_teach_brief"
				_play(ch2_dialogue, "ch2_teach_brief")
		"ch2_home":
			if String(StoryState.get_flag("ch2_order", "")) == "":
				StoryState.set_flag("ch2_order", "home")
				dialogue_kind = "ch2_home_first"
				_play(ch2_dialogue, "ch2_home_first")
			else:
				dialogue_kind = "ch2_home_after"
				_play(ch2_dialogue, "ch2_home_after")
		"ch2_main":
			dialogue_kind = "ch2_main"
			_play(ch2_dialogue, "ch2_main")


# --- 三章事件链（R3：回合 8 到达型，窗口 8–9；链尾座机随结束回合自动触发） ---

## 事件链进行中：回合 8 起、座机告别未播完。窗口只管「开始」——回合 9
## 开始时仍未开始则强制触发；一旦开始，后续节点不设完成回合上限
## （必经节点不可被体力卡掉，方案第二节口径）。
func _ch3_chain_active() -> bool:
	return RoundSystem.period == 1 and RoundSystem.current_round >= 8 \
		and not bool(StoryState.get_flag("ch3_done", false))


func _ch3_meet_done() -> bool:
	return bool(StoryState.get_flag("ch3_meet_done", false))


func _ch3_egg_done() -> bool:
	return bool(StoryState.get_flag("ch3_egg_done", false))


func _ch3_started() -> bool:
	return _ch3_meet_done() or String(StoryState.get_flag("ch3_branch", "")) != ""


## 窗口顺延强制触发（方案第六节）：回合 9 起进入回合时事件链仍未开始，
## 改为回合开始型——他今晚一定要跑这一趟。返回是否已强制触发。
func _maybe_force_ch3() -> bool:
	if RoundSystem.period != 1 or RoundSystem.current_round < 9:
		return false
	if not _ch3_chain_active() or _ch3_started():
		return false
	dialogue_kind = "ch3_meet"
	_play(ch3_dialogue, "ch3_meet")
	return true


## 播三章事件段（chapter3.dialogue 原段平移）：见面三选一（含刹车片门槛
## 选项与显式沉默，菜单在对话内）→ 巷口弟弟 → 老周往事 → 卤蛋 → 座机。
func _play_ch3_event(action_id: String) -> void:
	match action_id:
		"ch3_meet":
			dialogue_kind = "ch3_meet"
			# 摩托点火（P8）：只挂 meet 开场（兄弟显摆打火）。刹车片在随后
			# 的选项段内——段内不配任何音效（静默点③：不煽情、不做事故声）。
			AudioDirector.play_sfx("motorcycle_start")
			_play(ch3_dialogue, "ch3_meet")
		"ch3_alley":
			dialogue_kind = "ch3_alley"
			_play(ch3_dialogue, "ch3_alley")
		"ch3_zhou":
			dialogue_kind = "ch3_zhou"
			_play(ch3_dialogue, "ch3_zhou")
		"ch3_egg":
			dialogue_kind = "ch3_egg"
			_play(ch3_dialogue, "ch3_egg")
		"ch3_phone":
			dialogue_kind = "ch3_phone"
			_play(ch3_dialogue, "ch3_phone")


## 链尾座机待触发：卤蛋已播、座机未播——结束回合时先把电话接完。
func _ch3_phone_pending() -> bool:
	return _ch3_chain_active() and _ch3_egg_done() \
		and not bool(StoryState.get_flag("ch3_classmate_left", false))


# --- 四章事件链（R3：回合 12 回合开始型；医院地区自本回合解锁升权） ---

## 事件链进行中：回合 12 起、四章未完成。三章链未了结时不开（先了摩托夜）。
func _ch4_chain_active() -> bool:
	return RoundSystem.period == 1 and RoundSystem.current_round >= 12 \
		and not bool(StoryState.get_flag("ch4_done", false))


func _ch4_pack_done() -> bool:
	return bool(StoryState.get_flag("ch4_pack_done", false)) \
		or String(StoryState.get_flag("ch4_item", "")) != ""


func _ch4_doctor_done() -> bool:
	return bool(StoryState.get_flag("ch4_doctor_done", false))


func _ch4_brother_done() -> bool:
	return bool(StoryState.get_flag("ch4_brother_done", false))


## O2 指向是否成立（P5）：三章链已开始（见面已发生）但未了结、四章链
## 因此被顺延挡住。判定只读旗标，不改任何触发/顺延逻辑：
## - 回合门槛：小结侧看刚结束的回合（≥11，即将进入或已身处被挡回合）；
##   地图预告侧看当前回合（≥12，挡住正在发生）。
## - 未开始的情形不提示：窗口内未触发由回合 9 强制触发兜底（既有口径）。
## - 四章收拾东西已播（pack done）后不再提示：挡已解除。
func _ch3_pointer_due() -> bool:
	if _ended_round < 11:
		return false
	return RoundSystem.period == 1 and _ch3_started() \
		and not bool(StoryState.get_flag("ch3_done", false)) \
		and not _ch4_pack_done()


func _ch3_pointer_due_now() -> bool:
	if RoundSystem.current_round < 12:
		return false
	return RoundSystem.period == 1 and _ch3_started() \
		and not bool(StoryState.get_flag("ch3_done", false)) \
		and not _ch4_pack_done()


## 回合开始型开场：收拾东西（ch4_pack，物品三选一在对话内）。
## 三章链尚在进行时先让三章链（座机待触发时由结束回合收尾），不开四章。
func _maybe_start_ch4_pack() -> bool:
	if not _ch4_chain_active() or _ch4_pack_done():
		return false
	if _ch3_chain_active():
		return false
	dialogue_kind = "ch4_pack"
	_play(ch4_dialogue, "ch4_pack")
	return true


## 播四章事件段（chapter4.dialogue 原段平移）：护士站药真相四组合与押金
## 分叉在对话内；借钱段自带三选一并经 ch4_father 跳到 ch4_paid 收尾。
func _play_ch4_event(action_id: String) -> void:
	match action_id:
		"ch4_doctor":
			dialogue_kind = "ch4_doctor"
			_play(ch4_dialogue, "ch4_doctor")
		"ch4_borrow":
			dialogue_kind = "ch4_borrow"
			_play(ch4_dialogue, "ch4_borrow")
		"ch4_brother":
			dialogue_kind = "ch4_brother"
			_play(ch4_dialogue, "ch4_brother")
		"ch4_ward":
			dialogue_kind = "ch4_ward"
			_play(ch4_dialogue, "ch4_ward")


# --- 回合开始结算与过场（R3） ---

## 进货回款（方案第二节回合 9 / 数值草案 v2）：买过进货且未结算时，
## 在回合 9 开始结算积蓄 +2，一次性旗标防重复（平移 street_ch3 进场结算）。
## QA1 修复：原判定写死「恰好回合 9」，回合 9 当回合内才买的进货、或
## 回合 9 没经过任何结算点就推进的进货永远结不到账（玩家白付 1 点）。
## 改为「回合 ≥9 的任一结算点」：买入当回合结束、或之后任一回合开始/
## 结束都会补结，口径仍是一次性旗标防重复。
func _settle_stock_if_due() -> void:
	if RoundSystem.current_round < 9:
		return
	if StoryState.get_flag("shop_stocked", false) \
			and not StoryState.get_flag("shop_stock_settled", false):
		StatsSystem.add_stat("积蓄", 2)
		StoryState.set_flag("shop_stock_settled", true)


## 零花钱补给制结算（N1，养成设计稿 §2.1）：时期一发放点回合在
## 回合开始段执行（落点与进货回款同口径：end_round 推进后、
## _begin_free_round 与 _ready 三处同调，幂等靠发放账把守）。
## 实发额记 RoundSystem.allowance_given（0 也记——发放点已结算，
## 不重演）；实发 >0 才入账、浮字、置呈现行。入账走 set_stat
## 直写 + 自定义浮字（设计指定浮字文案「零花钱 +N」，不走
## stat_delta 的定版格式，免双浮字）；小结增量行走快照对账、
## 不受入账通道影响。
func _settle_allowance_if_due() -> void:
	if RoundSystem.period != 1:
		return
	var round_no: int = RoundSystem.current_round
	if not ALLOWANCE_ROUNDS.has(round_no):
		return
	var key: String = str(round_no)
	if RoundSystem.allowance_given.has(key):
		return
	var amount: int = maxi(0, ALLOWANCE_TARGET - StatsSystem.get_stat("积蓄"))
	RoundSystem.allowance_given[key] = amount
	if amount <= 0:
		return
	StatsSystem.set_stat("积蓄", StatsSystem.get_stat("积蓄") + amount)
	GameUI.push_float_text("零花钱 +%d" % amount)
	_allowance_note = _allowance_line_for(round_no)


## 零花钱呈现行（设计稿 §2.1）：回合 2 首发短段；其后各点一句
## 轮换；支摊计数 ≥3 时换摊上版（只换文案）。
func _allowance_line_for(round_no: int) -> String:
	if round_no == 2:
		return ALLOWANCE_FIRST_LINE
	var stall_count: int = int(StoryState.get_flag("free_count_help_stall", 0)) \
		+ int(StoryState.get_flag("free_count_help_stall_summer", 0))
	if stall_count >= 3:
		return ALLOWANCE_LINE_STALL
	return String(ALLOWANCE_LINES.get(round_no, ""))


## 时期三房租对冲结算（E5 §5.2，end_round 内、落盘前执行）：结束
## 回合打过兼职工（gain_p3job_<回合>）且未结过（rent_settled_<回合>
## 防重复）→ 按工资实际入账额 credited 同额扣积蓄（对冲对在回合内
## 闭合，任意路径净额恒 0）；真实扣款（credited > 0）时 rent_
## deduct_count +1——E4 房东拍 2 的触发计数（≥2 次）由此供数，
## 本步只写增量、触发判定在 E4 的 _landlord_grace_due。
func _settle_rent_if_due() -> void:
	var round_no: int = _ended_round
	if round_no < 24 or round_no > 29:
		return
	if not bool(StoryState.get_flag("gain_p3job_%d" % round_no, false)):
		return
	if bool(StoryState.get_flag("rent_settled_%d" % round_no, false)):
		return
	StoryState.set_flag("rent_settled_%d" % round_no, true)
	var credited: int = int(StoryState.get_flag("p3job_credited_%d" % round_no, 2))
	if credited > 0:
		StatsSystem.add_stat("积蓄", -credited)
		StoryState.set_flag("rent_deduct_count",
			int(StoryState.get_flag("rent_deduct_count", 0)) + 1)


## 高考过场卡正文定版（与 round_street.tscn 的 TransitionBody 初值
## 逐字同；G4 起由本函数按门槛拼行后写入，初值只作编辑器预览）。
const GAOKAO_BODY: String = "最后一场铃响，他把笔放下，跟着人群往外走。\n校门外挤满了人。他先往摊子那边看——母亲站在那儿，手里还攥着一把没择完的菜。\n她什么都没问，只说：走，回去吃饭。"
## 门槛 I-5b（G4，成长设计稿 §2）：智力 ≥5 时过场卡多一行估分
## 质地——只写考场感受；录取叙事（回合 17 录取段）一字不动。
const GAOKAO_INTELLECT_LINE: String = "走出考场的时候，他把最后一道大题在心里又算了一遍，算对了。"


## 高考过场（回合 16 回合开始型）：只播过场卡，不置剧情旗标（方案口径）；
## 看过记在 round_flags（回合内进度），同回合重进场景不重播。
func _maybe_show_gaokao() -> bool:
	if RoundSystem.period != 1 or RoundSystem.current_round != 16:
		return false
	if bool(RoundSystem.round_flags.get("gaokao_seen", false)):
		return false
	var body: Label = get_node("%TransitionBody") as Label
	body.text = GAOKAO_BODY
	if StatsSystem.get_stat("intellect") >= 5:
		body.text += "\n" + GAOKAO_INTELLECT_LINE
	transition_card.visible = true
	_update_input_lock()
	return true


func _on_transition_pressed() -> void:
	transition_card.visible = false
	RoundSystem.round_flags["gaokao_seen"] = true
	_update_input_lock()
	open_map(true)


# --- 时期二、三回合开始触发与地区消毒（R4） ---

## 地区消毒：时期切换后旧时期地区在新时期表里不存在（如县城之于
## 时期三）时，回到新时期的默认地区（时期三 = 城里：时间跳跃后他
## 人在城里，方案第一节）。进入回合开始处理前调用。
func _sanitize_region() -> void:
	var regions: Dictionary = RoundSystem.regions_for_period()
	if not regions.has(RoundSystem.region):
		RoundSystem.region = String(RoundSystem.DEFAULT_REGION.get(RoundSystem.period, "laojie"))
		place_override = ""
		RoundSystem.region_changed.emit()


## 录取（回合 17 回合开始型）：通知书送到摊子上。返回是否已触发。
func _maybe_play_admit() -> bool:
	if RoundSystem.period != 2 or RoundSystem.current_round != 17:
		return false
	if bool(StoryState.get_flag("ch5_admit_done", false)):
		return false
	dialogue_kind = "ch5_admit"
	_play(ch5_dialogue, "ch5_admit")
	return true


## 买手机（行动累计型 + 保底）：打工计数（job_work_count，由县城
## 「暑假打工」行动递增）达标后的下回合开始触发；到回合 19 开始仍
## 未买则保底强制触发（录取后要联系学校，叙事理由见方案第二节）。
## 买机回合记进 phone_buy_round，手机聊天按它分段开放（phone_ui）。
func _maybe_buy_phone() -> bool:
	if RoundSystem.period != 2 or bool(StoryState.get_flag("phone_unlocked", false)):
		return false
	var worked: int = int(StoryState.get_flag("job_work_count", 0))
	if worked < 2 and RoundSystem.current_round < 19:
		return false
	StoryState.set_flag("phone_buy_round", RoundSystem.current_round)
	dialogue_kind = "ch5_phone_buy"
	_play(ch5_dialogue, "ch5_phone_buy")
	return true


## 六章开场（回合 23 回合开始型）：时间跳跃与落灰的杯子（对话原段
## 平移）；同回合先做地区消毒与按摩仪补挂（方案第五节：时期三开始
## 仍未下单的，ensure_massager_order 在时间跳跃里补挂、不扣款）。
func _maybe_play_ch6_open() -> bool:
	if RoundSystem.period != 3 or RoundSystem.current_round != 23:
		return false
	if bool(StoryState.get_flag("ch6_open_done", false)):
		return false
	_sanitize_region()
	ShopSystem.ensure_massager_order()
	dialogue_kind = "ch6_open"
	_play(ch6_dialogue, "ch6_open")
	return true


## 老周关摊待播（回合 21、尚未关摊）：进老街即播——回合开始时人已
## 在老街走回合开始版（播完补速览），途中到达走到达版。
func _ch5_zhou_pending() -> bool:
	return RoundSystem.period == 2 and RoundSystem.current_round == 21 \
		and not bool(StoryState.get_flag("ch5_zhou_closed", false))


func _maybe_play_zhou_at_start() -> bool:
	if not _ch5_zhou_pending():
		return false
	if RoundSystem.region != "laojie" or place_override != "":
		return false
	_zhou_at_start = true
	dialogue_kind = "ch5_zhou"
	_play(ch5_dialogue, "ch5_zhou")
	return true


## 苏阳线阶段（E4）：stored 值与三章链出场旗标派生取大——
## 0 未遇 / 1 巷口见过（qingmei_brother_met）/ 2 问过题 / 3 听说已播。
func _suyang_stage() -> int:
	var stage: int = int(StoryState.get_flag("suyang_stage", 0))
	if bool(StoryState.get_flag("qingmei_brother_met", false)):
		stage = maxi(stage, 1)
	return stage


## 房东拍 2 待播条件（E4，方案 §3.6）：已见房东、未宽限、回合
## 25–28、房租自动扣除已发生 ≥2 次（rent_deduct_count 由 E5 写、
## 本步只读，缺省 0 时本拍永不触发——与 §5 的对齐口径）。
func _landlord_grace_due() -> bool:
	return RoundSystem.period == 3 \
		and RoundSystem.current_round >= 25 and RoundSystem.current_round <= 28 \
		and bool(StoryState.get_flag("landlord_met", false)) \
		and not bool(StoryState.get_flag("landlord_grace", false)) \
		and int(StoryState.get_flag("rent_deduct_count", 0)) >= 2


## 房东拍 2 · 回合开始版：回合开始时身在城里则房东来敲门；
## 途中到达城里的情形走待播槽（见 _refresh_arrival_pending）。
func _maybe_play_landlord_grace() -> bool:
	if not _landlord_grace_due():
		return false
	if RoundSystem.region != "city" or place_override != "":
		return false
	StoryState.set_flag("landlord_grace", true)
	dialogue_kind = "landlord_grace"
	_play(free_dialogue, "landlord_grace")
	return true


# --- 五、六章事件段播放（R4：对话原段平移，调度在导演） ---

func _play_ch5_event(action_id: String) -> void:
	match action_id:
		"ch5_board":
			dialogue_kind = "ch5_blackboard"
			_play(ch5_dialogue, "ch5_blackboard")


func _play_ch6_event(action_id: String) -> void:
	match action_id:
		"ch6_job":
			dialogue_kind = "ch6_job"
			_play(ch6_dialogue, "ch6_grad_job")
		"ch6_dinner":
			dialogue_kind = "ch6_dinner"
			_play(ch6_dialogue, "ch6_dinner")
		"ch6_zhou":
			dialogue_kind = "ch6_zhou"
			_play(ch6_dialogue, "ch6_zhou")
		"ch6_board":
			dialogue_kind = "ch6_blackboard"
			_play(ch6_dialogue, "ch6_blackboard")


## 伴侣段（老屋子场所内，存折播完后接续；伴侣立绘先出现再开段）。
func _start_partner_segment() -> void:
	(get_node("PartnerSprite") as CanvasItem).visible = true
	dialogue_kind = "ch6_partner"
	_play(ch6_dialogue, "ch6_partner")


func _start_partner_deferred() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and dialogue_kind == "ch6_partner_pending" and not dialogue_active:
		_start_partner_segment()


## 送书未遂是否成立（E6 §6.6 第 3 层）：书买了、没递出去、开口
## 不足 5——三条都只读既有旗标与属性，不新增判定。
func _book_unsaid_due() -> bool:
	return bool(StoryState.get_flag("shop_book_bought", false)) \
		and not bool(StoryState.get_flag("ch2_book_given", false)) \
		and StatsSystem.get_stat("开口") < 5


func _start_book_unsaid_deferred() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and dialogue_kind == "ch2_book_unsaid_pending" and not dialogue_active:
		dialogue_kind = "ch2_book_unsaid"
		_play(ch2_dialogue, "ch2_book_unsaid")


# --- 子场所进出与对撞判定（R4） ---

## 进入子场所（地区内整图呈现）：不扣体力、不改地区（地区内移动 0）。
func _enter_place(override_mode: String) -> void:
	place_override = override_mode
	close_map()
	close_action_menu()
	_apply_region_visuals(true)
	_refresh_hud()
	_update_input_lock()


func _exit_place() -> void:
	place_override = ""
	_apply_region_visuals(true)
	_refresh_hud()
	_update_input_lock()


func _enter_station_place() -> void:
	_enter_place("station")
	if RoundSystem.period == 2 and RoundSystem.current_round >= 21:
		_arrive_collision_end("station")


func _enter_hospital_place() -> void:
	_enter_place("hospital")
	if RoundSystem.period == 2 and RoundSystem.current_round >= 21:
		_arrive_collision_end("hospital")
	elif RoundSystem.period == 3 and RoundSystem.current_round >= 27 \
			and not bool(StoryState.get_flag("ch6_visit_done", false)):
		# 时期三探望：进医院即播（到达型，平移 act6_hospital 自动播口径）。
		dialogue_kind = "ch6_visit"
		_play(ch6_dialogue, "ch6_visit")


func _enter_room_place() -> void:
	_enter_place("room")
	if RoundSystem.period != 3 or RoundSystem.current_round < 28:
		return
	if not bool(StoryState.get_flag("ch6_passbook_done", false)):
		dialogue_kind = "ch6_passbook"
		_play(ch6_dialogue, "ch6_passbook")
	elif not bool(StoryState.get_flag("ch6_partner_done", false)):
		_start_partner_segment()


## 对撞判定（回合 21 时刻型，方案第四节判定顺序写死）：
##   1. 到达：先到的一端记 ch5_first 并置对应线旗标（ch5_farewell /
##      ch5_hospital——后者是结局 E-D 的「五章医院线」口径，与章节制
##      「先行边」语义一致：记的是他先奔了哪一头，与早晚无关）；
##   2. 时刻：到达时本回合已耗体力 ≥ 晚到阈值（或已进入回合 22）
##      → 那一上午已经过去了：车站只剩空站台、医院复查已经做完；
##      阈值 G2 起 = collision_late_threshold（上限七成，100 时 70）；
##   3. 质地：时刻未过时再看门槛——车站奔波 ≥5 完整告别、不足窗影
##      抬手；医院完整复查（察言质地在对话内）。
## 后到的一端一律晚到版。五象限：先车站+早到+奔波够（完整告别）/
## 先车站+早到+奔波不足（窗影）/ 先车站+晚到（站台空）/ 先医院
## （完整复查）+ 后车站（晚到版）/ 两边皆晚到（先到的一端也只剩
## 晚到版，另一端同样）。两端旗标 ch5_station_done / ch5_hospital_done
## 在各段播完时置位（_on_dialogue_ended）。
func _arrive_collision_end(end_id: String) -> void:
	# 时刻判定（G2 §3.4 改版）：spent 按当前上限派生，晚到阈值随
	# 上限同比例缩放（collision_late_threshold：100→70 … 260→
	# 180）——语义是「耗了上限的七成」，上限 100 时与旧口径逐值
	# 相同。这是全库唯一读 spent 的判定（审计清单 g2-spent-audit）。
	var spent: int = RoundSystem.stamina_max - RoundSystem.stamina
	var on_time: bool = RoundSystem.current_round == 21 \
		and spent < RoundSystem.collision_late_threshold()
	var is_first: bool = String(StoryState.get_flag("ch5_first", "")) == ""
	if end_id == "station":
		if bool(StoryState.get_flag("ch5_station_done", false)):
			return
		if is_first:
			StoryState.set_flag("ch5_first", "station")
			StoryState.set_flag("ch5_farewell", true)
		var seg: String = "ch5_station_late"
		if is_first and on_time:
			seg = "ch5_farewell_full" if StatsSystem.get_stat("奔波") >= 5 else "ch5_farewell_window"
		# 晚到版标记（G4 M4）：非「先行 + 准时」即晚到版，播完结算。
		_collision_late_played = seg == "ch5_station_late"
		# 发车判定点汽笛（P8）：车还在站里或刚开动才响；晚到版站台已空，不响。
		if is_first and on_time:
			AudioDirector.play_sfx("train_whistle")
		_station_qingmei_visible = seg == "ch5_farewell_full"
		(get_node("StationQingmeiSprite") as CanvasItem).visible = _station_qingmei_visible
		dialogue_kind = "ch5_farewell"
		_play(ch5_dialogue, seg)
	else:
		if bool(StoryState.get_flag("ch5_hospital_done", false)):
			return
		if is_first:
			StoryState.set_flag("ch5_first", "hospital")
			StoryState.set_flag("ch5_hospital", true)
		var seg_h: String = "ch5_hospital_late"
		if is_first and on_time:
			seg_h = "ch5_hospital_full"
		_collision_late_played = seg_h == "ch5_hospital_late"
		dialogue_kind = "ch5_hospital_seg"
		_play(ch5_dialogue, seg_h)


# --- 药店货架（R2 常驻化：购买逻辑平移 street_ch2，价格/旗标/校验全同；
# N2 迁址后呈现走购买面板组件，本函数仍是三件的唯一购买结算点） ---

## 药店三件购买结算（价格/一次性旗标/积蓄校验/帮邻摊互斥与 R2 老
## 货架逐字同）：扣积蓄 → 置旗标 → 状态句，一次落定。状态句写购
## 买面板的 store_status（N2 起面板即呈现面）；面板行态由调用方
## （buy_store_item 的 plot 分支）在结算后整刷。
func buy_item(item: String) -> void:
	var price: int = 0
	var flag: String = ""
	var done_text: String = ""
	match item:
		"med":
			price = MED_PRICE
			flag = "shop_bought_med"
			done_text = "买了那盒好药。贵是贵，药师傅说这个见效快。"
		"book":
			price = BOOK_PRICE
			flag = "shop_book_bought"
			done_text = "买了师范招考书。新书的塑封还没拆。"
		"stock":
			price = STOCK_PRICE
			flag = "shop_stocked"
			done_text = "进了些面粉和鸡蛋，明早支摊能用。"
	if StoryState.get_flag(flag, false):
		return
	# 帮邻摊与进货互斥（QA1 修复）：邻摊帮工的出现条件是「未买进货」，
	# 但反过来先帮工、再买进货原先无人拦——互斥账（v2 R3 附记）会被
	# 这条顺序打穿。此处与面板行态的置灰同口径补上反向门。
	if item == "stock" and bool(StoryState.get_flag("gain_neighbor_help", false)):
		store_status.text = "那几周帮邻摊卸货，自家摊上的进货就没顾上。"
		return
	if StatsSystem.get_stat("积蓄") < price:
		store_status.text = "积蓄不够。师傅把东西又放回了架子上。"
		return
	StatsSystem.add_stat("积蓄", -price)
	StoryState.set_flag(flag, true)
	store_status.text = done_text


# --- 购买面板（N1 组件本体，养成设计稿 §3.1：四店共用一个组件，
# 换货单与标题即成店；N1 落小卖部、N2 补药店。面板与地图/记事本/
# 手机同级互斥；面板内不设二级确认（价格最高 2 点、一次性商品有
# 「（有了）」防重）；不加购买音效（P8 口径外不新开声音）。 ---

func open_store(store_id: String) -> void:
	_store_id = store_id
	store_open = true
	store_panel.visible = true
	_guide_tip("store")
	var def: Dictionary = STORE_DEFS.get(store_id, {})
	store_title.text = String(def.get("title", ""))
	store_flavor.text = String(def.get("flavor", ""))
	# 药店开架问候平移老货架原句；其余店状态行留空（N1 口径）。
	store_status.text = "药店师傅把柜台擦了擦：要点什么？" if store_id == "pharmacy" else ""
	# 宠物店回访（N3，养成设计稿 §1.3）：买定后它已经在家了，
	# 面板只留店主一句回访话——纯文本行、无行动、无回购入口。
	if store_id == "petshop" and RoundSystem.has_pet():
		store_status.text = "店主探出头来：它挺好的吧。"
	# 城里小卖部（N5）：杨丽华的货架专属句——开架时她招呼一句，
	# 纯文本行；攀谈/深聊照 FIX4k 既有口径，与货架行互不干扰。
	if store_id == "cityshop":
		store_status.text = "杨丽华把账本合上：看看货架吧，新到了些东西。"
	_refresh_store()
	_update_input_lock()


func close_store() -> void:
	if not store_open:
		return
	store_open = false
	store_panel.visible = false
	_update_input_lock()


## 面板整刷：货单四态行 + 底部「兜里 N」+ 书包摘要行（点击进记事
## 本背包面）。购买后整刷一次，行态与积蓄实值逐行对账。
func _refresh_store() -> void:
	# REV-L8：旧行先 remove_child 再 queue_free——原先只 queue_free
	# 时新旧行在容器里共存一帧（布局会短暂按双份行高排版）。
	for child in store_rows.get_children():
		store_rows.remove_child(child)
		child.queue_free()
	var def: Dictionary = STORE_DEFS.get(_store_id, {})
	var goods: Array = def.get("goods", [])
	for item_id: String in goods:
		store_rows.add_child(_make_store_row(item_id))
	store_savings.text = "兜里 %d" % StatsSystem.get_stat("积蓄")
	var pack_btn: Button = %StorePackButton
	if RoundSystem.has_any_item():
		var total: int = 0
		for item_id: String in RoundSystem.items.keys():
			total += RoundSystem.item_count(item_id)
		pack_btn.text = "书包里有 %d 件买来的东西" % total
		pack_btn.disabled = false
	elif RoundSystem.has_pet():
		# 只养了宠物、还没买过东西：背包面有宠物行可看（N3）。
		pack_btn.text = "它在家等着（记事本里能看见）"
		pack_btn.disabled = false
	else:
		pack_btn.text = "书包里还没有买来的东西"
		pack_btn.disabled = true


## 货单行（设计稿 §3.1 四态）：图标 48×48 显示槽 + 品名/短描 +
## 价格 + 买入键（高 64，FIX4a 规格）；买不起 → 买入键置灰、价格
## 旁注「还差 N」；一次性已买 → 整行置灰、买入键注「（有了）」；
## 可重复商品只有可买/买不起两态。
func _make_store_row(item_id: String) -> Control:
	var idef: Dictionary = ITEM_DEFS[item_id]
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.texture = load(String(idef.get("icon", ""))) as Texture2D
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = String(idef.get("name", item_id))
	name_label.add_theme_font_size_override("font_size", 20)
	texts.add_child(name_label)
	var desc_label := Label.new()
	desc_label.text = String(idef.get("desc", ""))
	desc_label.add_theme_font_size_override("font_size", 16)
	texts.add_child(desc_label)
	row.add_child(texts)
	var price: int = int(idef.get("price", 1))
	var price_label := Label.new()
	price_label.text = "%d" % price
	price_label.add_theme_font_size_override("font_size", 20)
	row.add_child(price_label)
	var buy_btn := Button.new()
	GameUI.style_button(buy_btn)
	buy_btn.custom_minimum_size = Vector2(96, GameUI.SIZE_MAIN_ACTION_H)
	buy_btn.text = "买"
	# 持有态：养成物品读 items 计数；剧情三件（kind=plot，N2）读旗标。
	var is_plot: bool = String(idef.get("kind", "")) == "plot"
	var owned: bool = false
	if is_plot:
		owned = bool(StoryState.get_flag(String(idef.get("flag", "")), false))
	elif bool(idef.get("once", false)):
		owned = RoundSystem.item_count(item_id) > 0
	var savings: int = StatsSystem.get_stat("积蓄")
	# 宠物二选一行态（N3，养成设计稿 §1.3/§3.1 四态补行）：买定
	# 的那只 → 「（在家了）」；另一只 → 置灰 + 旁注「家里养一个
	# 就够了。」（FIX4a 双通道）；用品在没定宠物前锁定（先定猫狗）。
	if String(idef.get("kind", "")) == "pet":
		if RoundSystem.pet == String(idef.get("pet_kind", "")):
			buy_btn.disabled = true
			buy_btn.text = "（在家了）"
			row.modulate = Color(1, 1, 1, 0.55)
		elif RoundSystem.has_pet():
			buy_btn.disabled = true
			buy_btn.text = "（够了）"
			price_label.text = "家里养一个就够了。"
			row.modulate = Color(1, 1, 1, 0.55)
		elif savings < price:
			buy_btn.disabled = true
			price_label.text = "%d（还差 %d）" % [price, price - savings]
	elif String(idef.get("kind", "")) == "petsupply" and not RoundSystem.has_pet():
		buy_btn.disabled = true
		buy_btn.text = "等定下来"
	elif owned:
		buy_btn.disabled = true
		buy_btn.text = "（有了）"
		row.modulate = Color(1, 1, 1, 0.55)
	elif is_plot and item_id == "stock" \
			and bool(StoryState.get_flag("gain_neighbor_help", false)):
		# 进货与帮邻摊互斥的锁定态（QA1 口径平移）：置灰 + 短注，
		# 完整句在 buy_item 的直调兜底里（状态行）。
		buy_btn.disabled = true
		buy_btn.text = "没顾上"
	elif savings < price:
		buy_btn.disabled = true
		price_label.text = "%d（还差 %d）" % [price, price - savings]
	buy_btn.pressed.connect(buy_store_item.bind(item_id))
	row.add_child(buy_btn)
	return row


## 购买结算点（全店唯一）：扣积蓄 → 写 items 登记 → 状态句与小结
## 购买行呈现，一次落定。kill-9 口径：面板内购买不单独落盘，随
## 回合结束的自动存档持久化——扣款与给货同生同灭，不留「扣了
## 钱没给货」的中间态。浮字走 stat_delta 定版通道（积蓄 −价）。
func buy_store_item(item_id: String) -> void:
	if not store_open:
		return
	var idef: Dictionary = ITEM_DEFS.get(item_id, {})
	if idef.is_empty():
		return
	# 剧情三件（kind=plot，N2）：不进 items 登记，结算走 buy_item
	# 唯一结算点（旗标/价格/互斥逐字同 R2 老货架）；结后整刷行态。
	if String(idef.get("kind", "")) == "plot":
		buy_item(item_id)
		_refresh_store()
		_refresh_hud()
		return
	# 宠物（kind=pet，N3）：不进 items 登记——扣积蓄 → 写
	# RoundSystem.pet，一次落定（与全店同一结算点、同一 kill-9
	# 口径）。二选一守卫：已有宠物时直调也拒（行态已置灰，此为
	# 兜底）；不做回购/换养/放生（养成设计稿 §1.3 明示不做）。
	if String(idef.get("kind", "")) == "pet":
		if RoundSystem.has_pet():
			return
		var pet_price: int = int(idef.get("price", 2))
		if StatsSystem.get_stat("积蓄") < pet_price:
			store_status.text = "兜里不够。还差 %d。" % (pet_price - StatsSystem.get_stat("积蓄"))
			return
		StatsSystem.add_stat("积蓄", -pet_price)
		RoundSystem.pet = String(idef.get("pet_kind", ""))
		_round_purchases.append(String(idef.get("buy_name", idef.get("name", item_id))))
		store_status.text = String(idef.get("bought", ""))
		_refresh_store()
		_refresh_hud()
		_refresh_pet_visuals()
		return
	# 宠物用品（kind=petsupply，N3）：没定宠物前不卖（行态已锁，
	# 此为直调兜底）；结算走下方通用路径（扣账 → items 登记）。
	if String(idef.get("kind", "")) == "petsupply" and not RoundSystem.has_pet():
		store_status.text = "先看看猫和狗，定下来再买粮也不迟。"
		return
	if bool(idef.get("once", false)) and RoundSystem.item_count(item_id) > 0:
		return
	var price: int = int(idef.get("price", 1))
	if StatsSystem.get_stat("积蓄") < price:
		store_status.text = "兜里不够。还差 %d。" % (price - StatsSystem.get_stat("积蓄"))
		return
	StatsSystem.add_stat("积蓄", -price)
	RoundSystem.add_item(item_id, 1)
	# 粮一包（N3）：喂食文本升级开关随购买同点落位（§3.3）。
	if item_id == "pet_food":
		RoundSystem.pet_food_bought = true
	_round_purchases.append(String(idef.get("buy_name", idef.get("name", item_id))))
	store_status.text = String(idef.get("bought", ""))
	_refresh_store()
	_refresh_hud()


## 书包摘要行点入：关面板、开记事本、直达背包面。
func _on_store_pack_pressed() -> void:
	close_store()
	open_notebook()
	_notebook_show_items_page(true)


# --- 自由行动 ---

## 母亲在家口径（FIX4c §3.1）：时期一且回合 <12——回合 12 起住院
## （与街景母亲立绘的住院口径同源）；时期二复查期以「母亲不在家」
## 版为常态、时期三家不在呈现内。热饭的母亲版/独自版据此二选一。
func _mother_at_home() -> bool:
	return RoundSystem.period == 1 and RoundSystem.current_round < 12


## 行动当前是否可呈现在菜单里（分支行动只在回合 1、序幕后、未选分支时；
## 二章事件行动按事件链进度；药店行动自回合 2 起常驻于时期一）。
func _action_available(action: Dictionary) -> bool:
	match String(action.get("id", "")):
		"kiosk":
			# 小卖部（N1）：回合 2 起开（回合 1 是序幕教学，不开任何
			# 商店）；时期二学校随地区锁定关闭、时期三不在地区表，
			# 营业期恰与零花钱发放期（时期一）对齐（设计稿 §1.1）。
			return RoundSystem.period == 1 and RoundSystem.current_round >= 2
		"ch2_teach":
			return _ch2_chain_active() and not _ch2_teach_done()
		"ch2_home":
			return _ch2_chain_active() and not _ch2_home_done()
		"ch2_main":
			return _ch2_chain_active() and _ch2_teach_done() and _ch2_home_done()
		"neighbor_help":
			# 刹车片开局 3 积蓄路径的补法（R3 拍板）：回合 5–7 一次性账内
			# 收入 +1。只在未买进货时出现——买了进货的人这几周忙着自家
			# 摊上的货，没有这个空当；账面复验见数值草案 v2 的 R3 附记。
			return RoundSystem.period == 1 and RoundSystem.current_round >= 5 \
				and RoundSystem.current_round <= 7 \
				and not bool(StoryState.get_flag("gain_neighbor_help", false)) \
				and not bool(StoryState.get_flag("shop_stocked", false))
		"ch3_meet":
			return _ch3_chain_active() and not _ch3_meet_done()
		"ch3_alley":
			return _ch3_chain_active() and _ch3_meet_done() \
				and not bool(StoryState.get_flag("qingmei_brother_met", false))
		"ch3_zhou":
			return _ch3_chain_active() \
				and bool(StoryState.get_flag("qingmei_brother_met", false)) \
				and not bool(StoryState.get_flag("zhou_backstory", false))
		"ch3_egg":
			return _ch3_chain_active() \
				and bool(StoryState.get_flag("zhou_backstory", false)) and not _ch3_egg_done()
		"ch3_phone":
			return _ch3_phone_pending()
		"ch4_doctor":
			return _ch4_chain_active() and _ch4_pack_done() and not _ch4_doctor_done()
		"ch4_borrow":
			return _ch4_chain_active() and _ch4_doctor_done() \
				and not bool(StoryState.get_flag("ch4_deposit_paid", false))
		"ch4_brother":
			return _ch4_chain_active() \
				and bool(StoryState.get_flag("ch4_deposit_paid", false)) and not _ch4_brother_done()
		"ch4_ward":
			return _ch4_chain_active() and _ch4_brother_done()
		"hospital_visit":
			return RoundSystem.period == 1 and RoundSystem.current_round >= 12 \
				and bool(StoryState.get_flag("ch4_done", false))
		"hospital_sit":
			# 走廊坐一会儿：时期一在四章后、时期二/三在医院子场所内常驻。
			return (RoundSystem.period == 1 and RoundSystem.current_round >= 12 \
				and bool(StoryState.get_flag("ch4_done", false))) \
				or RoundSystem.period >= 2
		"hospital_care_cup":
			return RoundSystem.period == 1 and bool(StoryState.get_flag("ch4_done", false)) \
				and String(StoryState.get_flag("ch4_item", "")) == "cup"
		"hospital_care_passbook":
			return RoundSystem.period == 1 and bool(StoryState.get_flag("ch4_done", false)) \
				and String(StoryState.get_flag("ch4_item", "")) == "passbook"
		"hospital_care_coat":
			return RoundSystem.period == 1 and bool(StoryState.get_flag("ch4_done", false)) \
				and String(StoryState.get_flag("ch4_item", "")) == "coat"
		# 药店（N2 迁址）：县城医院大门旁，回合 2 起，时期一二常驻；
		# 时期三县城不在地区表、随县城整体不可达（养成设计稿 §1.2）。
		"pharmacy":
			return RoundSystem.period <= 2 and RoundSystem.current_round >= 2
		# 宠物店（N3）：县城街面，回合 2 起、时期一/二开放；时期三
		# 随县城退出地区表天然关闭（养成设计稿 §1.3）。
		"petshop":
			return RoundSystem.period <= 2 and RoundSystem.current_round >= 2
		# 城里小卖部货架（N5）：杨丽华点位只在时期三城里呈现，货架
		# 随点位走——时期一/二城里未解锁，行动不可用（负例锁）。
		"city_shop":
			return RoundSystem.period == 3
		# 喂它/逗它（N3）：有宠物才出现；homein 内两行动只在时期
		# 一，家点位承接版只在时期二/三；每回合各限 1 次（把守
		# round_flags 与承接版共用，见 FREE_ACTIONS 注记）。
		"pet_feed":
			return RoundSystem.has_pet() and RoundSystem.period == 1 \
				and not bool(RoundSystem.round_flags.get("pet_fed", false))
		"pet_play":
			return RoundSystem.has_pet() and RoundSystem.period == 1 \
				and not bool(RoundSystem.round_flags.get("pet_played", false))
		"pet_care_feed":
			return RoundSystem.has_pet() and RoundSystem.period >= 2 \
				and not bool(RoundSystem.round_flags.get("pet_fed", false))
		"pet_care_play":
			return RoundSystem.has_pet() and RoundSystem.period >= 2 \
				and not bool(RoundSystem.round_flags.get("pet_played", false))
		# --- R4：时期门控（文本行动按时期开放，方案第三节行动表） ---
		"help_stall":
			# 时期门 + 每回合 1 次（QA2-17）：旗标在文本分支与
			# 支摊计数同落点，用后菜单转灰行「今天支过了」。
			return RoundSystem.period == 1 and not bool(StoryState.get_flag(
				"stall_helped_%d" % RoundSystem.current_round, false))
		"homework", "home_study", "repair_help", "teach_watch":
			return RoundSystem.period == 1
		"help_stall_summer":
			return RoundSystem.period == 2 and not bool(StoryState.get_flag(
				"stall_helped_%d" % RoundSystem.current_round, false))
		# --- FIX4k：场景专属 NPC 聊天（出场口径与 _refresh_npc_visuals 同源）---
		"npc_tofu_talk", "npc_wu_talk", "npc_qin_talk", "npc_jiang_talk", \
		"npc_zheng_talk", "npc_feng_talk", "npc_guo_talk", "npc_ma_talk", \
		"npc_zhu_talk", "npc_yang_talk", "npc_shen_talk":
			return _npc_talk_available(String(action.get("npc", "")))
		"zhou_chat":
			return RoundSystem.period == 1 \
				or (RoundSystem.period == 2 and not bool(StoryState.get_flag("ch5_zhou_closed", false)))
		"teach_help":
			return RoundSystem.period == 1 \
				or (RoundSystem.period == 2 and RoundSystem.current_round <= 21)
		"teach_watch_summer":
			return RoundSystem.period == 2 and RoundSystem.current_round <= 21
		"school_study", "school_chat":
			return RoundSystem.period == 1
		# --- G2：训练三行动（时期门 + 每回合限次；阶段盖不隐藏，
		# 由按钮置灰 + 旁注呈现，见 _make_action_button 的 train 分支） ---
		"train_run":
			return RoundSystem.period == 1 \
				and _train_round_count("train_run") < 2
		"train_carry":
			return RoundSystem.period == 2 \
				and _train_round_count("train_carry") < 2
		"train_chop":
			# 时期三限定显式关（§4.4）：时期一/二老家家点位同在场，
			# 不靠地区表天然不可见兜底。
			return RoundSystem.period == 3 \
				and _train_round_count("train_chop") < 1
		"train_gym":
			# 器械（G3 §4.3）：时期三限定（健身房只在城里、城里只在
			# 时期三开放，双重天然门控外再显式按 period 关，与劈柴
			# 同口径）；每回合限 2 次与三行动一致。
			return RoundSystem.period == 3 \
				and _train_round_count("train_gym") < 2
		"gym_look":
			return RoundSystem.period == 3
		"oldstreet_stand", "repair_look":
			return RoundSystem.period == 3
		# --- R4：时期二行动与子场所入口 ---
		"job_work", "enter_station", "enter_hospital":
			return RoundSystem.period == 2
		"enter_hospital_gate":
			return RoundSystem.period == 3
		"enter_room":
			return RoundSystem.period == 3
		"ch5_board":
			return RoundSystem.period == 2 and RoundSystem.current_round >= 22 \
				and not bool(StoryState.get_flag("ch5_board_seen", false))
		# --- R4：时期三事件行动与日常 ---
		"ch6_job":
			return RoundSystem.period == 3 and RoundSystem.current_round >= 24 \
				and not bool(StoryState.get_flag("ch6_job_done", false))
		"ch6_dinner":
			return RoundSystem.period == 3 and RoundSystem.current_round >= 25 \
				and not bool(StoryState.get_flag("ch6_dinner_done", false))
		"ch6_zhou":
			return RoundSystem.period == 3 and RoundSystem.current_round >= 26 \
				and not bool(StoryState.get_flag("ch6_zhou_done", false))
		"ch6_board":
			# 回合 26 两触发同地区串联：老周段后才开放黑板段（触发表口径）。
			return RoundSystem.period == 3 and RoundSystem.current_round >= 26 \
				and bool(StoryState.get_flag("ch6_zhou_done", false)) \
				and not bool(StoryState.get_flag("ch6_board6_seen", false))
		"resume_apply":
			return RoundSystem.period == 3 and not bool(StoryState.get_flag("ch6_job_done", false))
		"resume_after":
			return RoundSystem.period == 3 and bool(StoryState.get_flag("ch6_job_done", false))
		"city_walk", "rest_city":
			return RoundSystem.period == 3
		"p3_job":
			# 兼职（E5 §5.2）：时期三回合 24–29 开放，每回合限 1 次
			# （工资旗标落了就不再出现）；窗口外打工地空菜单——店
			# 没开门/已打烊（承 FIX4d 县城打工店时期一先例）。
			return RoundSystem.period == 3 \
				and RoundSystem.current_round >= 24 and RoundSystem.current_round <= 29 \
				and not bool(StoryState.get_flag(
					"gain_p3job_%d" % RoundSystem.current_round, false))
		"landlord_talk":
			# 房东拍 1（E4）：时期三、还没见过房东时可攀谈一次。
			return RoundSystem.period == 3 \
				and not bool(StoryState.get_flag("landlord_met", false))
		"visit3":
			# 探望事件外日常：收音机已放进病房时改走收音机版（二选一呈现）。
			return RoundSystem.period == 3 and bool(StoryState.get_flag("ch6_visit_done", false)) \
				and not (ShopSystem.radio_delivered() and not ShopSystem.radio_homebound())
		"visit3_radio":
			return RoundSystem.period == 3 and bool(StoryState.get_flag("ch6_visit_done", false)) \
				and ShopSystem.radio_delivered() and not ShopSystem.radio_homebound()
		"room_sit":
			return RoundSystem.period == 3 \
				and not bool(StoryState.get_flag("money_line_complete", false))
		"room_sit_after":
			return RoundSystem.period == 3 \
				and bool(StoryState.get_flag("money_line_complete", false))
		"exit_hospital":
			# 只在医院子场所呈现内出现（时期一的医院是地区本体，无此项）。
			return place_override == "hospital"
		# --- FIX4c：家里子场所（时期一限定） ---
		"enter_homein":
			# 家场景化只落时期一；时期二的家走听说与老屋、时期三无家
			# （设计 §3.1 时期口径），入口不在菜单出现。
			return RoundSystem.period == 1
		"exit_homein":
			return place_override == "homein"
		"sleep":
			# 睡一觉每回合 1 次（旗标在 do_action 恢复结算点落位）。
			return not bool(StoryState.get_flag(
				"rest_sleep_%d" % RoundSystem.current_round, false))
		"hot_meal":
			return _mother_at_home() and not bool(StoryState.get_flag(
				"rest_meal_%d" % RoundSystem.current_round, false))
		"hot_meal_alone":
			return not _mother_at_home() and not bool(StoryState.get_flag(
				"rest_meal_%d" % RoundSystem.current_round, false))
	if String(action.get("kind", "")) == "event":
		return RoundSystem.current_round == 1 and mode == Mode.FREE \
			and String(StoryState.get_flag("ch1_branch", "")) == ""
	return true


func _make_action_button(action: Dictionary) -> Button:
	var btn := Button.new()
	# 主行动行高 ≥64（FIX4a 尺寸规范，设计 §1.2）：简景行动菜单与
	# 热点行动菜单共用本构建器；样式走 GameUI 统一四态（禁用态
	# 双通道拉开，治「自习灰着看不清」）。
	btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	GameUI.style_button(btn)
	var cost: int = int(action.get("cost", 0))
	var action_name: String = String(action.get("name", ""))
	var locked: bool = _action_health_locked(action)
	var is_train: bool = String(action.get("kind", "")) == "train"
	# 训练阶段盖（G2 §3.2）：达到本期盖时行动不隐藏——置灰 + 旁注
	# 把「练到头」写在明面上（尾注给数字、旁注给状态，§9.2-4）。
	var train_capped: bool = is_train \
		and RoundSystem.stamina_max >= RoundSystem.train_cap()
	# FIX11 免扣态（字典费用 0 或回报耗尽）：在 else 分支内赋值，
	# 供置灰判定共用——免费行动不因体力不足/垫付关闭被置灰。
	var free_now: bool = false
	if String(action.get("kind", "")) == "rest":
		btn.text = action_name
	elif locked:
		# 健康撑不住：重活置灰 + 旁注（FIX4b §2.6；禁用双通道样式由
		# GameUI.style_button 的四态保证）。
		btn.text = "%s（%d 体力）· 身子骨吃不消" % [action_name, cost]
	elif train_capped:
		btn.text = "%s（%d 体力）· 这阵子练到头了（本期已练满）" % [action_name, cost]
	elif is_train:
		# 训练尾注（G2 §9.2-4）：体力上限/本期盖双数字（点训练前就
		# 知道还差几次）+ 行动自带规则尾注（如搬货「帮着搬，不算
		# 工钱」）。训练不可垫付，不走下方 pad 明示分支——体力不
		# 足只置灰（硬门槛，见 disabled 口径）。
		btn.text = "%s（%d 体力）· 体力上限 %d · 本期练到 %d" % [
			action_name, cost, RoundSystem.stamina_max,
			RoundSystem.train_cap()]
		var train_note: String = String(action.get("note", ""))
		if train_note != "":
			btn.text += " · " + train_note
		# 训练的健康代价同口径明示（QA2-19）：搬货/器械带伤身。
		if _action_health_cost(action) > 0:
			btn.text += " · 伤身"
	else:
		# FIX11：有效费用为 0（字典定版 0 或回报耗尽免扣）的
		# text/npc/job 行动明示「不花体力」——免扣时健康代价同免，
		# 「伤身」尾注随之不挂（见本分支末尾）。
		free_now = (cost == 0 or _action_exhausted(action)) \
			and String(action.get("kind", "")) in ["text", "npc", "job"]
		var pad: int = RoundSystem.pad_for(cost)
		if free_now:
			btn.text = "%s（不花体力）" % action_name
		elif pad > 0:
			# 差额明示（FIX4b §2.5）：体力不足、由健康垫付，数字摆明处；
			# 地图侧同口径归 FIX4f，本步先落菜单侧。
			btn.text = "%s（体力不足 · 健康垫付 −%d）" % [action_name, pad]
		else:
			btn.text = "%s（%d 体力）" % [action_name, cost]
		# 规则尾注（E5 §5.2 呈现配套）：行动字典带 note 时尾加一句
		# 把规则写在明面上（如兼职「工钱当天结，房租月底划」），
		# 与软门槛可见化同哲学；锁定态以「身子骨吃不消」为准不叠加。
		var note: String = String(action.get("note", ""))
		# 纯叙事尾注（QA2-18）：只给一段文本、无任何数值收益的行
		# 动自带说明时，尾注「去看看」与收益型行动区分开，让玩家
		# 点之前就知道这 20 体力买的是什么。
		if note == "" and _is_pure_text_action(action):
			note = "去看看"
		if note != "":
			btn.text += " · " + note
		# 健康代价明示（QA2-19）：额外健康消耗原先只在回合小结里
		# 事后出现；标签补「伤身」尾注（不给数字）。锁定态走锁文
		# 案分支、不叠加（同 note 口径）；FIX11 免扣时同免、不挂。
		if _action_health_cost(action) > 0 and not free_now:
			btn.text += " · 伤身"
	btn.set_meta("action", action)
	# 体力不足置灰并标注（方案第五节：置灰+消耗标注，与软门槛的隐藏口径分开）。
	# 训练例外（G2 §0.2）：硬门槛——当前体力 < 费用即置灰，不走
	# can_afford 的垫付通道；阶段盖同置灰。FIX11 免扣行动不置灰。
	if is_train:
		btn.disabled = locked or train_capped or RoundSystem.stamina < cost
	else:
		btn.disabled = locked or (not free_now and not RoundSystem.can_afford(cost))
	btn.pressed.connect(_on_action_button.bind(action))
	return btn


## 本回合某训练行动已练次数（G2）：把守旗标 train_r_<id>_<回合>，
## 随 StoryState 入存档（回合内恢复不重计）；可用性与 do_action
## 直调兜底共用此口径。
func _train_round_count(action_id: String) -> int:
	return int(StoryState.get_flag(
		"train_r_%s_%d" % [action_id, RoundSystem.current_round], 0))


## 健康过低锁定（FIX4b §2.6）：健康 0–20 时四项重活锁定；其余行动
## （含回家/睡觉类/rest/结束回合等基础路径）永不因健康锁定。
func _action_health_locked(action: Dictionary) -> bool:
	if not RoundSystem.is_health_critical():
		return false
	return String(action.get("id", "")) in HEALTH_LOCKED_ACTIONS


## 纯叙事行动判定（QA2-18 立、FIX11 改动态口径）：kind text 且无
## 健康恢复、且**当下无待结回报**（成长/好感里程碑、计数事件任一
## 待结即算投资型）——菜单尾注「去看看」只标真的只给一段文本的
## 行动。旧口径只豁免支摊，把自习（智力里程碑）、帮讲题（魅力里
## 程碑）等一并误标，与事实相反；新口径与 _text_action_productive
## 镜像判定同源，回报结清后行动自动回到纯叙事标记（且多半已免扣）。
func _is_pure_text_action(action: Dictionary) -> bool:
	if String(action.get("kind", "")) != "text":
		return false
	if int(action.get("health_restore", 0)) > 0:
		return false
	return not _text_action_productive(String(action.get("id", "")))


## 行动的额外健康消耗（FIX4b §2.3，原体力价之外）：无额外消耗返回 0。
func _action_health_cost(action: Dictionary) -> int:
	match String(action.get("id", "")):
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			return RoundSystem.HEALTH_COST_WARD_CARE
		"job_work":
			return RoundSystem.HEALTH_COST_SUMMER_JOB
		"neighbor_help":
			return RoundSystem.HEALTH_COST_NEIGHBOR_HELP
		"p3_job":
			return RoundSystem.HEALTH_COST_PART_TIME_JOB
		# 训练健康消耗（G2 §0.2）：搬货 −2 / 器械 −3 进白名单；
		# 跑圈/劈柴不在此列（0）。器械行动本体归 G3，映射先行。
		"train_carry":
			return RoundSystem.HEALTH_COST_TRAIN_CARRY
		"train_gym":
			return RoundSystem.HEALTH_COST_TRAIN_GYM
	return 0


## 每回合限次行动「已用完」的菜单尾注（FIX8 交互审计 A 类）：行动
## 本身有意限次（睡/饭恢复白名单、宠物互动、训练限次、兼职工资），
## 但用后整行消失读作「点了没反应」——改为灰行在位把状态写明（向
## 商店「（有了）」与背包「吃过了」的既有口径看齐）。只认「限次已
## 用」一种不可用原因；时期/窗口/链进度等其他不可用返回 ""（照旧
## 不出现）。判定/费用/旗标一字不改，纯呈现。
func _done_note_for(action: Dictionary) -> String:
	var action_id: String = String(action.get("id", ""))
	var round_no: int = RoundSystem.current_round
	match action_id:
		"help_stall":
			# 时期判与可用性同口径：别时期的变体不可用是时期门，
			# 不能在本时期误报「支过了」多出一行幻影灰行（QA2-17）。
			if RoundSystem.period == 1 and bool(StoryState.get_flag(
					"stall_helped_%d" % round_no, false)):
				return "今天支过了"
		"help_stall_summer":
			if RoundSystem.period == 2 and bool(StoryState.get_flag(
					"stall_helped_%d" % round_no, false)):
				return "今天支过了"
		"sleep":
			if bool(StoryState.get_flag("rest_sleep_%d" % round_no, false)):
				return "今天睡过了"
		"hot_meal":
			if _mother_at_home() and bool(StoryState.get_flag(
					"rest_meal_%d" % round_no, false)):
				return "今天吃过了"
		"hot_meal_alone":
			if not _mother_at_home() and bool(StoryState.get_flag(
					"rest_meal_%d" % round_no, false)):
				return "今天吃过了"
		"pet_feed", "pet_care_feed":
			if RoundSystem.has_pet() and bool(RoundSystem.round_flags.get("pet_fed", false)):
				return "今天喂过了"
		"pet_play", "pet_care_play":
			if RoundSystem.has_pet() and bool(RoundSystem.round_flags.get("pet_played", false)):
				return "今天逗过了"
		"p3_job":
			if RoundSystem.period == 3 and round_no >= 24 and round_no <= 29 \
					and bool(StoryState.get_flag("gain_p3job_%d" % round_no, false)):
				return "今天的工钱结过了"
	if String(action.get("kind", "")) == "train" \
			and _train_round_count(action_id) >= int(action.get("round_limit", 99)):
		return "今天练够了"
	return ""


## 限次已用灰行（FIX8）：与 _make_action_button 同尺寸/同四态样式，
## 禁用、不接 pressed；文案 = 行动名 + 状态尾注，meta 留 done_note
## 供断言与后续呈现复用。
func _make_done_button(action: Dictionary, note: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	GameUI.style_button(btn)
	btn.text = "%s · %s" % [String(action.get("name", "")), note]
	btn.disabled = true
	btn.set_meta("action", action)
	btn.set_meta("done_note", note)
	return btn


func open_action_menu(spot_id: String) -> void:
	# 时期三巷口题头切新黑板远景版（E4 §3.4），其余时期/点位照旧。
	action_title.text = ALLEY_TITLE_P3 if (spot_id == "alley" and RoundSystem.period == 3) \
		else String(SPOT_TITLES.get(spot_id, spot_id))
	# 攀谈菜单头好感呈现（G5 §9.2-3，FIN 改绘制格）：人物点位（专
	# 属 NPC/修车摊）题头尾加档位名，题头下 FavorBar 绘制格同口径
	# 呈现满格数 = 档位等级数，是好感的常驻读数面；老周在修车摊、
	# 苏阳在巷口（在场窗口内）同口径。非人物点位隐藏绘制格。
	var menu_person: String = _spot_person(spot_id)
	if menu_person != "":
		action_title.text += " · %s" % RoundSystem.favor_level_name(menu_person)
		if _menu_favor_bar != null:
			_menu_favor_bar.set_level(RoundSystem.favor_bar_filled(menu_person))
			_menu_favor_bar.visible = true
	elif _menu_favor_bar != null:
		_menu_favor_bar.visible = false
	for child in action_list.get_children():
		child.queue_free()
	for action: Dictionary in FREE_ACTIONS.get(spot_id, []):
		if _action_available(action):
			action_list.add_child(_make_action_button(action))
		else:
			# 限次已用的行动不消失：灰行在位写明状态（FIX8 审计 A 类）。
			var done_note: String = _done_note_for(action)
			if done_note != "":
				action_list.add_child(_make_done_button(action, done_note))
	# 赠礼行（N4，养成稿 §3.4）：人物点位持有对口礼物时菜单末尾
	# 追加「送<物品>」行（零体力）；好感未达 L1 时行在但置灰 +
	# 拒收文案「还不熟，送不出去」——把门槛写在明面上。
	if menu_person != "" and _npc_present(menu_person):
		for item_id: String in gift_items_for(menu_person):
			action_list.add_child(_make_gift_button(menu_person, item_id))
	# 零食行（N2，养成设计稿 §3.3）：持有零食时全点位菜单末尾追加
	# 「吃点东西」——与背包「吃」同效果同闸（10 体力、健康 +3 走
	# 统一结算点 health_restore、本回合 ≤1 次 snack_eaten、永不回
	# 体力）；吃过或没货时行不出现。行字典与 do_action 的 snack_eat
	# 分支逐字对齐（双入口一致性断言锁）。
	if _snack_menu_available():
		action_list.add_child(_make_action_button(
			{"id": "eat_snack", "name": "吃点东西", "cost": 10,
			"kind": "snack_eat", "health_restore": 3}))
	elif _first_held_snack() != "" \
			and bool(RoundSystem.round_flags.get("snack_eaten", false)):
		# 吃过后行不消失（FIX8 审计 A 类）：有货但本回合已吃 → 灰行。
		action_list.add_child(_make_done_button(
			{"id": "eat_snack", "name": "吃点东西", "cost": 10,
			"kind": "snack_eat", "health_restore": 3}, "今天吃过了"))
	# 空菜单兜底（FIX8 审计 C 类）：点位全部行动不可用时面板只剩
	# 题头，读作「点了没反应」——补一条置灰叙事行说明白（与赠礼候
	# 选菜单既有空态行同口径）。计数须跳过刚 queue_free 的旧行。
	var live_rows: int = 0
	for child: Node in action_list.get_children():
		if not child.is_queued_for_deletion():
			live_rows += 1
	if live_rows == 0:
		var empty_btn := Button.new()
		empty_btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
		GameUI.style_button(empty_btn)
		empty_btn.text = "（这儿眼下没什么可做的，换个地方看看吧。）"
		empty_btn.disabled = true
		empty_btn.set_meta("menu_empty_note", true)
		action_list.add_child(empty_btn)
	action_panel.visible = true
	_update_input_lock()


## 场景菜单零食行的出现条件（N2）：持有任一零食且本回合未吃过。
func _snack_menu_available() -> bool:
	return _first_held_snack() != "" \
		and not bool(RoundSystem.round_flags.get("snack_eaten", false))


## 第一件持有的零食（ITEM_DEFS 定版顺序）：菜单行与背包吃的消耗
## 口径同源——同状态下两入口吃掉同一件（一致性断言锁）。
func _first_held_snack() -> String:
	for item_id: String in ITEM_DEFS.keys():
		var idef: Dictionary = ITEM_DEFS[item_id]
		if String(idef.get("kind", "")) == "snack" \
				and RoundSystem.item_count(item_id) > 0:
			return item_id
	return ""


## 点位对应的人物 id（G5）：npc_* 点位 → 该 NPC；修车摊 → 老周；
## 巷口在苏阳在场窗口内 → 苏阳；其余点位无人物（返回 ""）。
func _spot_person(spot_id: String) -> String:
	if spot_id.begins_with("npc_"):
		return spot_id.trim_prefix("npc_")
	if spot_id == "repair":
		return "zhou"
	if spot_id == "alley" and _npc_present("suyang"):
		return "suyang"
	return ""


## 赠礼行按钮（N4）：与 _make_action_button 同尺寸/同四态样式；
## 好感未达 L1 置灰并写拒收文案（§3.4：灰行比隐藏多给一句因果）。
func _make_gift_button(npc_id: String, item_id: String) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
	GameUI.style_button(btn)
	var action: Dictionary = {"id": "gift_%s_%s" % [npc_id, item_id],
		"kind": "gift", "npc": npc_id, "item": item_id, "cost": 0}
	var item_name: String = String(ITEM_DEFS.get(item_id, {}).get("name", item_id))
	if RoundSystem.favor_of(npc_id) < RoundSystem.FAVOR_LEVEL_MIN[1]:
		btn.text = "送%s · 还不熟，送不出去" % item_name
		btn.disabled = true
	else:
		btn.text = "送%s" % item_name
	btn.set_meta("action", action)
	btn.pressed.connect(_on_action_button.bind(action))
	return btn


func close_action_menu() -> void:
	action_panel.visible = false
	_update_input_lock()


func _on_action_button(action: Dictionary) -> void:
	close_action_menu()
	do_action(action)


## 执行一个自由行动：先扣体力（不足拦截），再播文本/事件。
## 测试与简景按钮共用此入口（行动字典须来自 FREE_ACTIONS）。
func do_action(action: Dictionary) -> void:
	if dialogue_active or mode != Mode.FREE:
		return
	_pending_free_action_id = ""
	# 健康撑不住时重活锁定（FIX4b §2.6）：按钮已置灰，此为直接调用兜底；
	# 触发事件 kind 不在锁定集内，永不被健康拦截。
	if _action_health_locked(action):
		return
	var kind: String = String(action.get("kind", ""))
	# 零食行直调兜底（N2）：菜单行只在有货且未吃时出现，此处防外部
	# 直调在无货/已吃时白扣体力——与 use_pack_item 的先检后扣同口径。
	if kind == "snack_eat" and (_first_held_snack() == "" \
			or bool(RoundSystem.round_flags.get("snack_eaten", false))):
		return
	# 每回合限次直调兜底（FIX8 审计 A 类）：睡/饭的恢复旗标原在结
	# 算点后置位、兼职工资把守原只在菜单可用性——直调二次会重复恢
	# 复健康/重复发工资。此处与菜单同口径先检：旗标已置位即返回、
	# 状态不变（与 pet/snack/train 既有兜底同构）。
	if int(action.get("health_restore", 0)) > 0:
		var restore_id: String = String(action.get("id", ""))
		if restore_id == "sleep" and bool(StoryState.get_flag(
				"rest_sleep_%d" % RoundSystem.current_round, false)):
			return
		if restore_id in ["hot_meal", "hot_meal_alone"] and bool(StoryState.get_flag(
				"rest_meal_%d" % RoundSystem.current_round, false)):
			return
	if kind == "p3job" and bool(StoryState.get_flag(
			"gain_p3job_%d" % RoundSystem.current_round, false)):
		return
	if kind == "rest":
		# rest 恢复在 end_round 结算内、落盘前兑现（FIX4b §2.4）。
		_rest_pending = true
		end_round()
		return
	# 二章事件行动：触发事件演出不扣体力（约束 B），直接播原段。
	if kind == "ch2_event":
		_play_ch2_event(String(action.get("id", "")))
		return
	# 三/四章事件行动：同为触发事件，演出不扣体力（约束 B）。
	if kind == "ch3_event":
		_play_ch3_event(String(action.get("id", "")))
		return
	if kind == "ch4_event":
		_play_ch4_event(String(action.get("id", "")))
		return
	# 五/六章事件行动（R4）：同为触发事件，演出不扣体力（约束 B）。
	if kind == "ch5_event":
		_play_ch5_event(String(action.get("id", "")))
		return
	if kind == "ch6_event":
		_play_ch6_event(String(action.get("id", "")))
		return
	# 子场所进出（R4）：地区内移动 0 体力，进场判定在各 _enter_* 内。
	if kind == "enter_station":
		_enter_station_place()
		return
	if kind == "enter_hospital":
		_enter_hospital_place()
		return
	if kind == "enter_room":
		_enter_room_place()
		return
	if kind == "enter_homein":
		_enter_place("homein")
		return
	if kind == "exit_place":
		_exit_place()
		return
	# 房东拍 1（E4）：出租屋楼下攀谈一次，置 landlord_met 后行动
	# 消失；不走待播槽、不抢任何既有行动序列（定版修正，见上）。
	if kind == "landlord":
		if not RoundSystem.spend(int(action.get("cost", 0))):
			return
		actions_done_this_round += 1
		StoryState.set_flag("landlord_met", true)
		dialogue_kind = "storylet"
		_play(free_dialogue, "landlord_met")
		return
	# 场景专属 NPC（FIX4k）：自有选段口径（时期×到访+软门槛 deep），
	# 不进故事汇抢占域；扣费与计数在选段前一次落定，播完归 free。
	if kind == "npc":
		# FIX11：攀谈回报耗尽后免费闲聊（_action_exhausted 与
		# _npc_pick_segment 的来源结算同源镜像）——不扣体力，选段
		# 与计数照常推进（轮换文本继续转）。
		if not _action_exhausted(action) \
				and not RoundSystem.spend(int(action.get("cost", 0))):
			return
		actions_done_this_round += 1
		dialogue_kind = "free"
		_play(free_dialogue, _npc_pick_segment(action))
		return
	# 宠物互动（N3，养成设计稿 §1.3/§3.5）：喂它/逗它——纯文本
	# 互动，不产任何数值（不给四维/三维/好感/健康/积蓄；宠物不
	# 是 NPC、不进 favor 名单），断言锁互动前后全数值逐项不变。
	# 直调兜底：无宠物/已达每回合限次时不扣体力（与菜单可用性
	# 同口径）。选段见 _pet_pick_segment。
	if kind == "pet":
		var pet_act: String = String(action.get("pet_act", ""))
		var pet_flag: String = "pet_fed" if pet_act == "feed" else "pet_played"
		if not RoundSystem.has_pet() \
				or bool(RoundSystem.round_flags.get(pet_flag, false)):
			return
		if not RoundSystem.spend(int(action.get("cost", 0))):
			return
		RoundSystem.round_flags[pet_flag] = true
		actions_done_this_round += 1
		dialogue_kind = "free"
		_play(free_dialogue, _pet_pick_segment(pet_act))
		return
	# 到达型/手机型特殊事件（E3）：待播槽有货且本次是同域文本/打工
	# 行动 → 先播事件，行动本身不消耗体力、不计数，播完菜单仍归玩家。
	# 事件/进出/购物/帮工等其余 kind 一律不抢（主线触发顺序不动）。
	# 时期三兼职（E5）同口径并入：房东拍 2 的到达域含本行动，被
	# 事件抢先时不扣费、不落工资旗标（工资块在统一结算点之后）。
	if kind == "text" or kind == "job" or kind == "p3job":
		var pending_seg: String = _take_pending_storylet(action)
		if pending_seg != "":
			dialogue_kind = "storylet"
			_play(free_dialogue, pending_seg)
			return
	# 训练硬门槛（G2 §0.2/§3.2）：不可垫付——体力不足直调拒绝且
	# 健康不变（不进 spend 的垫付通道）；阶段盖与每回合限次同为
	# 直调兜底（菜单侧已置灰/隐藏）。三闸都在扣费之前，任一拒绝
	# 即状态不变。
	if kind == "train":
		if RoundSystem.stamina_max >= RoundSystem.train_cap():
			return
		if RoundSystem.stamina < int(action.get("cost", 0)):
			return
		if _train_round_count(String(action.get("id", ""))) \
				>= int(action.get("round_limit", 99)):
			return
	var cost: int = int(action.get("cost", 0))
	# FIX11：回报耗尽的复聊免扣（text/job 的 _action_exhausted 动态
	# 判定）——跳过 spend，下方额外健康消耗同免（白扣的体力与伤身
	# 一并免除）；计数/选段/轮换照常推进。train 等其余 kind 恒不
	# 耗尽、走原扣费路径。
	var free_use: bool = _action_exhausted(action)
	if not free_use and not RoundSystem.spend(cost):
		return
	actions_done_this_round += 1
	# 额外健康消耗（FIX4b §2.3）：行动成立后按行动 id 结算（陪护 −6 /
	# 打工 −3 / 卸货 −2 / 时期三兼职 −4，E5 补入 _action_health_cost
	# 映射），在原体力价之外、不走垫付。此为全文件唯一结算点
	# （F4B 审计计数 = 1，新行动一律经此、不得自带调用）。
	var extra_health: int = _action_health_cost(action)
	if extra_health > 0 and not free_use:
		RoundSystem.apply_health_cost(extra_health)
	# 健康恢复（FIX4c §3.1）：睡一觉/热饭在行动字典带 health_restore，
	# 在此统一结算点经 restore_health 兑现（≤20 时 ×1.5、截断 100，
	# 与 rest 的结算内恢复同口径、不同落点，不另起一套）。每回合
	# 1 次由可用性旗标把守、此处落位：睡 rest_sleep_<回合>、饭
	# rest_meal_<回合>（母亲版/独自版共用一次）。
	var restore_amount: int = int(action.get("health_restore", 0))
	if restore_amount > 0:
		RoundSystem.restore_health(restore_amount)
		var restore_id: String = String(action.get("id", ""))
		if restore_id == "sleep":
			StoryState.set_flag("rest_sleep_%d" % RoundSystem.current_round, true)
		elif restore_id in ["hot_meal", "hot_meal_alone"]:
			StoryState.set_flag("rest_meal_%d" % RoundSystem.current_round, true)
	# 暑假打工（R4）：计数是买手机累计触发的燃料（约束 A：产出只有
	# 计数与文本，不直接给属性/积蓄——买手机事件内的 gain_ch5_job 才是
	# 账内落点）。计数达标或已买手机后，此行动只剩文本。
	if kind == "job":
		if not bool(StoryState.get_flag("phone_unlocked", false)):
			var worked: int = int(StoryState.get_flag("job_work_count", 0))
			if worked < 2:
				StoryState.set_flag("job_work_count", worked + 1)
		# E2/E3：打工另设每次递增的轮换计数 free_count_job_work（与
		# job_work_count 的买手机燃料语义分开）——3 段轮换，第 2/3 次
		# 改播计数型事件 evt_20/evt_21。
		var job_count: int = int(StoryState.get_flag("free_count_job_work", 0)) + 1
		StoryState.set_flag("free_count_job_work", job_count)
		var job_evt: String = _job_storylet_for(job_count)
		if job_evt != "":
			dialogue_kind = "storylet"
			_play(free_dialogue, job_evt)
			return
		dialogue_kind = "free"
		_play(free_dialogue, ["free_job_1", "free_job_2", "free_job_3"][(job_count - 1) % 3])
		return
	# 时期三兼职（E5 §5.2 对冲制工资端）：体力/计数/额外健康 −4 已
	# 在上方统一结算点兑现；此处只落工资三件事——旗标
	# gain_p3job_<回合>（每回合限 1 次的把守在 _action_available）、
	# 积蓄按实入账（钳制后实际到账额 credited 落旗，供 end_round
	# 房租同额扣除——任意路径净额恒 0 的构造，见 e5-progress 定
	# 版）、3 段轮换播段。这是方案 §5.2 批准的受控例外：工资与房
	# 租严格成对、当回合闭合（设定卡约束 A 例外注脚）。
	if kind == "p3job":
		var round_no: int = RoundSystem.current_round
		StoryState.set_flag("gain_p3job_%d" % round_no, true)
		var savings_before: int = StatsSystem.get_stat("积蓄")
		StatsSystem.add_stat("积蓄", 2)
		StoryState.set_flag("p3job_credited_%d" % round_no,
			StatsSystem.get_stat("积蓄") - savings_before)
		var p3_count: int = int(StoryState.get_flag("free_count_p3_job", 0)) + 1
		StoryState.set_flag("free_count_p3_job", p3_count)
		var p3_segments: Array = action.get("segments", [])
		dialogue_kind = "free"
		_play(free_dialogue, String(p3_segments[(p3_count - 1) % p3_segments.size()]))
		return
	# 训练结算（G2 §3.2）：体力已扣、额外健康消耗（搬货 −2）已在
	# 上方唯一结算点兑现；此处只落上限与计数——train_settle 是
	# stamina_max 唯一写入口（阶段盖截断、部分生效都在内），实
	# 际增量走浮字通道（§9.2-2「体力上限 +N」，截断时报实值）；
	# 每回合限次旗标与逐期计数（train_settle 内）同点落位。段子
	# 三段轮换与自由行动同框架（free_count_<id> 是训练行动自有
	# 计数，不推进其他行动的任何计数——§3.2 写死）。
	if kind == "train":
		var train_id: String = String(action.get("id", ""))
		var gained: int = RoundSystem.train_settle(int(action.get("inc", 0)))
		StoryState.set_flag(
			"train_r_%s_%d" % [train_id, RoundSystem.current_round],
			_train_round_count(train_id) + 1)
		if gained > 0:
			GameUI.push_float_text("体力上限 +%d" % gained)
		var train_count_key: String = "free_count_" + train_id
		var train_count: int = int(StoryState.get_flag(train_count_key, 0))
		StoryState.set_flag(train_count_key, train_count + 1)
		var train_segments: Array = action.get("segments", [])
		if not train_segments.is_empty():
			dialogue_kind = "free"
			_play(free_dialogue,
				String(train_segments[train_count % train_segments.size()]))
		return
	# 邻摊帮工（R3 刹车片补法）：一次性账内收入积蓄 +1，先置旗标防重复，
	# 再播短文本。账内口径与互斥复验见数值草案 v2 的 R3 附记。
	if kind == "supplement":
		StoryState.set_flag("gain_neighbor_help", true)
		StatsSystem.add_stat("积蓄", 1)
		dialogue_kind = "supplement"
		_play(free_dialogue, "free_neighbor_help_1")
		return
	# 零食行（N2，养成设计稿 §3.3）：恢复已在上方统一结算点按
	# health_restore 兑现（与背包「吃」同函数同闸）；此处只落消耗
	# 与把守旗标。无货/已吃的直调兜底在 do_action 入口先行拦下
	# （不白扣体力），与 use_pack_item 的先检后扣同口径。
	if kind == "snack_eat":
		var snack_id: String = _first_held_snack()
		if snack_id != "":
			RoundSystem.consume_item(snack_id)
			RoundSystem.round_flags["snack_eaten"] = true
		return
	# 赠礼行动（N4）：零体力，结算全在 give_gift 唯一结算点（对口/
	# 持物/L1 门槛/一人一次/当面五条在此收口）；场景行与背包「送」
	# 双通道共用，账面结果恒等。
	if kind == "gift":
		give_gift(String(action.get("npc", "")), String(action.get("item", "")))
		return
	# 商店行动（N1 小卖部 / N2 药店）：扣 10 体力开购买面板，购买在
	# 面板内结算（积蓄账与 items 登记见 buy_store_item；药店三件走
	# buy_item）。开哪家店由行动字典的 store 字段分发，缺省小卖部。
	if kind == "kiosk":
		open_store(String(action.get("store", "kiosk")))
		return
	if kind == "event":
		var branch: String = "A" if String(action.get("id", "")) == "branch_a" else "B"
		StoryState.set_flag("ch1_branch", branch)
		dialogue_kind = "branch"
		_play(chapter_dialogue, "ch1_branch_a" if branch == "A" else "ch1_branch_b")
		return
	# text：计数递增后按计数取段轮换（E2 三段）；属性达标改播加料段
	# （约束 A：只给文本）。
	var action_id: String = String(action.get("id", ""))
	var count_key: String = "free_count_" + action_id
	var count: int = int(StoryState.get_flag(count_key, 0))
	StoryState.set_flag(count_key, count + 1)
	# 支摊每回合限 1 次（QA2-17）：与计数同落点；菜单可用性与灰行
	# 尾注同口径把守——同回合再点不再白扣 20 体力放重复叙述。
	# 三段轮换与支摊计数改按回合推进，跨回合照常累积。
	if action_id in ["help_stall", "help_stall_summer"]:
		StoryState.set_flag(
			"stall_helped_%d" % RoundSystem.current_round, true)
	# 成长里程碑（G4）：计数达标即结算（先于计数型事件改播判定——
	# 事件吃掉那一次的文本，成长账照结，两本账互不干扰）。
	_growth_on_free_action(action_id)
	# 好感 C/D 源（G5）：同口径并排结算（事件改播那一次照结）。
	_favor_on_free_action(action_id)
	if action_id == "zhou_chat":
		# 老周好感 A 等价（§8.3 逐人表）：zhou_chat 谈次 1/2/3 各
		# +2（他没有 NPC 攀谈的阶段旗标，谈次即阶段推进）；B 等价
		# = 闲聊首次播到察言高线段（free_zhou_chat_2）+3。
		var zhou_new: int = count + 1
		if zhou_new >= 1 and zhou_new <= 3:
			_gain_favor("zhou", 2, "favor_a_zhou_%d" % zhou_new)
		if action.has("high_segments") \
				and StatsSystem.get_stat(String(action.get("high_stat", ""))) >= int(action.get("high_min", 999)):
			_gain_favor("zhou", 3, "favor_b_zhou")
	# E3 计数型特殊事件：达标那一次改播事件段（一次性，入账一律否）。
	var evt_seg: String = _count_storylet_for(action_id, count + 1)
	if evt_seg != "":
		dialogue_kind = "storylet"
		_play(free_dialogue, evt_seg)
		return
	var segments: Array = action.get("segments", [])
	if action.has("high_segments") \
			and StatsSystem.get_stat(String(action.get("high_stat", ""))) >= int(action.get("high_min", 999)):
		segments = action.get("high_segments", [])
	if segments.is_empty():
		return
	_pending_free_action_id = action_id
	dialogue_kind = "free"
	_play(free_dialogue, String(segments[count % segments.size()]))


# --- FIX11 回报待结镜像判定（2026-12-05 再平衡） ---
## 与结算函数同旗标同计数的只读镜像：判定「下一次使用某行动是否还有
## 待结回报」。结算本体（_growth_on_free_action / _favor_on_free_action /
## _count_storylet_for / _npc_pick_segment / do_action 内联段）一字不改；
## 本节只读 StoryState/RoundSystem/StatsSystem，不写任何状态。总则与
## 逐项口径见 hidden_files/fix11-dialogue-audit.md。

## 陪护三变体合计计数（结算侧同口径的只读复用）。
func _care_total_count() -> int:
	return int(StoryState.get_flag("free_count_hospital_care_cup", 0)) \
		+ int(StoryState.get_flag("free_count_hospital_care_passbook", 0)) \
		+ int(StoryState.get_flag("free_count_hospital_care_coat", 0))


## 投简历两行动合计计数（结算侧同口径的只读复用）。
func _resume_total_count() -> int:
	return int(StoryState.get_flag("free_count_resume_apply", 0)) \
		+ int(StoryState.get_flag("free_count_resume_after", 0))


## 计数事件待结（_count_storylet_for 的只读镜像）：语义为「继续重复
## 本行动还能否结到回报」——计数门槛靠重复必然到达，故只看事件旗
## 标未置与窗口未永闭（时期已过的窗口事件不再可达）；new_count
## 参数保留备查（下一次使用递增后的计数），门槛本身不作判定条件。
func _storylet_pending(action_id: String, new_count: int) -> bool:
	match action_id:
		"help_stall":
			if not bool(StoryState.get_flag("evt_08", false)):
				return true
			if not bool(StoryState.get_flag("evt_03", false)):
				return true
		"zhou_chat":
			if StatsSystem.get_stat("察言") < 5 \
					and not bool(StoryState.get_flag("evt_04", false)):
				return true
		"teach_watch":
			if not bool(StoryState.get_flag("evt_14", false)):
				return true
			if not bool(StoryState.get_flag("evt_05", false)):
				return true
		"alley_sit":
			if not bool(StoryState.get_flag("evt_02", false)):
				return true
		"school_study":
			if not bool(StoryState.get_flag("evt_06", false)):
				return true
		"home_study":
			if not bool(StoryState.get_flag("evt_07", false)):
				return true
		"school_chat":
			if not bool(StoryState.get_flag("evt_09", false)):
				return true
			if not bool(StoryState.get_flag("evt_33", false)):
				return true
		"repair_help":
			if not bool(StoryState.get_flag("evt_12", false)):
				return true
		"county_stroll":
			if RoundSystem.period == 1 \
					and not bool(StoryState.get_flag("evt_13", false)):
				return true
			if RoundSystem.period == 2 \
					and not bool(StoryState.get_flag("evt_24", false)):
				return true
		"hospital_visit":
			if not bool(StoryState.get_flag("evt_19", false)):
				return true
			if not bool(StoryState.get_flag("evt_18", false)):
				return true
			if not bool(StoryState.get_flag("evt_15", false)):
				return true
		"hospital_sit":
			if not bool(StoryState.get_flag("evt_17", false)):
				return true
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			if not bool(StoryState.get_flag("evt_16", false)):
				return true
		"station_sit":
			if not bool(StoryState.get_flag("evt_23", false)):
				return true
		"city_walk":
			if not bool(StoryState.get_flag("evt_25", false)):
				return true
		"resume_apply", "resume_after":
			if not bool(StoryState.get_flag("evt_26", false)):
				return true
		"room_sit", "room_sit_after":
			if not bool(StoryState.get_flag("evt_30", false)):
				return true
	return false


## 成长里程碑待结（_growth_on_free_action 的只读镜像）：同
## _storylet_pending 语义——门槛靠重复必然到达，只看来源旗标未领
## 与窗口未永闭（visit3 读报窗口回合 27–29，过期不再可达）。
func _growth_pending(action_id: String) -> bool:
	match action_id:
		"help_stall":
			if not bool(StoryState.get_flag("gain_charm_stall", false)):
				return true
		"teach_help":
			if not bool(StoryState.get_flag("gain_charm_teach", false)):
				return true
		"school_study":
			if not bool(StoryState.get_flag("gain_int_study1", false)):
				return true
			if not bool(StoryState.get_flag("gain_int_study2", false)):
				return true
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			if not bool(StoryState.get_flag("gain_mind_care1", false)):
				return true
			if not bool(StoryState.get_flag("gain_mind_care3", false)):
				return true
		"resume_apply", "resume_after":
			if not bool(StoryState.get_flag("gain_mind_resume", false)):
				return true
		"visit3", "visit3_radio":
			if RoundSystem.period == 3 \
					and RoundSystem.current_round <= 29 \
					and not bool(StoryState.get_flag("gain_int_read", false)):
				return true
	return false


## 好感里程碑待结（_favor_on_free_action 的只读镜像）：同上语义，
## 只看里程碑旗标未领。
func _favor_milestone_pending(action_id: String) -> bool:
	match action_id:
		"help_stall", "help_stall_summer":
			if not bool(StoryState.get_flag("favor_mile_tofu", false)):
				return true
		"teach_watch", "teach_watch_summer":
			if not bool(StoryState.get_flag("favor_mile_wu", false)):
				return true
		"school_stand":
			if not bool(StoryState.get_flag("favor_mile_qin", false)):
				return true
		"school_study":
			if not bool(StoryState.get_flag("favor_mile_jiang", false)):
				return true
		"county_stroll":
			if not bool(StoryState.get_flag("favor_mile_feng", false)):
				return true
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			if not bool(StoryState.get_flag("favor_mile_guo", false)):
				return true
		"hospital_sit":
			if not bool(StoryState.get_flag("favor_mile_ma", false)):
				return true
		"station_sit":
			if not bool(StoryState.get_flag("favor_mile_zhu", false)):
				return true
		"city_walk":
			if not bool(StoryState.get_flag("favor_mile_yang", false)):
				return true
		"resume_apply", "resume_after":
			if not bool(StoryState.get_flag("favor_mile_shen", false)):
				return true
		"repair_help":
			if not bool(StoryState.get_flag("favor_d_zhou_help", false)):
				return true
	return false


## 老周闲聊待结（其回报在 do_action 内联结算，单独镜像）：A 谈次
## 1–3 / B 高线首播 / evt_04 任一未结即 true。
func _zhou_chat_productive() -> bool:
	var next_count: int = int(StoryState.get_flag("free_count_zhou_chat", 0)) + 1
	if next_count >= 1 and next_count <= 3:
		return true
	if StatsSystem.get_stat("察言") >= 5:
		if not bool(StoryState.get_flag("favor_b_zhou", false)):
			return true
	elif next_count >= 2 and not bool(StoryState.get_flag("evt_04", false)):
		return true
	return false


## 文本行动下一次使用是否有待结回报（成长/好感/计数事件任一）。
func _text_action_productive(action_id: String) -> bool:
	if action_id == "zhou_chat":
		return _zhou_chat_productive()
	var next_count: int = int(StoryState.get_flag("free_count_" + action_id, 0)) + 1
	return _storylet_pending(action_id, next_count) \
		or _growth_pending(action_id) \
		or _favor_milestone_pending(action_id)


## NPC 攀谈下一次是否有待结回报（_npc_pick_segment 的只读镜像）：
## 任一好感来源（A/E/B/交心）、成长挂点（深聊盖/郑秀英情报）或一次
## 性段（首见/深聊/招呼变体/心事/收束）待播即 true。
func _npc_talk_productive(npc_id: String) -> bool:
	var def: Dictionary = NPC_DEFS.get(npc_id, {})
	var pools: Dictionary = def.get("pools", {})
	if not pools.has(RoundSystem.period):
		return true # 本期无段池时按未耗尽（可用性另有把守，不误判免费）
	var total: int = int(StoryState.get_flag("npc_" + npc_id, 0))
	var pcount: int = int(StoryState.get_flag(
		"npc_%s_p%d" % [npc_id, RoundSystem.period], 0))
	if total == 0:
		return true # 首谈：初见段 + A 源
	if total < 3:
		return true # A 阶段推进待结（谈次 2/3）
	if pcount == 0:
		return true # E 时期回访待结（本期首谈且此前见过）
	var favor_now: int = RoundSystem.favor_of(npc_id)
	var heart_done: bool = bool(StoryState.get_flag("favor_heart_" + npc_id, false))
	if favor_now >= RoundSystem.FAVOR_LEVEL_MIN[4] and heart_done \
			and not bool(StoryState.get_flag("favor_finale_" + npc_id, false)):
		return true # L4 收束段待播
	if favor_now >= RoundSystem.FAVOR_LEVEL_MIN[3] and not heart_done:
		return true # L3 心事段待播（播完结交心 +3）
	if not bool(StoryState.get_flag("npc_%s_deep" % npc_id, false)) \
			and StatsSystem.get_stat(String(def.get("gate_stat", ""))) >= NPC_GATE_MIN:
		return true # 深聊待播（B 源与成长盖同点）
	if pcount == 1 and favor_now >= RoundSystem.FAVOR_LEVEL_MIN[1] \
			and not bool(StoryState.get_flag("favor_greet_" + npc_id, false)):
		return true # L1 招呼变体待播
	if npc_id == "zheng" and RoundSystem.period == 2:
		if pcount + 1 >= 2 and not bool(StoryState.get_flag("gain_int_news", false)):
			return true
		if pcount + 1 >= 3 and not bool(StoryState.get_flag("favor_mile_zheng", false)):
			return true
	return false


## 行动回报耗尽判定（FIX11 总则三）：true = 本次使用无待结回报且轮
## 换文本已看完，do_action 免扣体力（免费闲聊）。只对 text/job/npc
## 三类可重复行动成立；带健康恢复的行动（睡/饭）与其余 kind 恒
## false。判定只读、与结算同源——来源后至（属性达标解锁深聊、跨期
## 回访、事件窗口重开）时自动回到未耗尽、恢复扣费。
func _action_exhausted(action: Dictionary) -> bool:
	if int(action.get("health_restore", 0)) > 0:
		return false
	var kind: String = String(action.get("kind", ""))
	var action_id: String = String(action.get("id", ""))
	if kind == "npc":
		var npc_id: String = String(action.get("npc", ""))
		if _npc_talk_productive(npc_id):
			return false
		var def: Dictionary = NPC_DEFS.get(npc_id, {})
		var pool: Array = Dictionary(def.get("pools", {})).get(RoundSystem.period, [])
		if pool.is_empty():
			return false
		var pcount: int = int(StoryState.get_flag(
			"npc_%s_p%d" % [npc_id, RoundSystem.period], 0))
		return pcount >= pool.size()
	if kind == "job":
		# 暑假打工：燃料（买手机前 2 次）与计数事件耗尽、且 3 段轮
		# 换看完后免费（健康代价同免，见 do_action 接线）。
		if not bool(StoryState.get_flag("phone_unlocked", false)) \
				and int(StoryState.get_flag("job_work_count", 0)) < 2:
			return false
		var job_count: int = int(StoryState.get_flag("free_count_job_work", 0))
		if job_count + 1 >= 2 and not bool(StoryState.get_flag("evt_20", false)):
			return false
		if job_count + 1 >= 3 and not bool(StoryState.get_flag("evt_21", false)):
			return false
		return job_count >= 3
	if kind != "text":
		return false
	if action_id == "zhou_chat":
		return not _zhou_chat_productive() \
			and int(StoryState.get_flag("free_count_zhou_chat", 0)) >= 3
	if _text_action_productive(action_id):
		return false
	var count: int = int(StoryState.get_flag("free_count_" + action_id, 0))
	var segments: Array = action.get("segments", [])
	return count >= maxi(1, segments.size())


# --- 特殊事件池（E3，扩充方案 §2） ---
# 计数型：挂 free_count_* 计数，达标那一次改播事件段；到达型：回合
# 开始/旅行到达时置入待播槽，玩家下一次做同域文本/打工行动时抢先
# 播出。全部一次性（evt_* 旗标）、入账一律否（约束 A），不写任何
# 主线旗标、不进回响池。

## 计数型事件判定：返回事件段名（并置 evt 旗标），未达标返回 ""。
## new_count 为本次行动递增后的计数。
func _count_storylet_for(action_id: String, new_count: int) -> String:
	match action_id:
		"help_stall":
			if new_count >= 4 and not bool(StoryState.get_flag("evt_08", false)):
				StoryState.set_flag("evt_08", true)
				return "evt_08"
			if new_count >= 3 and not bool(StoryState.get_flag("evt_03", false)):
				StoryState.set_flag("evt_03", true)
				return "evt_03"
		"zhou_chat":
			# 察言 ≥5 时加料段优先（改播语义在文本分支），本事件只走低线。
			if new_count >= 2 and StatsSystem.get_stat("察言") < 5 \
					and not bool(StoryState.get_flag("evt_04", false)):
				StoryState.set_flag("evt_04", true)
				return "evt_04"
		"teach_watch":
			if new_count >= 3 and not bool(StoryState.get_flag("evt_14", false)):
				StoryState.set_flag("evt_14", true)
				return "evt_14"
			if new_count >= 2 and not bool(StoryState.get_flag("evt_05", false)):
				StoryState.set_flag("evt_05", true)
				return "evt_05"
		"alley_sit":
			if new_count >= 1 and not bool(StoryState.get_flag("evt_02", false)):
				StoryState.set_flag("evt_02", true)
				return "evt_02"
		"school_study":
			if new_count >= 2 and not bool(StoryState.get_flag("evt_06", false)):
				StoryState.set_flag("evt_06", true)
				return "evt_06"
		"home_study":
			if new_count >= 3 and not bool(StoryState.get_flag("evt_07", false)):
				StoryState.set_flag("evt_07", true)
				return "evt_07"
		"school_chat":
			if new_count >= 2 and not bool(StoryState.get_flag("evt_09", false)):
				StoryState.set_flag("evt_09", true)
				return "evt_09"
			# E4 同学线补拍：说话第 4 次起改播一次（他爸在跑转学）。
			if new_count >= 4 and not bool(StoryState.get_flag("evt_33", false)):
				StoryState.set_flag("evt_33", true)
				return "evt_33"
		"repair_help":
			if new_count >= 3 and not bool(StoryState.get_flag("evt_12", false)):
				StoryState.set_flag("evt_12", true)
				return "evt_12"
		"county_stroll":
			if RoundSystem.period == 1 and RoundSystem.current_round >= 11 \
					and new_count >= 2 and not bool(StoryState.get_flag("evt_13", false)):
				StoryState.set_flag("evt_13", true)
				return "evt_13"
			if RoundSystem.period == 2 and new_count >= 2 \
					and not bool(StoryState.get_flag("evt_24", false)):
				StoryState.set_flag("evt_24", true)
				return "evt_24"
		"hospital_visit":
			if new_count >= 5 and not bool(StoryState.get_flag("evt_19", false)):
				StoryState.set_flag("evt_19", true)
				return "evt_19"
			if new_count >= 4 and not bool(StoryState.get_flag("evt_18", false)):
				StoryState.set_flag("evt_18", true)
				return "evt_18"
			if new_count >= 2 and not bool(StoryState.get_flag("evt_15", false)):
				StoryState.set_flag("evt_15", true)
				return "evt_15"
		"hospital_sit":
			if new_count >= 2 and not bool(StoryState.get_flag("evt_17", false)):
				StoryState.set_flag("evt_17", true)
				return "evt_17"
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			var care_total: int = int(StoryState.get_flag("free_count_hospital_care_cup", 0)) \
				+ int(StoryState.get_flag("free_count_hospital_care_passbook", 0)) \
				+ int(StoryState.get_flag("free_count_hospital_care_coat", 0))
			if care_total >= 2 and not bool(StoryState.get_flag("evt_16", false)):
				StoryState.set_flag("evt_16", true)
				return "evt_16"
		"station_sit":
			if new_count >= 2 and not bool(StoryState.get_flag("evt_23", false)):
				StoryState.set_flag("evt_23", true)
				return "evt_23"
		"city_walk":
			if new_count >= 2 and not bool(StoryState.get_flag("evt_25", false)):
				StoryState.set_flag("evt_25", true)
				return "evt_25"
		"resume_apply", "resume_after":
			var resume_total: int = int(StoryState.get_flag("free_count_resume_apply", 0)) \
				+ int(StoryState.get_flag("free_count_resume_after", 0))
			if resume_total >= 3 and not bool(StoryState.get_flag("evt_26", false)):
				StoryState.set_flag("evt_26", true)
				return "evt_26"
		"room_sit", "room_sit_after":
			var room_total: int = int(StoryState.get_flag("free_count_room_sit", 0)) \
				+ int(StoryState.get_flag("free_count_room_sit_after", 0))
			if room_total >= 2 and RoundSystem.current_round >= 29 \
					and not bool(StoryState.get_flag("evt_30", false)):
				StoryState.set_flag("evt_30", true)
				return "evt_30"
	return ""


## 打工计数型事件（evt_20 第 2 次、evt_21 第 3 次）。
func _job_storylet_for(job_count: int) -> String:
	if job_count >= 2 and not bool(StoryState.get_flag("evt_20", false)):
		StoryState.set_flag("evt_20", true)
		return "evt_20"
	if job_count >= 3 and not bool(StoryState.get_flag("evt_21", false)):
		StoryState.set_flag("evt_21", true)
		return "evt_21"
	return ""


## 到达型事件待播槽刷新：按当前地区/回合/时期/计数重算（窗口优先于
## 常驻型）。回合开始（_ready/_begin_free_round）与旅行到达时调用。
func _refresh_arrival_pending() -> void:
	_arrival_pending = ""
	_arrival_region = RoundSystem.region
	var r: int = RoundSystem.current_round
	var p: int = RoundSystem.period
	if RoundSystem.region == "laojie" and p == 1 and (r == 10 or r == 11) \
			and not bool(StoryState.get_flag("evt_11", false)):
		_arrival_pending = "evt_11"
	elif RoundSystem.region == "laojie" and p == 2 and (r == 19 or r == 20) \
			and not bool(StoryState.get_flag("evt_22", false)):
		_arrival_pending = "evt_22"
	elif RoundSystem.region == "laojie" and p == 1 \
			and int(StoryState.get_flag("free_count_help_stall", 0)) >= 1 \
			and not bool(StoryState.get_flag("evt_01", false)):
		_arrival_pending = "evt_01"
	elif RoundSystem.region == "school" and r == 7 \
			and not bool(StoryState.get_flag("evt_10", false)):
		_arrival_pending = "evt_10"
	elif RoundSystem.region == "laojia" and p == 3 and r >= 26 \
			and not bool(StoryState.get_flag("evt_27", false)):
		_arrival_pending = "evt_27"
	elif RoundSystem.region == "laojia" and p == 3 and r >= 26 \
			and not bool(StoryState.get_flag("evt_28", false)):
		_arrival_pending = "evt_28"
	# E4：老周拍 3（看摊半天）——时期一回合 10–15 到老街，evt_11/
	# evt_01 等常驻到达事件先行（elif 链序在前），让位后仍可补播。
	elif RoundSystem.region == "laojie" and p == 1 and r >= 10 and r <= 15 \
			and not bool(StoryState.get_flag("evt_31", false)):
		_arrival_pending = "evt_31"
	# E4：苏阳拍 3（问问题）——时期一回合 10–15 到巷口。
	elif RoundSystem.region == "xiang" and p == 1 and r >= 10 and r <= 15 \
			and not bool(StoryState.get_flag("evt_32", false)):
		_arrival_pending = "evt_32"
	# E4：房东拍 2 到达兜底——回合开始版（_maybe_play_landlord_
	# grace）要求回合开始时身在城里；途中到达城里时走待播槽。
	elif RoundSystem.region == "city" and p == 3 and r >= 25 and r <= 28 \
			and bool(StoryState.get_flag("landlord_met", false)) \
			and not bool(StoryState.get_flag("landlord_grace", false)) \
			and int(StoryState.get_flag("rent_deduct_count", 0)) >= 2:
		_arrival_pending = "landlord_grace"
	if _arrival_pending == "":
		_arrival_region = ""


## 取走待播事件：手机型优先；到达型须地区未变且行动在作用域内。
## 取走即置 evt 旗标（一次性）；不合条件返回 "" 且保留待播槽。
func _take_pending_storylet(action: Dictionary) -> String:
	if _phone_evt_pending:
		_phone_evt_pending = false
		StoryState.set_flag("evt_29", true)
		return "evt_29"
	if _arrival_pending != "" and RoundSystem.region == _arrival_region:
		var scope: Array = ARRIVAL_SCOPES.get(_arrival_pending, [])
		if String(action.get("id", "")) in scope:
			var seg: String = _arrival_pending
			_arrival_pending = ""
			_arrival_region = ""
			StoryState.set_flag(seg, true)
			# E4 门槛加料（代码选段，承 NPC deep 口径）：老周拍 3
			# 察言 ≥5 改播 deep 版（饭盒细节）；苏阳拍 3 开口 ≥3
			# 改播 deep 版（多讲一步）。旗标已按基础段名落定。
			if seg == "evt_31":
				# 好感 D 源（G5）：老周拍 3 播出 +3（基础/deep 版同结）。
				_gain_favor("zhou", 3, "favor_d_zhou_evt31")
				if StatsSystem.get_stat("察言") >= 5:
					seg = "evt_31_deep"
			elif seg == "evt_32":
				StoryState.set_flag("suyang_stage", maxi(
					int(StoryState.get_flag("suyang_stage", 0)), 2))
				# 成长接线（G4 §1.4）：I3 基础版播完 +1；I4 深版
				# （开口 ≥3）播完再 +1，两点可同局叠加、各结各账。
				_gain_growth("intellect", "gain_int_evt32")
				# 好感 D 源（G5）：苏阳拍 3 播出 +3，深版再 +2
				# （与 I3/I4 同挂点、各结各账；苏阳总供给 8 见
				# FAVOR 段头注）。
				_gain_favor("suyang", 3, "favor_d_suyang_evt32")
				if StatsSystem.get_stat("开口") >= 3:
					seg = "evt_32_deep"
					_gain_growth("intellect", "gain_int_evt32_deep")
					_gain_favor("suyang", 2, "favor_d_suyang_evt32_deep")
			return seg
	return ""


# --- 地图 ---

## 打开地图面板。preview = 回合开始的 0 体力速览（标题带「速览」与本回合提示）。
## 对话进行中拒绝打开（QA1 修复）：HUD 按钮在对话中仍可点，原先能
## 在事件演出中途开图旅行、把人瞬移到别的地区（触发事件半路换景）。
func open_map(preview: bool) -> void:
	if dialogue_active:
		return
	map_title.text = "地图 · %s" % String(RoundSystem.PERIOD_NAMES.get(RoundSystem.period, "")) + ("　— 回合速览" if preview else "")
	map_hint.text = RoundSystem.round_hint(RoundSystem.current_round)
	# 主线目标同步进速览文案区首行（FIX8，与 HUD 目标行同源）。
	if preview:
		map_hint.text = "眼下：%s\n" % guide_objective() + map_hint.text
	_guide_tip("map")
	# O2 指向（P5）：被三章链半途挡住的回合，预告提示同步给一句话指向。
	if _ch3_pointer_due_now():
		map_hint.text += "\n" + CH3_POINTER_LINE
	# 零花钱呈现行（N1）：本回合发过零花钱时随速览带出（只在速览
	# 出现一次，带出即清；手动开图不重播）。
	if preview and _allowance_note != "":
		map_hint.text += "\n" + _allowance_note
		_allowance_note = ""
	# 药店到达提示（N2）：首次到达县城后随下一次开图带出一次
	# （带出即清；与零花钱行不同，手动开图也可带出——玩家是奔着
	# 找路开的图，提示行正是给这种时刻的）。
	if _pharmacy_note != "":
		map_hint.text += "\n" + _pharmacy_note
		_pharmacy_note = ""
	_rebuild_map()
	map_panel.visible = true
	_update_input_lock()
	# 桌面键盘路径（MAP2）：开图即把焦点交给画布，方向键/Tab 可
	# 直接移焦、回车出发（触屏点按不受影响）。
	map_canvas.grab_focus()


func close_map() -> void:
	map_panel.visible = false
	_update_input_lock()


## 图形地图的节点布局（归一化中心坐标 = 底图地标中心，FIX4f 按
## 入库底图实物回填定版，设计 §4.2 第 3 条改坐标表迁就图）：
## 时期一/二县域图——学校在西北、老街沿主路在西、巷口牌坊居中、
## 县城隔河在东北；时期三双城图——城里在左、老家在右，公路一线
## 拉开 60 体力的距离感。
const MAP_LAYOUT: Dictionary = {
	1: {"laojie": Vector2(0.161, 0.540), "xiang": Vector2(0.528, 0.532),
		"school": Vector2(0.163, 0.162), "county": Vector2(0.840, 0.250)},
	2: {"laojie": Vector2(0.161, 0.540), "xiang": Vector2(0.528, 0.532),
		"school": Vector2(0.163, 0.162), "county": Vector2(0.840, 0.250)},
	3: {"city": Vector2(0.190, 0.250), "laojia": Vector2(0.780, 0.325)},
}


## 地图数据重建（MAP2 起列表退役）：只喂图形画布 + 下方文本面板
## （当前体力行 + 拒绝提示行复位）。节点四态与连线由
## _rebuild_map_canvas 用同一批 RoundSystem 查询生成。
func _rebuild_map() -> void:
	map_stamina.text = "当前体力 %d" % RoundSystem.stamina
	map_note.text = ""
	map_note.visible = false
	_rebuild_map_canvas(RoundSystem.regions_for_period())


## 图形地图数据（P5，MAP2 修订）：节点四态与连线距离用同一批
## RoundSystem 查询生成（列表退役后画布即唯一呈现）；点击节点走
## _on_map_button 同一路径（region_pressed 信号已在 _ready 接线）。
func _rebuild_map_canvas(regions: Dictionary) -> void:
	var layout: Dictionary = MAP_LAYOUT.get(RoundSystem.period, {})
	var nodes: Array = []
	var node_states: Dictionary = {}
	for region_id: String in regions.keys():
		var def: Dictionary = RoundSystem.region_def(region_id)
		var state: String = "normal"
		var sub: String = ""
		var pad: int = 0
		var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
		if region_id == RoundSystem.region:
			state = "current"
			sub = "你在这里"
		elif RoundSystem.region_locked(region_id):
			state = "locked"
			sub = String(def.get("lock_note", "未开放"))
		elif cost < 0 or not RoundSystem.can_afford(cost):
			state = "unaffordable"
			sub = "体力不足"
		else:
			# 垫付可达（FIX4f）：state 仍 normal（图/表等价与 activate
			# 行为零修订），pad 字段供绘制层走暗红点划线 + 标牌加行。
			# 名牌小字口径（FIX8）：费用不在名牌重复——可达费用看连线
			# 标牌；名牌只留状态语（垫付警告是决策信息，
			# 保留在名牌与标牌两处）。
			pad = RoundSystem.pad_for(cost)
			sub = "健康垫付 −%d 可走" % pad if pad > 0 else ""
		node_states[region_id] = {"state": state, "pad": pad}
		nodes.append({
			"id": region_id,
			"name": String(def.get("name", region_id)),
			"pos": layout.get(region_id, Vector2(0.5, 0.5)),
			"state": state,
			"sub": sub,
			"pad": pad,
		})
	var edges: Array = []
	var ids: Array = regions.keys()
	for i: int in ids.size():
		for j: int in range(i + 1, ids.size()):
			var a_id := String(ids[i])
			var b_id := String(ids[j])
			var pair_cost: int = RoundSystem.move_cost(a_id, b_id)
			if pair_cost < 0:
				continue
			# 路线呈现态：与当前位置相邻的边按目标节点态派生（既有
			# 查询 + pad_for，不新增判定，设计 §4.4）；其余为参考线。
			var estate := "plain"
			var epad := 0
			var to_id := ""
			if a_id == RoundSystem.region or b_id == RoundSystem.region:
				to_id = b_id if a_id == RoundSystem.region else a_id
				var tinfo: Dictionary = node_states.get(to_id, {})
				var tstate := String(tinfo.get("state", ""))
				epad = int(tinfo.get("pad", 0))
				if tstate == "normal":
					estate = "padded" if epad > 0 else "normal"
				elif tstate == "unaffordable":
					estate = "unaffordable"
				elif tstate == "locked":
					estate = "locked"
			edges.append({
				"a": layout.get(a_id, Vector2(0.5, 0.5)),
				"b": layout.get(b_id, Vector2(0.5, 0.5)),
				"a_id": a_id,
				"b_id": b_id,
				"cost": pair_cost,
				"state": estate,
				"pad": epad,
				"to": to_id,
			})
	map_canvas.set_map(nodes, edges)


## 前往地区（地图按钮与测试共用）：扣费与校验在 RoundSystem；成功后换景。
## 对话进行中拒绝旅行（QA1，同 open_map 的守卫口径）。
func travel_to(region_id: String) -> bool:
	if dialogue_active:
		return false
	if RoundSystem.travel_to(region_id) < 0:
		return false
	if region_id == "laojia":
		_laojia_touched = true
		# 成长接线（G4 §1.5）：M7「一个人回乡」——时期三首次回乡
		# 到达（移动完成）时心智 +1，旗标幂等、后续往返不重复结。
		if RoundSystem.period == 3:
			_gain_growth("mind", "gain_mind_home")
	place_override = ""
	close_map()
	_apply_region_visuals(true)
	_refresh_hud()
	_refresh_arrival_pending()
	# 药店教学提示（N2，养成设计稿 §1.2）：首次到达县城补一行点名
	# （取代回合 2 旧提示里对老街药店的指路）；旗标落盘防重，呈现
	# 行随下一次开图带出（open_map）。时期三县城不可达、天然不触发。
	if region_id == "county" and RoundSystem.period <= 2 \
			and not bool(StoryState.get_flag("pharmacy_hint_seen", false)):
		StoryState.set_flag("pharmacy_hint_seen", true)
		_pharmacy_note = "县城医院门口有家药店，柜台上的药，街坊都在那儿拿。"
	# 学校铃（P8）：时期一进学校地区时一声（节拍点，设计第五节）。
	if region_id == "school" and RoundSystem.period == 1:
		AudioDirector.play_sfx("school_bell")
	# 回合 21 进老街：老周关摊在进街时自动播（到达触发，方案触发表）。
	if region_id == "laojie" and _ch5_zhou_pending():
		dialogue_kind = "ch5_zhou"
		_play(ch5_dialogue, "ch5_zhou")
	return true


func _on_map_button(region_id: String) -> void:
	if not travel_to(region_id):
		_rebuild_map()


## 点到不可出发节点（MAP2）：不出发，只在地图下方文本面板给
## 一句原因（当前点/锁定原文/体力差额），文案口径与旧列表行一致。
func _on_map_denied(region_id: String) -> void:
	var def: Dictionary = RoundSystem.region_def(region_id)
	var rname := String(def.get("name", region_id))
	if region_id == RoundSystem.region:
		_show_map_note("你在这里。")
	elif RoundSystem.region_locked(region_id):
		_show_map_note("%s · %s（去不了）" % [rname, String(def.get("lock_note", "未开放"))])
	else:
		var cost: int = RoundSystem.move_cost(RoundSystem.region, region_id)
		if cost < 0:
			_show_map_note("这回合去不了%s。" % rname)
		else:
			_show_map_note("体力不够——去%s要 %d 体力，现在只有 %d。" % [rname, cost, RoundSystem.stamina])


func _show_map_note(text: String) -> void:
	map_note.text = text
	map_note.visible = true


# --- 地区呈现 ---

func _place_mode() -> String:
	if place_override != "":
		return place_override
	return String(RoundSystem.region_def(RoundSystem.region).get("mode", "street"))


func _street_visible() -> bool:
	return _place_mode() == "street"


## 音效同步（P8）：呈现模式 + 地区 + 时期 → AudioDirector 映射表键；
## BGM 走 MUS1c 轨道解析（bgm_track_for：地点/时期/地区 → 主题变体）。
## 同值请求在导演内 no-op，本函数随每次呈现刷新调用无副作用。
## 老家（时期三 street 呈现）即老街本身，走 street/3 抽层。
func _sync_audio() -> void:
	AudioDirector.set_bgm_for_scene(_audio_place_key(), RoundSystem.period, RoundSystem.region)
	AudioDirector.set_ambience(_audio_place_key(), RoundSystem.period)


func _audio_place_key() -> String:
	match _place_mode():
		"street":
			return "alley" if RoundSystem.region == "xiang" else "street"
		"hospital":
			return "hospital"
		"station":
			return "station"
		"room":
			return "room"
		"homein":
			# 家里走室内口径（设计 §3.1：音频映射走既有室内口径不新造）。
			return "room"
		"city":
			# 城里街景（FIX4e）：与简景时代同键，音频映射零改。
			return "city"
		_: # simple 简景：按地区分键（城里场景化后简景已无地区使用，
			# 保留兜底不删，防其他入口引用——FIX4 设计 §3.0 口径）
			match RoundSystem.region:
				"school":
					return "school"
				"city":
					return "city"
				_:
					return "county"


## 可步行呈现（街景/医院/车站/老屋/家里）：玩家可见、可走到互动点前开行动菜单。
func _place_visible() -> bool:
	return _place_mode() in ["street", "hospital", "station", "room", "homein", "school", "county", "city"]


## 一组呈现节点的显隐与互动监测切换（子场所进出与地区切换共用）。
func _toggle_place_nodes(node_names: Array, on: bool) -> void:
	for node_name: String in node_names:
		var node: Node = get_node_or_null(node_name)
		if node == null:
			continue
		if node is CanvasItem:
			(node as CanvasItem).visible = on
		if node is Label:
			# 地区口径的基础显隐记在 meta 上：浮层互斥（_sync_overlay_
			# visibility）在其之上叠加隐藏，关浮层后按此恢复。
			node.set_meta("plate_base_visible", on)
		if node is Area2D:
			(node as Area2D).set_deferred("monitoring", on)


## 药店点位显隐与落位（N2 迁址，养成设计稿 §1.2）：药店不进地区
## 节点名单，自管双口径——① 县城呈现（时期 ≤2）：临街铺面在医
## 院大门点位右侧，时期一医院大门点位本身隐藏（医院未开）期间
## 照常营业（设计稿明示「点位独立显示」）；② 时期一医院呈现
## （回合 12–15，地区表县城呈现为医院）：并入医院点位表、落大
## 门外左端。时期二进医院子场所（place_override）与时期三一律
## 关闭。显隐/标签 meta 口径与 _toggle_place_nodes 逐字同。
func _sync_pharmacy_spot() -> void:
	var spot_node := get_node_or_null("CountyPharmacySpot") as Area2D
	var label := get_node_or_null("CountyPharmacyLabel") as Label
	if spot_node == null or label == null:
		return
	var place_mode: String = _place_mode()
	var on: bool = (place_mode == "county" and RoundSystem.period <= 2) \
		or (place_mode == "hospital" and place_override == "" \
			and RoundSystem.region == "county" and RoundSystem.period == 1)
	var pos: Vector2 = PHARMACY_POS_HOSPITAL if place_mode == "hospital" \
		else PHARMACY_POS_COUNTY
	spot_node.position = pos
	label.offset_left = pos.x + PHARMACY_LABEL_OFF_MIN.x
	label.offset_top = pos.y + PHARMACY_LABEL_OFF_MIN.y
	label.offset_right = pos.x + PHARMACY_LABEL_OFF_MAX.x
	label.offset_bottom = pos.y + PHARMACY_LABEL_OFF_MAX.y
	label.set_meta("plate_base_visible", on)
	label.visible = on
	spot_node.set_deferred("monitoring", on)


## 面板互斥呈现（FIX4a，设计 §1.3.4）：地图（含回合速览）/记事本/
## 手机打开时，简景面板与街景热点标签一并隐藏——不是半透叠放
## （用户 2026-12-02 截图实证：速览叠在学校简景上两边都看不清）。
## 每帧由 _process 调用，赋值幂等；标签恢复按 plate_base_visible
## 的地区口径，不动 _toggle_place_nodes 的判定。只改呈现，不动
## 输入守卫（速览开着点地面不走的 D2 口径在 player/导演侧，未动）。
## FIX6f U2 扩展：标签隐藏口径扩至全部模态——行动菜单/商店面板/
## 小结/另一边/结局/过场卡打开时同样藏标签（治 U1：攀谈题头三层
## 与本点位标签同屏叠压；菜单题头本身即点位名，无信息损失）。
## 简景隐藏口径不变（any_card 与 label_overlay 同值）。
func _sync_overlay_visibility() -> void:
	if not intro_done:
		return
	var phone_open: bool = phone_layer != null and bool(phone_layer.get("panel_open"))
	var label_overlay: bool = map_panel.visible or notebook_panel.visible or phone_open \
		or action_panel.visible or store_panel.visible \
		or summary_card.visible or other_side_card.visible or ending_card.visible \
		or transition_card.visible
	var any_card: bool = label_overlay
	simple_view.visible = not _place_visible() and not any_card
	for spot_id: String in _hotspot_labels.keys():
		var lbl: Label = _hotspot_labels[spot_id]
		lbl.visible = bool(lbl.get_meta("plate_base_visible", true)) and not label_overlay


## 触发描边（FIX4a，设计 §1.3.2）：当前回合有事件关联的热点，其
## 标签底板描边换搪瓷蓝亮色——全作唯一的动态强调，不做闪烁。
## 关联口径：序幕模式下当前节拍的目标点；自由模式下菜单里有
## 可用事件行动（kind = event / *_event）的点。事件了结即恢复。
func _refresh_hotspot_highlight() -> void:
	for spot_id: String in _hotspot_labels.keys():
		var on: bool = false
		if mode == Mode.PROLOGUE:
			on = _beat_title_for(spot_id) != ""
		elif _spot_matches_region(spot_id):
			# 高亮只亮当前地区可达的目标（FIX12）：跨区点位的事件行
			# 动再可用也不描边——旧口径把点不动的巷口小黑板圈成蓝
			# 框任务目标，与主线目标行双重误导（诊断实证）。跨区目
			# 标由目标行文案指路、点按本身已可直接衔接出行。
			for action: Dictionary in FREE_ACTIONS.get(spot_id, []):
				var kind: String = String(action.get("kind", ""))
				if (kind == "event" or kind.ends_with("_event")) and _action_available(action):
					on = true
					break
		if not _highlight_state.has(spot_id) or bool(_highlight_state[spot_id]) != on:
			_highlight_state[spot_id] = on
			GameUI.style_hotspot_label(_hotspot_labels[spot_id], on)


## 伴侣选图（E8）：PartnerSprite 按 ending_partner 选独立形象——
## A 何静（抱教案）/ B 方宁（短发）/ C 许安沿用场景默认图
## （tscn 里的 partner_idle）。随呈现刷新幂等调用，判定零改。
func _sync_partner_texture() -> void:
	var spr: Sprite2D = get_node("PartnerSprite") as Sprite2D
	if _partner_tex_c == null:
		_partner_tex_c = spr.texture
	match String(StoryState.get_flag("ending_partner", "")):
		"A":
			spr.texture = PARTNER_TEX_A
		"B":
			spr.texture = PARTNER_TEX_B
		_:
			spr.texture = _partner_tex_c


func _apply_region_visuals(teleport: bool) -> void:
	var place_mode: String = _place_mode()
	var street: bool = place_mode == "street"
	var hospital: bool = place_mode == "hospital"
	var station: bool = place_mode == "station"
	var room: bool = place_mode == "room"
	var homein: bool = place_mode == "homein"
	var school: bool = place_mode == "school"
	var county: bool = place_mode == "county"
	var city: bool = place_mode == "city"
	var walkable: bool = street or hospital or station or room or homein or school or county or city
	_toggle_place_nodes(STREET_NODE_NAMES, street)
	_toggle_place_nodes(HOSPITAL_NODE_NAMES, hospital)
	_toggle_place_nodes(STATION_NODE_NAMES, station)
	_toggle_place_nodes(ROOM_NODE_NAMES, room)
	_toggle_place_nodes(HOMEIN_NODE_NAMES, homein)
	_toggle_place_nodes(SCHOOL_NODE_NAMES, school)
	_toggle_place_nodes(COUNTY_NODE_NAMES, county)
	_toggle_place_nodes(CITY_NODE_NAMES, city)
	_sync_pharmacy_spot()
	# 时期三街景冷调（FIX4e 顺带项，FIX4g 观察项）：枢纽时期三的
	# 街景（老家）与 act6 章节街景同口径补冷调 modulate
	# (0.94, 0.95, 1.0)——此前枢纽沿用时期一暖纹理无调色，两处
	# 口径不一；其余时期/模式恒白（赋值幂等，随呈现刷新调用）。
	(get_node("BgSprite") as CanvasItem).modulate = \
		Color(0.94, 0.95, 1.0) if (street and RoundSystem.period == 3) else Color.WHITE
	# 环境 NPC（P3）：密度随呈现模式与时期走；简景/老屋无氛围 NPC。
	# 纯氛围层——不读旗标、不产数值（约束 A 同源），细节见 ambient_npcs.gd。
	ambient.set_hub_context(place_mode, RoundSystem.period)
	# 车站青梅/老屋伴侣两张立绘不走通用切换，由剧情呈现单独管理。
	(get_node("StationQingmeiSprite") as CanvasItem).visible = station and _station_qingmei_visible
	(get_node("PartnerSprite") as CanvasItem).visible = room \
		and String(StoryState.get_flag("ending_partner", "")) != ""
	_sync_partner_texture()
	(get_node("Ground") as StaticBody2D).visible = walkable
	# 学校接地（FIX7）：school_bg 画内坪面带在 480–500，比全局地面线
	# 450 低约 30px（网格量测实证，见 fix7-progress），全员锚 450 会悬
	# 于坪面后沿之上。学校地区把地板整体下移 38px（顶 450→488，与
	# 秦/蒋锚点、氛围 school_p1 线同口径）；其余地区恒 470（顶 450）。
	# 赋值幂等，随呈现刷新调用，非学校地区自动复位。
	(get_node("Ground") as StaticBody2D).position.y = 470.0 + (38.0 if school else 0.0)
	player.visible = walkable
	# 时期形象（P2）：主角贴图随时时期走——时期一高中/时期二大学/时期三毕业后。
	player.set_era(RoundSystem.period)
	# 医院/车站/老屋/家里是透视整图：玩家启用深度缩放带（P1b 口径），街景关闭。
	player.depth_band_enabled = hospital or station or room or homein
	if walkable:
		_refresh_story_visuals()
	# 简景显隐走互斥口径（FIX4a）：地区是简景且无浮层/卡片打开时才显。
	_sync_overlay_visibility()
	if walkable:
		if teleport:
			var def: Dictionary = RoundSystem.region_def(RoundSystem.region)
			var landing_x: float = float(def.get("landing_x", 200.0))
			if hospital:
				landing_x = 180.0
			elif station:
				landing_x = 200.0
			elif room:
				landing_x = 300.0
			elif homein:
				landing_x = 210.0
			# 学校落点随地板同移（FIX7）：静止原点 462，落点 458 与
			# 其余地区「落点 = 静止原点 −4」同口径。
			player.position = Vector2(landing_x, 420.0 + (38.0 if school else 0.0))
	else:
		var def: Dictionary = RoundSystem.region_def(RoundSystem.region)
		simple_title.text = String(def.get("name", ""))
		simple_flavor.text = String(def.get("flavor", ""))
		for child in simple_actions.get_children():
			child.queue_free()
		for action: Dictionary in FREE_ACTIONS.get(RoundSystem.region, []):
			if _action_available(action):
				# 「回出租屋休息（结束本回合）」误点代价不对称（低-4）：
				# 在它之前留一道间隔，与上一行拉开距离。
				if String(action.get("kind", "")) == "rest":
					var spacer := Control.new()
					spacer.name = "RestSpacer"
					spacer.custom_minimum_size = Vector2(0, 14)
					spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
					simple_actions.add_child(spacer)
				simple_actions.add_child(_make_action_button(action))
	_update_input_lock()
	_sync_audio()


## 剧情形象显隐（R3/R4）：随回合/旗标推进调整街景与医院里的人与板面。
## 街景：兄弟与摩托只在三章链期间出现；黑板内容回合 8 起由拼音换算术；
## 母亲回合 12 起住院、不再站在摊后，时期三不在街上（留白口径）；
## 老周时期二关摊后离场、时期三回到摊边；青梅时期二回合 22 起已走、
## 时期三不在；黑板留字只在时期二看过后显示（时期三板面已空）。
## 医院：兄弟在押金交齐后、走廊段播完前出现在长椅旁；母亲医院期版自
## 时期一回合 12 起（时期二续在、时期三不在）；兄弟轮椅病房版只在时期三。
func _refresh_story_visuals() -> void:
	if not is_node_ready():
		return
	var place_mode: String = _place_mode()
	if place_mode == "street":
		var brother_node: CanvasItem = get_node_or_null("BrotherSprite")
		if brother_node != null:
			brother_node.visible = _ch3_chain_active()
		var moto_node: CanvasItem = get_node_or_null("MotorcycleSprite")
		if moto_node != null:
			moto_node.visible = _ch3_chain_active()
		var mother_node: CanvasItem = get_node_or_null("MotherSprite")
		if mother_node != null:
			mother_node.visible = not ((RoundSystem.period == 1 and RoundSystem.current_round >= 12) \
				or RoundSystem.period == 3)
		var laozhou_node: CanvasItem = get_node_or_null("LaozhouSprite")
		if laozhou_node != null:
			laozhou_node.visible = not (RoundSystem.period == 2 \
				and bool(StoryState.get_flag("ch5_zhou_closed", false)))
		var qingmei_node: CanvasItem = get_node_or_null("QingmeiSprite")
		if qingmei_node != null:
			qingmei_node.visible = RoundSystem.period == 1 \
				or (RoundSystem.period == 2 and RoundSystem.current_round <= 21)
		blackboard_text.visible = RoundSystem.period == 1 \
			and bool(StoryState.get_flag("ch2_teach_done", false)) \
			and RoundSystem.current_round < 8
		blackboard_math_text.visible = RoundSystem.period == 1 and RoundSystem.current_round >= 8
		blackboard_last_text.visible = RoundSystem.period == 2 \
			and bool(StoryState.get_flag("ch5_board_seen", false))
		# 时期三巷口标签切新黑板远景版（E4 §3.4，与菜单题头同口径）。
		var alley_label: Label = get_node_or_null("AlleyLabel")
		if alley_label != null:
			alley_label.text = ALLEY_TITLE_P3 if RoundSystem.period == 3 \
				else String(SPOT_TITLES.get("alley", "巷口 · 小黑板"))
		# 县医院招牌点位（FIX12）：时期一/二其归属的老家地区不是地
		# 图目的地，这块标签是点不动的远景牌（诊断实证死胡同之
		# 一，弱提示说的目的地在地图上根本不存在）——按县城医院
		# 大门点先例（本函数县城分支），时期一/二隐藏点位与标签，
		# 时期三随老家地区恢复常显。显隐口径与 _toggle_place_nodes
		# 逐字同（monitoring + plate_base_visible meta）。
		var gate_spot: Area2D = get_node_or_null("HospitalSpot")
		if gate_spot != null:
			var gate_on: bool = RoundSystem.period == 3
			gate_spot.set_deferred("monitoring", gate_on)
			var gate_label: Label = get_node_or_null("HospitalGateLabel")
			if gate_label != null:
				gate_label.set_meta("plate_base_visible", gate_on)
	elif place_mode == "hospital":
		var hosp_brother: CanvasItem = get_node_or_null("HospitalBrotherSprite")
		if hosp_brother != null:
			hosp_brother.visible = _ch4_chain_active() \
				and bool(StoryState.get_flag("ch4_deposit_paid", false)) and not _ch4_brother_done()
		# 时期形象（P2）：母亲医院期版——时期一回合 12 入院起、时期二住院/
		# 复查期在病房区；时期三母亲已不在（留白口径），不出现。
		var hosp_mother: CanvasItem = get_node_or_null("HospitalMotherSprite")
		if hosp_mother != null:
			hosp_mother.visible = (RoundSystem.period == 1 and RoundSystem.current_round >= 12) \
				or RoundSystem.period == 2
		# 时期形象（P2）：兄弟病房版（轮椅）——只在时期三探视的医院里。
		var ward_brother: CanvasItem = get_node_or_null("BrotherWardSprite")
		if ward_brother != null:
			ward_brother.visible = RoundSystem.period == 3
	elif place_mode == "station":
		(get_node("StationQingmeiSprite") as CanvasItem).visible = _station_qingmei_visible
	elif place_mode == "room":
		(get_node("PartnerSprite") as CanvasItem).visible = \
			String(StoryState.get_flag("ending_partner", "")) != ""
		_sync_partner_texture()
	elif place_mode == "county":
		# 县城医院大门点位（FIX4d，设计 §3.3）：时期一医院未入剧情
		# （回合 12 起地区整体转医院呈现，本点不在场）；时期二出现，
		# enter_hospital 与老家 hospitalgate 同一入口机制合流——
		# 无双入口双状态。打工店/车站/街面点位两时期常显（时期一
		# 打工店与车站菜单为空 = 关着的店面/只是路过看看，风味文案口径）。
		var hosp_spot: Area2D = get_node_or_null("CountyHospitalSpot")
		if hosp_spot != null:
			var hosp_on: bool = RoundSystem.period == 2
			hosp_spot.set_deferred("monitoring", hosp_on)
			var hosp_label: Label = get_node_or_null("CountyHospitalLabel")
			if hosp_label != null:
				hosp_label.set_meta("plate_base_visible", hosp_on)
				hosp_label.visible = hosp_on
	_refresh_npc_visuals()
	_refresh_pet_visuals()


## 宠物在场呈现（N3，养成设计稿 §1.3/§3.5）：纯呈现层，不挂点
## 位/行动判定——时期一在家里（猫在饭桌下、狗在门口），时期三
## 在老屋（院子里晒太阳）；时期二宠物在家、由家点位菜单文本
## 承接，街景不立绘。两枚精灵共用节点、按呈现模式换落位（同
## 药店点位双落位先例）。
const PET_POS_HOMEIN: Dictionary = {"cat": Vector2(700, 436), "dog": Vector2(185, 433)}
const PET_POS_ROOM: Dictionary = {"cat": Vector2(560, 436), "dog": Vector2(560, 433)}

func _refresh_pet_visuals() -> void:
	var place_mode: String = _place_mode()
	var at_home: bool = place_mode == "homein" or place_mode == "room"
	var table: Dictionary = PET_POS_ROOM if place_mode == "room" else PET_POS_HOMEIN
	var cat_node: CanvasItem = get_node_or_null("PetCatSprite")
	if cat_node != null:
		cat_node.visible = at_home and RoundSystem.pet == "cat"
		if cat_node.visible:
			(cat_node as Node2D).position = table["cat"]
	var dog_node: CanvasItem = get_node_or_null("PetDogSprite")
	if dog_node != null:
		dog_node.visible = at_home and RoundSystem.pet == "dog"
		if dog_node.visible:
			(dog_node as Node2D).position = table["dog"]


## 场景专属 NPC 出场口径（FIX4k）：时期（+医院两名在时期一须住院
## 期回合 12 起）——行动可用性与三件套显隐共用这一处判定。
func _npc_talk_available(npc_id: String) -> bool:
	match npc_id:
		"tofu", "wu", "zheng":
			return RoundSystem.period <= 2
		"qin", "jiang":
			return RoundSystem.period == 1
		"feng", "zhu":
			return RoundSystem.period == 2
		"guo":
			return RoundSystem.period >= 2 \
				or (RoundSystem.period == 1 and RoundSystem.current_round >= 12)
		"ma":
			return RoundSystem.period == 2 \
				or (RoundSystem.period == 1 and RoundSystem.current_round >= 12)
		"yang", "shen":
			return RoundSystem.period == 3
	return false


## 场景专属 NPC 选段（FIX4k）：本时期首谈=初见（后时期为久别版）→
## 门槛达标且未播过=deep「问得深」（全程一次）→ 本时期第二谈=再访
## → 熟络池轮换。计数旗标 npc_<id>（总）/npc_<id>_p<时期> 在此落定。
func _npc_pick_segment(action: Dictionary) -> String:
	var npc_id: String = String(action.get("npc", ""))
	var def: Dictionary = NPC_DEFS.get(npc_id, {})
	var pools: Dictionary = def.get("pools", {})
	var pool: Array = pools.get(RoundSystem.period, [])
	if pool.is_empty():
		return ""
	var total_key: String = "npc_" + npc_id
	var period_key: String = "npc_%s_p%d" % [npc_id, RoundSystem.period]
	var total: int = int(StoryState.get_flag(total_key, 0))
	var pcount: int = int(StoryState.get_flag(period_key, 0))
	var seg: String = ""
	var is_deep: bool = false
	# 好感解锁段（G5 §8.4）：心事/收束在达标后的下一次攀谈换播，
	# 优先于深聊与轮换槽；首次见面（total == 0）永不换播（关系
	# 还没攒起来）。资格按本次谈话开始时的好感快照判定，本次的
	# A/E 增量从下一次起生效——顺序不许跳级（§8.3 同构口径）。
	var favor_now: int = RoundSystem.favor_of(npc_id)
	var heart_done: bool = bool(StoryState.get_flag("favor_heart_" + npc_id, false))
	if total > 0 and favor_now >= RoundSystem.FAVOR_LEVEL_MIN[4] and heart_done \
			and not bool(StoryState.get_flag("favor_finale_" + npc_id, false)):
		# L4 收束段（双条件锁，养成稿 §3.4 修订）：favor ≥17 且
		# 心事旗标已置，缺一不可；播完只置呈现旗标、不给分。
		StoryState.set_flag("favor_finale_" + npc_id, true)
		seg = "npc_%s_finale" % npc_id
	elif total > 0 and favor_now >= RoundSystem.FAVOR_LEVEL_MIN[3] and not heart_done:
		# L3 心事段：播完结交心 +3（favor_heart_<id> 兼作幂等把守）。
		seg = "npc_%s_heart" % npc_id
	elif pcount == 0:
		seg = String(pool[0])
	elif not bool(StoryState.get_flag("npc_%s_deep" % npc_id, false)) \
			and StatsSystem.get_stat(String(def.get("gate_stat", ""))) >= NPC_GATE_MIN:
		# L2 深聊变体（§8.4）：深聊首次达成时好感已 ≥7 → 换播变体
		# 版（同一件事，她多说半句）；B 源与 npc_deep 旗标照旧结
		# 算，变体不重复给分。favor <7 播原版，基线段序零影响。
		seg = "npc_%s_deep2" % npc_id if favor_now >= RoundSystem.FAVOR_LEVEL_MIN[2] \
			else "npc_%s_deep" % npc_id
		StoryState.set_flag("npc_%s_deep" % npc_id, true)
		is_deep = true
	elif pcount == 1 and favor_now >= RoundSystem.FAVOR_LEVEL_MIN[1] \
			and not bool(StoryState.get_flag("favor_greet_" + npc_id, false)):
		# L1 招呼变体（§8.4）：只占再访槽——她先打招呼（「来了？」
		# 式一句，是「她记得他」，与 C-3a 的魅力开场分属两套）。
		StoryState.set_flag("favor_greet_" + npc_id, true)
		seg = "npc_%s_greet" % npc_id
	elif pcount == 1 or pool.size() <= 2:
		seg = String(pool[1])
	else:
		seg = String(pool[2 + (pcount - 2) % (pool.size() - 2)])
	# 门槛 C-3a（G4，成长设计稿 §2）：魅力 ≥3 时，每名 NPC 的总首谈
	# 改播「对方先开口」变体开场（她先认出他）——只换开场一段，不叠
	# 深聊：深聊门（察言/开口 ≥3）与深聊内容、攀谈费用一字不动；
	# 变体把守 npc_<id>_charm_open，全程每人一次。
	if total == 0 and StatsSystem.get_stat("charm") >= 3 \
			and not bool(StoryState.get_flag("npc_%s_charm_open" % npc_id, false)):
		StoryState.set_flag("npc_%s_charm_open" % npc_id, true)
		seg = "npc_%s_charm_open" % npc_id
	StoryState.set_flag(total_key, total + 1)
	StoryState.set_flag(period_key, pcount + 1)
	# 成长接线（G4 §1）：深聊结算三账各结各的——魅力深聊盖 C3（每
	# 时期至多 +1）、智力 I5（蒋文娟）/ I7（沈建平）；郑秀英 I6 走
	# 时期二攀谈计数（本时期第 2 谈起结算一次）。全部旗标幂等。
	if is_deep:
		_gain_growth("charm", "gain_charm_chat_p%d" % RoundSystem.period)
		if npc_id == "jiang":
			_gain_growth("intellect", "gain_int_jiang")
		elif npc_id == "shen":
			_gain_growth("intellect", "gain_int_shen")
	if npc_id == "zheng" and RoundSystem.period == 2 and pcount + 1 >= 2:
		_gain_growth("intellect", "gain_int_news")
	# 好感来源结算（G5 §8.3）：A 阶段推进按新总谈次 1/2/3 各 +2；
	# E 时期回访（本期首谈且此前见过）+2/期；B 深聊 +3（变体版
	# 同结）；郑秀英 C 看报口径（时期二攀谈计数达 3）+3。全部经
	# _gain_favor 旗标幂等，重复攀谈在来源耗尽后零涨幅。
	var new_total: int = total + 1
	if new_total >= 1 and new_total <= 3:
		_gain_favor(npc_id, 2, "favor_a_%s_%d" % [npc_id, new_total])
	if pcount == 0 and total > 0:
		_gain_favor(npc_id, 2, "favor_return_%s_p%d" % [npc_id, RoundSystem.period])
	if is_deep:
		_gain_favor(npc_id, 3, "favor_b_" + npc_id)
	if seg == "npc_%s_heart" % npc_id:
		_gain_favor(npc_id, 3, "favor_heart_" + npc_id)
	if npc_id == "zheng" and RoundSystem.period == 2 and pcount + 1 >= 3:
		_gain_favor("zheng", 3, "favor_mile_zheng")
	return seg


## 宠物互动选段（N3，养成设计稿 §1.3/§3.5）：喂/逗各 3 段轮换
## （计数 pet_feed_count/pet_play_count 随 StoryState 落盘）；用
## 品文本升级各换版一次——买粮后首次喂食播粮版（pet_food_seg_
## seen 把守）、猫持有小鱼干后首次逗猫播鱼干版（pet_fish_seg_
## seen 把守）；时期三换老态段（它老了、还活着；老周顺手喂只
## 活在段子文本里，不置任何旗标链）。全部段子零数值产出。
func _pet_pick_segment(pet_act: String) -> String:
	var kind: String = RoundSystem.pet
	var count_key: String = "pet_feed_count" if pet_act == "feed" else "pet_play_count"
	var count: int = int(StoryState.get_flag(count_key, 0))
	StoryState.set_flag(count_key, count + 1)
	if RoundSystem.period == 3:
		return "pet_old_%s_%s" % [pet_act, kind]
	if pet_act == "feed" and RoundSystem.pet_food_bought \
			and not bool(StoryState.get_flag("pet_food_seg_seen", false)):
		StoryState.set_flag("pet_food_seg_seen", true)
		return "pet_feed_%s_food" % kind
	if pet_act == "play" and kind == "cat" \
			and RoundSystem.item_count("pet_fish") > 0 \
			and not bool(StoryState.get_flag("pet_fish_seg_seen", false)):
		StoryState.set_flag("pet_fish_seg_seen", true)
		return "pet_play_cat_fish"
	return "pet_%s_%s_%d" % [pet_act, kind, count % 3 + 1]


## 成长三维统一结算点（G4，成长设计稿 §1）：旗标未置才入账 +1
## （一次性幂等，重演不重复）；入账走 StatsSystem.add_stat——浮字
## （stat_delta）与小结增量行（回合首快照对账）自动呈现，本函数不
## 另写呈现。返回是否真的入账（断言/调用方分流用）。
func _gain_growth(stat_id: String, flag: String) -> bool:
	if bool(StoryState.get_flag(flag, false)):
		return false
	StoryState.set_flag(flag, true)
	StatsSystem.add_stat(stat_id, 1)
	return true


## 里程碑型成长点（G4 §1.3–§1.5）：自由行动计数递增后调用，按
## free_count_* 达标结算。挂点全是 kind=text 行动（计数在 do_action
## 文本分支递增）；计数型特殊事件改播那一次计数照走、里程碑照结
## （事件与成长是两本账）。表外行动在此无分支、增量恒 0（约束 A
## 受控破例的审计面：新三维只许从本表与 NPC/事件挂点入账）。
func _growth_on_free_action(action_id: String) -> void:
	match action_id:
		"help_stall":
			# C1 支摊招呼熟客：支摊计数达 3。
			if int(StoryState.get_flag("free_count_help_stall", 0)) >= 3:
				_gain_growth("charm", "gain_charm_stall")
		"teach_help":
			# C2 巷口帮忙讲题：帮讲题计数达 2。
			if int(StoryState.get_flag("free_count_teach_help", 0)) >= 2:
				_gain_growth("charm", "gain_charm_teach")
		"school_study":
			# I1/I2 自习入了门 / 成了习惯：计数达 3 / 6。
			var study: int = int(StoryState.get_flag("free_count_school_study", 0))
			if study >= 3:
				_gain_growth("intellect", "gain_int_study1")
			if study >= 6:
				_gain_growth("intellect", "gain_int_study2")
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			# M1/M2 陪护第一晚 / 成了常事：三变体陪护计数合计达 1 / 3。
			var care: int = int(StoryState.get_flag("free_count_hospital_care_cup", 0)) \
				+ int(StoryState.get_flag("free_count_hospital_care_passbook", 0)) \
				+ int(StoryState.get_flag("free_count_hospital_care_coat", 0))
			if care >= 1:
				_gain_growth("mind", "gain_mind_care1")
			if care >= 3:
				_gain_growth("mind", "gain_mind_care3")
		"resume_apply", "resume_after":
			# M8 简历投到麻木：投简历两行动计数合计达 3。
			var resumes: int = int(StoryState.get_flag("free_count_resume_apply", 0)) \
				+ int(StoryState.get_flag("free_count_resume_after", 0))
			if resumes >= 3:
				_gain_growth("mind", "gain_mind_resume")
		"visit3", "visit3_radio":
			# I9 病房里读报：时期三探望日常首次完成（回合 27–29 窗口）。
			if RoundSystem.period == 3 \
					and RoundSystem.current_round >= 27 \
					and RoundSystem.current_round <= 29:
				_gain_growth("intellect", "gain_int_read")


## 好感来源标签（FIX11）：来源旗标前缀 → 小结拆分呈现用词；顺序
## 即拆分行的呈现序。未识别前缀返回 ""（不记明细，小结回退逐人
## 总数口径——明细只做加细、不做第二本账）。
const FAVOR_SOURCE_LABELS: Array = [
	["favor_a_", "攀谈"], ["favor_b_", "深聊"], ["favor_mile_", "搭手"],
	["favor_d_", "支线"], ["favor_return_", "回访"], ["favor_heart_", "交心"],
	["favor_gift_", "赠礼"],
]


func _favor_source_label(flag: String) -> String:
	for pair: Array in FAVOR_SOURCE_LABELS:
		if flag.begins_with(String(pair[0])):
			return String(pair[1])
	return ""


## 好感入账唯一入口（G5）：与 _gain_growth 同构——来源旗标把守
## 幂等（首次置位才入账，重复触发返回 false），实值走
## RoundSystem.add_favor（钳 [0,20]），呈现走 G1 浮字通道
## （push_float_text）+ 升档浮字。favor 不产任何其他数值，
## 本函数是全项目唯一允许写 favor 的地方（静态对账锁）。
func _gain_favor(npc_id: String, amount: int, flag: String) -> bool:
	if bool(StoryState.get_flag(flag, false)):
		return false
	StoryState.set_flag(flag, true)
	var level_before: int = RoundSystem.favor_level(npc_id)
	var real: int = RoundSystem.add_favor(npc_id, amount)
	if real <= 0:
		return false
	# FIX11 来源明细：按来源旗标前缀归类记账（小结拆分呈现用）。
	var source_label: String = _favor_source_label(flag)
	if source_label != "":
		var per_npc: Dictionary = Dictionary(_round_favor_detail.get(npc_id, {}))
		per_npc[source_label] = int(per_npc.get(source_label, 0)) + real
		_round_favor_detail[npc_id] = per_npc
	GameUI.push_float_text("好感 +%d · %s" % [real, RoundSystem.favor_person_name(npc_id)])
	if RoundSystem.favor_level(npc_id) > level_before:
		GameUI.push_float_text("%s · %s" % [RoundSystem.favor_person_name(npc_id),
			RoundSystem.favor_level_name(npc_id)])
	return true


## 好感 C 源（帮忙里程碑，§8.3）：在自由行动文本结算后调用
## （与 _growth_on_free_action 并排）。每条挂既有 free_count 计数
## 达标点，旗标幂等；阈值逐人见 FAVOR 段头注。老周 D 源的一拍
## （修车帮忙合计 ≥3）同挂本函数。
func _favor_on_free_action(action_id: String) -> void:
	match action_id:
		"help_stall", "help_stall_summer":
			if int(StoryState.get_flag("free_count_help_stall", 0)) \
					+ int(StoryState.get_flag("free_count_help_stall_summer", 0)) >= 4:
				_gain_favor("tofu", 3, "favor_mile_tofu")
		"teach_watch", "teach_watch_summer":
			if int(StoryState.get_flag("free_count_teach_watch", 0)) \
					+ int(StoryState.get_flag("free_count_teach_watch_summer", 0)) >= 3:
				_gain_favor("wu", 3, "favor_mile_wu")
		"school_stand":
			if int(StoryState.get_flag("free_count_school_stand", 0)) >= 3:
				_gain_favor("qin", 3, "favor_mile_qin")
		"school_study":
			if int(StoryState.get_flag("free_count_school_study", 0)) >= 4:
				_gain_favor("jiang", 3, "favor_mile_jiang")
		"county_stroll":
			if int(StoryState.get_flag("free_count_county_stroll", 0)) >= 4:
				_gain_favor("feng", 3, "favor_mile_feng")
		"hospital_care_cup", "hospital_care_passbook", "hospital_care_coat":
			if int(StoryState.get_flag("free_count_hospital_care_cup", 0)) \
					+ int(StoryState.get_flag("free_count_hospital_care_passbook", 0)) \
					+ int(StoryState.get_flag("free_count_hospital_care_coat", 0)) >= 2:
				_gain_favor("guo", 3, "favor_mile_guo")
		"hospital_sit":
			if int(StoryState.get_flag("free_count_hospital_sit", 0)) >= 3:
				_gain_favor("ma", 3, "favor_mile_ma")
		"station_sit":
			if int(StoryState.get_flag("free_count_station_sit", 0)) >= 3:
				_gain_favor("zhu", 3, "favor_mile_zhu")
		"city_walk":
			if int(StoryState.get_flag("free_count_city_walk", 0)) >= 3:
				_gain_favor("yang", 3, "favor_mile_yang")
		"resume_apply", "resume_after":
			if int(StoryState.get_flag("free_count_resume_apply", 0)) \
					+ int(StoryState.get_flag("free_count_resume_after", 0)) >= 3:
				_gain_favor("shen", 3, "favor_mile_shen")
		"repair_help":
			if int(StoryState.get_flag("free_count_repair_help", 0)) >= 3:
				_gain_favor("zhou", 3, "favor_d_zhou_help")


## 支线节拍好感同步（G5 D 源）：在对话结束统一调用——对话本体
## 置的旗标（初见/关摊/六章收束）在此转成好感，幂等旗标把守，
## 任意时机调用安全。老周心事等价旗标 favor_heart_zhou 在六章
## 收束时随 D 源同置（§8.4：他的「心事」就是关摊那夜）。
func _favor_sync_beats() -> void:
	if bool(StoryState.get_flag("qingmei_brother_met", false)):
		_gain_favor("suyang", 3, "favor_d_suyang_meet")
	if bool(StoryState.get_flag("ch5_zhou_closed", false)):
		_gain_favor("zhou", 2, "favor_d_zhou_close")
	if bool(StoryState.get_flag("ch6_zhou_done", false)):
		# 六章收束不计分（§8.3 老周 D 源 = 帮忙 3 + 拍 3 3 + 关摊
		# 2 = 8，总供给 17 的构成）；它只置心事等价旗标（§8.4）。
		if not bool(StoryState.get_flag("favor_heart_zhou", false)):
			StoryState.set_flag("favor_heart_zhou", true)


## 当面判定（G5）：赠礼/来源的「只在当面」锁——人物在场 = 其攀
## 谈可达（时期/呈现窗口）且玩家正站在其点位所在地区与呈现
## 模式。听说、手机聊天、他人转述一律不算当面。
func _npc_present(npc_id: String) -> bool:
	if npc_id == "zhou":
		# 在场口径与 zhou_chat 可用性同源（_action_available）。
		return RoundSystem.region == "laojie" and _place_mode() == "street" \
			and (RoundSystem.period == 1 or (RoundSystem.period == 2 \
				and not bool(StoryState.get_flag("ch5_zhou_closed", false))))
	if npc_id == "suyang":
		return RoundSystem.region == "xiang" and _place_mode() == "street" \
			and RoundSystem.period == 1 and RoundSystem.current_round >= 10 \
			and RoundSystem.current_round <= 15 \
			and not bool(StoryState.get_flag("evt_32_done", false))
	if not _npc_talk_available(npc_id):
		return false
	var def: Dictionary = NPC_DEFS.get(npc_id, {})
	return String(SPOT_REGION.get("npc_" + npc_id, "")) == RoundSystem.region \
		and _place_mode() == String(def.get("place", ""))


## 赠礼（N4，养成稿 §3.4）：场景当面行与背包「送」双通道共用的
## 唯一结算点——对口表、持物、好感 ≥L1、一人一次（favor_gift_
## <npc> 幂等）与当面判定全在此收口，两条通道的账面结果恒等
## （双通道一致性断言锁）。成功：扣物 1、favor +2、播赠礼段。
func give_gift(npc_id: String, item_id: String) -> bool:
	if not GIFT_DEFS.has(item_id):
		return false
	if not (GIFT_DEFS[item_id] as Array).has(npc_id):
		return false
	if RoundSystem.item_count(item_id) <= 0:
		return false
	if RoundSystem.favor_of(npc_id) < RoundSystem.FAVOR_LEVEL_MIN[1]:
		return false
	if bool(StoryState.get_flag("favor_gift_" + npc_id, false)):
		return false
	if not _npc_present(npc_id):
		return false
	RoundSystem.consume_item(item_id)
	_gain_favor(npc_id, 2, "favor_gift_" + npc_id)
	var seg: String = String(GIFT_SEGMENTS.get(item_id, ""))
	if seg != "":
		dialogue_kind = "free"
		_play(free_dialogue, seg)
	return true


## 某人物当前可送的礼物（场景行/背包候选人菜单共用）：持有、
## 对口、未送过三条；好感门槛不滤（未达 L1 时行要显示置灰
## 拒收文案，§3.4 口径——滤掉玩家就不知道差在哪）。
func gift_items_for(npc_id: String) -> Array:
	var out: Array = []
	for item_id: String in GIFT_DEFS.keys():
		if not (GIFT_DEFS[item_id] as Array).has(npc_id):
			continue
		if RoundSystem.item_count(item_id) <= 0:
			continue
		if bool(StoryState.get_flag("favor_gift_" + npc_id, false)):
			continue
		out.append(item_id)
	return out


## 场景专属 NPC 显隐（FIX4k）：精灵/点位/标签三件套按呈现模式×
## 出场口径统一开关（地区组开关之上的第二层，挂 _refresh_story_
## visuals 末尾；标签走 plate_base_visible 口径，与县医院大门同例）。
func _refresh_npc_visuals() -> void:
	var place_mode: String = _place_mode()
	for npc_id: String in NPC_DEFS.keys():
		var def: Dictionary = NPC_DEFS[npc_id]
		var on: bool = String(def.get("place", "")) == place_mode \
			and _npc_talk_available(npc_id)
		var cap: String = npc_id.capitalize()
		var sprite: CanvasItem = get_node_or_null("Npc%sSprite" % cap)
		if sprite != null:
			sprite.visible = on
		var spot: Area2D = get_node_or_null("Npc%sSpot" % cap)
		if spot != null:
			spot.set_deferred("monitoring", on)
		var label: Label = get_node_or_null("Npc%sLabel" % cap)
		if label != null:
			label.set_meta("plate_base_visible", on)
			label.visible = on
	_refresh_e4_visuals()


## 支线人物显隐（E4）：苏阳只在拍 3 窗口期立在巷口黑板旁（播后
## 退场，不做常驻 NPC）；房东在拍 1 待见期与拍 2 窗口期立在出租
## 屋楼下门口。均为纯呈现，不挂点位/行动（事件走到达待播槽）。
func _refresh_e4_visuals() -> void:
	var place_mode: String = _place_mode()
	var suyang: CanvasItem = get_node_or_null("SuyangSprite")
	if suyang != null:
		suyang.visible = place_mode == "street" and RoundSystem.period == 1 \
			and RoundSystem.current_round >= 10 and RoundSystem.current_round <= 15 \
			and not bool(StoryState.get_flag("evt_32", false))
	var landlord: CanvasItem = get_node_or_null("LandlordSprite")
	if landlord != null:
		landlord.visible = place_mode == "city" and RoundSystem.period == 3 \
			and (not bool(StoryState.get_flag("landlord_met", false)) \
				or (RoundSystem.current_round >= 25 and RoundSystem.current_round <= 28 \
					and not bool(StoryState.get_flag("landlord_grace", false))))


# --- 记事本（纸质本/手机备忘录同一数据源：EndingSystem.echo_report） ---

func open_notebook() -> void:
	if dialogue_active:
		return
	_guide_tip("notebook")
	AudioDirector.play_sfx("ui_page")
	var report: Dictionary = EndingSystem.echo_report()
	var lines: Array[String] = []
	lines.append("—— 记得的 ——")
	var remembered: Array = report.get("remembered", [])
	if remembered.is_empty():
		lines.append("（还什么都没记下。）")
	else:
		for line: String in remembered:
			lines.append("· " + line)
	lines.append("")
	lines.append("—— 还没来得及知道的 ——")
	# 时期渐显（E6 §6.7 F6）：时期一/二事情还没发生，题头只给更
	# 模糊的说法；时期三全显。回响清单页口径不变（始终全显）。
	var missed: Array = report.get("missed", [])
	if RoundSystem.period < 3:
		missed = EndingSystem.missed_vague_titles()
	if missed.is_empty():
		lines.append("（暂时没有。）")
	else:
		for line: String in missed:
			lines.append("· " + line)
	# 「没说出口的」栏（P5 补，QA1 遗留 O6）：与回响清单页同源同口径
	# （echo_report 的 unsent 集，即草稿箱原话），不新造旗标。
	lines.append("")
	lines.append("—— 没说出口的 ——")
	var unsent: Array = report.get("unsent", [])
	if unsent.is_empty():
		lines.append("（草稿箱是空的。）")
	else:
		for line: String in unsent:
			lines.append("· " + line)
	# 属性回看（G1）：与顶栏同源同值——七维常显（0 写 0）+ 体力/
	# 健康双值。只读呈现，不写任何状态。
	lines.append("")
	lines.append("—— 他这个人 ——")
	lines.append(_seven_stats_text())
	lines.append("体力 %d/%d · 健康 %d/%d" % [
		RoundSystem.stamina, RoundSystem.stamina_max,
		RoundSystem.health, RoundSystem.MAX_HEALTH])
	notebook_body.text = "\n".join(lines)
	notebook_count.text = "记得的 %d/%d" % [int(report.get("count", 0)), int(report.get("total", 16))]
	# 背包面页签（N1）：买过任何东西后才出现（防空页/防剧透）；
	# 每次打开记事本默认回记事正文页。养了宠物同理出现（N3：
	# 宠物行在背包面页首，见 _refresh_pack_list）。
	notebook_items_tab.visible = RoundSystem.has_any_item() or RoundSystem.has_pet()
	# 人物页页签（G5 §9.2-3）：遇见过名单里任何一人才出现（未遇见
	# 者不列行，页签本身也防空页/防剧透）。
	notebook_people_tab.visible = _any_favor_met()
	_notebook_show_items_page(false)
	# QA2-08：从小结卡打开记事本时先藏小结卡——记事本衬底是半透
	# Dim，小结的亮字会透上来与记事正文叠印；关记事本时恢复。
	_notebook_over_summary = summary_card.visible
	if _notebook_over_summary:
		summary_card.visible = false
	notebook_panel.visible = true
	_update_input_lock()


func close_notebook() -> void:
	notebook_panel.visible = false
	if _notebook_over_summary:
		_notebook_over_summary = false
		summary_card.visible = true
	_update_input_lock()


## 记事本页签切换（N1）：正文页与「东西」页（背包面）同级切换；
## 东西页即背包本体（主会话裁定补记：不另造独立背包系统）。
## G5 扩为三页（正文/东西/人物）：本函数签名与语义保持旧口径，
## 内部走 _notebook_show_page 统一切换。
func _notebook_show_items_page(on: bool) -> void:
	_notebook_show_page(1 if on else 0)


## 人物页页签（G5）：走统一三页切换。
func _notebook_show_people_page() -> void:
	_notebook_show_page(2)


## 记事本三页切换（G5 统一口径）：页 0 正文 / 1 东西 / 2 人物。
## 东西页与人物页各有出现门槛（买过东西或养宠 / 遇见过名单人），
## 门槛不满足时请求落回正文页（与 N1 旧口径一致）。
func _notebook_show_page(page: int) -> void:
	if page == 1 and not (RoundSystem.has_any_item() or RoundSystem.has_pet()):
		page = 0
	if page == 2 and not _any_favor_met():
		page = 0
	_notebook_page = page
	_notebook_items_page = page == 1
	notebook_scroll.visible = page == 0
	notebook_items_scroll.visible = page == 1
	notebook_people_scroll.visible = page == 2
	notebook_count.visible = page == 0
	notebook_main_tab.disabled = page == 0
	notebook_items_tab.disabled = page == 1
	notebook_people_tab.disabled = page == 2
	if page == 1:
		_refresh_pack_list()
	elif page == 2:
		_refresh_people_list()


## 是否遇见过名单里的任何人（G5）：NPC 看总谈次，老周看序幕
## 既成（ch1_done），苏阳看三章链初见或 evt_32 播出。
func _favor_met(npc_id: String) -> bool:
	match npc_id:
		"zhou":
			return bool(StoryState.get_flag("ch1_done", false))
		"suyang":
			return bool(StoryState.get_flag("qingmei_brother_met", false)) \
				or bool(StoryState.get_flag("evt_32_done", false))
	return int(StoryState.get_flag("npc_" + npc_id, 0)) > 0


func _any_favor_met() -> bool:
	for npc_id: String in RoundSystem.FAVOR_PEOPLE.keys():
		if _favor_met(npc_id):
			return true
	return false


## 人物页整刷（G5 §9.2-3）：遇见过的人逐行列（名 + 档位 + 五格
## 条 + N/20）；L3 解锁过心事的人多一行「她说过的话」摘录
## （她说过的话只在交心之后才被记下来——摘录行本身就是解锁
## 呈现）。未遇见者不列行（防剧透口径，与背包面同构）。
func _refresh_people_list() -> void:
	for child in notebook_people_list.get_children():
		child.queue_free()
	for npc_id: String in RoundSystem.FAVOR_PEOPLE.keys():
		if not _favor_met(npc_id):
			continue
		notebook_people_list.add_child(_make_people_row(npc_id))


## 人物页一行：名/档位/数值（文字） + FavorBar 绘制格 + 心事摘录
## 行（解锁后）。绘制格挂行尾（texts 之后），与攀谈菜单头同口径：
## 满格数 = 档位等级数、恒 5 格（FIN 收官小修，替旧 ▓/░ 字符格）。
func _make_people_row(npc_id: String) -> Control:
	var texts := VBoxContainer.new()
	texts.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := Label.new()
	head.text = "%s · %s · %d/%d" % [RoundSystem.favor_person_name(npc_id),
		RoundSystem.favor_level_name(npc_id),
		RoundSystem.favor_of(npc_id), RoundSystem.FAVOR_MAX]
	head.add_theme_font_size_override("font_size", 20)
	texts.add_child(head)
	if bool(StoryState.get_flag("favor_heart_" + npc_id, false)):
		var quote := Label.new()
		quote.text = "她说过的话：" + String(FAVOR_HEART_LINES.get(npc_id, ""))
		quote.add_theme_font_size_override("font_size", 16)
		texts.add_child(quote)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 56)
	row.add_theme_constant_override("separation", 10)
	row.add_child(texts)
	var bar := FavorBar.new()
	bar.name = "FavorBar"
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.set_level(RoundSystem.favor_bar_filled(npc_id))
	row.add_child(bar)
	return row


## 宠物行状态句（N3，养成设计稿 §3.5）：名 + 一句在场状态；
## 时期三换老家口径（它老了、还活着，老周顺手喂着——只活在
## 文本里，零机制）。
func _pet_notebook_line() -> String:
	if RoundSystem.period == 3:
		return "%s：在老家院子里晒太阳，老周顺手喂着。" % RoundSystem.pet_name()
	if RoundSystem.pet == "cat":
		return "小狸：在家。妈说它比你吃得还准时。"
	return "阿黄：在家。听见门响，它先抬头。"


## 背包面宠物行（N3）：页首、与物品分开呈现——精灵图 + 名与状态
## 句，无使用按钮（宠物的使用入口是场景里的喂/逗行动，§3.2 口径）。
func _make_pet_pack_row() -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 56)
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.texture = load(String(ITEM_DEFS["pet_" + RoundSystem.pet].get("icon", ""))) as Texture2D
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = RoundSystem.pet_name()
	name_label.add_theme_font_size_override("font_size", 20)
	texts.add_child(name_label)
	var line_label := Label.new()
	line_label.text = _pet_notebook_line()
	line_label.add_theme_font_size_override("font_size", 16)
	texts.add_child(line_label)
	row.add_child(texts)
	return row


## 背包面整刷（养成设计稿 §3.2）：持有计数 >0 的养成物品逐行列
## （图标 + 名 ×数量 + 来历句）；买过但已吃光的消耗品不再列行，
## 全空时给一行空包提示。宠物行置页首、与物品分开呈现（N3 §3.5）。
func _refresh_pack_list() -> void:
	for child in notebook_items_list.get_children():
		child.queue_free()
	var shown: int = 0
	if RoundSystem.has_pet():
		notebook_items_list.add_child(_make_pet_pack_row())
		shown += 1
	for item_id: String in ITEM_DEFS.keys():
		var count: int = RoundSystem.item_count(item_id)
		if count <= 0:
			continue
		notebook_items_list.add_child(_make_pack_row(item_id, count))
		shown += 1
	if shown == 0:
		var empty := Label.new()
		empty.text = "（包里空了。）"
		empty.add_theme_font_size_override("font_size", 19)
		notebook_items_list.add_child(empty)


## 一本书的阅读进度（G4，养成设计稿 §3.3/§6.2）：book_read_<id>
## 计数 0/1/2 随 StoryState 旗标出入存档（additive、旧档缺键 0）；
## 每本读 2 次读完。落点二选一的裁定留痕：设计稿许「与 items 中
## 书籍持有并存、施工时二选一」——选 StoryState 旗标（与全作计数
## 旗标同构，RoundSystem 字典不再加键）。
func _book_read_count(item_id: String) -> int:
	return int(StoryState.get_flag("book_read_" + item_id, 0))


## 书籍已入账的智力点数（I10/I11 把守旗标计数）：全程封顶 +2。
func _book_intellect_gains() -> int:
	var n: int = 0
	for book_id: String in ["book_sanwen", "book_xiti", "book_heding"]:
		if bool(StoryState.get_flag("gain_int_book_" + book_id, false)):
			n += 1
	return n


## 背包行：零食带「吃」使用按钮（效果口径 §3.3）；书籍带「读」
## 按钮与进度行（G4 接线：读完智力入账 I10/I11，规则尾注在行内
## 明示封顶）；礼物占位（短描即「送人的东西」，送的接线归
## N4）。非自由模式（如小结里翻记事本）时使用按钮置灰——使用
## 只发生在场景里。
func _make_pack_row(item_id: String, count: int) -> Control:
	var idef: Dictionary = ITEM_DEFS[item_id]
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 56)
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.texture = load(String(idef.get("icon", ""))) as Texture2D
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.text = "%s ×%d" % [String(idef.get("name", item_id)), count]
	name_label.add_theme_font_size_override("font_size", 20)
	texts.add_child(name_label)
	var origin_label := Label.new()
	origin_label.text = String(idef.get("origin", ""))
	if String(idef.get("kind", "")) == "book":
		var reads: int = _book_read_count(item_id)
		if reads >= 2:
			origin_label.text += "读完了。"
		else:
			origin_label.text += "读了 %d/2。" % reads
		# 封顶规则写在明面上（养成设计稿 §3.3 修订附记）：两本入
		# 账后第三本读完只给文本——行尾注先把话说清。
		if _book_intellect_gains() >= 2:
			origin_label.text += "书读进去了，脑子这阵子也就长这么多。"
	origin_label.add_theme_font_size_override("font_size", 16)
	texts.add_child(origin_label)
	row.add_child(texts)
	if String(idef.get("kind", "")) == "snack":
		var use_btn := Button.new()
		GameUI.style_button(use_btn)
		use_btn.custom_minimum_size = Vector2(84, GameUI.SIZE_ROW_H)
		use_btn.text = "吃"
		if bool(RoundSystem.round_flags.get("snack_eaten", false)):
			use_btn.disabled = true
			use_btn.text = "吃过了"
		elif mode != Mode.FREE or not RoundSystem.can_afford(SNACK_STAMINA_COST):
			use_btn.disabled = true
		use_btn.pressed.connect(use_pack_item.bind(item_id))
		row.add_child(use_btn)
	elif String(idef.get("kind", "")) == "book":
		var read_btn := Button.new()
		GameUI.style_button(read_btn)
		read_btn.custom_minimum_size = Vector2(84, GameUI.SIZE_ROW_H)
		if _book_read_count(item_id) >= 2:
			read_btn.disabled = true
			read_btn.text = "读完"
		else:
			read_btn.text = "读"
			if mode != Mode.FREE or not RoundSystem.can_afford(BOOK_READ_STAMINA_COST):
				read_btn.disabled = true
		read_btn.pressed.connect(use_pack_item.bind(item_id))
		row.add_child(read_btn)
	# 「送」按钮（N4）：礼物类物品与橘子糖（吃食、通用礼物）带送
	# 出入口——点开当面候选人菜单（只列此刻在场的人），结算走
	# give_gift 唯一结算点，与场景当面行双通道同账。非自由模式
	# 置灰（送礼只发生在场景里，与吃/读同口径）。
	if GIFT_DEFS.has(item_id):
		var gift_btn := Button.new()
		GameUI.style_button(gift_btn)
		gift_btn.custom_minimum_size = Vector2(84, GameUI.SIZE_ROW_H)
		gift_btn.text = "送"
		if mode != Mode.FREE:
			gift_btn.disabled = true
		gift_btn.pressed.connect(open_gift_chooser.bind(item_id))
		row.add_child(gift_btn)
	return row


## 背包「送」的候选人菜单（N4）：复用行动面板——只列此刻当面
## 在场且对口的人；好感未达 L1 的人行在但置灰（拒收文案同场景
## 行）；无人当面时给一行说明。点选后经 give_gift 结算。
func open_gift_chooser(item_id: String) -> void:
	if mode != Mode.FREE or dialogue_active:
		return
	close_notebook()
	if _menu_favor_bar != null:
		_menu_favor_bar.visible = false
	action_title.text = "送给谁 · %s" % String(ITEM_DEFS.get(item_id, {}).get("name", item_id))
	for child in action_list.get_children():
		child.queue_free()
	var shown: int = 0
	for npc_id: String in GIFT_DEFS.get(item_id, []):
		if not _npc_present(npc_id):
			continue
		if bool(StoryState.get_flag("favor_gift_" + npc_id, false)):
			continue
		shown += 1
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
		GameUI.style_button(btn)
		if RoundSystem.favor_of(npc_id) < RoundSystem.FAVOR_LEVEL_MIN[1]:
			btn.text = "%s · 还不熟，送不出去" % RoundSystem.favor_person_name(npc_id)
			btn.disabled = true
		else:
			btn.text = "送给%s" % RoundSystem.favor_person_name(npc_id)
		btn.pressed.connect(_on_gift_chosen.bind(npc_id, item_id))
		action_list.add_child(btn)
	if shown == 0:
		var none_btn := Button.new()
		none_btn.custom_minimum_size = Vector2(0, GameUI.SIZE_MAIN_ACTION_H)
		GameUI.style_button(none_btn)
		none_btn.text = "这会儿没人在跟前，送不出去。"
		none_btn.disabled = true
		action_list.add_child(none_btn)
	action_panel.visible = true
	_update_input_lock()


## 候选人点选：关菜单后走唯一结算点（成功时赠礼段在此播出）。
func _on_gift_chosen(npc_id: String, item_id: String) -> void:
	close_action_menu()
	give_gift(npc_id, item_id)


## 背包使用（N1，本步只接零食自吃）：吃点东西——10 体力（统一
## 支付入口）、每回合 ≤1 次（round_flags 把守、回合开始自清）、
## 消耗一件、健康 +3 走健康恢复统一口径（FIX4b 白名单受控新增
## 一行，养成设计稿 §3.3/§6.2⑤）；零食绝不回体力。使用后关记事
## 本回到场景（使用场景即叙事场景的裁定补记口径）。
func use_pack_item(item_id: String) -> void:
	if mode != Mode.FREE or dialogue_active:
		return
	var idef: Dictionary = ITEM_DEFS.get(item_id, {})
	# 读书（G4）：与零食自吃分开结算——先检后扣（无书/已读完不白
	# 扣体力，同零食直调兜底口径）；读完那一刻按 I10/I11 入账：
	# gain_int_book_<id> 把守、全程封顶 +2，第三本读完只涨进度
	# 不给点（规则在背包行尾注里写明）。浮字/增量行走 add_stat
	# 既有通道。读完不消耗书本身（书留在包里）。
	if String(idef.get("kind", "")) == "book":
		if RoundSystem.item_count(item_id) <= 0:
			return
		if _book_read_count(item_id) >= BOOK_READS_TO_FINISH:
			return
		if not RoundSystem.spend(BOOK_READ_STAMINA_COST):
			return
		var reads: int = _book_read_count(item_id) + 1
		StoryState.set_flag("book_read_" + item_id, reads)
		if reads >= BOOK_READS_TO_FINISH \
				and _book_intellect_gains() < BOOK_INTELLECT_CAP:
			_gain_growth("intellect", "gain_int_book_" + item_id)
		actions_done_this_round += 1
		close_notebook()
		_refresh_hud()
		return
	if String(idef.get("kind", "")) != "snack":
		return
	if bool(RoundSystem.round_flags.get("snack_eaten", false)):
		return
	if RoundSystem.item_count(item_id) <= 0:
		return
	if not RoundSystem.spend(SNACK_STAMINA_COST):
		return
	RoundSystem.consume_item(item_id)
	RoundSystem.round_flags["snack_eaten"] = true
	RoundSystem.restore_health(SNACK_HEALTH_RESTORE)
	actions_done_this_round += 1
	close_notebook()
	_refresh_hud()


# --- 回合结束：结算 → 小结 → 推进 → 落盘 ---

## 结算顺序（方案第六节）：物流推进 →（时期一手机未解锁，跳过聊天步）
## → 章节旗标（回合 1 末置 ch1_done）→ 推进回合 → 自动存档（第一个
## 非 legacy 槽，QA1 起走 SaveSystem.save_game_autosave）。
## 小结卡先于推进组装（要用本回合的分支与行动数）；推进与落盘在点
## 「结束回合」时一次完成，卡上的「下一回合」只负责收卡与（NG+ 时）
## 先过「另一边 · 一」。
func end_round() -> void:
	if mode != Mode.FREE or dialogue_active:
		return
	# 三章链尾（R3）：卤蛋播完、座机未接时，结束回合先被链尾电话拦截——
	# 他回到住处，电话就响了（方案第二节：座机在本回合结束时自动触发）。
	if _ch3_phone_pending():
		close_map()
		close_action_menu()
		close_store()
		_phone_end_pending = true
		dialogue_kind = "ch3_phone"
		# 座机铃（P8）：与拦截播出同刻响——对话开场即电话铃的叙事，
		# 不为铃声延迟已验证的拦截节奏（留痕，见 README P8 节）。
		AudioDirector.play_sfx("phone_ring")
		_play(ch3_dialogue, "ch3_phone")
		return
	# 回合 22 拦截（R4）：黑板留字还没去看 → 临行前他绕去巷口看了一眼
	# （到达型事件的回合末补播，不设永久错过——回响条目不可因导航丢失）；
	# 黑板之后再拦行李（母亲塞杯子，回合结束型，在家自动播）。
	if RoundSystem.period == 2 and RoundSystem.current_round == 22 \
			and not bool(StoryState.get_flag("ch5_board_seen", false)):
		close_map()
		close_action_menu()
		close_store()
		_close_phone()
		_board_end_pending = true
		dialogue_kind = "ch5_blackboard"
		_play(ch5_dialogue, "ch5_blackboard")
		return
	if RoundSystem.period == 2 and RoundSystem.current_round == 22 \
			and not bool(StoryState.get_flag("ch5_cup_packed", false)):
		close_map()
		close_action_menu()
		close_store()
		_close_phone()
		_luggage_end_pending = true
		dialogue_kind = "ch5_luggage"
		_play(ch5_dialogue, "ch5_luggage")
		return
	# 到达型特殊事件待播槽随回合结束作罢（E3；窗口由回合范围守住，
	# 下回合开始时按新条件重算）。
	_arrival_pending = ""
	_arrival_region = ""
	close_map()
	close_action_menu()
	close_store()
	_close_phone()
	var _massager_done_before: bool = ShopSystem.massager_finished()
	var _radio_delivered_before: bool = ShopSystem.radio_delivered()
	ShopSystem.advance_logistics()
	# 物流到达音（P8）：状态在本步跨过「已退回/已送达」才响一声（克制单音）。
	if (ShopSystem.massager_finished() and not _massager_done_before) \
			or (ShopSystem.radio_delivered() and not _radio_delivered_before):
		AudioDirector.play_sfx("shop_arrive")
	_ended_round = RoundSystem.current_round
	if _ended_round == 1:
		StoryState.set_flag("ch1_done", true)
	# 时期二收尾（R4）：回合 21 整回合没进老街、老周关摊没被目击 →
	# 事件在世界里照常发生，以听说口径置位（小结走 CH5_HEARSAY_ZHOU）；
	# 回合 22 末置 ch5_done（时期二完成）。
	_zhou_hearsay = false
	if _ended_round == 21 and not bool(StoryState.get_flag("ch5_zhou_closed", false)):
		StoryState.set_flag("ch5_zhou_closed", true)
		_zhou_hearsay = true
	_ch5_done_this_round = false
	if _ended_round == 22:
		StoryState.set_flag("ch5_done", true)
		_ch5_done_this_round = true
	# 时期三房租对冲结算（E5 §5.2）：本回合打过兼职工 → 在此扣
	# 除同额房租饭钱（回合内闭合、随本次 autosave 一并落盘，工
	# 资与房租永不单独持久化）；无工资的回合不扣（靠存量过日子）。
	_settle_rent_if_due()
	summary_title.text = "第 %d 回合 · 小结" % _ended_round
	summary_key.text = _summary_key_line()
	summary_hearsay.text = _summary_hearsay_line()
	# O2 指向（P5）：三章链已开始未了结、正挡着四章链顺延时，小结末尾
	# 补一句指向；其余情形（未开始/已了结）不加，文案口径见 _ch3_pointer_due。
	if _ch3_pointer_due():
		summary_hearsay.text += "\n" + CH3_POINTER_LINE
	# 送书未遂回响（E6 §6.6 第 3 层）：ch2_done 所在回合且未遂成立
	# 时，在小结末尾留一句不点破的回响（口径见 _book_unsaid_due）。
	if _ch2_done_this_round and _book_unsaid_due():
		summary_hearsay.text += "\n" + CH2_BOOK_SUMMARY_LINE
	# 网购解锁行（E6 §6.3）：回合 21 是时期二解锁回合、回合 23 是
	# 时期三全量开放的首回合，各呈现一次；判定与解锁时点不动。
	if _ended_round == 21 or _ended_round == 23:
		summary_hearsay.text += "\n" + SHOP_UNLOCK_SUMMARY_LINE
	# 宠物小结句（N3 §3.5）：时期一至多借 2 次听说位，专属句、
	# 不入轮换池；无宠物/时期外/已借满均不出现（基线小结逐字不变）。
	if RoundSystem.period == 1 and RoundSystem.has_pet() \
			and int(StoryState.get_flag("pet_news_count", 0)) < 2:
		StoryState.set_flag("pet_news_count",
			int(StoryState.get_flag("pet_news_count", 0)) + 1)
		summary_hearsay.text += "\n" + String(PET_NEWS_LINES.get(RoundSystem.pet, ""))
	# 小结健康行（FIX4b §2.5）：在推进/恢复结算之前按本回合实况算——
	# 垫付数字行读 round_pad_total（begin_round 会清零）、质地句读
	# 当前健康档。无内容时整行隐藏，不占卡面。
	summary_health.text = _summary_health_line()
	summary_health.visible = summary_health.text != ""
	# 小结账本行（E5 §5.2 呈现配套）：时期三回合 24–29 明示一行
	# 账——有对冲写划平、无工资写账上没动；数字取本回合对冲实值
	# （断言与 StatsSystem 逐回合对账）。其余回合整行隐藏。
	summary_ledger.text = _summary_ledger_line()
	summary_ledger.visible = summary_ledger.text != ""
	# 「另一边」落点（方案第五节）：·一在回合 1 后、·二在 ch2_done 所在
	# 回合后、·三在 ch3_done 所在回合后、·四在 ch4_done 所在回合后，
	# 均二周目限定；·四另限本局向老周借过钱（v1.1 借钱线限定），其余
	# 借钱路线与直付路线不出现（R3 起由断言矩阵守住）。
	# ·五（R4）：对撞两端走完的回合后（回合 21 或顺延的回合 22），
	# ch5_otherside_shown 防两回合重复；·六（R4）：回合 30 小结后，
	# 正文按伴侣三线分版（_on_next_round_pressed 填）。
	_other_side_id = 0
	if _ended_round == 1:
		_other_side_id = 1
	elif _ch2_done_this_round:
		_other_side_id = 2
	elif _ch3_done_this_round:
		_other_side_id = 3
	elif _ch4_done_this_round \
			and String(StoryState.get_flag("ch4_borrow_from", "")) == "zhou":
		_other_side_id = 4
	elif _ended_round == 21 and bool(StoryState.get_flag("ch5_station_done", false)) \
			and bool(StoryState.get_flag("ch5_hospital_done", false)) \
			and not bool(StoryState.get_flag("ch5_otherside_shown", false)):
		_other_side_id = 5
	elif _ch5_done_this_round \
			and not bool(StoryState.get_flag("ch5_otherside_shown", false)):
		_other_side_id = 5
	elif _ended_round == 30:
		_other_side_id = 6
	if _other_side_id == 5:
		StoryState.set_flag("ch5_otherside_shown", true)
	_other_side_pending = _other_side_id > 0 \
		and (SaveSystem.run_count >= 2 or SaveSystem.new_game_plus)
	_ch2_done_this_round = false
	_ch3_done_this_round = false
	_ch4_done_this_round = false
	_ch5_done_this_round = false
	if _ended_round == 30:
		# 终局（R5）：置 ch6_done 后当场结算（EndingSystem 判定本体与
		# 章节制共用），ending_id / game_completed 随终态一并落盘；
		# 回合停在 30 不再推进。小结看完（NG+ 先过「另一边 · 六」）
		# 接尾声分页卡与回响清单页，见 _begin_ending。
		StoryState.set_flag("ch6_done", true)
		EndingSystem.settle()
		_final_round = true
		# 落盘口径对齐（QA1 修复）：其余回合的存档都在 advance_round()
		# 之后写、体力恒为上限；第 30 回合不推进，原先会把剩余体力
		# 原样写进终局档，与 save_system 的「落盘恒 stamina_max」
		# 口径不符（G2 前该值恒 100，新旧逐值相同）。
		RoundSystem.stamina = RoundSystem.stamina_max
	else:
		RoundSystem.advance_round()
		# 回合 9 开始结算进货回款（推进后、落盘前执行，存档即含结算结果）。
		_settle_stock_if_due()
		# 零花钱补给制（N1）：新回合是发放点时同段结算，存档即含实发额。
		_settle_allowance_if_due()
	actions_done_this_round = 0
	# rest 恢复（FIX4b §2.4）：落在结束回合结算内、落盘前——本回合以
	# rest 行动收尾时健康 +12（≤20 时 ×1.5 在 restore_health 内处理）；
	# 普通「结束回合」不给恢复（频次口径：rest 本身即回合终局）。
	if _rest_pending:
		_rest_pending = false
		RoundSystem.restore_health(RoundSystem.REST_HEALTH_RESTORE)
	# 自动存档走 autosave（QA1 修复）：槽位 0 被 legacy 档占用时改落
	# 第一个非 legacy 槽，否则整局回合进度永远存不下来；三槽全是
	# legacy 时才真的写不进去（save_game 的拒绝覆盖语义不变）。
	var saved: bool = SaveSystem.save_game_autosave() >= 0
	if saved:
		summary_status.text = "已自动存档。"
	else:
		summary_status.text = "自动存档未写入：三个槽位都是章节制时期的旧存档，按规矩不覆盖它们。"
	# 小结增量行（G1）：放在全部结算（推进/回款/房租对冲/rest 恢复）
	# 落定之后对账——快照与当前实值的差即本回合净增量，逐项相等
	# 由构造保证；无变化整行隐藏（同健康行/账本行口径）。
	summary_delta.text = _summary_delta_line()
	summary_delta.visible = summary_delta.text != ""
	mode = Mode.SUMMARY
	_summary_advancing = false
	summary_card.visible = true
	# QA2-07 结构性加固：小结卡已提层（tscn layer=40，仅记事本 41 在其上），
	# 显示时把 GUI 焦点明确归到「下一回合」——键盘路径（Enter/Space）与
	# 点击路径都有确定落点，不依赖此前的焦点残留状态。
	next_round_button.call_deferred("grab_focus")
	_refresh_hud()
	_update_input_lock()


## 增量行快照：回合开始（进场/推进落定）时拍，end_round 对账用。
func _reset_delta_baseline() -> void:
	_round_start_stats = StatsSystem.to_dict()
	_round_start_health = RoundSystem.health
	_round_start_stamina_max = RoundSystem.stamina_max
	_round_start_favor = RoundSystem.favor.duplicate()
	_round_purchases.clear()
	_round_favor_detail.clear()


## 小结好感分项（FIX11）：本回合该人多源入账时拆分到来源
## （「好感 孙桂芳 +7（攀谈 +4 · 搭手 +3）」），单源/无明细时保持
## 逐人总数原格式。拆分数字以 _round_favor_detail 实记为准并与
## 总增量对账：合计不一致（如未识别来源前缀的入账）时回退总数
## 口径，不硬凑——明细只做加细，不做第二本账。
func _summary_favor_part(npc_id: String, total: int) -> String:
	var base: String = "好感 %s +%d" % [RoundSystem.favor_person_name(npc_id), total]
	var per_npc: Dictionary = Dictionary(_round_favor_detail.get(npc_id, {}))
	if per_npc.size() < 2:
		return base
	var detail_sum: int = 0
	for label: String in per_npc.keys():
		detail_sum += int(per_npc[label])
	if detail_sum != total:
		return base
	var bits: Array[String] = []
	for pair: Array in FAVOR_SOURCE_LABELS:
		var label: String = String(pair[1])
		if per_npc.has(label):
			bits.append("%s +%d" % [label, int(per_npc[label])])
	return "%s（%s）" % [base, " · ".join(bits)]


## 小结增量行（G1 框架）：本回合七维与健康的净增量汇总一行，
## 如「这一回合：智力 +1 · 健康 -4。」；净零的维不列、无任何变化
## 返回空串整行隐藏。数字 = 当前实值 − 回合开始快照，逐项对账。
func _summary_delta_line() -> String:
	var parts: Array[String] = []
	for stat_id: String in StatsSystem.ALL_STAT_IDS:
		var d: int = StatsSystem.get_stat(stat_id) \
			- int(_round_start_stats.get(stat_id, 0))
		if d != 0:
			parts.append("%s %s%d" % [StatsSystem.display_name(stat_id),
				"+" if d > 0 else "-", absi(d)])
	var hd: int = RoundSystem.health - _round_start_health
	if hd != 0:
		parts.append("健康 %s%d" % ["+" if hd > 0 else "-", absi(hd)])
	# 体力上限增量（G2 §9.2-2）：本回合练出的上限并入增量行（只增
	# 不减，构造保证）；与浮字「体力上限 +N」同值双通道。
	var smd: int = RoundSystem.stamina_max - _round_start_stamina_max
	if smd > 0:
		parts.append("体力上限 +%d" % smd)
	# 好感增量（G5 §9.2-2）：本回合涨过的人逐人并入增量行（只增
	# 不减、无衰减，构造保证）；名单序与 FAVOR_PEOPLE 一致。
	# FIX11：同人多源入账时拆分到来源（_summary_favor_part）。
	for npc_id: String in RoundSystem.FAVOR_PEOPLE.keys():
		var fd: int = RoundSystem.favor_of(npc_id) \
			- int(_round_start_favor.get(npc_id, 0))
		if fd > 0:
			parts.append(_summary_favor_part(npc_id, fd))
	# 购买行（N1，养成设计稿 §3.1）：本回合买过的东西逐件汇总成
	# 一句（「买了一包辣条、一本书。」式），与积蓄净增量同卡对账；
	# 没买过东西且无数值变化时整行隐藏（原口径不变）。
	var buy_line: String = ""
	if not _round_purchases.is_empty():
		buy_line = "买了" + "、".join(_round_purchases) + "。"
	if parts.is_empty():
		return buy_line
	var line: String = "这一回合：" + " · ".join(parts) + "。"
	if buy_line != "":
		line += "\n" + buy_line
	return line


## 小结账本行（E5 §5.2）：只在时期三工资窗口（回合 24–29）出现。
## 打过工：工钱与房租饭钱同额划平（数字 = 本回合对冲实值 credited，
## 与 StatsSystem 由 E5 断言对账）；没打工：账上没动——没收入的回合
## 靠存量过日子，不扣款演贫困。窗口外返回空串、整行隐藏。
func _summary_ledger_line() -> String:
	if _ended_round < 24 or _ended_round > 29:
		return ""
	if bool(StoryState.get_flag("gain_p3job_%d" % _ended_round, false)):
		var credited: int = int(StoryState.get_flag(
			"p3job_credited_%d" % _ended_round, 2))
		return "工钱 %d，房租饭钱 %d，划平。" % [credited, credited]
	return "账上还是那个数。"


## 小结健康行（FIX4b §2.5）：当回合有垫付加数字行、健康 21–50 加
## 质地句，两者可并存。只呈现不判定。
func _summary_health_line() -> String:
	var lines: Array[String] = []
	if RoundSystem.round_pad_total > 0:
		lines.append("这一回合，身体替你垫了 %d 点。" % RoundSystem.round_pad_total)
	if RoundSystem.health_band() == "tired":
		lines.append(SUMMARY_TIRED_LINE)
	return "\n".join(lines)


func _summary_key_line() -> String:
	if _ended_round == 1:
		match String(StoryState.get_flag("ch1_branch", "")):
			"A":
				return "这一回合，他留在摊边，帮母亲收了摊。"
			"B":
				return "这一回合，他去了巷口，听她讲完了一道题。"
		return "这一回合，他哪边都没顾上。"
	if _ch2_done_this_round:
		return "巷口的讲题、母亲的包子、黑板后面的事——这一回合，他都赶上了。"
	if _ch3_done_this_round:
		return "这一夜，摩托、黑板、老周的话、摊子上的卤蛋——他都赶上了，最后是一通深夜的电话。"
	if _ch4_done_this_round:
		return "医院这一趟，东西带上了，押金交上了，病房里的话也听完了。"
	if _ended_round == 16:
		return "考完了。卷子交上去的那一刻，他先想的是：得回去跟她说一声。"
	if _ended_round == 17:
		return "录取通知书送到了摊子上。母亲把那张纸，擦了三遍手才接。"
	if _ended_round == 21:
		# 对撞回合小结（R4）：按先行边与听说口径分版。
		if _zhou_hearsay:
			return "老周把摊子关了。车和人，他一样都没等上。"
		match String(StoryState.get_flag("ch5_first", "")):
			"station":
				return "那一上午，他先去了车站。医院那边，复查做完了，母亲说没事。"
			"hospital":
				return "那一上午，他先陪母亲做了复查。车站那边，车已经开走了。"
		return "那一上午，他哪一头都没赶上。车开了，复查也做完了。"
	if _ended_round == 22:
		return "行李收拾好了。蓝搪瓷杯被母亲塞进了包里，他没拿出来。"
	if _ended_round == 23:
		return "几年过去了。他在城里站住了脚——至少，看起来是。"
	if _ended_round == 30:
		return "三十个回合，到这里过完了。"
	if actions_done_this_round > 0:
		return "第 %d 回合过完，他做了 %d 件事。日子照常。" % [_ended_round, actions_done_this_round]
	return "第 %d 回合过完。日子照常。" % _ended_round


## 环境听说句抽取（E2 洗牌袋）：按当前时期取池，袋内顺序由
## （时期， 轮次）确定性种子洗牌——同袋不重复、抽完自动重洗；
## 抽取计数存 hearsay_drawn_p<时期> 旗标（v3 存档缺省 0 兼容）。
func _ambient_hearsay() -> String:
	var period: int = RoundSystem.period
	var pool: Array = HEARSAY_POOLS.get(period, HEARSAY_POOLS[1])
	var key: String = "hearsay_drawn_p%d" % period
	var drawn: int = int(StoryState.get_flag(key, 0))
	var size: int = pool.size()
	var order: Array = _hearsay_bag_order(period, drawn / size, size)
	var line: String = String(pool[int(order[drawn % size])])
	StoryState.set_flag(key, drawn + 1)
	return line


## 洗牌袋的确定性洗牌（LCG + Fisher-Yates，不用全局随机源，
## 保证断言可复现、跨平台一致）。
func _hearsay_bag_order(period: int, cycle: int, size: int) -> Array:
	var idx: Array = []
	for i in size:
		idx.append(i)
	var seed: int = (period * 7919 + cycle * 104729 + 13) % 2147483647
	for i in range(size - 1, 0, -1):
		seed = (seed * 48271) % 2147483647
		var j: int = seed % (i + 1)
		var tmp: int = int(idx[i])
		idx[i] = idx[j]
		idx[j] = tmp
	return idx


func _summary_hearsay_line() -> String:
	if _ended_round == 1:
		match String(StoryState.get_flag("ch1_branch", "")):
			"A":
				return HEARSAY_A + "\n" + HOOK_LINE
			"B":
				return HEARSAY_B + "\n" + HOOK_LINE
		return HEARSAY_NONE + "\n" + HOOK_LINE
	if _ch2_done_this_round:
		return CH2_END_LINE
	if _ch3_done_this_round:
		var hearsay3: String = CH3_HEARSAY_STALL \
			if String(StoryState.get_flag("ch3_branch", "")) == "stall" else CH3_HEARSAY_OTHER
		return hearsay3 + "\n" + CH3_HOOK_LINE
	if _ch4_done_this_round:
		var hearsay4: String = CH4_HEARSAY_FATHER \
			if bool(StoryState.get_flag("ch4_father_seen", false)) else CH4_HEARSAY_PAID
		return hearsay4 + "\n" + CH4_HOOK_LINE
	if _ended_round == 16:
		return "（接下来，是一个长长的暑假了。）"
	if _ended_round == 21:
		if _zhou_hearsay:
			return CH5_HEARSAY_ZHOU
		match String(StoryState.get_flag("ch5_first", "")):
			"station":
				return CH5_HEARSAY_STATION_FIRST
			"hospital":
				return CH5_HEARSAY_HOSPITAL_FIRST
		return _ambient_hearsay()
	if _ended_round == 22:
		match String(StoryState.get_flag("ch5_first", "")):
			"station":
				return CH5_HOOK_STATION_FIRST
			"hospital":
				return CH5_HOOK_HOSPITAL_FIRST
		return _ambient_hearsay()
	if _ended_round == 30:
		return CH6_HOOK_LINE
	# 苏阳线收束（E4）：回乡回合的小结专属听说，优先于环境池抽取
	# （不消耗池抽数）；条件与一次性口径见 _suyang_news_due。
	if _suyang_news_due():
		StoryState.set_flag("suyang_news_heard", true)
		StoryState.set_flag("suyang_stage", maxi(_suyang_stage(), 3))
		return SUYANG_NEWS_LINE
	return _ambient_hearsay()


## 苏阳收束听说待播：时期三、回合 26–29、本回合到过/身在老家、
## 这条线攒过（stage ≥1）、还没播过。
func _suyang_news_due() -> bool:
	return RoundSystem.period == 3 \
		and _ended_round >= 26 and _ended_round <= 29 \
		and _suyang_stage() >= 1 \
		and not bool(StoryState.get_flag("suyang_news_heard", false)) \
		and (_laojia_touched or RoundSystem.region == "laojia")


func _on_next_round_pressed() -> void:
	if _summary_advancing:
		return
	_summary_advancing = true
	summary_card.visible = false
	if _other_side_pending:
		_other_side_pending = false
		mode = Mode.OTHER_SIDE
		var page: Dictionary = OTHER_SIDE_PAGES.get(_other_side_id, {})
		var body_text: String = String(page.get("body", ""))
		if _other_side_id == 6:
			# 「另一边 · 六」正文按伴侣三线分版（方案第五节），标题共用。
			var partner_key: String = String(StoryState.get_flag("ending_partner", ""))
			if not OTHER_SIDE_6_BODIES.has(partner_key):
				partner_key = "C"
			body_text = String(OTHER_SIDE_6_BODIES[partner_key])
		(other_side_card.get_node("Center/VBox/OtherSideTitle") as Label).text = String(page.get("title", ""))
		(other_side_card.get_node("Center/VBox/OtherSideBody") as Label).text = body_text
		other_side_card.visible = true
		_update_input_lock()
		return
	if _final_round:
		# 终局（R5）：回合 30 小结看完接结局尾声（结算已在 end_round 完成）。
		_begin_ending()
		return
	_begin_free_round()


func _on_other_side_pressed() -> void:
	other_side_card.visible = false
	if _final_round:
		# 同上（R5）：「另一边 · 六」看完接结局尾声。
		_begin_ending()
		return
	_begin_free_round()


# --- 结局尾声（R5，平移 street_ch6.gd 口径）：分页卡 → 回响清单页 ---

func _begin_ending() -> void:
	# 尾声口径（MUS1c，取代 P8「主题停、只留环境床」）：play_ending
	# 先全静默淡出（BGM 与环境床），随后极轻淡入结局版单次播放；
	# 之后进入的回响清单页再走 enter_silence 把结局版也淡出。
	AudioDirector.play_ending()
	mode = Mode.ENDING
	ending_id = String(StoryState.get_flag("ending_id", ""))
	if ending_id == "":
		# 兜底：终态存档读回等未在 end_round 结算的路径，当场补结算。
		ending_id = EndingSystem.settle()
	ending_pages = EndingSystem.epilogue_pages(ending_id)
	ending_page = 0
	ending_title.text = "结局 · %s" % EndingSystem.ending_title(ending_id)
	other_side_card.visible = false
	summary_card.visible = false
	ending_card.visible = true
	_update_input_lock()
	_show_ending_page()


func _show_ending_page() -> void:
	# REV-L8：与六章导演共用 GameUI.show_ending_page（原两份逐字相同）。
	_ending_show_token = GameUI.show_ending_page(
		ending_body, ending_next_button, ending_pages, ending_page,
		_ending_show_token)
	var is_last: bool = ending_page >= ending_pages.size() - 1
	if is_last and ending_id == "F":
		# E-F 最后一页：画面在蒸汽上多停三秒，按钮延迟出现（设计定稿）。
		ending_next_button.visible = false
		var token: int = _ending_show_token
		await get_tree().create_timer(ENDING_F_HOLD_SECONDS).timeout
		if token == _ending_show_token and is_instance_valid(ending_next_button):
			ending_next_button.visible = true
	else:
		ending_next_button.visible = true


func _on_ending_next_pressed() -> void:
	if ending_page < ending_pages.size() - 1:
		ending_page += 1
		_show_ending_page()
	else:
		get_tree().change_scene_to_file(ECHO_LIST_SCENE)


## 进入新回合的自由安排：换景到起始地区，给一次地图速览
## （窗口顺延强制触发优先于速览，速览在强制段播完后补开）。
func _begin_free_round() -> void:
	mode = Mode.FREE
	place_override = ""
	_reset_delta_baseline()
	_sanitize_region()
	_laojia_touched = RoundSystem.region == "laojia"
	_refresh_arrival_pending()
	_apply_region_visuals(true)
	_refresh_hud()
	_update_input_lock()
	_settle_stock_if_due()
	_settle_allowance_if_due()
	if _maybe_force_ch3():
		return
	if _maybe_start_ch4_pack():
		return
	if _maybe_force_ch2():
		return
	if _maybe_show_gaokao():
		return
	if _maybe_play_admit():
		return
	if _maybe_buy_phone():
		return
	if _maybe_play_ch6_open():
		return
	if _maybe_play_zhou_at_start():
		return
	if _maybe_play_landlord_grace():
		return
	open_map(true)


# --- HUD ---

## --- 主线引导（FIX8，设计稿 files/等以后-主线引导设计-2026-12-04.md） ---

## 引导提示总闸：二周目（run_count ≥2 或 NG+ 档）不出教学提示——
## 老玩家不用再教；主线目标行不受此闸（那是导航不是教学）。
func _guide_tips_enabled() -> bool:
	return SaveSystem.run_count < 2 and not SaveSystem.new_game_plus


## 主线目标：由时期/回合 + 既有链进度旗标实时派生「眼下该做的
## 事」，只指向既有节拍、不剧透。纯读函数——不写任何状态（FIX8
## 断言以全局快照逐字对比锁定）；settle/回响/结局从不调用本函数，
## 本函数也不读引导自有旗标。
func guide_objective() -> String:
	var round_no: int = RoundSystem.current_round
	var period: int = RoundSystem.period
	if mode == Mode.PROLOGUE:
		return "先忙完清晨这一摊：帮母亲收摊，或者去巷口听她讲题。"
	if period == 1:
		if _ch2_chain_active():
			if not _ch2_teach_done():
				return "去巷口，听她讲完那道题。"
			if not _ch2_home_done():
				return "回家看看，母亲还等着。"
			return "去巷口，跟她把话说完。"
		if _ch3_chain_active():
			if not _ch3_meet_done():
				return "去修车摊，看看那辆摩托。"
			if not bool(StoryState.get_flag("qingmei_brother_met", false)):
				return "去巷口看看，那边有动静。"
			if not bool(StoryState.get_flag("zhou_backstory", false)):
				return "听老周把话说完。"
			if not _ch3_egg_done():
				return "回摊上看看。"
			return "夜里的电话，等结束回合时自然会来。"
		if _ch4_chain_active():
			if not _ch4_pack_done():
				return "先把去医院的东西收拾好。"
			if not _ch4_doctor_done():
				return "去护士站，问问她的情况。"
			if not bool(StoryState.get_flag("ch4_deposit_paid", false)):
				return "想想押金的办法。"
			if not _ch4_brother_done():
				return "去走廊里等等。"
			return "进病房，看看她。"
		match round_no:
			1:
				if String(StoryState.get_flag("ch1_branch", "")) == "":
					return "先忙完清晨这一摊：帮母亲收摊，或者去巷口听她讲题。"
				return "剩下的时间自己安排：帮摊、温书都行，体力用完点「结束回合」。"
			2, 3:
				return "没有急事：帮摊、温书、跟街坊说话都行，攒点积蓄，往后用得上。"
			5, 6, 7:
				return "帮邻摊卸货能攒积蓄；修车摊那边的事，快了。"
			12, 13, 14, 15:
				return "去病房探视她，或者在走廊坐一会儿陪陪她。"
			16:
				# QA2-20：高考是回合末自动结算、没有「去考试」的行动，
				# 目标行别再写成要玩家去考（旧文案误导找考场）。
				return "高考就在这一回合：安心等结果，把日子过好就行。"
		return "把这一回合过好，主线到了时候会自己找上门。"
	if period == 2:
		match round_no:
			17:
				return "录取通知书到了——先把这个暑假过好。"
			18, 19, 20:
				if bool(StoryState.get_flag("phone_unlocked", false)):
					return "手机到手了，翻一翻，看看谁发了消息。"
				var worked: int = int(StoryState.get_flag("job_work_count", 0))
				if worked >= 2:
					return "工打够了，手机的事就等回合开始的消息。"
				return "去县城打工店打工，攒够了钱好买手机（已经打了 %d 次）。" % worked
			21:
				if String(StoryState.get_flag("ch5_first", "")) != "":
					return "先去的那头已经了了，剩下的等听说吧。"
				return "今天车站和医院都有事，只能先紧一头——先去哪边，自己定。"
			22:
				if not bool(StoryState.get_flag("ch5_board_seen", false)):
					return "去巷口看看黑板，再收拾行李。"
				return "行李收拾得差不多了，准备开学。"
		return "把这一回合过好，主线到了时候会自己找上门。"
	match round_no:
		23:
			return "在城里先安顿下来：出租屋、打工地、街面，都认认路。"
		24:
			if not bool(StoryState.get_flag("ch6_job_done", false)):
				return "去招聘会看看，找个落脚的活计。"
			return "简历投出去了：城里走走，或者去打工地帮工攒点钱。"
		25:
			if not bool(StoryState.get_flag("ch6_dinner_done", false)):
				return "同学约了饭局，去赴约。"
			return "饭吃过了，日子还得往下过。"
		26:
			if not bool(StoryState.get_flag("ch6_zhou_done", false)):
				return "回老家一趟，去看看老周。"
			if not bool(StoryState.get_flag("ch6_board6_seen", false)):
				return "再去看看巷口的黑板。"
			return "老家的事了了，回城里去吧。"
		27:
			if not bool(StoryState.get_flag("ch6_visit_done", false)):
				return "去医院，探望他。"
			return "探望过了——病房里也可以再坐坐。"
		28:
			if not bool(StoryState.get_flag("money_line_complete", false)):
				return "回老屋坐坐，屋里还有东西要收。"
			if String(StoryState.get_flag("ending_partner", "")) == "":
				return "回老屋——有人在等你把话说完。"
			return "该见的人见过了，把这个月过完。"
		29:
			return "打开手机看看——有些话，删了也就删了。"
		30:
			return "最后一个回合。把想做的事做完，再结束回合。"
	return "把这一回合过好，主线到了时候会自己找上门。"


## 操作情境提示（一次性）：首次触发即落 guide_tip_<id> 旗标并弹
## 提示条；已看过/二周目/无此文案返回 false 且零呈现。提示条不挡
## 输入、不等确认，约 6 秒自隐（_process 到期收口）。
func _guide_tip(tip_id: String) -> bool:
	if not _guide_tips_enabled():
		return false
	if not GUIDE_TIPS.has(tip_id):
		return false
	var flag: String = "guide_tip_" + tip_id
	if bool(StoryState.get_flag(flag, false)):
		return false
	StoryState.set_flag(flag, true)
	if _guide_toast != null:
		_guide_toast.text = String(GUIDE_TIPS[tip_id])
		_guide_toast.visible = true
		_guide_toast_hide_msec = Time.get_ticks_msec() + 6000
	return true


## 主线目标行单刷（FIX13 自 _refresh_hud 拆出）：只动目标行文本与
## 可见性，不触场景呈现——对话中途的旗标钩子只能走这一道（全量
## _refresh_hud 尾段的 _refresh_story_visuals 在对话中途会按未置位
## 旗标抢刷呈现，RT2 实证口径）。
func _refresh_objective_line() -> void:
	if _guide_objective_label == null:
		return
	if mode == Mode.FREE or mode == Mode.PROLOGUE:
		_guide_objective_label.text = "主线 · " + guide_objective()
		_guide_objective_label.visible = true
	else:
		_guide_objective_label.visible = false


## 目标派生输入旗标变更钩子（FIX13）：清单内旗标一变更，目标行
## 立刻跟上——对话进行中只刷目标行（理由同上），对话外走全量
## _refresh_hud（与四信号同口径）。落尾刷新保留为第二道兜底。
func _on_story_flag_changed(key: String, _value: Variant) -> void:
	if not is_node_ready():
		return
	if not (key in OBJECTIVE_INPUT_FLAGS):
		return
	if dialogue_active:
		_refresh_objective_line()
	else:
		_refresh_hud()


## F13 静态对账用：OBJECTIVE_INPUT_FLAGS 的只读出口。
func get_objective_input_flags() -> Array:
	return OBJECTIVE_INPUT_FLAGS.duplicate()


func _refresh_hud() -> void:
	if not is_node_ready():
		return
	hud_round_label.text = "时期%d · %s　第 %d 回合" % [
		RoundSystem.period,
		String(RoundSystem.PERIOD_NAMES.get(RoundSystem.period, "")),
		RoundSystem.current_round,
	]
	if place_override == "station":
		hud_region_label.text = "县城 · 车站"
	elif place_override == "hospital":
		hud_region_label.text = "县医院"
	elif place_override == "room":
		hud_region_label.text = "老家 · 老屋"
	elif place_override == "homein":
		hud_region_label.text = "老街 · 家里"
	else:
		hud_region_label.text = String(RoundSystem.region_def(RoundSystem.region).get("name", RoundSystem.region))
	# 体力/健康双值（G1，成长设计稿 §9.2-1）：会成长的量带分母——
	# 体力分母 G2 起改指 stamina_max，条长（max_value）随上限同步。
	hud_stamina_label.text = "体力 %d/%d" % [RoundSystem.stamina, RoundSystem.stamina_max]
	hud_stamina_bar.max_value = RoundSystem.stamina_max
	hud_stamina_bar.value = RoundSystem.stamina
	# 健康条（FIX4b）：数值 + 三档换色 + 撑不住旁注，只呈现不判定。
	hud_health_label.text = "健康 %d/%d" % [RoundSystem.health, RoundSystem.MAX_HEALTH]
	hud_health_bar.value = RoundSystem.health
	if _health_fill != null:
		match RoundSystem.health_band():
			"tired":
				_health_fill.bg_color = HEALTH_COLOR_TIRED
			"critical":
				_health_fill.bg_color = HEALTH_COLOR_CRITICAL
			_:
				_health_fill.bg_color = HEALTH_COLOR_NORMAL
	hud_health_note.visible = RoundSystem.is_health_critical()
	hud_health_note.text = "身子骨撑不住了" if hud_health_note.visible else ""
	_refresh_stats_label()
	# 记事本明面化（R2，方案第五节）：回合 4 起按钮直接带收集进度。
	if RoundSystem.current_round >= 4:
		notebook_button.text = "记事本（记得的 %d/16）" % int(EndingSystem.echo_report().get("count", 0))
	else:
		notebook_button.text = "记事本"
	end_round_button.disabled = mode != Mode.FREE
	# 主线目标行（FIX8）：随 HUD 刷新同源更新；小结/结局等非行动
	# 模式下收起（那些流程自有文案，不叠导航行）。
	_refresh_objective_line()
	if _place_visible():
		_refresh_story_visuals()
	# 触发描边随 HUD 刷新维护（FIX4a）：事件可用性变化（链推进/
	# 回合推进）都经 _refresh_hud 收口。
	_refresh_hotspot_highlight()
	if map_panel.visible:
		_rebuild_map()


## 七维拼行（顶栏/记事本/暂停面共用一处口径）：四维 + 成长三维，
## 常显、0 写 0（成长设计稿 §9.2-1——「还没长出来」本身是信息）。
func _seven_stats_text() -> String:
	var parts: Array[String] = []
	for stat_id: String in StatsSystem.ALL_STAT_IDS:
		# 门槛邻近小点（G4 §9.2-5）：数字后跟档位点（≥3 一点、≥5
		# 两点），口径在 StatsSystem.gate_dot_suffix 单一收敛。
		parts.append("%s %d%s" % [StatsSystem.display_name(stat_id),
			StatsSystem.get_stat(stat_id),
			StatsSystem.gate_dot_suffix(stat_id)])
	return " · ".join(parts)


## 七维属性常驻（FIX5 四维 → G1 七维终态）：与 StatsSystem 实时
## 一致。独立轻量刷新：stats_changed 只动这一行文字，不触碰场景
## 呈现（全量 _refresh_hud 的尾段含 _refresh_story_visuals，对话中途
## 加点触发它会按未置位旗标刷掉黑板文字等呈现——RT2 实证后拆分）。
func _refresh_stats_label() -> void:
	if not is_node_ready():
		return
	hud_stats_label.text = _seven_stats_text()


## 垫付发生：健康条闪一次（FIX4b §2.5）——提亮后缓落回常态，
## 只做呈现，不改任何状态。
func _on_health_padded(_amount: int) -> void:
	if _health_flash_tween != null and _health_flash_tween.is_valid():
		_health_flash_tween.kill()
	hud_health_bar.modulate = Color(1.8, 1.8, 1.8)
	_health_flash_tween = create_tween()
	_health_flash_tween.tween_property(hud_health_bar, "modulate", Color.WHITE, 0.7)
