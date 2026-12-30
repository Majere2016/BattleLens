local _, BL = ...

-- Never test, compare or cache restricted return values.
function BL.clean(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
local function checked(ok,...)
    if not ok then return nil end
    if issecretvalue then
        for i=1,select("#",...) do
            if issecretvalue((select(i,...))) then return nil end
        end
    end
    return ...
end
function BL.read(fn,...)
    if not fn then return nil end
    return checked(pcall(fn,...))
end
local read=BL.read

BL.classes={
    WARRIOR={"武器","狂怒","防护"}, PALADIN={"神圣","防护","惩戒"},
    PRIEST={"戒律","神圣","暗影"}, DRUID={"平衡","野性战斗","恢复"},
    SHAMAN={"元素","增强","恢复"}, MAGE={"奥术","火焰","冰霜"},
    ROGUE={"刺杀","战斗","敏锐"}, HUNTER={"野兽控制","射击","生存"},
    WARLOCK={"痛苦","恶魔学识","毁灭"},
}
local function readTalents(s)
    local spec,t=C_SpecializationInfo or {},C_Traits or {}
    local group=read(spec.GetActiveSpecGroup)
    local id=(group and read(spec.GetCombatConfigIDForSpecGroup,group))
        or read(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    local config=id and read(t.GetConfigInfo,id)
    if not config then return end
    for _,tree in ipairs(config.treeIDs or {}) do
        -- In Forever the three columns are groups within one tree.
        local display=read(t.GetGroupDisplayInfoByTreeID,tree) or {}
        local ids,index={},{}
        for i,d in ipairs(display) do
            local idx=i
            for j,name in ipairs(BL.classes[s.class] or {}) do
                if name==d.displayName then idx=j end
            end
            ids[i],index[d.groupID]=d.groupID,idx
        end
        for _,g in ipairs(read(t.GetGroupCurrencyInfo,id,ids) or {}) do
            local idx=index[g.traitNodeGroupID]
            local points=g.currencyInfos and g.currencyInfos[1]
            if idx and idx<=3 and points and points.spent then
                s.points[idx]=points.spent
                s.pointsKnown=true
            end
        end
        for _,nodeID in ipairs(read(t.GetTreeNodes,tree) or {}) do
            local node=read(t.GetNodeInfo,id,nodeID)
            local e=node and node.activeEntry
            local rank=e and (node.activeRank or e.rank) or 0
            if rank>0 then
                local entry=read(t.GetEntryInfo,id,e.entryID)
                local d=entry and entry.definitionID and read(t.GetDefinitionInfo,entry.definitionID)
                if d then
                    local name=d.spellID and read(C_Spell and C_Spell.GetSpellName,d.spellID)
                    if name then s.talents[name]=rank end
                    if d.overrideName and d.overrideName~="" then s.talents[d.overrideName]=rank end
                end
            end
        end
    end
    local best=0
    for i,n in ipairs(s.points) do
        if n>best then s.spec,best=i,n end
    end
end

local function readBook(s)
    local b=C_SpellBook or {}
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    local spellType=Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1
    for i=1,read(b.GetNumSpellBookSkillLines) or 0 do
        local line=read(b.GetSpellBookSkillLineInfo,i)
        if line and not line.isGuild and not line.offSpecID then
            for j=1,line.numSpellBookItems do
                local slot=line.itemIndexOffset+j
                local v=read(b.GetSpellBookItemInfo,slot,bank)
                if v and v.itemType==spellType and not v.isPassive and not v.isOffSpec
                    and not read(b.IsSpellBookItemLowRank,slot,bank) then
                    local id=v.spellID or v.actionID
                    local info=id and read(C_Spell and C_Spell.GetSpellInfo,id)
                    local name=v.name
                    if not name or name=="" then name=info and info.name end
                    if name and name~="" and id then
                        local spell={id=id,base=v.actionID,name=name,icon=v.iconID or (info and info.iconID),
                            cast=info and info.castTime or 0}
                        s.book[name],s.byID[id]=spell,spell
                        s.book[name:gsub(": *","：")]=spell
                        if v.actionID then s.byID[v.actionID]=spell end
                        s.known=s.known+1
                    end
                end
            end
        end
    end
    for _,aliases in ipairs({BL.damageAliases or {},BL.roleAliases or {},
        {["我知道了！"]={"我知道了!","我知道了"}}}) do
        for name,names in pairs(aliases) do
            for _,alias in ipairs(names) do
                if not s.book[name] and s.book[alias] then s.book[name]=s.book[alias] end
            end
        end
    end
    s.has=function(name) return s.book[name]~=nil end
end

local function equipment()
    local item=C_Item or {}
    local g={count=0,pending=false,broken=0,items={},trinkets={},spell=0,heal=0,armor=0,ap=0}
    for slot=1,18 do
        local id=slot~=4 and read(GetInventoryItemID,"player",slot)
        if id and id>0 then
            g.count=g.count+1
            local durability=read(GetInventoryItemDurability,slot)
            if durability==0 then
                g.broken=g.broken+1
            else g.items[slot]=id end
            if durability~=0 and (slot==13 or slot==14) then
                local effect,spell=read(item.GetItemSpell,id)
                local name=read(item.GetItemNameByID,id)
                if not name then
                    g.pending=true
                    read(item.RequestLoadItemDataByID,id)
                elseif effect and spell then
                    table.insert(g.trinkets,{name=name,effect=effect,slot=slot,icon=read(GetInventoryItemTexture,"player",slot)})
                end
            elseif durability~=0 and slot>=16 then
                local _,_,_,loc,_,class,sub=read(item.GetItemInfoInstant,id)
                if not loc or loc=="" then g.pending=true
                elseif slot==16 then
                    g.main=class==2
                    g.dagger=class==2 and sub==15
                    g.twoHand=loc=="INVTYPE_2HWEAPON"
                elseif slot==17 then
                    g.shield=loc=="INVTYPE_SHIELD"
                    g.dual=g.main and class==2
                    g.offDagger=class==2 and sub==15
                else
                    g.wand=class==2 and sub==19
                    g.ranged=class==2 and (sub==2 or sub==3 or sub==18)
                end
            end
        end
    end
    local _,armor=read(UnitArmor,"player")
    local ap,plus,minus=read(UnitAttackPower,"player")
    g.ap=(ap or 0)+(plus or 0)+(minus or 0)
    g.armor=armor or 0
    g.heal=read(GetSpellBonusHealing) or 0
    for i=2,7 do g.spell=math.max(g.spell,read(GetSpellBonusDamage,i) or 0) end
    return g
end

function BL.profile()
    local className,class=read(UnitClass,"player")
    local raceName,race=read(UnitRace,"player")
    local s={className=className or "职业待识别",class=class or "",raceName=raceName or "种族待识别",
        race=race or "",level=read(UnitLevel,"player") or 0,points={0,0,0},spec=0,talents={},
        gear=equipment(),book={},byID={},known=0}
    readTalents(s)
    readBook(s)
    return s
end

local forms={[1]="cat",[5]="bear",[8]="bear",[17]="battle",[18]="defensive",
    [19]="berserker",[28]="shadow",[31]="moonkin"}
local formNames={["猎豹形态"]="cat",["熊形态"]="bear",["巨熊形态"]="bear",["枭兽形态"]="moonkin",
    ["战斗姿态"]="battle",["防御姿态"]="defensive",["狂暴姿态"]="berserker",["暗影形态"]="shadow"}
function BL.form()
    local id=read(GetShapeshiftFormID)
    if forms[id] then return forms[id] end
    local idx=read(GetShapeshiftForm)
    if idx and idx>0 then
        local _,_,_,spell=read(GetShapeshiftFormInfo,idx)
        local name=spell and read(C_Spell and C_Spell.GetSpellName,spell)
        if formNames[name] then return formNames[name] end
    end
    return "caster"
end

BL.allowed={
    DRUID={"auto","dps","heal","tank"}, PALADIN={"auto","dps","heal","tank"},
    SHAMAN={"auto","dps","heal","tank"}, PRIEST={"auto","dps","heal"}, WARRIOR={"auto","dps","tank"},
}
function BL.roles(s) return BL.allowed[s.class] or {"auto","dps"} end
function BL.role(s,choice)
    for _,r in ipairs(BL.roles(s)) do
        if choice==r and r~="auto" then return r end
    end
    local c,p=s.class,s.spec
    if c=="DRUID" then
        if s.form=="bear" then return "tank" end
        if s.form=="cat" or s.form=="moonkin" then return "dps" end
        if p==3 or (p==0 and s.gear.heal>s.gear.spell) then return "heal" end
    elseif c=="PRIEST" then
        if p==3 or s.form=="shadow" or (p==0 and s.has("暗影形态")) then return "dps" end
        if p>0 or s.gear.heal>0 or read(IsInGroup) then return "heal" end
    elseif c=="WARRIOR" and (s.form=="defensive" or p==3 or (p==0 and s.gear.shield)) then return "tank"
    elseif c=="PALADIN" then
        if p==2 or (p==0 and s.gear.shield and s.has("愤怒圣印")) then return "tank" end
        if p==1 or (p==0 and s.gear.heal>s.gear.spell) then return "heal" end
    elseif c=="SHAMAN" and (p==3 or (p==0 and s.gear.heal>s.gear.spell)) then return "heal" end
    return "dps"
end
