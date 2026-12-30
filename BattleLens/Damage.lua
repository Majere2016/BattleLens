local _, BL = ...

-- Forever 1.60. The same priority lists serve two purposes. Live evaluation
-- stops at the first usable spell. In plan mode cast records a conditional
-- reminder, always returns nil, and no live unit/combat values are accessed.
local rules = {}
BL.damageAliases = {
    ["斜掠"]={"扫击"}, ["撕扯"]={"割裂"}, ["槌击"]={"重殴"},
    ["刺骨"]={"剔骨"}, ["邪恶攻击"]={"影袭"},
    ["暗言术：痛"]={"暗言术: 痛","暗言术:痛"}, ["暗言术：灭"]={"暗言术: 灭","暗言术:灭"},
    ["痛苦灾祸"]={"痛苦诅咒"}, ["末日灾祸"]={"厄运灾祸","厄运诅咒"},
}
local function mine(s, name)
    local spell = s.book and s.book[name]
    return s.debuff(spell and spell.name or name, "target", true)
end

local function stacks(s, name)
    local _, count = s.buff(name)
    return count or 0
end

local function worthDot(s)
    return s.enemyHP > 35 or (s.boss and s.enemyHP > 8)
end

local function wand(s, cast, plan)
    if not plan and s.gear.wand and not s.moving and s.mana < 12 then
        return cast("射击", "低蓝时用魔杖收尾", "target")
    end
end

function rules.PRIEST(s, cast, plan)
    local shadow = s.spec == 3 or s.form == "shadow" or (s.spec == 0 and s.has("暗影形态"))
    local pick
    if shadow then
        pick = ((s.form ~= "shadow" and (plan or s.buff("暗影形态") == 0))
                and cast("暗影形态", "输出前确认暗影形态", "player"))
            or (not plan and s.enemyHP < 20 and s.hp > 50
                and cast("暗言术：灭", "敌血低于两成且自身血足", "target"))
            or wand(s, cast, plan)
            or ((plan or (worthDot(s) and mine(s,"暗言术：痛") == 0))
                and cast("暗言术：痛", s.aoe and "逐个给长命目标补痛" or "长战起手，跳完再补", "target"))
            or ((plan or (worthDot(s) and mine(s,"噬灵瘟疫") == 0 and s.mana >= 20))
                and cast("噬灵瘟疫", "有余蓝再补第二个持续伤害", "target"))
            or ((plan or not s.moving) and (cast("心灵震爆", "冷却结束优先打", "target")
                or cast("精神鞭笞", "震爆间隙完整引导", "target")))
            or (plan and cast("暗言术：灭", "敌血低于两成且自身血足", "target"))
    else
        pick = wand(s, cast, plan)
            or (s.aoe and (plan or s.combat) and cast("神圣新星", "怪群贴身时再用", "player"))
            or ((plan or (not s.moving and worthDot(s) and mine(s,"神圣之火") == 0))
                and cast("神圣之火", s.talents["圣光之力"] and "先挂火，强化惩击与苦修" or "长战起手挂持续伤害", "target"))
            or ((plan or not s.moving) and cast("苦修", "无治疗压力时对敌引导", "target"))
            or ((plan or (worthDot(s) and mine(s,"暗言术：痛") == 0))
                and cast("暗言术：痛", "长战或走位时补痛", "target"))
            or ((plan or not s.moving) and cast("惩击", "站稳后连续施放", "target"))
    end
    if pick then return pick end
    if not plan and not s.moving then
        return cast("心灵震爆", "站定施放直接伤害", "target")
            or cast("惩击", "尚无暗影主攻技时填充", "target")
    end
    if plan and shadow and not s.has("精神鞭笞") then cast("惩击", "未学鞭笞时填充", "target") end
end

