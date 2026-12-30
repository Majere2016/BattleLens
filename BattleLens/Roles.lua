local _, BL = ...

BL.roleAliases = {
    ["真言术：盾"]={"真言术:盾"}, ["槌击"]={"重殴"}, ["大地震击"]={"地震术"},
    ["精灵之火"]={"精灵之火（野性）","精灵之火(野性)"},
}

-- Forever enchanted relics. Check only the equipped relic slot. A reset,
-- crit or other chance effect is never assumed to have fired.
local function relic(s)
    return s.gear.items and s.gear.items[18]
end
local STEADFAST,INFUSION,URGENCY,SWIFTNESS,TWINS=279247,279248,279249,279250,279251

-- No unit, cooldown or aura reads in these plans. Conditions stay visible
-- when the client only permits access to the out-of-combat character snapshot.
function BL.rolePlan(s, add)
    local gear, t = s.gear, s.talents
    if s.role == "heal" then
        if s.class == "PRIEST" then
            add("危急且无盾、无虚弱灵魂","真言术：盾")
            if t["神圣联结"] then add("给队友急救兼顾自己","快速治疗") end
            add("急救先抬单人血线","苦修","快速治疗","治疗术","次级治疗术")
            if s.aoe then add("同小队三人受伤，选该组","治疗祷言") end
            add("坦克接怪前，已有跳转就等","愈合祷言")
            add(gear.heal>=300 and "治疗加成高，小缺口等跳完" or "移动时补未覆盖的持续治疗","恢复")
            if not s.aoe then add("同小队三人受伤，选该组","治疗祷言") end
            add(t["圣光连祷"] and "血线稳定，穿插异名治疗回蓝" or "大缺口且能安全读条","强效治疗术","治疗术","次级治疗术")
            if s.race=="Human" then add("队友半血以下，解虚弱灵魂","神圣恩典") end
            if s.race=="Gnome" then add("坦克将承受大伤害时预放","应急方案") end
            add("昂贵治疗前节省法力","心灵专注")
        elseif s.class == "DRUID" then
            add("先覆盖持续掉血的坦克","回春术")
            add(relic(s)==SWIFTNESS and "迅捷神像，回春后可更常救急" or "有自己的回春或愈合时急救","迅捷治愈")
            if s.aoe then add("同小队三人受伤，选该组","野性成长") end
            add("单人掉血快，先抬再稳","愈合","治疗之触")
            add("单人危急，随后接治疗之触","自然迅捷")
            if not s.aoe then add("同小队三人受伤，选该组","野性成长") end
            add("大缺口且能安全读条","治疗之触")
            add("血线平稳，低蓝时回蓝","激活")
        elseif s.class == "PALADIN" then
            if s.aoe then add("同队多人掉血，随后接震击","圣光守望") end
            add(relic(s)==INFUSION and "灌注圣契加爆击，移动急救" or "移动急救或触发目标的守望","神圣震击")
            add(gear.heal >= 300 and "治疗加成高，小缺口先补" or "单人小缺口，省蓝补血","圣光闪现")
            add(t["圣光灌注"] and "灌注触发或单人大缺口" or "单人大缺口，预读治疗","圣光术")
            add("濒死且常规治疗来不及","圣疗术")
            if not s.aoe then add("同队多人掉血，随后接震击","圣光守望") end
            add("开怪前给指定主坦","圣光誓约")
        elseif s.class == "SHAMAN" then
            add("持续掉血，给治疗链首目标","激流")
            if s.aoe then add("多人聚拢，优先给有激流者","治疗链") end
            if relic(s)==URGENCY then add("紧迫图腾加爆击，短读条救急","次级治疗波") end
            add("单人急救，先拉回血线","次级治疗波","治疗波")
            add("单人危急，随后接治疗波","自然迅捷")
            if not s.aoe then add("多人聚拢，优先给有激流者","治疗链") end
            add("大缺口且能安全读条","治疗波")
            add("平稳时补回蓝护盾","水之护盾")
            add("小队低蓝时回蓝","法力之潮图腾")
        end
    elseif s.class == "DRUID" then
        if not add("变熊后远距离接怪","精灵之火") then add("接怪前先进入熊形态","巨熊形态","熊形态") end
        if s.aoe then add("群拉近身，轮换主目标","挥击") end
        add("单体叠至五层，快断时续","割伤")
        if relic(s)==TWINS and s.has("割伤") then add("双子神像，割伤重置后优先","原始撕咬") end
        add("近身稳仇恨，留怒应急","原始撕咬","槌击")
        add("普通怪追队友时拉回","低吼")
        add("重击前提前开减伤","树皮术")
        add("低血有怒，留怒回血","狂暴回复")
        add("近战群怪，压低攻击强度","挫志咆哮")
    elseif s.class == "WARRIOR" then
        add(gear.shield and "持盾进入坦克姿态" or "先换单手武器和盾牌","防御姿态")
        if s.aoe then add("群拉近身，降低攻击速度","雷霆一击") end
        if gear.shield then
            add("单体起手抢仇恨","盾牌猛击")
            add("物理重击前留怒格挡","盾牌格挡")
        end
        add("招架、躲闪或格挡后反击","复仇")
        add("叠破甲，稳住主目标","破甲攻击")
        add("普通怪追队友时拉回","嘲讽")
        if gear.shield then add("危险重击前减伤","盾墙") end
        add("濒危时撑高血量","破釜沉舟")
    elseif s.class == "PALADIN" then
        add(gear.shield and "开怪前提高仇恨" or "先换单手武器和盾牌","正义之怒")
        add("保持坦克圣印","愤怒圣印")
        if s.aoe then add("怪群近身，站稳铺地","奉献") end
        add(t["钢铁信条"] and "配合正义之怒维持减伤" or "近身建立仇恨","神圣打击")
        if s.has("愤怒圣印") then add("愤怒圣印下拉回漏怪","审判") end
        if gear.shield then
            add(relic(s)==STEADFAST and "保持覆盖，坚定圣契加格挡值" or "近战压力大，保持格挡","神圣之盾")
        end
        add("无自律时抵挡大伤害","圣殿骑士壁垒")
    elseif s.class == "SHAMAN" then
        add(gear.shield and "小队临时坦，开怪前检查" or "临时坦先换盾，再检查附魔","石化武器")
        add("近战接怪，强化下一次震击","风暴打击")
        add("补仇恨，无法强制嘲讽","大地震击")
        add("近身前补反伤","闪电之盾")
    end
