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
        "self_caravan":
            return _self_caravan_page()
        "self_caravan_hire":
            return _summary_page("自建商队结果", _hire_self_caravan())
        "self_caravan_assign":
            var hero_uid := str(option.get("hero_uid", ""))
            var cart_id := str(option.get("caravan_id", ""))
            if not cart_id.is_empty() and CaravanUtils.assign_hero_uid_to_caravan(hero_uid, cart_id, "steady_profit", {}, true).ok:
                return _summary_page("自建商队", "已由分队接管。交接或结回商队后恢复原巡逻。")
            return _summary_page("自建商队", "未接管。请确认分队与待发商队仍在出发地，且没有其他差事。")
        "self_caravan_guard":
            return _guard_caravan_page(option)
        "self_caravan_repeat":
            var enabled := CaravanUtils.enable_repeat_here(str(option.get("caravan_id", "")))
            return _summary_page("自建商队", "已安排按原路线常跑。" if enabled else "请在出发地确认商队已经返回且尚未召回。")
        "self_caravan_recall_all":
            return _summary_page("召回全部商队", _recall_all_caravans())
        "village_recruit":
            return _village_recruit_page()
        "village_recruit_commit":
            return _summary_page("本地募兵结果", _commit_village_recruit())
        "local_evolution":
            return _local_evolution_page()
        "local_evolution_delegate":
            return _summary_page("30天静默托管", _start_local_delegation())
        "local_evolution_stop":
            return _summary_page("停用地方托管", _stop_local_delegation())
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
        options.append(_button("自建商队", "self_caravan"))
        if Direct.is_village_code(Direct.current_trade_location()):
            options.append(_button("本地募兵池", "village_recruit"))
        options.append(_button("地方生计与托管", "local_evolution"))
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
            if quote.urgency_premium > 0:
                label += "（含急收加价%d）" % quote.urgency_premium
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


const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const SquadSupplyUtils = preload("res://gd/util/EconomySquadSupplyUtils.gd")

func _self_caravan_page() -> Dictionary:
    var summary := CaravanUtils.get_active_caravans_summary()
    var opts := [_button("雇佣领队发一趟商队（350德里含车马）", "self_caravan_hire")]
    var loc := Direct.current_trade_location()
    for cart in EconomyMarketBgUtils.get_state().get(CaravanUtils.CARAVANS_KEY, {}).get("list", {}).values():
        if cart.status == "idle" and cart.leader_type == "hired" and cart.origin_loc == loc:
            for squad in WSData.team_node_info.values():
                if not is_instance_valid(squad) or not squad is MWTeam or not CaravanUtils.can_take_over_here(cart, squad, loc, true):
                    continue
                var label := "暂停巡逻并接管" if squad.json.get("behavior_data", {}).get("patrol_radius", 0) > 0 else "接管"
                var assign := _button("%s%s商队 %s" % [squad.json.get("team_name", "分队"), label, cart.caravan_id], "self_caravan_assign")
                assign.caravan_id = cart.caravan_id
                assign.hero_uid = squad.json.appointed_leader_uid
                opts.append(assign)
        if cart.status == "idle" and cart.leader_type == "hero" and cart.origin_loc == loc and cart.has("map_team_uid") and not cart.has("escort_uid") and not cart.get("recall_requested", false) and (not cart.get("trip_completed", false) or cart.get("standing_loop", false)):
            var guard := _button("安排分队随车护送 · " + str(cart.leader_name), "self_caravan_guard")
            guard.caravan_id = cart.caravan_id
            opts.append(guard)
        if CaravanUtils.can_repeat_here(cart, loc):
            var button := _button("照这趟常跑（%s · 余款%d）" % [cart.caravan_id, cart.working_cash], "self_caravan_repeat")
            button.caravan_id = cart.caravan_id
            opts.append(button)
    opts.append(_button("召回全部自建商队并结回余款", "self_caravan_recall_all"))
    opts.append(_button("返回上一层", "questions"))
    opts.append(_button("返回", "back"))
    return {
        "option_content": "【自建商队】默认跑一趟，返回出发地后可以结账或选择常跑。\n" + summary,
        "option_list": opts,
    }


