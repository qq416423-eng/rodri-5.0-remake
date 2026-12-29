extends RefCounted

# 每次打开对话独立保存页码和货物，不改写多人共用的静态对白。
const PAGE_SIZE := 3
const TALK := DialogueConstants.OPTION_TYPE_ENUM.TALK

var entry: Dictionary
var goods: Array = []
var selected := ""
var page := 0
var bulk_page := 0
const Buy = preload("res://gd/util/EconomyLocalPurchaseUtils.gd")
const Market = preload("res://gd/constant/EconomyMarketBgConstants.gd")
const Direct = preload("res://gd/util/EconomyLocalDirectTradeUtils.gd")
const CaravanUtils = preload("res://gd/util/EconomySelfCaravanUtils.gd")
const SquadSupplyUtils = preload("res://gd/util/EconomySquadSupplyUtils.gd")
const EvoUtils = preload("res://gd/util/EconomyLocalEvolutionUtils.gd")
const Pilot1B = preload("res://gd/util/EconomyMarketPilot1BUtils.gd")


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


# 按钮文案安全限宽（DialogueOptionButton 可用宽 240px，18px 等宽中文每字 18px、ASCII 9px）
static func _fit_btn_label(label: String, max_px: float = 216.0) -> String:
    var acc: float = 0.0
    var out := ""
    for i in range(label.length()):
        var ch := label.substr(i, 1)
        var w: float = 9.0 if ch.unicode_at(0) < 128 else 18.0
        if acc + w > max_px:
            if out.length() >= 1:
                return out.substr(0, maxi(1, out.length() - 1)) + "…"
            return out
        acc += w
        out += ch
    return out


static func _format_caravan_error(res: Dictionary) -> String:
    var reason := str(res.get("reason", ""))
    match reason:
        "insufficient_cash":
            return "现金不足（需要 %d 德里，当前 %d 德里）。" % [int(res.get("need", 350)), int(res.get("have", 0))]
        "market_disabled":
            return "本地市场暂未开放，暂时无法组建商队。"
        "invalid_origin":
            return "当前地点不支持发车，请前往城村据点。"
        "invalid_destination":
            return "暂未找到合适的直达商路目的地。"
        "unsupported_goods":
            return "此地暂无可装载的主营货源。"
        "insufficient_source_assets":
            return "本地货栈当前存货不足，稍后再试。"
        "missing_requirements":
            return "未满足发车条件，请确认领队与据点状态。"
        "ws_deduct_failed":
            return "扣除发车经费失败，请检查手头现金。"
        _:
            return "暂时无法组建商队，请稍后再试。"


static func _format_delegation_error(reason: String) -> String:
    match reason:
        "market_disabled":
            return "本地市场暂未开放，暂时无法开启托管。"
        "no_active_delegation":
            return "当前据点没有正在运行的托管。"
        "":
            return "暂时无法开启托管，请稍后再试。"
        _:
            if reason.unicode_at(0) > 127:
                return reason
            return "暂时无法开启托管，请确认现金与据点状态。"


static func _caravan_route_label(cart: Dictionary) -> String:
    var orig := Direct.get_location_display_name(str(cart.get("origin_loc", "")))
    var dest := Direct.get_location_display_name(str(cart.get("dest_loc", CaravanUtils._default_dest_for(str(cart.get("origin_loc", ""))))))
    return "%s→%s" % [orig, dest]


