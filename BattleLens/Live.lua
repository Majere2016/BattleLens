local _, BL = ...
local read,clean=BL.read,BL.clean

-- Live rules are optional. An unreadable value cannot imply a healthy unit,
-- an absent debuff, zero cost, or a ready spell.
local function health(unit)
    local hp=read(UnitHealth,unit)
    if not hp then return end
    local max=read(UnitHealthMax,unit)
    if max and max>0 then return hp*100/max, max-hp end
end

local function roster(s)
    local raid=read(IsInRaid)
    local group=1
    if raid then
        local i=read(UnitInRaid,"player")
        if i then group=select(3,read(GetRaidRosterInfo,i)) end
    end
    s.allies={}
    local function add(unit,subgroup)
        if not read(UnitExists,unit) or read(UnitIsDeadOrGhost,unit)
            or read(UnitIsConnected,unit)==false or read(UnitCanAssist,"player",unit)==false then return true end
        if unit~="player" then
            local near,checked=read(UnitInRange,unit)
            if checked and near==false then return true end
        end
        local hp,missing=health(unit)
        if not hp then return false end
        table.insert(s.allies,{unit=unit,hp=hp,missing=missing,name=read(UnitName,unit) or unit,
            tank=read(UnitGroupRolesAssigned,unit)=="TANK",subgroup=subgroup,group=group~=nil and subgroup==group})
        return true
    end
    if not add("player",group) then return false end
    local n=raid and read(GetNumGroupMembers) or read(GetNumSubgroupMembers)
    for i=1,n or 0 do
        local u=(raid and "raid" or "party")..i
        if not read(UnitIsUnit,u,"player") then
            local sub=1
            if raid then sub=select(3,read(GetRaidRosterInfo,i)) end
            if not add(u,sub) then return false end
        end
    end
    if read(UnitCanAssist,"player","target") then
        for _,ally in ipairs(s.allies) do if read(UnitIsUnit,ally.unit,"target") then return true end end
        if not add("target",nil) then return false end
    end
    return true
end

local function auras(s)
    local cache={}
    local function lookup(unit,name,filter,mine)
        if mine then filter=filter.."|PLAYER" end
        local key=unit..filter
        if not cache[key] then
            local data=read(C_UnitAuras and C_UnitAuras.GetUnitAuras,unit,filter)
            if not data then s.unknown=true; return 0,0 end
            local map={}
            for _,a in ipairs(data) do
                a=clean(a)
                local label=a and clean(a.name)
                local expires=a and clean(a.expirationTime)
                local count=a and clean(a.applications)
                if not label or not expires or not count then s.unknown=true; return 0,0 end
                map[label]={expires==0 and math.huge or math.max(0,expires-s.now),math.max(1,count)}
            end
            cache[key]=map
        end
        local spell=s.book[name]
        local hit=cache[key][name] or (spell and cache[key][spell.name])
        if hit then return hit[1],hit[2] end
        return 0,0
    end
    s.buff=function(name,unit,mine) return lookup(unit or "player",name,"HELPFUL",mine) end
    s.debuff=function(name,unit,mine) return lookup(unit or "target",name,"HARMFUL",mine) end
end

local function snapshot(profile,hostile)
    local s=setmetatable({now=GetTime(),combat=read(UnitAffectingCombat,"player")},{__index=profile})
    s.hp=health("player")
    if not s.hp then return end
    if hostile then
        s.enemyHP=health("target")
        s.boss=read(UnitClassification,"target")=="worldboss" or read(UnitLevel,"target")==-1
        if not s.enemyHP or s.enemyHP<=0 then return end
    end
    local speed=read(GetUnitSpeed,"player")
    if not speed then return end
    s.moving=speed>0
    if s.class~="ROGUE" and s.class~="WARRIOR" then
        local mana,max=read(UnitPower,"player",0),read(UnitPowerMax,"player",0)
        if not mana or not max or max<=0 then return end
        s.mana=mana*100/max
    end
    if s.class=="WARRIOR" or s.form=="bear" then
        s.rage=read(UnitPower,"player",1)
        if not s.rage then return end
    end
    if s.class=="ROGUE" or s.form=="cat" then
        s.energy,s.combo=read(UnitPower,"player",3),read(UnitPower,"player",4)
        if not s.energy or not s.combo then return end
    end
    if s.role=="heal" and not roster(s) then return end
    if s.role=="tank" and hostile then
        for i=1,5 do
            if read(UnitExists,"boss"..i) and read(UnitIsUnit,"boss"..i,"target") then s.boss=true; break end
        end
    end
    if s.role=="tank" and hostile and not s.boss and s.combat and not read(UnitIsPlayer,"target") then
        local threat=read(UnitThreatSituation,"player","target")
        s.lostAggro=threat and threat<2 and read(UnitIsPlayer,"targettarget")
            and not read(UnitIsUnit,"player","targettarget")
            and (read(UnitInParty,"targettarget") or read(UnitInRaid,"targettarget"))
            and read(UnitGroupRolesAssigned,"targettarget")~="TANK"
    end
    auras(s)
    return s
