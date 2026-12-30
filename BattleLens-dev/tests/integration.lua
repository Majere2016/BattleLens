local m=dofile("BattleLens-dev/tests/client.lua")
local BL=m.BL
local checks=0
local function eq(a,b)
    checks=checks+1
    if a~=b then error(("check %d got %s expected %s"):format(checks,tostring(a),tostring(b))) end
end
local s=BL.profile()
eq(m.config,901); eq(s.spec,2); eq(s.talents["神圣联结"],1); eq(s.talents["未点"],nil)
eq(s.gear.twoHand,true); eq(s.gear.wand,true); eq(s.gear.ap,514); eq(s.gear.heal,417)
eq(s.gear.trinkets[1].slot,13); eq(s.known,9); eq(s.has("跳过"),false); eq(s.has("真言术：盾"),true)
local db={scene=1,role="auto"}
BL.prepare(s,db)
eq(s.role,"heal"); eq(s.raceTip:find("石像形态",1,true),1)
m.combat=true
local p,status=BL.live(s)
eq(p.name,"真言术:盾"); eq(p.unit,"party1"); eq(p.who,"前排"); eq(status,"即时建议")
m.conditions[1]={startTime=100,duration=10}
eq(BL.live(s).name,"快速治疗")
m.speed=2; eq(BL.live(s).name,"恢复")
m.speed=0; m.far="party1"; eq(BL.live(s),nil)
m.far=nil; m.conditions[1]={startTime=m.secret,duration=m.secret}
p,status=BL.live(s); eq(p,nil); eq(status,"数据受限")
m.conditions[1]=nil; m.auras={{name=m.secret,expirationTime=1,applications=0}}
p,status=BL.live(s); eq(p,nil); eq(status,"数据受限")
m.auras={{name="虚弱灵魂",expirationTime=200,applications=0}}
eq(BL.live(s).name,"快速治疗")
m.auras=nil; m.locked=true
local n=m.queries
p,status=BL.live(s); eq(status,"数据受限"); eq(m.queries,n)
m.locked=false; m.combat=false; m.restricted=true
eq(BL.read(UnitHealth,"player"),nil)
m.event("PLAYER_LOGIN")
local f=m.panel
local function name(i) return f.cards[i or 1].title.textValue end
local function key() return f.cards[1].key.textValue end
local cmd=SlashCmdList.BATTLELENS
eq(f.shown,true); eq(f.state.textValue,"受限 · 条件卡"); eq(f.bar1.value,m.secret)
eq(f.cards[1].cd.duration.id,1); eq(key(),"1"); eq(name(),"真言术:盾")
m.blocked[1]=true; m.tick(); eq(f.cards[1].icon.dim,true)
m.blocked[1]=nil; m.tick(); eq(f.cards[1].icon.dim,false)
cmd("deck"); eq(key(),"A"); eq(BattleLensDB.device,"deck")
cmd("pad"); eq(key(),"面下"); cmd("pc"); eq(key(),"1")
cmd("tank"); eq(BattleLensDB.role,"auto")
cmd("aoe"); eq(name(3),"治疗祷言"); cmd("rescue"); eq(BattleLensDB.scene,3)
cmd("rescue"); eq(BattleLensDB.scene,2)
cmd("compact"); eq(f.cards[3].frame.shown,false)
f.buttons[3].scripts.OnClick(); eq(name(),"治疗祷言")
cmd(""); eq(f.shown,false); cmd(""); eq(f.shown,true)
cmd("scale 1.4"); eq(f.scale,1.4); cmd("reset"); eq(f.scale,1); eq(BattleLensDB.scene,1)
m.active=2; m.points={10,0,41}; m.form=28
m.learn("暗影形态 暗言术：痛 噬灵瘟疫 心灵震爆 精神鞭笞 暗言术：灭 石像形态")
m.event("ACTIVE_TALENT_GROUP_CHANGED"); m.tick()
eq(m.config,902); eq(name(),"暗言术：痛"); eq(f.title.textValue,"暗影  /  输出 · 单体")
m.assist=4; m.tick(); eq(name(),"心灵震爆"); eq(f.state.textValue,"系统提示")
m.assist=m.secret; m.tick(); eq(f.state.textValue,"受限 · 条件卡"); m.assist=nil
m.restricted=false; m.tick(); eq(f.state.textValue,"即时建议"); eq(name(),"暗言术：痛")
m.items[16],m.items[17]=105,105
m.event("PLAYER_EQUIPMENT_CHANGED"); m.tick()
eq(BL.profile().gear.dual,true); eq(BL.profile().gear.offDagger,true)
m.broken=17; eq(BL.profile().gear.broken,1); eq(BL.profile().gear.dual,nil)
m.broken=nil; m.waiting=true; eq(BL.profile().gear.pending,true)
m.waiting=false; m.items[17]=104
eq(BL.profile().gear.shield,true)
m.class,m.className,m.race,m.raceName="DRUID","德鲁伊","NightElf","暗夜精灵"
m.form=5; m.points={11,40,0}
m.learn("巨熊形态 精灵之火 割伤 挥击 原始撕咬 低吼 狂暴回复 树皮术 艾露恩之光 猎豹形态 斜掠 爪击")
m.event("PLAYER_ENTERING_WORLD"); m.tick()
eq(f.title.textValue,"野性战斗  /  坦克 · 单体"); eq(f.race.textValue:find("艾露恩之光",1,true),1)
m.combat=true; m.hp.player=28; m.tick(); eq(name(),"树皮术")
m.form=1; m.event("UPDATE_SHAPESHIFT_FORM"); m.tick()
eq(f.title.textValue,"野性战斗  /  输出 · 单体"); eq(name(),"斜掠")
m.event("PLAYER_EQUIPMENT_CHANGED"); m.tick(); eq(f.gear.textValue:find("脱战后刷新",1,true)~=nil,true)
m.combat=false; m.event("PLAYER_REGEN_ENABLED"); m.tick()
eq(f.gear.textValue:find("脱战后刷新",1,true),nil)
for _,a in ipairs({{1280,800,"deck",1.2},{1280,720,"deck",.8},{1920,1080,"pad",1},{2560,1440,"pc",.8},{800,600,"pc",1.3}}) do
    m.w,m.h,m.device=a[1],a[2],a[3]
    UIParent:SetSize(a[1]/a[4],a[2]/a[4]); UIParent:SetScale(a[4])
    m.event("DISPLAY_SIZE_CHANGED"); m.tick()
    eq(f.scale*f.w<=UIParent.w and f.scale*f.h<=UIParent.h,true)
    eq(f.buttons[5].text.textValue,"·"..BL.devices[a[3]])
end
m.learn(""); m.event("SPELLS_CHANGED"); m.tick()
eq(name(),"技能书尚未就绪")
m.learn("猎豹形态 爪击"); m.tick(2)
eq(name(),"爪击")
print("Integration OK ("..checks.." checks)")