end

-- Amounts below are triage thresholds, not estimated spell tooltips.
-- Don't trade away critical HP for a small tank priority bonus.
local function score(p)
    if p.hp>40 and p.tank then return math.max(40.1,p.hp-4) end
    return p.hp
end
local function moreUrgent(a,b)
    local x,y=score(a),score(b)
    if x==y then return a.missing>b.missing end
    return x<y
end

local function groupID(p)
    return p.subgroup or (p.group and "party")
end

-- Prayer of Healing, Wild Growth and Light's Watch affect the target's
-- subgroup on Forever. Never aggregate unrelated parties into one cast.
local function groupHeal(s, offer, injured)
    if #injured<3 or s.mana<18 then return end
    local groups, n, best = {}, 0
    for _,p in ipairs(injured) do
        if p.hp<=80 then
            n=n+1
            local id=groupID(p)
            if id then
                local g=groups[id] or {target=p, count=0, lost=0}
                groups[id]=g
                g.count=g.count+1
                g.lost=g.lost+100-p.hp
                if g.count>=3 and (not best or g.lost>best.lost) then best=g end
            end
        end
    end
    if s.class=="SHAMAN" and n>=3 then
        for _,p in ipairs(injured) do
            if p.hp<=80 and s.buff("激流",p.unit,true)>0 then
                local r=offer("治疗链","激流强化，确认队友站位集中",p.unit)
                if r then return r end
            end
        end
        local unit=injured[1].unit
        return offer("激流","先铺激流，再从这里起链",unit)
            or offer("治疗链","多人受伤，确认站位集中",unit)
    end
    if not best then return end
    local unit=best.target.unit
    if s.class=="PRIEST" then
        return offer("治疗祷言","目标小队有"..best.count.."人需要治疗",unit)
    elseif s.class=="DRUID" and s.buff("野性成长",unit,true)<1 then
        return offer("野性成长","同队多人受伤，铺持续治疗",unit)
    elseif s.class=="PALADIN" and s.has("神圣震击") then
        for _,p in ipairs(s.allies) do
            if groupID(p)==groupID(best.target) and s.buff("圣光守望",p.unit,true)>0 then
                return offer("神圣震击","触发圣光守望，抬目标小队",p.unit)
            end
        end
        return offer("圣光守望","给该组铺守望，随后接震击",unit)
    end
end

