"""Run from the workspace root using Python + lupa (Lua 5.1)."""
import json
from pathlib import Path
from lupa.lua51 import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
client = lua.execute('return dofile("BattleLens-dev/tests/client.lua")')
lua.execute('print=function() end')
# Synthetic, deliberately small spellbooks. The panel, rules, labels, and key
# names all come from the actual addon, through the same fixture as the tests.
samples = [
    ("神牧","PRIEST","牧师","Dwarf","矮人",2,0,"真言术：盾 快速治疗 愈合祷言 恢复 治疗祷言 强效治疗术 治疗术 石像形态 心灵专注","神圣联结"),
    ("暗牧","PRIEST","牧师","Human","人类",3,28,"暗言术：痛 噬灵瘟疫 心灵震爆 精神鞭笞 暗言术：灭 生存意志 沉默 真言术：盾 渐隐术 射击 暗影形态","精神鞭笞"),
    ("熊坦","DRUID","德鲁伊","NightElf","暗夜精灵",2,5,"精灵之火 割伤 原始撕咬 低吼 挥击 树皮术 狂暴回复 挫志咆哮 艾露恩之光 重击 巨熊形态","割伤"),
    ("猫德","DRUID","德鲁伊","Tauren","牛头人",2,1,"斜掠 撕碎 撕扯 凶猛撕咬 变形之力 爪击 树皮术 战争践踏 猎豹形态","变形之力"),
    ("防战","WARRIOR","战士","Orc","兽人",3,18,"防御姿态 盾牌猛击 盾牌格挡 复仇 雷霆一击 破甲攻击 嘲讽 盾墙 血性狂怒 破釜沉舟 盾击","先锋"),
    ("防骑","PALADIN","圣骑士","Dwarf","矮人",2,0,"正义之怒 愤怒圣印 神圣打击 审判 奉献 神圣之盾 圣殿骑士壁垒 石像形态 圣疗术 制裁之锤","钢铁信条"),
    ("奶萨","SHAMAN","萨满祭司","Troll","巨魔",3,0,"激流 次级治疗波 治疗链 自然迅捷 治疗波 水之护盾 法力之潮图腾 狂暴 极速再生 地震术","自然迅捷"),
    ("火法","MAGE","法师","Gnome","侏儒",2,0,"火球术 炎爆术 火焰冲击 烈焰风暴 魔爆术 法术反制 我知道了！ 冰霜新星 闪现术 寒冰屏障","热力迸发"),
    ("刺杀贼","ROGUE","潜行者","Human","人类",1,0,"毁伤 切割 刺骨 背刺 邪恶攻击 脚踢 闪避 消失 生存意志","毁伤"),
    ("射击猎","HUNTER","猎人","NightElf","暗夜精灵",2,0,"狙击 毒蛇钉刺 瞄准射击 奥术射击 自动射击 多重射击 假死 艾露恩之光 摔绊","瞄准射击"),
    ("毁灭术","WARLOCK","术士","Scourge","亡灵",3,0,"献祭 燃烧 烧尽 腐蚀术 火焰之雨 死亡缠绕 吸取生命 被遗忘者的意志 暗影箭","影与焰"),
]
data=[]
for tag,cls,name,race,race_name,spec,form,book,talent in samples:
    client['class'],client.className,client.race,client.raceName=cls,name,race,race_name
    client.form,client.talent=form,talent
    points=[10,10,10]
    points[spec-1]=31
    client.points=lua.table_from(points)
    client.learn(book)
    client["items"]=lua.table_from({16:101})
    client.healing=0
    if cls=='PRIEST': client["items"][18]=102
    if tag=='神牧': client.healing=417
    if tag=='奶萨': client.healing=382
    if tag=='熊坦': client["items"][18]=279251
    if tag in ('防战','防骑','奶萨'): client['items']=lua.table_from({16:105,17:104})
    if cls=='ROGUE': client['items']=lua.table_from({16:105,17:105})
    if cls=='HUNTER':
        lua.execute('local orig=C_Item.GetItemInfoInstant; C_Item.GetItemInfoInstant=function(id) if id==106 then return 106,"","","INVTYPE_RANGED",1,2,2 end; return orig(id) end')
        client['items'][18]=106
    client.restricted=True
    if not client.panel: client.event("PLAYER_LOGIN")
    else: client.event("PLAYER_ENTERING_WORLD"); client.tick()
    record=dict(tag=tag,scenes=[])
    cmd=lua.globals().SlashCmdList.BATTLELENS
    for mode in ('single','aoe','rescue'):
        cmd(mode)
        f=client.panel
        scene=dict(title=f.title.textValue,meta=f.meta.textValue,gear=f.gear.textValue,race=f.race.textValue,rows=[])
        for device in ('pc','pad','deck'):
            cmd(device)
            pages=int(f.buttons[3].text.textValue.split('/')[1].split('>')[0])
            index=0
            for _ in range(pages):
                for i in range(1,5):
                    card=f.cards[i]
                    if not card.frame.shown: continue
                    if device=='pc': scene['rows'].append(dict(name=card.title.textValue,reason=card.reason.textValue))
                    assert scene['rows'][index]['name']==card.title.textValue
                    scene['rows'][index][device]=card.key.textValue
                    index+=1
                cmd('page')
            assert index>=3,tag
        record['scenes'].append(scene)
    data.append(record)
template=Path('BattleLens-dev/preview.template.html').read_text()
Path('BattleLens-手法预览.html').write_text(template.replace('/*DATA*/',json.dumps(data,ensure_ascii=False,separators=(',',':'))))
print('Rendered',len(data),'sample profiles from Lua with',sum(len(s['rows']) for d in data for s in d['scenes']),'card rows across scenes')
