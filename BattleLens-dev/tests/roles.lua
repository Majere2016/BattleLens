-- Run from the workspace root with Lua 5.1. No WoW globals or dependencies.
local BL={}
assert(loadfile("BattleLens/Roles.lua"))("BattleLens",BL)

local count=0
local function check(name,condition)
    assert(condition,"failed: "..name)
    count=count+1
end

local function actor(class,role,spells)
    local s={class=class,role=role,race="",combat=true,hp=100,rage=35,mana=90,
        talents={},gear={heal=0,shield=true},form=class=="DRUID" and "bear" or "defensive",
        allies={},auras={},disabled={},remote={},book={}}
    for spell in spells:gmatch("[^ ]+") do s.book[spell]=true end
    s.has=function(name) return s.book[name]==true end
    s.buff=function(name,unit,mine)
        local aura=s.auras[(unit or "player")..name]
        if not aura or (mine and aura.other) then return 0,0 end
        return aura.time,aura.stacks
    end
    s.debuff=function(name,unit,mine) return s.buff(name,unit or "target",mine) end
    s.offer=function(name,reason,unit)
        if not s.has(name) or s.disabled[name] or s.remote[unit] then return end
        assert(unit and reason and reason~="")
        return {name=name,unit=unit,reason=reason}
    end
    return s
end