function rules.DRUID(s, cast, plan)
    local cat = s.form == "cat" or (s.spec == 2 and s.has("猎豹形态") and s.form ~= "moonkin")
    if cat then
        if s.form ~= "cat" then
            local shape = cast("猎豹形态", "野性输出先切猎豹", "player")
            if not plan then return shape end
        end
        return ((plan or (worthDot(s) and mine(s,"斜掠") == 0 and s.combo < 5))
                and cast("斜掠", s.aoe and "切换长命目标分别挂流血" or "起手挂流血并攒星", "target"))
            or ((plan or (s.combo < 5 and (s.energy >= 40 or s.buff("节能施法") > 0)))
                and cast("撕碎", "绕背攒星，正面改用爪击", "target"))
            or ((plan or (s.combo >= 4 and worthDot(s) and mine(s,"撕扯") == 0))
                and cast("撕扯", "四至五星，长战挂流血", "target"))
            or ((plan or (s.combo >= 4 and (not worthDot(s) or mine(s,"撕扯") > 6)))
                and cast("凶猛撕咬", "高星收尾或流血尚久", "target"))
            or ((plan or (s.energy <= 25 and s.mana > 35))
                and cast("变形之力", "低能有余蓝时回能", "player"))
            or ((plan or s.combo < 5) and cast("爪击", "无法绕背时正面攒星", "target"))
    end
    if s.form == "bear" and s.spec == 2 then
        return (s.aoe and cast("挥击", "未学猎豹时熊形态打群怪", "target"))
            or cast("原始撕咬", "熊形态单体，注意仇恨", "target")
            or cast("槌击", "熊形态强化下一击", "target")
    end
    local eclipse = s.talents["日月之蚀"]
    return (s.spec == 1 and s.form ~= "moonkin" and (plan or s.buff("枭兽形态") == 0)
            and cast("枭兽形态", "平衡输出先确认形态", "player"))
        or (s.aoe and (plan or not s.moving) and cast("飓风", "怪群站定后范围引导", "target"))
        or ((plan or (worthDot(s) and mine(s,"月火术") == 0))
            and cast("月火术", "长战起手，跳完再补", "target"))
        or ((plan or (worthDot(s) and mine(s,"虫群") == 0))
            and cast("虫群", "持续伤害兼降低敌人命中", "target"))
        or ((plan or not s.moving) and (
            (eclipse and (plan or (s.buff("日月之蚀") == 0 and s.buff("节能施法") == 0))
                and cast("愤怒", "先用愤怒积累日月之蚀", "target"))
            or ((plan or s.mana > 25 or s.buff("节能施法") > 0)
                and cast("星火术", eclipse and "利用日月之蚀加速星火" or "站稳且有余蓝时主攻", "target"))
            or cast("愤怒", "省蓝或未学星火时填充", "target")))
end

function rules.WARRIOR(s, cast, plan)
    local arms = s.spec == 1 or (s.gear.twoHand and s.spec ~= 2)
    return (not plan and s.enemyHP < 20 and s.rage >= 10 and cast("斩杀", "敌血低于两成时优先", "target"))
        or ((plan or s.rage < 30) and cast("穿刺打击", "怒气不足时补怒", "target"))
        or (not plan and s.hp < 92 and s.combat and cast("乘胜追击", "击杀后可用时回血", "target"))
        or (s.aoe and cast("横扫攻击", "近身多目标开启额外攻击", "player"))
        or (arms and s.talents["血之气息"] and (plan or (worthDot(s) and mine(s,"撕裂") == 0))
            and cast("撕裂", "维持流血以触发压制", "target"))
        or (arms and cast("压制", "战斗姿态触发后优先", "target"))
        or (s.aoe and cast("旋风斩", s.gear.dual and s.talents["怒击"] and "狂暴姿态双持同时打击" or "狂暴姿态近身打群怪", "target"))
        or cast("嗜血", "狂怒单体主攻，预留怒气", "target")
        or cast("致死打击", "武器单体主攻，预留怒气", "target")
        or (plan and cast("斩杀", "敌血低于两成时优先", "target"))
        or ((plan or s.buff("战斗怒吼") == 0) and cast("战斗怒吼", "无攻击强度增益时补", "player"))
        or (s.gear.twoHand and s.talents["强化猛击"] and (plan or not s.moving)
            and cast("猛击", "双手武器站稳后填充", "target"))
        or ((plan or (s.rage >= 55 or not (s.has("致死打击") or s.has("嗜血"))))
            and ((s.aoe and cast("顺劈斩", "余怒充足时顺劈", "target"))
                or cast("英勇打击", "留够主攻怒气再强化下一击", "target")))
        or (plan and cast("乘胜追击", "击杀后可用时回血", "target"))
end

local function builder(s, cast, plan)
    return (s.gear.dagger and s.gear.offDagger and (plan or s.combo < 4)
            and cast("毁伤", "双匕首攒两星，先上毒", "target"))
        or (s.spec == 3 and cast("出血", "敏锐攒星并强化割裂", "target"))
        or (s.gear.dagger and cast("背刺", "主手匕首绕背攒星", "target"))
        or cast("邪恶攻击", "正面或非匕首攒星", "target")
end