func _button(label: String, action: String, uid: String = "") -> Dictionary:
    return {"otype": TALK, "oname": _fit_btn_label(label), "market_action": action, "goods": uid}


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
        "local_trade":
            return {"option_content": "想买点什么，还是有货要卖？", "option_list": [
                _button("本地收购与提货", "bulk"), _button("我有东西要卖", "direct_sell"), _button("返回", "questions")]}
        "local_manage":
            var choices := [_button("自建商队", "self_caravan"), _button("地方生计与托管", "local_evolution")]
            if Direct.is_village_code(Direct.current_trade_location()):
                choices.append(_button("本地募兵池", "village_recruit"))
            choices.append(_button("返回", "questions"))
            return {"option_content": "要托付哪件事？", "option_list": choices}
        "bulk", "bulk_next":
            if option.market_action == "bulk_next":
                bulk_page = (bulk_page + 1) % ceili(float(Market.CORE_GOODS.size()) / PAGE_SIZE)
            return _bulk_list()
        "bulk_detail":
            return _bulk_detail(option.goods)
        "bulk_orders":
            return _bulk_orders(int(option.get("start", 0)))
        "bulk_terms":
            return _bulk_terms(option.goods)
        "bulk_confirm":
            return _bulk_confirm(option)
        "bulk_place", "bulk_collect", "bulk_cancel", "bulk_auto_renew":
            return _bulk_execute(option)
        "direct_sell":
            return _direct_sell_page()
        "direct_sell_commit":
            return _summary_page("本地直卖结果", sell_quote(option))
        "self_caravan":
            return _self_caravan_page()
        "self_caravan_config":
            return _contract_page(option)
        "self_caravan_sign":
            return _summary_page("指定商路", _sign_contract(option))
        "local_evolution_forge":
            return _forge_page(option)
        "self_caravan_hire":
            if option.has("hire_seq") and not _current_hire_offer(option):
                return _summary_page("自建商队结果", "这次雇车确认已过期，请在出发地重新选择。")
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
            return _summary_page("自建商队", "已安排常跑，自动车会逐趟重新询价。" if enabled else "请在出发地确认商队已经返回且尚未召回。")
        "self_caravan_directive":
            var _cid := str(option.get("caravan_id", ""))
            var _ndir := str(option.get("directive", "steady_profit"))
            var _dres := CaravanUtils.set_caravan_directive(EconomyMarketBgUtils.get_state(), _cid, _ndir)
            return _summary_page("商队策略", ("已切换为：" + str(_dres.get("label", ""))) if _dres.get("ok", false) else "未能切换策略，请确认商队仍在运转。")
        "self_caravan_recall_all":
            return _summary_page("召回全部商队", _recall_all_caravans())
        "village_recruit":
            return _village_recruit_page()
        "village_recruit_commit":
            return _summary_page("本地募兵结果", _commit_village_recruit())
        "local_evolution":
            return _local_evolution_page()
        "local_evolution_delegate":
            return _summary_page("30天静默托管", _start_local_delegation(int(option.get("budget", 800))))
        "local_evolution_stop":
            return _summary_page("停用地方托管", _stop_local_delegation())
        "local_evolution_auto_renew":
            var _en := bool(option.get("auto_renew", true))
            var _r := EvoUtils.set_delegation_auto_renew(EconomyMarketBgUtils.get_state(), Direct.current_trade_location(), _en)
            return _summary_page("托管自动续签", ("已开启到期自动续签 30 天。" if _en else "已关闭到期自动续签。") if _r.get("ok", false) else "此地暂无进行中的托管。")
    return _questions()