local function priestHeal(s, offer, p, big)
    local u=p.unit
    local weak=s.debuff("虚弱灵魂",u)>0
    local shielded=s.buff("真言术：盾",u)>0
    if p.hp<45 and u~="player" and s.race=="Human" and s.combat then
        local r=offer("神圣恩典","人类牧师急救，可移除虚弱灵魂",u)
        if r then return r end
    end
    if s.combat and not shielded and not weak and
        (p.hp<=35 or (p.tank and s.talents["灵魂守护"] and p.hp<70)) then
        local r=offer("真言术：盾","先吸收伤害，争取治疗时间",u)
        if r then return r end
    end
    if p.hp<=55 or (weak and s.talents["新生希望"]) then
        local r=offer("苦修",weak and "虚弱灵魂期间引导治疗" or "短引导抬单人血线",u)
        if r then return r end
    end
    if s.hp<72 and u~="player" and s.talents["神圣联结"] then
        local r=offer("快速治疗","神圣联结可同时为自己回血",u)
        if r then return r end
    end
    if p.hp<50 and s.combat then
        local r=offer("快速治疗","血量告急，先脱离危险",u)
        if r then return r end
    end
    if s.race=="Gnome" and p.tank and p.hp>35 and p.hp<60 and s.combat and s.buff("应急方案",u)==0 then
        local r=offer("应急方案","坦克可能再受重击，预放结界",u)
        if r then return r end
    end
    if p.hp>=50 and s.combat and s.has("愈合祷言") and (p.tank or s.aoe) and s.buff("愈合祷言",u)==0 then
        local active=false
        for _,a in ipairs(s.allies) do
            if s.buff("愈合祷言",a.unit,true)>0 then active=true; break end
        end
        if not active then
            local r=offer("愈合祷言","持续承伤时让祷言跳转",u)
            if r then return r end
        end
    end
    if big and not s.moving then
        local r=offer("强效治疗术","缺口大，预读大治疗",u)
        if r then return r end
    end
    if (s.moving or p.hp>=70) and s.buff("恢复",u,true)<1 then
        local r=offer("恢复","补持续治疗，避免重复覆盖",u)
        if r then return r end
    end
    return offer("治疗术","按缺口补血，保留急救法力",u)
        or offer("快速治疗","补足单人缺口",u)
        or offer("次级治疗术","补足单人缺口",u)
        or (s.buff("恢复",u,true)<1 and offer("恢复","先维持持续治疗",u))
end

local function natureHeal(s, offer, p, big)
    local u=p.unit
    local druid=s.class=="DRUID"
    local direct=druid and "治疗之触" or "治疗波"
    local swift=s.buff("自然迅捷")>0
    if swift then
        local r=offer(direct,"消耗自然迅捷，瞬发大治疗",u)
        if r then return r end
    end
    local rejuvenation=druid and s.buff("回春术",u,true) or 0
    if druid and p.hp<(relic(s)==SWIFTNESS and 75 or 65) and (rejuvenation>0 or s.buff("愈合",u,true)>0) then
        local r=offer("迅捷治愈",relic(s)==SWIFTNESS and "迅捷神像缩短冷却，已有持续治疗" or "已有自己的持续治疗，立即抬血",u)
        if r then return r end
    end
    if p.hp<=30 and s.combat and not swift and s.has(direct) then
        local r=offer("自然迅捷","下一招瞬发"..direct,"player")
        if r then return r end
    end
    if druid then
        if (p.hp>=65 or s.moving) and rejuvenation<1 then
            local r=offer("回春术","补持续治疗，留意迅捷治愈",u)
            if r then return r end
        end
        if p.hp<55 and s.combat then
            local r=offer("愈合","先抬血再维持持续治疗",u)
            if r then return r end
        end
        return offer(direct,"单人缺口，预读治疗",u)
            or (rejuvenation<1 and offer("回春术","先铺持续治疗",u))
    end
    if s.buff("激流",u,true)<1 and p.hp>=40 then
        local r=offer("激流","保持持续治疗，便于后续起链",u)
        if r then return r end
    end
    if not big or (s.combat and p.hp<45) or (p.hp>=60 and relic(s)==URGENCY) then
        local r=offer("次级治疗波",relic(s)==URGENCY and "紧迫图腾提高爆击，快速补血" or "短读条快速补血",u)
        if r then return r end
    end
    return offer(direct,"预读治疗波补足缺口",u) or offer("次级治疗波","单人急救",u)
end