function rules.ROGUE(s, cast, plan)
    local ambush = s.gear.dagger and not plan and (s.buff("潜行") > 0 or s.buff("割喉") > 0)
    return (ambush and cast("伏击", "潜行或割喉触发时绕背", "target"))
        or (s.aoe and (plan or s.combat) and cast("剑刃乱舞", "两目标靠近再开", "player"))
        or ((plan or (s.combo > 0 and worthDot(s) and s.buff("切割") < 2))
            and cast("切割", "一星以上先保攻速", "target"))
        or (plan and builder(s, cast, true))
        or ((plan or (s.combo >= 3 and worthDot(s) and s.buff("毒针") < 2))
            and cast("毒针", "武器带毒时维持增益", "target"))
        or (s.spec == 3 and (plan or (s.combo >= 4 and worthDot(s) and mine(s,"割裂") == 0))
            and cast("割裂", "长战高星挂流血", "target"))
        or ((plan or (s.combo >= 4 or (s.combo > 0 and s.enemyHP < 15)))
            and cast("刺骨", "高星终结或提前收尾", "target"))
        or (not plan and s.combo < 5 and builder(s, cast, false))
end

local function hunterMelee(cast)
    return cast("猫鼬撕咬", "贴身可用时优先", "target")
        or cast("陆行鸟踢击", "贴身打击并加速走位", "target")
        or cast("猛禽一击", "近战强化下一击", "target")
end

function rules.HUNTER(s, cast, plan)
    if s.spec == 3 or not s.gear.ranged then
        local pick = hunterMelee(cast)
        if pick or not s.gear.ranged then return pick end
    end
    return (s.aoe and (plan or not s.moving) and cast("多重射击", "群怪用它替代瞄准", "target"))
        or (s.spec == 2 and (plan or (not s.combat and not s.moving))
            and cast("狙击", "远距起手，留足读条时间", "target"))
        or (s.spec == 1 and cast("召唤雄鹰", "兽王优先，与奥射共冷却", "target"))
        or ((plan or (worthDot(s) and mine(s,"毒蛇钉刺") == 0
                and mine(s,"毒蝎钉刺") == 0 and mine(s,"蝰蛇钉刺") == 0))
            and cast("毒蛇钉刺", "长战维持，避免覆盖别的钉刺", "target"))
        or ((plan or not s.moving) and cast("瞄准射击", "单体站定读条", "target"))
        or cast("奥术射击", "移动时或两次瞄准间使用", "target")
        or ((plan or not s.moving) and cast("自动射击", "保持距离，站定平射", "target"))
        or (not plan and s.spec ~= 3 and hunterMelee(cast))
end

function rules.MAGE(s, cast, plan)
    local mixed = s.talents["点燃"] and s.talents["寒冰碎片"]
    local fire = s.spec == 2
    local arcane = s.spec == 1 and s.has("奥术冲击")
    local missiles = arcane or s.talents["飞弹连射"]
    return wand(s, cast, plan)
        or (s.aoe and ((fire and (plan or not s.moving) and cast("烈焰风暴", "聚怪后覆盖地面", "target"))
            or ((plan or not s.moving) and cast("暴风雪", "怪群站定后范围引导", "target"))
            or cast("魔爆术", "安全贴近怪群再用", "player")))
        or ((plan or s.buff("寒冰指") > 0 or s.debuff("冰霜新星") > 0 or s.debuff("霜寒刺骨") > 0)
            and cast("冰枪术", "冻结或寒冰指触发时", "target"))
        or ((plan or (not s.moving and stacks(s, "热力迸发") >= 3))
            and s.talents["热力迸发"] and cast("炎爆术", "热力迸发三层再读条", "target"))
        or ((plan or not s.moving) and (
            (arcane and (plan or (s.mana > 30 and stacks(s,"奥术冲击") < 3 and s.buff("飞弹连射") == 0))
                and cast("奥术冲击", "有余蓝先叠两至三层", "target"))
            or (missiles and (plan or s.buff("飞弹连射") > 0)
                and cast("奥术飞弹", "飞弹连射触发后优先引导", "target"))
            or (arcane and cast("奥术愤怒", "叠层后站定，保留回蓝余地", "target"))
            or (arcane and not plan and cast("奥术飞弹", "叠层后引导飞弹", "target"))))
        or ((plan or s.moving or s.enemyHP < 10) and cast("火焰冲击", "走位或收尾时瞬发", "target"))
        or ((plan or not s.moving) and (
            (mixed and cast("霜火之箭", "点燃与寒冰碎片双系主攻", "target"))
            or (fire and cast("火球术", "火系站定持续输出", "target"))
            or cast("寒冰箭", "冰系主攻兼减速", "target")
            or cast("火球术", "低级站定施放", "target")))
end

