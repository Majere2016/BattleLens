-- Full adapter + rule matrix. These are smoke cases, not spell-balance assertions.
local m=dofile("BattleLens-dev/tests/client.lua")
local BL=m.BL
local scenarios=0
local spells={
    PRIEST="暗影形态 真言术：盾 快速治疗 恢复 治疗祷言 苦修 心灵震爆 精神鞭笞 暗言术：痛 神圣之火 惩击",
    WARRIOR="防御姿态 盾牌格挡 嘲讽 盾牌猛击 复仇 英勇打击 雷霆一击 斩杀 致死打击 盾墙",
    DRUID="熊形态 猎豹形态 枭兽形态 愤怒 回春术 治疗之触 愈合 低吼 原始撕咬 割伤 树皮术 精灵之火 爪击 斜掠 撕扯",
    MAGE="寒冰箭 火球术 奥术冲击 奥术飞弹 火焰冲击 暴风雪 魔爆术 法术反制",
    ROGUE="背刺 伏击 毁伤 切割 脚踢 刺骨 邪恶攻击 剑刃乱舞",
    PALADIN="正义之怒 愤怒圣印 正义圣印 圣光术 神圣震击 神圣之盾 奉献 圣光闪现 审判 神圣打击",
    SHAMAN="自然迅捷 治疗波 激流 治疗链 石化武器 风暴打击 闪电箭 闪电链 地震术 烈焰震击",
    HUNTER="猛禽一击 猫鼬撕咬 逃脱 假死 陆行鸟踢击",
    WARLOCK="暗影箭 腐蚀术 痛苦灾祸 献祭 吸取生命 烧尽 火焰之雨",
}
m.combat=false
for class,trees in pairs(BL.classes) do
    m.class=class
    m.learn(spells[class])
    m.items={[16]=105,[17]=class=="ROGUE" and 105 or 104}
    for tree in ipairs(trees) do
        m.points={0,0,0}
        m.points[tree]=31
        for _,r in ipairs(BL.roles({class=class})) do
            local forms=({DRUID={0,1,5,31},WARRIOR={17,18,19},PRIEST={0,28}})[class] or {0}
            for _,form in ipairs(forms) do
                m.form=form
                local s=BL.profile()
                assert(s.spec==tree)
                for scene=1,3 do
                    local db={role=r,scene=scene}
                    BL.prepare(s,db)
                    assert(#s.rows>0 and s.rows[1].spell,class.." "..r)
                    m.combat=true
                    for _,locked in ipairs({true,false}) do
                        m.locked=locked
                        local pick,reason=BL.live(s)
                        assert(reason)
                        if locked then assert(not pick) end
                        if pick then assert(s.book[pick.name]) end
                        for _,compact in ipairs({false,true}) do
                            db.compact=compact
                            local list,page,pages=BL.page(s,db,1,pick)
                            local seen={}
                            for i=1,pages do
                                list,page=BL.page(s,db,i,pick)
                                assert(page==i and list[1])
                                for _,row in ipairs(list) do
                                    if row.spell then
                                        assert(not seen[row.spell.id])
                                        seen[row.spell.id]=true
                                    end
                                end
                            end
                            for _,row in ipairs(s.rows) do
                                if row.spell then assert(seen[row.spell.id]) end
                            end
                        end
                        scenarios=scenarios+1
                    end
                    m.combat=false
                end
            end
        end
    end
end
print("Role / form / restriction matrix OK ("..scenarios.." smoke scenarios)")
