-- Minimal deterministic client used only by the integration test and preview.
local m={now=100,form=0,combat=false,restricted=false,active=1,locale="zhCN",
    class="PRIEST",className="牧师",race="Dwarf",raceName="矮人",points={20,31,0},
    spells={},items={[16]=101,[18]=102,[13]=103},conditions={},known={},blocked={},
    hp={player=95,party1=31,target=78},w=1280,h=800,scale=1,device="pc",talent="神圣联结"}
local function noOp() end
local function yes() return true end
local function no() return false end
local Frame={}
local function widget(parent)
    return setmetatable({parent=parent,scripts={},shown=true,scale=1}, {__index=Frame})
end
for name in ("SetWordWrap SetFont SetTextColor SetJustifyH SetColorTexture ClearAllPoints SetMovable SetClampedToScreen SetFrameStrata EnableMouse RegisterForDrag SetStatusBarTexture SetMinMaxValues SetStatusBarColor SetDrawEdge SetTexCoord SetAllPoints SetShadowOffset"):gmatch("[^ ]+") do Frame[name]=noOp end
function Frame:GetParent() return self.parent end
function Frame:CreateTexture() return widget(self) end
function Frame:CreateFontString() return widget(self) end
function Frame:SetText(t) self.textValue=t end
function Frame:SetDesaturated(value) self.dim=value end
function Frame:SetTexture(t) self.texture=t end
function Frame:SetSize(w,h) self.w,self.h=w,h end
function Frame:SetScript(name,fn) self.scripts[name]=fn end
function Frame:SetPoint(...) self.anchor={...} end
function Frame:SetScale(s) self.scale=s end
function Frame:GetScale() return self.scale end
function Frame:GetEffectiveScale() return self.scale end
function Frame:GetWidth() return self.w end
function Frame:GetHeight() return self.h end
function Frame:Hide() self.shown=false end
function Frame:Show() self.shown=true end
function Frame:IsShown() return self.shown end
function Frame:SetShown(b) self.shown=b end
function Frame:SetValue(n) self.value=n end
function Frame:SetCooldownFromDurationObject(d) self.duration=d end
function Frame:RegisterEvent(e) self[e]=true end
UIParent=widget()
UIParent:SetSize(m.w,m.h)
GameFontNormal={GetFont=function() return "test" end}
GameTooltip={Hide=noOp}
function CreateFrame(kind,name,parent)
    local f=widget(parent)
    if not parent then m.events=f end
    if name=="BattleLensPanel" then m.panel=f end
    return f
end
SlashCmdList={}
function m.event(event)
    assert(m.events[event],event)
    m.events.scripts.OnEvent(m.events,event)
end
function m.tick(dt)
    m.now=m.now+(dt or .5)
    m.events.scripts.OnUpdate(m.events,dt or .5)