local function paladinHeal(s, offer, p, big)
    local u=p.unit
    if s.combat and p.hp<18 then
        local r=offer("圣疗术","目标濒危，权衡长冷却救场",u)
        if r then return r end
    end
    local proc=s.buff("圣光灌注")>0
    if s.moving or p.hp<50 or s.buff("圣光守望",u,true)>0 or (relic(s)==INFUSION and p.hp<70 and not proc) then
        local r=offer("神圣震击",relic(s)==INFUSION and "灌注圣契提高爆击，瞬发抬血" or "瞬发抬血，留意灌注触发",u)
        if r then return r end
    end
    if big or (proc and p.hp<70) then
        local r=offer("圣光术",proc and "利用灌注缩短读条" or "大缺口，预读大治疗",u)
        if r then return r end
    end
    return offer("圣光闪现","小缺口，省蓝补血",u)
        or offer("圣光术","补足单人缺口",u)
        or offer("神圣震击","瞬发补血",u)
end

local healers={PRIEST=priestHeal, DRUID=natureHeal, SHAMAN=natureHeal, PALADIN=paladinHeal}
function BL.heal(s, offer)
    local single=healers[s.class]
    if not single then return end
    local injured={}
    for _,p in ipairs(s.allies) do
        local cap=s.mana<20 and 75 or (s.combat and p.tank and 94 or 88)
        if p.hp<cap and p.missing>0 then injured[#injured+1]=p end
    end
    table.sort(injured,moreUrgent)
    local first=injured[1]
    if not first or first.hp>=60 then
        local r=groupHeal(s,offer,injured)
        if r then return r end
        if s.combat and s.mana<25 then
            if s.class=="DRUID" and s.buff("激活")==0 then r=offer("激活","血线尚稳，低蓝时回蓝","player")
            elseif s.class=="SHAMAN" then r=offer("法力之潮图腾","低蓝时为小队恢复法力","player") end
            if r then return r end
        end
    end
    -- Retry the next injured ally when every spell is out of range on the first.
    for _,p in ipairs(injured) do
        local big=p.hp<45 or (p.hp<70 and p.missing>400+s.gear.heal*0.6)
        local r=single(s,offer,p,big)
        if r then return r end
    end
    if not first and s.class=="SHAMAN" and s.buff("水之护盾")==0 then
        return offer("水之护盾","血线平稳，补回蓝护盾","player")
    end
end

local function needsTaunt(s)
    return s.combat and s.lostAggro and not s.boss
end

local function bear(s, offer)
    if s.form~="bear" then
        return offer("巨熊形态","承伤前先进入巨熊形态","player")
            or offer("熊形态","承伤前先进入熊形态","player")
    end
    if s.combat and s.hp<=50 then
        local r=(s.buff("树皮术")==0 and offer("树皮术","血量偏低，先减伤","player"))
            or (s.rage>=15 and s.buff("狂暴回复")==0 and offer("狂暴回复","有怒气，转为生命值","player"))
        if r then return r end
    end
    if needsTaunt(s) then
        local r=offer("低吼","小怪转火队友，立即拉回","target")
            or offer("原始撕咬","小怪转火，补高威胁攻击","target")
        if r then return r end
    end
    if not s.combat then
        return offer("精灵之火","远程起手，降低目标护甲","target")
            or offer("野性冲锋","确认安全再近身","target")
            or offer("槌击","近身接怪，强化下次普攻","target")
    end
    if s.buff("狂暴回复")>0 and s.rage<35 and s.hp<70 then
        return offer("精灵之火","保留怒气回血，无怒耗补仇恨","target")
    end
    if s.rage<10 then
        local r=offer("精灵之火","怒气不足，用无怒耗技能","target")
            or (s.hp>80 and not s.boss and s.buff("狂怒")==0 and offer("狂怒","血线安全，短暂降甲回怒","player"))
        if r then return r end
    end
    if (s.aoe or s.boss or s.hp<70) and s.debuff("挫志咆哮")==0 and s.debuff("挫志怒吼")==0 then
        local r=offer("挫志咆哮","近战承压，压低攻击强度","player")
        if r then return r end
    end
    local duration,layers=s.debuff("割伤","target",true)
    if duration>0 and duration<4 then
        local r=offer("割伤","流血即将结束，保住层数","target")
        if r then return r end
    end
    if s.aoe then
        local r=offer("挥击","群拉近身后轮换主目标","target")
        if r then return r end
    end
    if duration>=4 and relic(s)==TWINS then
        local r=offer("原始撕咬","先打撕咬，后续割伤可重置","target")
        if r then return r end
    end
    if (layers or 0)<5 then
        local r=offer("割伤","主目标叠流血至五层","target")
        if r then return r end
    end
    return offer("原始撕咬","补高威胁单体攻击","target")
        or (s.debuff("精灵之火")==0 and offer("精灵之火","补破甲，节省怒气","target"))
        or (s.rage>=60 and offer("槌击","怒气充足，强化下次普攻","target"))
        or offer("割伤","维持流血和主目标仇恨","target")
        or offer("槌击","近身稳住仇恨","target")
end

local function warrior(s, offer)
    if s.form~="defensive" and s.has("防御姿态") then
        return offer("防御姿态","接怪前先切防御姿态","player")
    end
    local shield=s.gear.shield
    if s.combat and s.hp<=35 and s.buff("盾墙")==0 and s.buff("破釜沉舟")==0 then
        local r=(shield and offer("盾墙","危险血线，持盾减伤","player"))
            or offer("破釜沉舟","血量告急，抬高生命上限","player")
        if r then return r end
    end
    if needsTaunt(s) then
        local r=offer("嘲讽","小怪转火队友，立即拉回","target")
        if r then return r end
    end
    if not s.combat and s.talents["先锋"] then
        local r=offer("冲锋","先锋天赋，确认安全再接怪","target")
        if r then return r end
    end
    if shield and s.combat and (s.boss or s.hp<70) and s.buff("盾牌格挡")==0 then
        local r=offer("盾牌格挡","近战压力大，优先格挡","player")
        if r then return r end
    end
    if s.rage<10 and s.hp>75 and s.combat and s.buff("血性狂暴")==0 then
        local r=offer("血性狂暴","血线平稳，补怒接技能","player")
        if r then return r end
    end
    return (s.aoe and offer("雷霆一击","群怪近身，降低攻击速度","player"))
        or (shield and offer("盾牌猛击","持盾高威胁攻击","target"))
        or offer("复仇","防御触发后低耗反击","target")
        or (s.rage>=65 and s.aoe and offer("顺劈斩","怒气充足时兼顾邻近敌人","target"))
        or (s.rage>=65 and offer("英勇打击","怒气充足，强化下次普攻","target"))
        or offer("破甲攻击","叠破甲，维持单体仇恨","target")
        or offer("英勇打击","补主目标仇恨","target")
end

local function paladin(s, offer)
    if s.combat and s.hp<=38 and s.debuff("自律","player")==0 and s.buff("圣殿骑士壁垒")==0 then
        local r=offer("圣殿骑士壁垒","无自律，先开吸收盾","player")
        if r then return r end
    end
    local seal=s.buff("愤怒圣印")>0
    if seal and needsTaunt(s) then
        local r=offer("审判","已开愤怒圣印，拉回漏怪","target")
        if r then return r end
    end
    return (s.buff("正义之怒")==0 and offer("正义之怒","提高坦克仇恨","player"))
        or (not seal and offer("愤怒圣印","准备审判嘲讽，持盾可吸收","player"))
        or (s.gear.shield and s.combat and s.buff("神圣之盾")==0 and
            offer("神圣之盾",relic(s)==STEADFAST and "保持覆盖，坚定圣契提高格挡值" or "持盾格挡并反伤","player"))
        or (s.aoe and s.combat and s.mana>=20 and offer("奉献","怪群近身，站稳后铺地","player"))
        or offer("神圣打击",s.talents["钢铁信条"] and "维持钢铁信条减伤" or "近战建立仇恨","target")
end

-- Shaman is an opt-in small-party off-tank, with no hard taunt.
local function shaman(s, offer)
    if s.combat and s.hp<30 then
        local r=offer("激流","低血时补持续治疗","player")
            or offer("次级治疗波","确认能安全读条再自救","player")
        if r then return r end
    end
    return (needsTaunt(s) and offer("大地震击","补仇恨，无法强制嘲讽","target"))
        or (s.buff("闪电之盾")==0 and offer("闪电之盾","维持近身反伤","player"))
        or offer("风暴打击","近战接怪，强化下一次震击","target")
        or offer("大地震击","补单体仇恨，留意打断","target")
end

local tanks={DRUID=bear, WARRIOR=warrior, PALADIN=paladin, SHAMAN=shaman}
function BL.tank(s, offer)
    local tank=tanks[s.class]
    if tank then return tank(s,offer) end
end
