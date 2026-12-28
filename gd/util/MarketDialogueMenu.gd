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
            return _summary_page("本地直卖结果", sell_quote(option))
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
    if not EconomyLocalDirectTradeUtils.current_trade_location().is_empty():
        options.append(_button("我有东西要卖", "direct_sell"))
    options.append(_button("返回", "back"))
    return {"option_content": title, "option_list": options}


const Direct = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")

func _direct_sell_page() -> Dictionary:
    var loc := Direct.current_trade_location()
    var opts := sale_options(loc)
    var title := "按下报价即可卖出" if not opts.is_empty() else "眼下没有能收这批货的买家。"
    opts.append(_button("返回上一层", "questions"))
    opts.append(_button("返回", "back"))
    return {"option_content": title, "option_list": opts}


func sale_options(loc: String) -> Array:
    var opts := []
    if loc.is_empty() or loc != Direct.current_trade_location():
        return opts
    var state := Direct.quote_state(EconomyMarketBgUtils.get_state())
    if not state.enabled:
        return opts
    var ledger := Direct.ensure_local_ledger(state, loc)
    for uid in EconomyMarketBgConstants.CORE_GOODS:
        var qty := Direct._count_ws_bag_goods(uid)
        if qty <= 0:
            continue
        var pv := Direct.preview_direct_sell(state, loc, uid, qty)
        if pv.deliverable_qty <= 0:
            continue
        var names := {"": "本地合收"}
        if pv.allocations.size() > 1:
            for part in pv.allocations:
                names[part.buyer_id] = part.buyer_name
        else:
            names[""] = pv.allocations[0].buyer_name
        if qty > 1 and pv.deliverable_qty == qty:
            names["keep"] = "留一件"
        for key in names:
            var buyer: String = "" if key == "keep" else key
            var quote := Direct.preview_direct_sell(state, loc, uid, qty-1 if key == "keep" else qty, buyer)
            if quote.deliverable_qty <= 0:
                continue
            var label := "%s · %s×%d  +%d" % [names[key], EconomyMarketBgConstants.GOODS_LABEL[uid], quote.deliverable_qty, quote.total_payout]
            var btn := _button(label, "direct_sell_commit", uid)
            btn["preview"] = quote
            btn["buyer"] = buyer
            btn["serial"] = int(ledger.get("serial",0))
            btn["have"] = qty
            opts.append(btn)
    return opts


func sell_quote(option: Dictionary) -> String:
    var pv: Dictionary = option.get("preview",{})
    var msg := "买家、位置或货物有变化，请重新询价。"
    if pv.is_empty() or pv.location_code != Direct.current_trade_location() or Direct._count_ws_bag_goods(pv.goods_uid) != option.have:
        return msg
    var state := EconomyMarketBgUtils.get_state()
    var serial := int(state.get("local_ledgers",{}).get(pv.location_code,{}).get("serial",0))
    if serial != option.serial or not state.enabled:
        return msg
    var result := Direct.commit_direct_sell(state, pv.location_code, pv.goods_uid, pv.requested_qty, pv, option.buyer, "player_%d" % serial, {"sync_ws_player":true})
    if not result.ok:
        return msg
    state.local_ledgers[pv.location_code]["serial"] = serial + 1
    return "已卖出%d件，收到%d德里。" % [result.delivered_qty,result.payout]