func _guard_caravan_page(option: Dictionary) -> Dictionary:
    var loc := Direct.current_trade_location()
    var carts: Dictionary = EconomyMarketBgUtils.get_state().get(CaravanUtils.CARAVANS_KEY, {}).get("list", {})
    var cart: Dictionary = carts.get(option.get("caravan_id", ""), {})
    var leader := WSData.get_team_node(cart.get("map_team_uid", "")) as MWTeamVillager
    var content := "商队已出发或不在此地，请重新选择。"
    var choices := []
    if not loc.is_empty() and cart.get("origin_loc") == loc and cart.get("status") == "idle" and is_instance_valid(leader):
        content = "请把另一支有余粮的空闲分队带到出发地。护卫沿用自身兵粮，返乡后恢复原任务。"
        for squad in WSData.team_node_info.values():
            if not is_instance_valid(squad) or not squad is MWTeamVillager or not squad.can_guard_cart(leader, cart):
                continue
            var place: MWLocationBase = GlobalLocationData.get_location_node(loc)
            if not is_instance_valid(place) or minf(squad.global_position.distance_to(place.global_position), squad.global_position.distance_to(place.get_near_entrance_position(squad.global_position))) > 32:
                continue
            if option.has("guard_uid"):
                if squad.json.uid == option.guard_uid and squad.issue_field_order("escort", leader):
                    content = "%s已接下护送任务。可在大地图分队名单中结束护送。" % squad.json.team_name
                    break
            else:
                var choice := _button("%s · 随车护送" % squad.json.team_name, "self_caravan_guard")
                choice.caravan_id = cart.caravan_id
                choice.guard_uid = squad.json.uid
                choices.append(choice)
    choices.append(_button("返回商队", "self_caravan"))
    return {"option_content":content, "option_list":choices}


func _hire_self_caravan() -> String:
    var loc := Direct.current_trade_location()
    if loc.is_empty():
        return "当前不在可发车的城村据点。"
    var res := CaravanUtils.create_hired_caravan_from_ws(loc)
    if not bool(res.get("ok", false)):
        if str(res.get("reason", "")) == "insufficient_cash":
            return "现金不足（需要 %d 德里，当前 %d 德里）。" % [int(res.get("need", 350)), int(res.get("have", 0))]
        return "未能组建商队：%s" % str(res.get("reason", "unknown"))
    return "已由雇佣领队在 %s 组队，本金 300 德里，过日检查货源后出发。" % loc


func _recall_all_caravans() -> String:
    var res := CaravanUtils.recall_all_caravans_to_ws()
    return "已召回 %d 支，领回 %d 德里。另有 %d 支待返程或交接，请在出发地领取。" % [
        int(res.recalled_count), int(res.total_returned_cash), int(res.pending)
    ]


func _village_recruit_page() -> Dictionary:
    var loc := Direct.current_trade_location()
    if loc.is_empty() or not Direct.is_village_code(loc):
        return _summary_page("本地招募", "请在村庄内办理招募。")
    var state := EconomyMarketBgUtils.get_state()
    var info := SquadSupplyUtils.get_village_recruit_pool_status(state, loc)
    var rem := int(info.get("remaining_pool", 0))
    var opts := []
    if rem > 0:
        opts.append(_button("招募 2 名本地乡勇（50德里 · 剩余配额 %d）" % rem, "village_recruit_commit"))
    opts.append(_button("返回上一层", "questions"))
    opts.append(_button("返回", "back"))
    return {
        "option_content": "【本地共享募兵池】主队与分队共用此处剩余名额（当前剩余 %d 人），存读档不重置。" % rem,
        "option_list": opts,
    }


func _commit_village_recruit() -> String:
    var loc := Direct.current_trade_location()
    var res := SquadSupplyUtils.recruit_from_village_pool_to_ws(loc, 2, 25)
    if not bool(res.get("ok", false)):
        match str(res.get("reason", "")):
            "not_at_village": return "请在村庄内办理招募。"
            "team_full": return "队伍已满。"
            "no_local_troops": return "这里暂时没有可招募的新兵。"
        return "本地募兵池已空、现金不足或市场未开放。"
    return "已招募 %d 人，花费 %d 德里，本地剩余配额 %d。" % [
        int(res.get("recruited", 0)), int(res.get("spent", 0)), int(res.get("remaining_pool", 0))
    ]


const EvoUtils = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")

func _local_evolution_page() -> Dictionary:
    var loc := Direct.current_trade_location()
    var summary := EvoUtils.get_location_evolution_summary(loc)
    return {
        "option_content": "【地方生计与30天放权】\n" + summary,
        "option_list": [
            _button("开启 30 天静默托管（预算 800 德里 · 零日常弹窗）", "local_evolution_delegate"),
            _button("停用本地托管并查看收据", "local_evolution_stop"),
            _button("返回上一层", "questions"),
            _button("返回", "back"),
        ],
    }


func _start_local_delegation() -> String:
    var loc := Direct.current_trade_location()
    var res := EvoUtils.enable_location_delegation_from_ws(loc, 800, 30)
    if not bool(res.get("ok", false)):
        return "未能开启托管：%s" % str(res.get("reason", "unknown"))
    return "已为 %s 开启 30 天静默托管（预算上限 800 德里），日常不弹窗，可随时回来查看演进或停用。" % loc


func _stop_local_delegation() -> String:
    var loc := Direct.current_trade_location()
    var res := EvoUtils.stop_location_delegation_from_ws(loc)
    if not bool(res.get("ok", false)):
        return "当前据点没有正在运行的托管。"
    return "已停用托管。累计运行 %d 天，进货支出 %d 德里，返还余额 %d 德里。" % [
        int(res.days_run), int(res.spent), int(res.refund)
    ]
