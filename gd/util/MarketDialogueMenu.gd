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
        "route":
            return _summary_page("这一路的行情", DialogueCustomUtils.market_route_summary_text(entry.market_source))
        "shortage":
            return _summary_page("最近紧缺的货", DialogueCustomUtils.market_shortage_summary_text(entry.market_source))
        "direct_sell":
            return _direct_sell_page()
        "direct_sell_commit":
            return _direct_sell_commit(str(option.get("goods", "")))
    return _questions()


func _summary_page(title: String, body: String) -> Dictionary:
    return {
        "option_content": title + "
" + body,
        "option_list": [
            _button("问指定货", "list"),
            _button("返回上一层", "questions"),
            _button("返回", "back"),
        ],
    }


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
    var scope_hint := "沿途见闻价" if str(entry.get("market_source", "")) == "convoy" else "沿途行情方向"
    var seen = DialogueCustomUtils._sightings()
    if seen is Dictionary and seen.has(selected):
        scope_hint = DialogueCustomUtils._seen_prefix(seen[selected]) + LocationUtils.get_location_name_by_location_code(seen[selected].code)
    elif entry.market_source == "convoy":
        scope_hint = "来源城行情"
    options[0].oname = "直接打听（免费传闻）"
    options[1].oname = "付费打听（核实 · %d~%d德里 · %s）" % [
        EconomyIntelConstants.PAID_FEE_MIN, EconomyIntelConstants.PAID_FEE_MAX, scope_hint
    ]
    var title := label + " · 打听行情（先看范围再决定是否付费）"
    if goods.size() > 1:
        options.append(_button("问指定货（换件货）", "list"))
    options.append(_button("问这一路", "route"))
    options.append(_button("问最近缺什么", "shortage"))
    options.append(_button("我有东西要卖（卖给本城/本村）", "direct_sell"))
    options.append(_button("返回", "back"))
    return {"option_content": title, "option_list": options}


func _direct_sell_page() -> Dictionary:
    var _loc: String = str(WSData.current_location_code) if WSData != null else ""
    if _loc.is_empty():
        return _summary_page("本地直卖", "当前不在可交易的城村范围内。")
    var _bag_counts: Dictionary = {}
    if WSData != null and WSData.has_method("get_my_goods"):
        for _g in WSData.get_my_goods():
            if _g is Dictionary:
                var _u: String = str(_g.get("uid", ""))
                _bag_counts[_u] = int(_bag_counts.get(_u, 0)) + maxi(int(_g.get("count", 1)), 1)
    var _menu: Dictionary = EconomyLocalDirectTradeUtils.build_dialogue_direct_sell_menu(
        EconomyMarketBgUtils.get_state(), _loc, _bag_counts
    )
    var _opts: Array = []
    var _lines: PackedStringArray = [str(_menu.get("title", "本地直卖"))]
    for _it in _menu.get("items", []):
        var _u: String = str(_it.get("goods_uid", ""))
        var _nm: String = str(_it.get("goods_name", _u))
        var _dq: int = int(_it.get("deliverable_qty", 0))
        var _pay: int = int(_it.get("total_payout", 0))
        if _dq > 0:
            _opts.append(_button("本地全卖 %s ×%d（%d德里）" % [_nm, _dq, _pay], "direct_sell_commit", _u))
        var _rumor: String = str(_it.get("remote_rumor", ""))
        if not _rumor.is_empty():
            _lines.append(_rumor)
    if _opts.is_empty():
        _lines.append("背包里暂无本地买家急收的货物。")
    _opts.append(_button("返回上一层", "questions"))
    _opts.append(_button("返回", "back"))
    return {"option_content": "\n".join(_lines), "option_list": _opts}


func _direct_sell_commit(_uid: String) -> Dictionary:
    var _loc: String = str(WSData.current_location_code) if WSData != null else ""
    var _qty: int = EconomyLocalDirectTradeUtils._count_ws_bag_goods(_uid)
    var _res: Dictionary = EconomyLocalDirectTradeUtils.commit_direct_sell(
        EconomyMarketBgUtils.get_state(), _loc, _uid, _qty, {}, "", "", {"sync_ws_player": true}
    )
    var _msg: String = str(_res.get("summary_line", "交易未成交。")) if bool(_res.get("ok", false)) else "本地买家当前余额或库存不足，未成交。"
    return _summary_page("本地直卖结果", _msg)
