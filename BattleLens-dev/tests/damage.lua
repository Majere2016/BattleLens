-- From the workspace root: lua BattleLens-dev/tests/damage.lua
local BL = {}
assert(loadfile("BattleLens/Damage.lua"))("BattleLens", BL)
local liveTests, planTests = 0, 0

local function player(class, spec, spells)
    local s = {
        class=class, spec=spec, gear={}, talents={}, form="caster", aoe=false, book={},
        hp=100, mana=100, enemyHP=100, rage=50, combo=0, energy=100,
        combat=true, moving=false, boss=false, buffs={}, dots={}, blocked={},
    }
    for name in spells:gmatch("[^ ]+") do s.book[name]={name=name} end
    s.has=function(name) return s.book[name] ~= nil end
    s.buff=function(name)
        local n=s.buffs[name] or 0
        return n>0 and 10 or 0, n
    end
    s.debuff=function(name,unit,mine)
        if s.dots[name] then
            assert(unit=="target" and mine, "DoT lookup must be player-specific")
        end
        return s.dots[name] or 0, 1
    end
    return s
end

local function expect(s, want, unit)
    local pick=BL.damage(s, function(name, reason, target)
        if s.has(name) and not s.blocked[name] then
            assert(reason and #reason>0)
            return {name=name,unit=target}
        end
    end)
    local got=pick and pick.name
    assert(got==want, s.class.." expected "..tostring(want)..", got "..tostring(got))
    if pick then assert(pick.unit==(unit or "target"), "bad unit for "..pick.name) end
    liveTests=liveTests+1
end

local function plan(s, first, exclude)
    -- Access to any live field, including a nil check, fails immediately.
    local profile=setmetatable({
        class=s.class,spec=s.spec,gear=s.gear,talents=s.talents,form=s.form,
        aoe=s.aoe,book=s.book,has=s.has,
    },{__index=function(_,key) error("plan read a live field: "..key) end})
    local rows,seen={},{}
    BL.damagePlan(profile,function(reason,name)
        if not profile.has(name) then return false end
        assert(not seen[name], "duplicate plan entry "..name)
        assert(reason and #reason>0 and #reason<=48, "long hint: "..reason)
        seen[name]=true
        rows[#rows+1]=name
        return true
    end)
    if first then assert(rows[1]==first, s.class.." plan expected "..first..", got "..tostring(rows[1])) end
    if exclude then assert(not seen[exclude],"unexpected "..exclude.." in plan") end
    planTests=planTests+1
    return rows
end

local s=player("PRIEST",3,"暗影形态 暗言术：痛 噬灵瘟疫 心灵震爆 精神鞭笞 暗言术：灭 射击")
expect(s,"暗影形态","player")
s.form="shadow"
expect(s,"暗言术：痛")
s.dots["暗言术：痛"]=11
expect(s,"噬灵瘟疫")
s.dots["噬灵瘟疫"]=5
expect(s,"心灵震爆")
s.blocked["心灵震爆"]=true
expect(s,"精神鞭笞")
s.enemyHP=17
expect(s,"暗言术：灭")
s.hp=35
expect(s,"精神鞭笞")
s.mana=8
expect(s,"精神鞭笞")
s.gear.wand=true
expect(s,"射击")
local cards=plan(s,"暗言术：痛","暗影形态")
assert(cards[3]=="心灵震爆" and cards[4]=="精神鞭笞")
s=player("PRIEST",1,"神圣之火 惩击 苦修")
s.talents["圣光之力"]=2
expect(s,"神圣之火")
s.dots["神圣之火"]=5
expect(s,"苦修")

s=player("DRUID",2,"猎豹形态 斜掠 撕碎 撕扯 凶猛撕咬 变形之力 爪击")
expect(s,"猎豹形态","player")
s.form="cat"
expect(s,"斜掠")
s.dots["斜掠"]=6
expect(s,"撕碎")
s.combo=5
expect(s,"撕扯")
s.enemyHP=11
expect(s,"凶猛撕咬")
s.combo,s.energy=0,10
expect(s,"变形之力","player")
plan(s,"斜掠")
s=player("DRUID",1,"愤怒 星火术 飓风")
s.talents["日月之蚀"]=3
expect(s,"愤怒")
s.buffs["日月之蚀"]=2
expect(s,"星火术")
s.aoe=true
expect(s,"飓风")
plan(s,"飓风")

s=player("WARRIOR",1,"致死打击 斩杀 撕裂 穿刺打击 猛击 英勇打击")
s.gear.twoHand=true
s.talents["血之气息"]=2
expect(s,"撕裂")
s.dots["撕裂"]=10
expect(s,"致死打击")
s.rage=9
expect(s,"穿刺打击")
s.rage,s.enemyHP=30,16
expect(s,"斩杀")
plan(s,"穿刺打击","猛击")
s=player("WARRIOR",2,"嗜血 旋风斩")
s.gear.dual,s.talents["怒击"]=true,1
expect(s,"嗜血")
s.aoe=true
expect(s,"旋风斩")
plan(s,"旋风斩")

s=player("ROGUE",1,"毁伤 背刺 邪恶攻击 切割 毒针 刺骨")
s.gear.dagger=true
expect(s,"背刺")
plan(s,"切割","毁伤")
s.gear.offDagger=true
expect(s,"毁伤")
s.combo=1
expect(s,"切割")
s.combo,s.buffs["切割"]=5,1
expect(s,"毒针")
s.buffs["毒针"]=1
expect(s,"刺骨")
s.gear.dagger,s.combo=false,0
expect(s,"邪恶攻击")

s=player("HUNTER",2,"狙击 毒蛇钉刺 瞄准射击 奥术射击 多重射击 猛禽一击")
expect(s,"猛禽一击")
plan(s,"猛禽一击","狙击")
s.gear.ranged,s.combat=true,false
expect(s,"狙击")
s.combat=true
expect(s,"毒蛇钉刺")
s.dots["毒蛇钉刺"]=8
expect(s,"瞄准射击")
s.aoe=true
expect(s,"多重射击")
plan(s,"多重射击")
s.moving=true
expect(s,"奥术射击")

s=player("MAGE",1,"奥术冲击 奥术飞弹 奥术愤怒 火焰冲击 暴风雪")
expect(s,"奥术冲击")
s.buffs["奥术冲击"]=3
expect(s,"奥术愤怒")
s.buffs["飞弹连射"]=1
expect(s,"奥术飞弹")
plan(s,"奥术冲击","暴风雪")
s=player("MAGE",2,"火球术 炎爆术 霜火之箭")
s.talents["热力迸发"]=1
expect(s,"火球术")
s.talents["点燃"],s.talents["寒冰碎片"]=5,5
expect(s,"霜火之箭")
s.buffs["热力迸发"]=3
expect(s,"炎爆术")
s.moving=true
expect(s,nil)

s=player("WARLOCK",1,"腐蚀术 痛苦灾祸 折磨 暗影箭")
expect(s,"腐蚀术")
s.dots["腐蚀术"]=8
expect(s,"痛苦灾祸")
s.dots["浩劫灾祸"]=16
expect(s,"折磨")
plan(s,"腐蚀术")
s=player("WARLOCK",3,"献祭 燃烧 烧尽")
expect(s,"献祭")
s.dots["献祭"]=8
expect(s,"烧尽")
s.talents["影与焰"]=2
expect(s,"燃烧")

s=player("SHAMAN",1,"烈焰震击 熔岩爆裂 闪电箭 闪电链")
expect(s,"烈焰震击")
s.dots["烈焰震击"]=7
expect(s,"熔岩爆裂")
s.blocked["熔岩爆裂"]=true
expect(s,"闪电箭")
plan(s,"烈焰震击","闪电链")
s=player("SHAMAN",2,"风暴打击 闪电箭 大地震击")
s.talents["漩涡武器"]=5
expect(s,"风暴打击")
s.blocked["风暴打击"]=true
s.buffs["漩涡武器"]=5
expect(s,"闪电箭")

s=player("PALADIN",3,"正义圣印 命令圣印 审判 神圣打击 奉献")
expect(s,"正义圣印","player")
plan(s,"正义圣印","命令圣印")
s.gear.twoHand=true
expect(s,"命令圣印","player")
plan(s,"命令圣印","正义圣印")
s.buffs["命令圣印"]=1
expect(s,"审判")
s.buffs["愤怒圣印"]=1
s.blocked["命令圣印"]=true
expect(s,"神圣打击")
s.aoe=true
expect(s,"奉献","player")

-- Each starting character gets a usable fallback without talents.
for class,spell in pairs({WARLOCK="暗影箭",SHAMAN="闪电箭",PRIEST="惩击",MAGE="火球术",
        ROGUE="邪恶攻击",WARRIOR="英勇打击",DRUID="愤怒",HUNTER="猛禽一击",PALADIN="正义圣印"}) do
    s=player(class,0,spell)
    expect(s,spell,class=="PALADIN" and "player" or "target")
    plan(s,spell)
    for spec=0,3 do
        s.spec=spec
        for _,aoe in ipairs({false,true}) do
            s.aoe=aoe
            assert(#plan(s)>0,class.." low-level plan omitted fallback")
        end
    end
end
s=player("UNKNOWN",0,"")
expect(s,nil)
assert(#plan(s)==0)
print(("Damage: %d live cases, %d restricted plans passed"):format(liveTests,planTests))