local function ally(s,id,hp,group,tank)
    local p={hp=hp,missing=(100-hp)*40,unit=id,tank=tank,subgroup=group,group=group==1}
    s.allies[#s.allies+1]=p
    return p
end

local function aura(s,unit,spell,time,stacks,other)
    s.auras[unit..spell]={time=time or 10,stacks=stacks or 1,other=other}
end

local function expect(s,name,unit)
    local result=BL[s.role](s,s.offer)
    local actual=result and result.name or nil
    local context=s.class.." "..s.role.." expected "..tostring(name).." @ "..tostring(unit)
        ..", got "..tostring(actual).." @ "..tostring(result and result.unit)
    check(context,actual==name and (not unit or result.unit==unit))
end

local p=actor("PRIEST","heal","真言术：盾 快速治疗 苦修 治疗祷言 愈合祷言 恢复 治疗术 强效治疗术")
expect(p,nil)
local tank=ally(p,"party1",29,1,true)
expect(p,"真言术：盾","party1")
aura(p,"party1","虚弱灵魂")
expect(p,"苦修","party1")
p.disabled["苦修"]=true
expect(p,"快速治疗","party1")
p.auras={}
aura(p,"party1","真言术：盾")
expect(p,"快速治疗","party1")
p.book["神圣恩典"]=true
p.race="Human"
expect(p,"神圣恩典","party1")
p.race="Dwarf"
expect(p,"快速治疗","party1")
p.remote.party1=true
ally(p,"party2",32,1)
expect(p,"真言术：盾","party2")
p.remote.party1=false
tank.hp=41
p.allies[2].hp=38
expect(p,"快速治疗","party2")

-- Three injured people across two parties cannot justify a subgroup heal.
p.allies={}
ally(p,"raid1",68,2)
ally(p,"raid2",70,1)
ally(p,"raid3",73,2)
expect(p,"强效治疗术","raid1")
ally(p,"raid4",75,2)
expect(p,"治疗祷言","raid1")
p.mana=12
expect(p,"强效治疗术","raid1")
p.gear.heal=1700
expect(p,"治疗术","raid1")
p.mana=80
ally(p,"raid5",24,1)
expect(p,"真言术：盾","raid5")
p.allies={}
ally(p,"party1",72,1,true)
expect(p,"愈合祷言","party1")
ally(p,"player",96,1)
aura(p,"player","愈合祷言")
expect(p,"恢复","party1")
p.hp=60
p.talents["神圣联结"]=1
expect(p,"快速治疗","party1")

local d=actor("DRUID","heal","自然迅捷 治疗之触 回春术 野性成长 迅捷治愈 愈合 激活")
ally(d,"party1",25,1,true)
aura(d,"party1","回春术",10,1,true)
expect(d,"自然迅捷","player")
aura(d,"player","自然迅捷")
expect(d,"治疗之触","party1")
d.auras={}
aura(d,"party1","愈合")
expect(d,"迅捷治愈","party1")
d.allies[1].hp=65
ally(d,"party2",70,1)
ally(d,"party3",75,1)
expect(d,"野性成长","party1")
d.mana=15
expect(d,"激活","player")
d.mana=80
d.allies={d.allies[1]}
d.allies[1].hp=70
d.gear.items={[18]=279250}
expect(d,"迅捷治愈","party1")

local h=actor("PALADIN","heal","圣光守望 圣光术 圣光闪现 圣疗术 神圣震击")
ally(h,"party1",65,1)
ally(h,"party2",70,1)
ally(h,"party3",75,1)
expect(h,"圣光守望","party1")
aura(h,"party3","圣光守望")
expect(h,"神圣震击","party3")
h.allies[2].hp=8
expect(h,"圣疗术","party2")
h.disabled["圣疗术"]=true
expect(h,"神圣震击","party2")
h.allies={h.allies[1]}
h.gear.items={[18]=279248}
expect(h,"神圣震击","party1")

local sh=actor("SHAMAN","heal","激流 治疗波 次级治疗波 治疗链 水之护盾")
expect(sh,"水之护盾","player")
ally(sh,"party1",67,1)
ally(sh,"party2",68,1)
ally(sh,"party3",69,1)
expect(sh,"激流","party1")
aura(sh,"party2","激流")
expect(sh,"治疗链","party2")
sh.allies[3].hp=25
expect(sh,"次级治疗波","party3")
sh.allies={sh.allies[1]}
sh.disabled["激流"]=true
sh.gear.items={[18]=279249}
expect(sh,"次级治疗波","party1")

local b=actor("DRUID","tank","巨熊形态 熊形态 低吼 割伤 挥击 精灵之火 原始撕咬 树皮术 狂暴回复 槌击")
b.form="caster"
expect(b,"巨熊形态","player")
b.form="bear"
b.combat=false
expect(b,"精灵之火","target")
b.combat,b.lostAggro=true,true
expect(b,"低吼","target")
b.boss=true
expect(b,"割伤","target")
b.hp=25
expect(b,"树皮术","player")
b.disabled["树皮术"]=true
expect(b,"狂暴回复","player")
aura(b,"player","狂暴回复")
b.rage=20
expect(b,"精灵之火","target")
b.hp,b.rage=100,30
aura(b,"target","割伤",10,1)
expect(b,"割伤","target")
b.gear.items={[18]=279251}
expect(b,"原始撕咬","target")
b.disabled["原始撕咬"]=true
expect(b,"割伤","target")
b.disabled["原始撕咬"]=false
aura(b,"target","割伤",12,5)
expect(b,"原始撕咬","target")
b.aoe=true
expect(b,"挥击","target")
aura(b,"target","割伤",2,5)
expect(b,"割伤","target")
b=actor("DRUID","tank","熊形态 低吼 槌击")
expect(b,"槌击","target")
b.disabled["槌击"]=true
expect(b,nil)

local w=actor("WARRIOR","tank","防御姿态 嘲讽 盾牌格挡 破釜沉舟 盾墙 盾牌猛击 复仇 破甲攻击")
expect(w,"盾牌猛击","target")
w.hp=18
expect(w,"盾墙","player")
w.gear.shield=false
expect(w,"破釜沉舟","player")
w.hp=100
expect(w,"复仇","target")
w.disabled["复仇"]=true
expect(w,"破甲攻击","target")
w.lostAggro=true
expect(w,"嘲讽","target")
w.form="battle"
expect(w,"防御姿态","player")

local k=actor("PALADIN","tank","神圣打击 正义之怒 愤怒圣印 审判 神圣之盾 圣殿骑士壁垒")
expect(k,"正义之怒","player")
aura(k,"player","正义之怒")
k.lostAggro=true
expect(k,"愤怒圣印","player")
aura(k,"player","愤怒圣印")
expect(k,"审判","target")
k.boss=true
expect(k,"神圣之盾","player")
k.gear.items={[18]=279247}
check("steadfast libram",BL.tank(k,k.offer).reason:find("坚定圣契",1,true))
k.hp=25
expect(k,"圣殿骑士壁垒","player")
aura(k,"player","自律")
k.gear.shield=false
expect(k,"神圣打击","target")

local j=actor("SHAMAN","tank","闪电之盾 风暴打击 大地震击")
expect(j,"闪电之盾","player")
aura(j,"player","闪电之盾")
expect(j,"风暴打击","target")
j.lostAggro=true
expect(j,"大地震击","target")

for _,s in ipairs({p,d,h,sh,b,w,k,j}) do
    -- Plans must remain useful with no live combat data.
    s.buff,s.debuff,s.hp,s.mana,s.allies,s.rage=nil,nil,nil,nil,nil,nil
    for _,multi in ipairs({false,true}) do
        s.aoe=multi
        local rows={}
        BL.rolePlan(s,function(reason,...)
            for _,spell in ipairs({...}) do
                if s.has(spell) then rows[spell]=reason; return true end
            end
            return false
        end)
        check(s.class.." "..s.role.." plan",next(rows)~=nil)
        if not s.gear.shield then
            for _,shield in ipairs({"神圣之盾","盾牌格挡","盾墙","盾牌猛击"}) do
                check("missing shield equipment",not rows[shield])
            end
        end
    end
end

print("Roles OK · "..count.." checks")