func _summary_page(title: String, body: String) -> Dictionary:
    return {
        "option_content": title + "\n" + body,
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
    options[0].oname = "直接打听（免费）"
    options[1].oname = _fit_btn_label("付费核实（%d~%d德里）" % [
        EconomyIntelConstants.PAID_FEE_MIN, EconomyIntelConstants.PAID_FEE_MAX
    ])
    var title := "%s · 打听行情\n付费核实范围：%s" % [label, scope_hint]
    if goods.size() > 1:
        options.append(_button("问指定货", "list"))
    options.append(_button("问这一路", "route"))
    options.append(_button("问最近缺什么", "shortage"))
    if not EconomyLocalDirectTradeUtils.current_trade_location().is_empty():
        options.append(_button("本地买卖", "local_trade"))
        options.append(_button("商队与地方" if Direct.is_village_code(Direct.current_trade_location()) else "商队与托管", "local_manage"))
    options.append(_button("返回", "back"))
    return {"option_content": title, "option_list": options}


func _direct_sell_page() -> Dictionary:
    var loc := Direct.current_trade_location()
    var opts := sale_options(loc)
    var title := "按下方报价即可卖出；带「急」字含商路受阻急收加价。" if not opts.is_empty() else "眼下没有能收这批货的买家。"
    opts.append(_button("返回上一层", "local_trade"))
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
        var names := {"": "合收"}
        if pv.allocations.size() > 1:
            for part in pv.allocations:
                names[part.buyer_id] = part.buyer_name
        else:
            names[""] = pv.allocations[0].buyer_name
        if qty > 1 and pv.deliverable_qty == qty:
            names["keep"] = "留一件"
        for key in names:
            var buyer: String = "" if key == "keep" else key
            var quote := Direct.preview_direct_sell(state, loc, uid, qty - 1 if key == "keep" else qty, buyer)
            if quote.deliverable_qty <= 0:
                continue
            var short_buyer: String = str(names[key])
            if short_buyer.length() > 4:
                short_buyer = short_buyer.substr(0, 4)
            var label := "%s %s×%d +%d" % [short_buyer, EconomyMarketBgConstants.GOODS_LABEL[uid], quote.deliverable_qty, quote.total_payout]
            if quote.urgency_premium > 0:
                label += " 急"
            var btn := _button(label, "direct_sell_commit", uid)
            btn["preview"] = quote
            btn["buyer"] = buyer
            btn["serial"] = int(ledger.get("serial", 0))
            btn["have"] = qty
            opts.append(btn)
    return opts


func sell_quote(option: Dictionary) -> String:
    var pv: Dictionary = option.get("preview", {})
    var msg := "买家、位置或货物有变化，请重新询价。"
    if pv.is_empty() or pv.location_code != Direct.current_trade_location() or Direct._count_ws_bag_goods(pv.goods_uid) != option.have:
        return msg
    var state := EconomyMarketBgUtils.get_state()
    var serial := int(state.get("local_ledgers", {}).get(pv.location_code, {}).get("serial", 0))
    if serial != option.serial or not state.enabled:
        return msg
    var result := Direct.commit_direct_sell(state, pv.location_code, pv.goods_uid, pv.requested_qty, pv, option.buyer, "player_%d" % serial, {"sync_ws_player": true})
    if not result.ok:
        return msg
    state.local_ledgers[pv.location_code]["serial"] = serial + 1
    var bonus_txt := "（含急收加价 %d）" % int(pv.get("urgency_premium", 0)) if int(pv.get("urgency_premium", 0)) > 0 else ""
    return "已卖出%d件，收到%d德里%s。" % [result.delivered_qty, result.payout, bonus_txt]


func _self_caravan_page() -> Dictionary:
    var summary := CaravanUtils.get_active_caravans_summary()
    var loc := Direct.current_trade_location()
    var state := EconomyMarketBgUtils.get_state()
    var hire := _button("雇领队发商队(350)", "self_caravan_hire")
    hire.merge(_hire_offer(state, loc))
    var opts := [hire, _button("指定货物与路线", "self_caravan_config")]
    var route_hint := ""
    if not loc.is_empty():
        var dest := CaravanUtils._default_dest_for(loc)
        var route_text := "%s→%s" % [Direct.get_location_display_name(loc), Direct.get_location_display_name(dest)]
        route_hint = "\n自动选线，备选：%s（含本金300、车马50）" % route_text
        if Pilot1B.is_route_disrupted(state, loc, dest, int(WSData.system_counter)):
            route_hint += "｜注意：此路近期受阻，建议配分队护送"
    var urgent: Dictionary = state.get("event_shortage", {})
    if not urgent.is_empty() and Direct._uncovered(urgent) > 0 and WSData.system_counter <= urgent.until_day:
        route_hint += "\n%s%s，缺%s×%d，至第%d天。当地买家有余款才加价。" % [Direct.get_location_display_name(urgent.to), EconomyOrderUtils.get_urgent_kind_text(urgent.kind), Market.GOODS_LABEL[urgent.goods_uid], Direct._uncovered(urgent), urgent.until_day]
    for cart in state.get(CaravanUtils.CARAVANS_KEY, {}).get("list", {}).values():
        var rlabel := _caravan_route_label(cart)
        if cart.status == "idle" and cart.leader_type == "hired" and cart.origin_loc == loc:
            for squad in WSData.team_node_info.values():
                if not is_instance_valid(squad) or not squad is MWTeam or not CaravanUtils.can_take_over_here(cart, squad, loc, true):
                    continue
                var sname := str(squad.json.get("team_name", "分队"))
                var assign := _button("%s接管商队" % sname, "self_caravan_assign")
                assign.caravan_id = cart.caravan_id
                assign.hero_uid = squad.json.appointed_leader_uid
                opts.append(assign)
        if cart.status == "idle" and cart.leader_type == "hero" and cart.origin_loc == loc and cart.has("map_team_uid") and not cart.has("escort_uid") and not cart.get("recall_requested", false) and (not cart.get("trip_completed", false) or cart.get("standing_loop", false)):
            var guard := _button("安排分队随车护送 · " + str(cart.leader_name), "self_caravan_guard")
            guard.caravan_id = cart.caravan_id
            opts.append(guard)
        if CaravanUtils.can_repeat_here(cart, loc):
            var button := _button("常跑 %s" % rlabel, "self_caravan_repeat")
            button.caravan_id = cart.caravan_id
            opts.append(button)
        var _cur_dir: String = str(cart.get("directive", "steady_profit"))
        var _next_dir: String = "express_sprint" if _cur_dir == "steady_profit" else ("safe_convoy" if _cur_dir == "express_sprint" else "steady_profit")
        var _next_lbl: String = "切急行抢市" if _next_dir == "express_sprint" else ("切重甲稳运" if _next_dir == "safe_convoy" else "切稳健保本")
        var _dbtn := _button("%s · %s" % [_next_lbl, rlabel], "self_caravan_directive")
        _dbtn.caravan_id = cart.caravan_id
        _dbtn["directive"] = _next_dir
        opts.append(_dbtn)
    opts.append(_button("召回全部商队", "self_caravan_recall_all"))
    opts.append(_button("返回上一层", "questions"))
    opts.append(_button("返回", "back"))
    return {
        "option_content": "【自建商队】默认跑一趟，返程后可结账或选常跑。%s\n%s" % [route_hint, summary],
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
    return {"option_content": content, "option_list": choices}


# 布告栏重绘会重建菜单实例。用出发地、游戏日和车号校验原按钮，不另存点击历史。
func _hire_offer(state: Dictionary, loc: String) -> Dictionary:
    return {"origin":loc, "hire_day":int(WSData.system_counter),
        "hire_seq":int(state.get(CaravanUtils.CARAVANS_KEY, {}).get("next_id", 1))}


func _current_hire_offer(option: Dictionary) -> bool:
    var current := _hire_offer(EconomyMarketBgUtils.get_state(), Direct.current_trade_location())
    for key in current:
        if option.get(key) != current[key]:
            return false
    return true


func _hire_self_caravan() -> String:
    var loc := Direct.current_trade_location()
    if loc.is_empty():
        return "当前不在可发车的城村据点。"
    var res := CaravanUtils.create_hired_caravan_from_ws(loc)
    if not bool(res.get("ok", false)):
        return _format_caravan_error(res)
    var loc_name := Direct.get_location_display_name(loc)
    var dest_name := Direct.get_location_display_name(CaravanUtils._default_dest_for(loc))
    return "已由雇佣领队在%s组队（自动选货，参考%s→%s，本金 300 德里），过日检查货源后出发。" % [loc_name, loc_name, dest_name]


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
        opts.append(_button("招2名乡勇(50德里)", "village_recruit_commit"))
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


func _local_evolution_page() -> Dictionary:
    var loc := Direct.current_trade_location()
    var state := EconomyMarketBgUtils.get_state()
    var summary := EvoUtils.get_location_evolution_summary(loc, state)
    var opts := []
    var opt400 := _button("30天托管(预算400)", "local_evolution_delegate")
    opt400["budget"] = 400
    opts.append(opt400)
    var opt800 := _button("30天托管(预算800)", "local_evolution_delegate")
    opt800["budget"] = 800
    opts.append(opt800)
    var _cur_del: Dictionary = EvoUtils.ensure_evolution_state(state).get("active_delegations", {}).get(loc, {})
    if bool(_cur_del.get("active", false)):
        var _ar_on: bool = bool(_cur_del.get("auto_renew", false))
        var _ar_btn := _button("关闭到期自动续签" if _ar_on else "开启到期自动续签", "local_evolution_auto_renew")
        _ar_btn["auto_renew"] = not _ar_on
        opts.append(_ar_btn)
    var missed_reason: String = str(state.get("local_ledgers", {}).get(loc, {}).get("missed_cloth_reason", ""))
    if loc == Market.LOC_LIGHT_VILLAGE and not missed_reason.is_empty():
        opts.append(_button("买走积布腾仓复工", "bulk_detail", Market.GOODS_LINEN))
    opts.append(_button("停用托管并领收据", "local_evolution_stop"))
    opts.append(_button("返回上一层", "questions"))
    opts.append(_button("返回", "back"))
    return {
        "option_content": "【地方生计与30天放权】日常不弹窗，可随时查看或停用。\n" + summary,
        "option_list": opts,
    }


func _start_local_delegation(budget: int = 800) -> String:
    var loc := Direct.current_trade_location()
    var res := EvoUtils.enable_location_delegation_from_ws(loc, budget, 30)
    if not bool(res.get("ok", false)):
        return "未能开启托管：%s" % _format_delegation_error(str(res.get("reason", "")))
    var loc_name := Direct.get_location_display_name(loc)
    return "已为%s开启 30 天静默托管（预算上限 %d 德里），日常不弹窗，可随时回来查看演进或停用。" % [loc_name, int(res.get("budget", budget))]


func _stop_local_delegation() -> String:
    var loc := Direct.current_trade_location()
    var res := EvoUtils.stop_location_delegation_from_ws(loc)
    if not bool(res.get("ok", false)):
        return "当前据点没有正在运行的托管。"
    return "已停用托管。累计运行 %d 天，进货支出 %d 德里，返还余额 %d 德里。" % [
        int(res.days_run), int(res.spent), int(res.refund)
    ]


func _bulk_list() -> Dictionary:
    var loc := Direct.current_trade_location()
    var state := EconomyMarketBgUtils.get_state()
    if loc.is_empty() or not state.enabled:
        return _summary_page("本地收购", "请先到当地市集。")
    var opts := []
    var choices: Array = Market.CORE_GOODS.duplicate()
    var specialty := Buy._specialty(loc)
    if specialty in choices:
        choices.erase(specialty)
        choices.push_front(specialty)
    var start := bulk_page * PAGE_SIZE
    var title := "%s · 收购与提货" % Direct.get_location_display_name(loc)
    var waiting := []
    for uid in choices:
        var n := Buy._pickup_qty(state, loc, uid)
        if n > 0:
            waiting.append("%s×%d" % [Market.GOODS_LABEL[uid], n])
    if not waiting.is_empty():
        title += "\n待提货　" + "、".join(waiting)
    for uid in choices.slice(start, start + PAGE_SIZE):
        var p := Buy.preview(state, loc, uid)
        var tag := "现货%d" % p.spot if p.spot > 0 else ("可留价" if p.can_supply else "暂缺")
        if not p.own.is_empty():
            tag = "已收%d/%d" % [p.own.filled_qty, p.own.qty]
        if p.ready > 0:
            tag = "提货%d" % p.ready
        opts.append(_button("%s · %s" % [Market.GOODS_LABEL[uid], tag], "bulk_detail", uid))
    if not Buy.list_orders(state).is_empty():
        opts.append(_button("我的收购单", "bulk_orders"))
    opts.append(_button("换一页 %d/%d" % [bulk_page + 1, ceili(float(choices.size()) / PAGE_SIZE)], "bulk_next"))
    opts.append(_button("返回", "local_trade"))
    return {"option_content": title, "option_list": opts}


func _purchase_button(label: String, quote: Dictionary, kind: String) -> Dictionary:
    var button := _button(label, "bulk_confirm", quote.uid)
    button.quote = quote
    button.kind = kind
    return button


func _bulk_detail(uid: String) -> Dictionary:
    var loc := Direct.current_trade_location()
    var state := EconomyMarketBgUtils.get_state()
    var p := Buy.preview(state, loc, uid)
    if p.is_empty():
        return _bulk_list()
    var goods_name: String = Market.GOODS_LABEL[uid]
    var lines := ["%s · %s　市价%d德里/件" % [Direct.get_location_display_name(loc), goods_name, p.price]]
    var sources := []
    for seller in p.sources:
        sources.append("%s%d件" % [seller.label, seller.qty])
    if not sources.is_empty():
        lines.append("可售：" + "、".join(sources))
    elif p.regional:
        lines.append("眼下没余货。庄户开工后可从本地新货里留一份。")
    elif p.can_supply:
        lines.append("暂时没货，可留价等下一批。")
    else:
        lines.append("本地没有多余的货，也无人接这笔预订。")
    if p.competition > 0:
        lines.append("同行已出到市价或更高，还要%d件。" % p.competition)
    # 展示该货近 2 条本地成交记录，让玩家看清来源与动向
    var ledger_events: Array = state.get("local_ledgers", {}).get(loc, {}).get("events", [])
    var recent_hits := []
    for i in range(ledger_events.size() - 1, -1, -1):
        var ev = ledger_events[i]
        var txt: String = str(ev.get("text", ev)) if ev is Dictionary else str(ev)
        if goods_name in txt:
            recent_hits.append(txt)
            if recent_hits.size() >= 2:
                break
    if not recent_hits.is_empty():
        lines.append("近期成交：" + "；".join(recent_hits))
    var opts := []
    if p.ready > 0:
        var pickup := _button("提走%d件" % p.ready, "bulk_collect", uid)
        pickup.quote = p
        opts.append(pickup)
    if not p.own.is_empty():
        var own_price := int(p.own.get("unit_price", p.price))
        lines.append("第%d天收市截止，已收%d/%d件，余款%d德里（留价%d）。" % [p.own.expire_day, p.own.filled_qty, p.own.qty, p.own.escrow_cash, own_price])
        if own_price < p.price:
            lines.append("提示：当前市价已涨过留价，货主暂不交货，可撤单重挂。")
        if p.own.get("local_purchase", false):
            var _ar_on: bool = bool(p.own.get("auto_renew", false))
            var ar_btn := _button("自动续期：开" if _ar_on else "自动续期：关", "bulk_auto_renew", uid)
            ar_btn.quote = p
            ar_btn["enable_auto_renew"] = not _ar_on
            opts.append(ar_btn)
            var cancel := _button("撤回余单，退%d" % p.own.escrow_cash, "bulk_cancel", uid)
            cancel.quote = p
            opts.append(cancel)
    elif p.ready == 0:
        if p.full:
            lines.append("柜台已满，等有人结单再来。")
        elif p.can_supply:
            if p.spot > 0:
                opts.append(_purchase_button("现买%d件" % p.spot, p, "spot"))
            if p.spot > 1:
                opts.append(_purchase_button("只买一件", p, "one"))
            if p.spot >= 4:
                opts.append(_purchase_button("买四件", p, "four"))
            if p.spot < Buy.LOT_SIZE:
                opts.append(_button("留价，分批凑货", "bulk_terms", uid))
    opts.append(_button("返回收购", "bulk"))
    return {"option_content": "\n".join(lines), "option_list": opts}


func _bulk_orders(start: int) -> Dictionary:
    var orders := Buy.list_orders(EconomyMarketBgUtils.get_state())
    var lines := ["我的收购单 · 提货、撤单要在下单地办理"]
    var options := []
    var loc := Direct.current_trade_location()
    if start >= orders.size():
        start = 0
    for order in orders.slice(start, start + PAGE_SIZE):
        var name: String = Market.GOODS_LABEL.get(order.uid, order.uid)
        var status_txt := "待提%d件" % order.ready if order.ready > 0 else "凑货中"
        var line := "%s · %s %s" % [Direct.get_location_display_name(order.loc), name, status_txt]
        if order.held > 0:
            line += "，还押%d德里，第%d天截止" % [order.held, order.expiry]
        lines.append(line)
        if loc == order.loc:
            options.append(_button("办理" + name, "bulk_detail", order.uid))
    if orders.size() > PAGE_SIZE:
        var more := _button("下一页", "bulk_orders")
        more.start = start + PAGE_SIZE
        options.append(more)
    options.append(_button("返回收购", "bulk"))
    return {"option_content": "\n".join(lines), "option_list": options}


func _bulk_terms(uid: String) -> Dictionary:
    var p := Buy.preview(EconomyMarketBgUtils.get_state(), Direct.current_trade_location(), uid)
    if p.is_empty() or p.full or not p.own.is_empty() or p.ready > 0 or not p.can_supply:
        return _bulk_detail(uid)
    var opts := []
    if p.spot < 4:
        opts.append(_purchase_button("按市价凑四件", p, "small"))
    opts.append(_purchase_button("按市价凑八件", p, "standard"))
    opts.append(_purchase_button("加一成凑八件", p, "express"))
    opts.append(_button("返回报价", "bulk_detail", uid))
    var body := "%s · 今日%d德里/件，加一成出到%d。\n出价高的先收，同价先到先得。涨过留价，货主可不卖。第%d天收市退余款。" % [Market.GOODS_LABEL[uid], p.price, p.express, p.expiry]
    return {"option_content": body, "option_list": opts}


func _bulk_confirm(option: Dictionary) -> Dictionary:
    var p: Dictionary = option.quote
    var immediate: bool = option.kind in ["spot", "one", "four"]
    var qty := Buy.quantity(p, option.kind)
    var unit: int = p.express if option.kind == "express" else p.price
    var total := qty * unit
    var info := "%s · %s%d件，每件%d德里。\n" % [Direct.get_location_display_name(p.loc), Market.GOODS_LABEL[p.uid], qty, unit]
    info += "当场交钱提货，成交多少付多少。" if immediate else "先押全款，第%d天收市退余款。可先提一部分，余货仍在此地收取，不保证收齐。" % p.expiry
    var cash: int = WSData.get_player_money()
    var opts := []
    if cash >= total:
        info += "\n手头%d，付后还余%d德里。" % [cash, cash - total]
        var commit := option.duplicate(true)
        commit.market_action = "bulk_place"
        commit.oname = ("支付%d德里" if immediate else "托管%d德里") % total
        opts.append(commit)
    else:
        info += "\n共需%d德里，还差%d。" % [total, total - cash]
    opts.append(_button("重新询价", "bulk_detail", p.uid))
    return {"option_content": info, "option_list": opts}


func _bulk_execute(option: Dictionary) -> Dictionary:
    var state := EconomyMarketBgUtils.get_state()
    var p: Dictionary = option.quote
    var info := "报价、库存或地点已变，请重新询价。"
    var name: String = Market.GOODS_LABEL[p.uid]
    var at_loc: bool = p.loc == Direct.current_trade_location()
    if option.market_action == "bulk_collect":
        if at_loc:
            var received := Buy.collect(state, p.loc, p.uid)
            info = "提走%s%d件，已放进背包。" % [name, received.qty] if received.ok else "背包未能收货或柜台已无待提货。"
    elif option.market_action == "bulk_auto_renew":
        if at_loc and not p.own.is_empty():
            var _want: bool = bool(option.get("enable_auto_renew", true))
            var _r := Buy.set_bid_auto_renew(state, str(p.own.bid_id), _want)
            info = ("已为%s收购单开启到期自动续期（市价未超留价时自动续约）。" % name) if (_r.ok and _want) else (("已关闭%s收购单自动续期。" % name) if _r.ok else "收购单状态已变化。")
    elif option.market_action == "bulk_cancel":
        if at_loc and not p.own.is_empty():
            var result := Buy.cancel(state, p.loc, p.own.bid_id)
            if result.ok:
                info = "未成交部分已撤回，退回%d德里。已经收下的货仍归你。" % result.refund
            else:
                info = "该收购单已结清或状态已变化。"
    elif at_loc and p == Buy.preview(state, p.loc, p.uid):
        var result := Buy.place(state, p, option.kind)
        if result.ok:
            var parts := []
            for seller in result.sellers:
                parts.append("%s%d件" % [seller, result.sellers[seller]])
            info = "已收%s%d件，实付%d德里。" % [name, result.filled, result.paid]
            if not parts.is_empty():
                info += "\n" + "、".join(parts)
            if result.taken > 0:
                info += "，已入背包。"
            elif result.filled > 0:
                info += "，可在这里提货。"
            if result.held > 0:
                info += "\n余款%d德里在柜台，第%d天收市自动退回未用款。" % [result.held, result.expiry]
        elif result.get("reason") == "insufficient_cash":
            info = "手头的钱不够，未下单。"
    return {"option_content": info, "option_list": [_button("查看这笔货", "bulk_detail", p.uid), _button("返回收购", "bulk")]}

# 参数随按钮传递，市集刷新后不依赖旧菜单实例。
func _contract_page(option: Dictionary) -> Dictionary:
    var loc := Direct.current_trade_location()
    if loc == Direct.LOC_SKAR or loc.is_empty():
        return _summary_page("指定商路", "请在大陆城村配置陆路商队。")
    var cities := Market.CITY_LOCATIONS.duplicate()
    cities.erase(Direct.get_reference_market_code(loc))
    var choices := [cities, Market.CORE_GOODS, [300, 600, 1200], ["steady_profit", "express_sprint", "safe_convoy"]]
    var indices: Array = option.get("indices", [0, 0, 0, 0]).duplicate()
    var dest: String = cities[indices[0]]
    var uid: String = Market.CORE_GOODS[indices[1]]
    var capital: int = choices[2][indices[2]]
    var strategy: String = choices[3][indices[3]]
    var opts := []
    for i in range(4):
        var btn := _button(["换目的地", "换货物", "换本金", "换策略"][i], "self_caravan_config")
        btn.indices = indices.duplicate()
        btn.indices[i] = (int(indices[i]) + 1) % choices[i].size()
        opts.append(btn)
    var sign := _button("确认出资%d" % (capital + 50), "self_caravan_sign")
    sign.merge(_hire_offer(EconomyMarketBgUtils.get_state(), loc))
    sign.merge({"dest":dest, "cargo":uid, "capital":capital, "strategy":strategy})
    opts.append(sign)
    opts.append(_button("返回商队", "self_caravan"))
    var st := EconomyMarketBgUtils.get_state()
    var src := Direct.get_reference_market_code(loc)
    var free := EconomyStage2MarketUtils.get_sellable_stock(st, Market.NODE_PRIMARY_ACTOR[src], uid)
    var price := CaravanUtils.wholesale_cost(EconomyMarketBgUtils.get_node_unit_price(st, src, uid), Market.REF_PRICE[uid], free)
    var quote := Direct.preview_direct_sell(st, dest, uid, 1)
    var hint := "道路中断" if Pilot1B.is_route_disrupted(st, src, dest, WSData.system_counter) else "今日买家出价%d" % int(quote.total_payout)
    return {"option_content":"%s → %s · %s · 本金%d，车马50\n%s · 产地余量%d件，单价%d，%s（未扣运费）。固定路线无利待发，可召回。" % [Direct.get_location_display_name(loc), Market.LOCATION_LABEL[dest], Market.GOODS_LABEL[uid], capital, CaravanUtils.get_directive_label(strategy), maxi(free - 1, 0), price, hint], "option_list":opts}


func _sign_contract(o: Dictionary) -> String:
    if not _current_hire_offer(o) or o.cargo not in Market.CORE_GOODS or o.capital not in [300,600,1200] or o.dest == Direct.get_reference_market_code(o.origin):
        return "请在出发地重新选择。"
    var res := CaravanUtils.create_hired_caravan_from_ws(o.origin, o.dest, "", o.capital)
    if not res.ok:
        return _format_caravan_error(res)
    var cart: Dictionary = res.caravan
    cart.fixed_contract = true
    cart.goods_uid = o.cargo
    cart.buy_cap = int(Market.REF_PRICE[o.cargo] * 1.25)
    cart.price_floor = roundi(Market.REF_PRICE[o.cargo] * 0.75)
    CaravanUtils.set_caravan_directive(EconomyMarketBgUtils.get_state(), cart.caravan_id, o.strategy)
    return "已签约。过日核算货源和运费，首趟回城可选常跑。"


func _forge_page(o: Dictionary) -> Dictionary:
    var loc := Direct.current_trade_location()
    var state := EconomyMarketBgUtils.get_state()
    if loc not in Market.CITY_LOCATIONS or not state.get("enabled", false):
        return _summary_page("铁匠行会", "请到大陆城市签约。")
    var guild: Dictionary = EconomyLocalEvolutionUtils.ensure_evolution_state(state).guilds
    var period := maxi(0, int(WSData.system_counter) - 1) / 10
    var key := "forge_" + loc
    var busy := int(guild.get(key, {}).get("period", -1)) >= period
    var price := 3 * BSOhSwordData.PRICE_3
    if o.get("confirm_at", "") == loc and not busy and WSData.update_money(-price, true):
        # 各城每旬独立排产，预留两份民用农具。
        var batch := EconomyLocalEvolutionUtils.request_blacksmith_guild_batch(state, 3, 2, loc)
        if batch.delivered_swords != 3:
            WSData.update_money(price, true)
            return _summary_page("铁匠行会", "铁料不足，已退还订金。")
        state.actors[Market.NODE_PRIMARY_ACTOR[loc]].cash += price
        state.player_net_cash_out += price
        EconomyMarketBgUtils._add_goods_to_bag("oh_sword_0001", 3)
        return _summary_page("铁匠行会", "已收单手剑三把，农具照常交付。")
    var opts := [_button("返回", "back")]
    if not busy and WSData.get_player_money() >= price:
        var btn := _button("订三把单手剑", "local_evolution_forge")
        btn.confirm_at = loc
        opts.push_front(btn)
    return {"option_content":"本城每旬一批，预留两份农具，三把单手剑共%d德里。%s" % [price, "本旬已满。" if busy else ("钱不足。" if WSData.get_player_money() < price else "当场交货。")], "option_list":opts}
