extends RefCounted

# 每次打开对话独立保存页码和货物，不改写多人共用的静态对白。
const PAGE_SIZE := 3
const TALK := DialogueConstants.OPTION_TYPE_ENUM.TALK

var entry: Dictionary
var goods: Array = []
var selected := ""
var page := 0


func open(option: Dictionary) -> Dictionary:
    entry = option
    page = 0
    goods = []
    var candidates := DialogueCustomUtils.market_candidates(entry.market_source)
    for item in candidates:
        if not goods.has(item.uid):
            goods.append(item.uid)
    if goods.is_empty():
        return {"option_content": "这批货我不熟，没什么消息。", "option_list": [_button("返回", "back")]}
    selected = ""
    return navigate({"market_action": "random"})


func _button(label: String, action: String, uid: String = "") -> Dictionary:
    return {"otype": TALK, "oname": label, "market_action": action, "goods": uid}


func navigate(option: Dictionary) -> Dictionary:
    match option.market_action:
        "pick":
            selected = option.goods
        "random":
            # 同名货物可能有多个编号。优先推荐今日没听过的品名，
            # 都问过后也避开最近三种，除非本地确实没有其他货。
            var pool := goods.duplicate()
            if pool.size() > 1:
                pool.erase(selected)
            var recent := []
            var today := {}
            if not selected.is_empty():
                recent.append(EconomyPriceUtils.get_goods_name(selected))
            var records := EconomyIntelUtils.get_intel_list()
            for index in range(records.size() - 1, -1, -1):
                var record = records[index]
                if not record is Dictionary:
                    continue
                var label := EconomyPriceUtils.get_goods_name(str(record.get("commodity_uid", "")))
                if int(record.get("day", -1)) == int(WSData.system_counter):
                    today[label] = true
                if recent.size() < 3 and not recent.has(label):
                    recent.append(label)
            for label in recent:
                var others := pool.filter(func(uid): return EconomyPriceUtils.get_goods_name(uid) != label)
                if not others.is_empty():
                    pool = others
            var fresh := pool.filter(func(uid): return not today.has(EconomyPriceUtils.get_goods_name(uid)))
            selected = (pool if fresh.is_empty() else fresh).pick_random()
        "list", "page":
            if option.market_action == "page":
                page = (page + 1) % ceili(float(goods.size()) / PAGE_SIZE)
            return _goods_page()
    return _questions()


func _goods_page() -> Dictionary:
    var options := []
    for uid: String in goods.slice(page * PAGE_SIZE, (page + 1) * PAGE_SIZE):
        options.append(_button(EconomyPriceUtils.get_goods_name(uid), "pick", uid))
    if goods.size() > PAGE_SIZE:
        options.append(_button("下一页（%d/%d）" % [page + 1, ceili(float(goods.size()) / PAGE_SIZE)], "page"))
    options.append(_button("随机换一件", "random"))
    options.append(_button("返回", "questions"))
    return {"option_content": "想问哪件货？", "option_list": options}


func _questions() -> Dictionary:
    var label := EconomyPriceUtils.get_goods_name(selected)
    var options: Array = entry.market_choices.duplicate(true)
    for choice in options:
        var step: Dictionary = choice.next
        while not step.is_empty():
            var reply: Dictionary = step.content[0]
            reply.str_from_func[0].params = [selected]
            if reply.has("custom_func"):
                reply.custom_func.params = [selected]
            step = step.get("next", {})
    options[0].oname = "直接打听（传闻）"
    options[1].oname = "付费打听（核实）"
    var title := label + " · 想怎么打听？"
    if goods.size() > 1:
        options.append(_button("换件货问问", "list"))
    options.append(_button("返回", "back"))
    return {"option_content": title, "option_list": options}