function rules.WARLOCK(s, cast, plan)
    local destro = s.spec == 3
    local agony = plan or (worthDot(s) and mine(s,"痛苦灾祸") == 0
        and mine(s,"末日灾祸") == 0 and mine(s,"浩劫灾祸") == 0)
    return wand(s, cast, plan)
        or (s.aoe and (plan or not s.moving) and cast("火焰之雨", "怪群站定后范围引导", "target"))
        or (s.talents["灭杀"] and (plan or (not s.moving and s.buff("灭杀") > 0))
            and cast("灵魂之火", "灭杀触发后接快速读条", "target"))
        or (destro and (plan or (not s.moving and mine(s,"献祭") == 0))
            and cast("献祭", "毁灭起手强化后续火焰伤害", "target"))
        or (destro and (plan or (mine(s,"献祭") > 0 and (s.talents["影与焰"] or mine(s,"献祭") < 3)))
            and cast("燃烧", "献祭将尽或已点影与焰", "target"))
        or (destro and (plan or not s.moving) and cast("烧尽", "趁献祭未消失连续施放", "target"))
        or ((plan or s.buff("暗影冥思") > 0 or s.buff("夜幕") > 0)
            and s.talents["夜幕"] and cast("暗影箭", "夜幕触发时瞬发", "target"))
        or ((plan or (worthDot(s) and mine(s,"腐蚀术") == 0)) and cast("腐蚀术", "长战起手，跳完再补", "target"))
        or (agony and cast("痛苦灾祸", "长战且无其他自身灾祸时", "target"))
        or (s.talents["恶魔印记"] and (plan or (not s.moving and mine(s,"恶魔印记") == 0))
            and cast("灼热之痛", "给恶魔后续攻击挂印记", "target"))
        or (s.spec == 1 and (plan or (worthDot(s) and mine(s,"生命虹吸") == 0))
            and cast("生命虹吸", "补持续伤害与吸血", "target"))
        or ((plan or not s.moving) and (
            (s.spec == 1 and cast("折磨", "持续伤害齐全后引导", "target"))
            or ((plan or s.hp < 65) and cast("吸取生命", "自身失血时引导", "target"))
            or cast("暗影箭", "持续伤害间隙主攻", "target")))
end

function rules.SHAMAN(s, cast, plan)
    local melee = s.spec == 2
    return (s.aoe and (plan or not s.moving) and cast("闪电链", "多目标且附近无控场", "target"))
        or (s.aoe and cast("火焰新星", "先让火焰图腾靠近怪群", "player"))
        or (melee and cast("风暴打击", s.gear.twoHand and "双手起手，强化下次自然攻击" or "近身命中后接闪电箭或地震", "target"))
        or (melee and s.talents["漩涡武器"] and (plan or stacks(s,"漩涡武器") >= 5)
            and cast("闪电箭", "漩涡叠满再穿插闪电箭", "target"))
        or (melee and cast("大地震击", "风暴打击后接，需打断则留", "target"))
        or ((plan or (worthDot(s) and mine(s,"烈焰震击") == 0))
            and cast("烈焰震击", "长战起手，跳完再补", "target"))
        or ((plan or (not s.moving and mine(s,"烈焰震击") > 2.5))
            and cast("熔岩爆裂", "趁自己的烈焰震击还在", "target"))
        or ((not melee or not s.has("风暴打击")) and (plan or not s.moving)
            and cast("闪电箭", "站稳后持续施法", "target"))
        or (not melee and (plan or s.moving) and cast("大地震击", "走位时用，需打断则留", "target"))
end

function rules.PALADIN(s, cast, plan)
    local command = s.gear.twoHand and s.has("命令圣印")
    -- In Forever, Judgement with Seal of Fury taunts. Require a known
    -- offensive seal before suggesting Judgement outside tank mode.
    local safe = plan or ((s.buff("命令圣印") > 0 or s.buff("正义圣印") > 0)
        and s.buff("愤怒圣印") == 0)
    return ((plan or not safe) and cast(command and "命令圣印" or "正义圣印",
            command and "双手武器先挂命令" or "输出先挂正义，避免嘲讽", "player"))
        or ((plan or s.enemyHP < 20) and cast("愤怒之锤", "敌血低于两成时收尾", "target"))
        or (s.aoe and (plan or (s.combat and s.mana > 25)) and cast("奉献", "怪群站稳后脚下铺奉献", "player"))
        or (s.talents["神圣仲裁者"] and cast("神圣打击", "刷新目标身上的审判", "target"))
        or (safe and cast("审判", "确认输出圣印后再用", "target"))
        or cast("神圣打击", "近身武器主攻", "target")
        or cast("神圣震击", "拉开距离或走位时补伤害", "target")
end

function BL.damage(s, offer)
    local rule = rules[s.class]
    if rule then return rule(s, offer, false) or nil end
end

function BL.damagePlan(s, add)
    local rule = rules[s.class]
    if not rule then return end
    local seen = {}
    rule(s, function(name, condition)
        if not seen[name] then
            seen[name] = true
            add(condition, name)
        end
    end, true)
    if s.gear.wand then add("低蓝时用魔杖收尾", "射击") end
end
