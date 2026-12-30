local _, BL = ...

BL.roleNames={auto="自动",dps="输出",heal="治疗",tank="坦克"}
BL.scenes={"单体","群体","应急"}
BL.devices={auto="自动",pc="键鼠",pad="手柄",deck="Deck"}
BL.interrupts={
    WARRIOR={"拳击","盾击"}, MAGE={"法术反制"}, ROGUE={"脚踢"}, SHAMAN={"大地震击"},
    HUNTER={"沉默射击"}, PRIEST={"沉默"}, DRUID={"野性冲锋","重击"},
    PALADIN={"制裁之锤"},
}
local rescue={
    WARRIOR={{"重压前开减伤","盾墙"},{"血线告急抬上限","破釜沉舟"},{"近战围攻时控场","震荡波","震荡猛击"}},
    PRIEST={{"抢救单人，先挡下一击","真言术：盾"},{"急救低血队友","苦修","快速治疗","次级治疗术"},{"多人掉血，先稳一组","治疗祷言","神圣新星"},{"自己被追时降仇恨","渐隐术"}},
    DRUID={{"承伤高峰前减伤","树皮术"},{"控住贴身小怪","重击","蛮力猛击"}},
    PALADIN={{"目标濒危时救命","圣疗术"},{"队友被物理集火时保护","保护祝福"},{"解除队友异常","清洁术","纯净术"}},
    SHAMAN={{"承伤高峰前减伤","萨满之怒"},{"急救前准备瞬发","自然迅捷"},{"快速抬血","次级治疗波","治疗波"}},
    HUNTER={{"被贴身时减速拉开","摔绊"},{"近身时降低仇恨","逃脱"},{"逼近时放控制","冰冻陷阱"},{"仇恨过高时脱身","假死"}},
    ROGUE={{"被近战集火时闪避","闪避"},{"被法术集火时防护","暗影斗篷"},{"需要脱战时","消失"}},
    WARLOCK={{"被贴身时控场回血","死亡缠绕"},{"需要续命时吸血","吸取生命"},{"周围安全再恐惧","恐惧术"}},
    MAGE={{"预判来伤先套盾","寒冰护体","法力护盾"},{"被近身时拉开","冰霜新星","闪现术"},{"致命伤前保命","寒冰屏障"}},
}
local racial={
    Human={{"中昏迷后解控","生存意志"},{"防潜行偷袭","感知"}},
    Dwarf={{"流血、中毒或物理重击","石像形态"}},
    NightElf={{"爆发前提高爆击","艾露恩之光"},{"脱战后静止隐蔽","影遁"}},
    Gnome={{"高消耗连招前开启","我知道了！"},{"被定身或减速时","逃命专家"}},
    Orc={{"集中爆发前开启","血性狂怒"},{"魔法重击或诅咒前","粉碎诅咒"}},
    Troll={{"连续施放前加速","狂暴"},{"自身失血过半时","极速再生"}},
    Tauren={{"小怪近身时群晕","战争践踏"}},
    Scourge={{"被恐惧或魅惑时","被遗忘者的意志"},{"安全时借尸体恢复","食尸"}},
    Skyborne={{"法力吃紧时恢复","阅读魔网"},{"转场追击时加速","天穹视界"},{"高处下落时滑行","踏空而行"}},
}
local function raceRows(s)
    if s.raceName:find("天裔",1,true) then return racial.Skyborne end
    return racial[s.race] or {}
end

local function addRescue(s,add)
    if s.role=="heal" then
        if s.class=="DRUID" then
            add("危急时准备瞬发","自然迅捷")
            add("目标有持续治疗时救急","迅捷治愈")
            add("单人重伤时抬血","愈合","治疗之触")
        elseif s.class=="PALADIN" then
            add("跑动中救急","神圣震击","圣光闪现")
        elseif s.class=="PRIEST" then
            if s.race=="Human" then add("队友半血以下急救","神圣恩典") end
            if s.race=="Gnome" then add("预判主坦将受重击","应急方案") end
        end
    elseif s.role=="tank" then
        if s.class=="DRUID" then
            add("熊形态低血时转怒为血","狂暴回复")
            add("小怪转火队友时拉回","低吼")
        elseif s.class=="WARRIOR" then
            add("小怪转火队友时拉回","嘲讽")
        elseif s.class=="PALADIN" then
            add("需嘲讽时先核对圣印","愤怒圣印")
            if s.has("愤怒圣印") then add("愤怒圣印下嘲讽","审判") end
        end
    end
    for _,row in ipairs(rescue[s.class] or {}) do
        if (row[2]~="盾墙" or s.gear.shield) and not (row[2]=="保护祝福" and s.role=="tank") then
            add(unpack(row))
        end
    end