end
local secret=setmetatable({},{__tostring=function() error("secret read") end})
m.secret=secret
function issecretvalue(v) return v==secret end
function GetTime() return m.now end
function GetShapeshiftFormID() return m.form end
function InCombatLockdown() return m.combat end
UnitAffectingCombat=InCombatLockdown
function UnitRace() return m.raceName,m.race end
function UnitClass() return m.className,m.class end
function UnitLevel() return 60 end
function UnitExists(u) return m.hp[u]~=nil end
function UnitHealth(u) return m.restricted and secret or m.hp[u]*40 end
function UnitHealthPercent(u) return m.restricted and secret or m.hp[u]/100 end
function UnitHealthMax() return 4000 end
function UnitPower(u,kind) return ({[0]=850,[1]=34,[3]=67,[4]=3})[kind] end
function UnitPowerMax() return 1000 end
function GetUnitSpeed() return m.speed or 0 end
function UnitName(u) return ({player="测试",party1="前排",target="木桩"})[u] end
function UnitIsUnit(a,b) return a==b end
function UnitCanAssist(_,u) return u~="target" end
function UnitCanAttack(_,u) return u=="target" and m.hp.target~=nil end
function UnitGroupRolesAssigned(u) return u=="party1" and "TANK" or "NONE" end
UnitIsConnected=yes
UnitIsDeadOrGhost=no
IsInRaid=no
function GetNumSubgroupMembers() return 1 end
function GetSpellBonusHealing() return m.healing or 417 end
function GetSpellBonusDamage() return 220 end
function UnitArmor() return 0,8300 end
function UnitAttackPower() return 500,24,-10 end
function GetInventoryItemID(_,slot) return m.items[slot] end
function GetInventoryItemDurability(slot) return m.broken==slot and 0 or 60 end
function GetInventoryItemTexture() return 3 end
C_Item={
    GetItemInfoInstant=function(id)
        if id==101 then return id,"","","INVTYPE_2HWEAPON",1,2,10 end
        if id==102 then return id,"","","INVTYPE_RANGEDRIGHT",1,2,19 end
        if id==104 then return id,"","","INVTYPE_SHIELD",1,4,6 end
        if id==105 then return id,"","","INVTYPE_WEAPON",1,2,15 end
        return id,"","","INVTYPE_RELIC",1,4,8
    end,
    GetItemNameByID=function(id) if not m.waiting then return "示例饰品" end end,
    GetItemSpell=function(id) if id==103 then return "法力恢复",777 end end,
}
C_SpecializationInfo={
    GetActiveSpecGroup=function() return m.active end,
    GetCombatConfigIDForSpecGroup=function(group) return 900+group end
}
C_Traits={
    GetConfigInfo=function(id) m.config=id; return {treeIDs={9}} end,
    GetGroupDisplayInfoByTreeID=function() return {{groupID=41},{groupID=42},{groupID=43}} end,
    GetGroupCurrencyInfo=function(id,ids)
        local rows={}
        for i=3,1,-1 do rows[#rows+1]={traitNodeGroupID=ids[i],currencyInfos={{spent=m.points[i]}}} end
        return rows
    end,
    GetTreeNodes=function() return {19,20} end,
    GetNodeInfo=function(id,n) return {activeRank=n==19 and 1 or 0,activeEntry={entryID=n}} end,
    GetEntryInfo=function(id,n) return {definitionID=n} end,
    GetDefinitionInfo=function(n) return {spellID=n+5000} end,
}
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1}}
function m.learn(names)
    m.spells,m.known={},{}
    for name in names:gmatch("[^ ]+") do
        local idx=#m.spells+1
        m.spells[idx]={spellID=idx,actionID=idx,itemType=1,name=name,iconID=idx+1000}
        m.known[name]=idx
    end
    for _,item in ipairs({{itemType=1,isPassive=true},{itemType=1,isOffSpec=true},{itemType=3},{itemType=1,low=true}}) do
        item.name="跳过"; item.spellID=#m.spells+1
        m.spells[#m.spells+1]=item
    end
end
m.learn("真言术:盾 快速治疗 愈合祷言 恢复 治疗祷言 治疗术 强效治疗术 石像形态 心灵专注")
C_SpellBook={
    GetNumSpellBookSkillLines=function() return 1 end,
    GetSpellBookSkillLineInfo=function() return {itemIndexOffset=7,numSpellBookItems=#m.spells} end,
    GetSpellBookItemInfo=function(i,bank) return m.spells[i-7] end,
    IsSpellBookItemLowRank=function(i) return m.spells[i-7].low end,
}
C_Spell={
    GetSpellName=function(id) return id==5019 and m.talent or "未点" end,
    GetSpellInfo=function(id) return {castTime=id==2 and 1500 or 0} end,
    IsSpellUsable=function(id) return not m.blocked[id] end,
    IsCurrentSpell=no, IsAutoRepeatSpell=no,
    IsSpellInRange=function(id,u) return m.far~=u end,
    GetSpellCooldown=function(id) return m.conditions[id] or {startTime=0,duration=0,isEnabled=true} end,
    GetSpellCooldownDuration=function(id) return {id=id} end,
}
C_Secrets={ShouldAurasBeSecret=function() return m.locked end,ShouldCooldownsBeSecret=no}
C_UnitAuras={GetUnitAuras=function(u,filter) m.queries=(m.queries or 0)+1; return m.auras or {} end}
C_AssistedCombat={IsAvailable=function() return m.assist~=nil end,GetNextCastSpell=function() return m.assist end}
function GetActionBarPage() return 1 end
function GetActionInfo(slot) if slot<=12 then return "spell",slot end end
local pads={"PAD1","PAD2","PAD4","PAD3","PADDLEFT","PADDRIGHT","PADDUP","PADDDOWN","PADLSHOULDER","PADRSHOULDER"}
function GetBindingKey(command)
    local n=tonumber(command:match("^ACTIONBUTTON(%d+)$"))
    if n then return tostring(n),pads[n] end
end
function GetPhysicalScreenSize() return m.w,m.h end
InputUtil={IsGamepadUIEnabled=function() return m.device~="pc" end}
local BL={}
for file in io.lines("BattleLens/BattleLens.toc") do
    if file:match("%.lua$") then assert(loadfile("BattleLens/"..file))("BattleLens",BL) end
end
m.BL=BL
return m