end

local function offerFor(s)
    return function(name,reason,unit)
        local a=s.book[name]
        if not a then return end
        local id=a.id
        local usable=read(C_Spell.IsSpellUsable,id)
        if usable==nil then s.unknown=true; return end
        if not usable or read(C_Spell.IsCurrentSpell,id) or read(C_Spell.IsAutoRepeatSpell,id) then return end
        if unit~="player" and read(C_Spell.IsSpellInRange,id,unit)==false then return end
        if s.moving and a.cast>0 and not ((name=="治疗之触" or name=="治疗波") and s.buff("自然迅捷")>0) then return end
        local cd=read(C_Spell.GetSpellCooldown,id)
        local start=cd and clean(cd.startTime)
        local duration=cd and clean(cd.duration)
        if not start or not duration then s.unknown=true; return end
        if clean(cd.isEnabled)==false then return end
        if start+duration>s.now+0.15 then return end
        local who=unit=="player" and "自己" or (read(UnitName,unit) or (unit=="target" and "目标" or unit))
        return {name=a.name,spell=a,reason=reason,unit=unit,who=who,live=true}
    end
end

local function interrupt(s,offer)
    local spell,_,_,_,_,_,_,locked=read(UnitCastingInfo,"target")
    if not spell then
        spell,_,_,_,_,_,locked=read(UnitChannelInfo,"target")
    end
    if not spell or locked~=false then return end
    for _,name in ipairs(BL.interrupts[s.class] or {}) do
        if name~="重击" and name~="制裁之锤" and name~="野性冲锋" and (name~="盾击" or s.gear.shield) then
            local pick=offer(name,"打断 "..spell,"target")
            if pick then return pick end
        end
    end
end

local function restricted(profile)
    local ac=C_AssistedCombat
    if profile.role=="dps" and not profile.aoe and ac and read(ac.IsAvailable) then
        local a=profile.byID[read(ac.GetNextCastSpell,false)]
        if a then return {name=a.name,spell=a,reason="客户端辅助战斗推荐",live=true,who="当前目标"},"系统提示" end
    end
    return nil,"数据受限"
end

function BL.live(profile)
    if read(UnitIsDeadOrGhost,"player") then return nil,"角色倒地" end
    if profile.scene==3 then return nil,"应急手法" end
    local hostile=read(UnitCanAttack,"player","target") and not read(UnitIsDeadOrGhost,"target")
    if not hostile and profile.role~="heal" then return nil,"选择敌人" end
    if not C_Spell or (C_Secrets and (read(C_Secrets.ShouldAurasBeSecret)
        or read(C_Secrets.ShouldCooldownsBeSecret))) then return restricted(profile) end
    local s=snapshot(profile,hostile)
    if not s then return restricted(profile) end
    local offer=offerFor(s)
    local pick
    if s.combat and s.hp<40 and s.race=="Troll" then pick=offer("极速再生","低血量时恢复自身","player") end
    if not pick and s.role=="heal" then pick=BL.heal(s,offer) end
    if not pick and hostile and s.hp>40 then pick=interrupt(s,offer) end
    if not pick and s.role=="tank" then pick=BL.tank(s,offer) end
    if not pick and s.role=="dps" then pick=BL.damage(s,offer) end
    if s.unknown then return restricted(profile) end
    if pick then return pick,"即时建议" end
    return nil,"条件提示"
end