end

function BL.gearText(s)
    local g=s.gear
    if g.broken>0 then return "耐久耗尽 "..g.broken.." 件，脱战后修理" end
    if g.pending then return "正在读取装备" end
    if s.role=="tank" and s.class~="DRUID" and not g.shield then return "未装备盾牌，检查防御技能" end
    if s.class=="HUNTER" and not g.ranged then return "请检查弓、弩或枪械" end
    if s.class=="ROGUE" and not g.main then return "请检查主手武器" end
    local tag=g.shield and "持盾" or (g.dagger and g.offDagger and "双匕首") or
        (g.dual and "双持") or (g.twoHand and "双手") or (g.dagger and "匕首") or (g.ranged and "远程") or "装备 "..g.count.." 件"
    if s.role=="heal" and g.heal>0 then
        local hint=g.heal>=300 and " · 小伤先用省蓝治疗" or " · 大伤预读"
        return tag.." · 治疗 +"..math.floor(g.heal)..hint
    end
    if s.role=="tank" and g.armor>0 then return tag.." · 护甲 "..math.floor(g.armor) end
    if s.role=="dps" and g.spell>0 and not (s.form=="cat" or g.dual) then return tag.." · 最高法伤 "..math.floor(g.spell) end
    if g.ap>0 then return tag.." · 攻强 "..math.floor(g.ap) end
    return tag
end

-- These cards describe conditions, never pretending to know a hidden health,
-- cooldown, target or aura. Only use abilities present in the current spellbook.
function BL.plan(s)
    local rows,seen={},{}
    local function add(reason,...)
        for i=1,select("#",...) do
            local a=s.book[select(i,...)]
            if a then
                if seen[a.id] then return false end
                seen[a.id]=true
                rows[#rows+1]={name=a.name,spell=a,reason=reason}
                return true
            end
        end
        return false
    end
    local function race()
        for _,row in ipairs(raceRows(s)) do add(unpack(row)) end
    end
    local function interrupts()
        for _,name in ipairs(BL.interrupts[s.class] or {}) do
            if name=="盾击" and not s.gear.shield then
                -- Requires a shield.
            elseif name=="重击" or name=="制裁之锤" then
                add("可昏迷小怪读条时控制",name)
            elseif name=="野性冲锋" then
                add("距离合适时冲锋断法",name)
            else add("关键读条可打断时",name) end
        end
    end
    if s.scene==3 then
        addRescue(s,add)
        interrupts()
        race()
    end
    if s.role=="dps" then BL.damagePlan(s,add) else BL.rolePlan(s,add) end
    if #rows==0 then
        rows[1]={name=s.known==0 and "技能书尚未就绪" or "暂未匹配当前职责",
            reason=s.known==0 and "脱战后自动重试，或 /blens scan" or "检查技能、装备或切换职责"}
    end
    if s.scene~=3 then
        race()
        interrupts()
    end
    for _,trinket in ipairs(s.gear.trinkets) do
        rows[#rows+1]={name=trinket.name,reason="饰品 "..trinket.slot.." · "..trinket.effect,item=trinket}
    end
    s.raceTip=nil
    for _,r in ipairs(raceRows(s)) do
        local a=s.book[r[2]]
        if a then s.raceTip=a.name.." · "..r[1]; break end
    end
    s.rows=rows
end

function BL.prepare(s,db)
    s.form=BL.form()
    s.role=BL.role(s,db.role)
    s.scene=db.scene
    s.aoe=s.scene==2
    BL.plan(s)
end
