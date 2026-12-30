local _, BL = ...
local read=BL.read
local palette={dps={1,.72,.38},heal={.35,.95,.77},tank={.48,.77,1}}
local accent={1,.8,.45}
local white={.97,.97,.94}
local soft={.72,.80,.86}
local dim={.55,.66,.73}
local font=GameFontNormal:GetFont()
local width=366
local function place(v,x,y,w,h)
    v:ClearAllPoints()
    v:SetPoint("TOPLEFT",v:GetParent(),"TOPLEFT",x,-y)
    v:SetSize(w,h)
    return v
end
local function block(p,x,y,w,h,r,g,b,a)
    local t=place(p:CreateTexture(nil,"BACKGROUND"),x,y,w,h)
    t:SetColorTexture(r,g,b,a or 1)
    return t
end
local function label(p,x,y,w,h,size,color,right)
    local t=place(p:CreateFontString(nil,"OVERLAY","GameFontNormal"),x,y,w,h)
    t:SetFont(font,size,"")
    t:SetTextColor(unpack(color))
    t:SetJustifyH(right and "RIGHT" or "LEFT")
    t:SetWordWrap(false)
    return t
end
local function button(p,action,tip,dispatch)
    local b=CreateFrame("Button",nil,p)
    b.bg=block(b,0,0,1,1,.12,.18,.24)
    b.bg:SetAllPoints()
    local glow=b:CreateTexture(nil,"HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(.7,.92,1,.18)
    b.text=label(b,0,0,1,1,15,white)
    b.text:SetAllPoints()
    b.text:SetJustifyH("CENTER")
    b:SetScript("OnClick",function() GameTooltip:Hide(); dispatch(action) end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:AddLine(tip,1,.86,.59,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
local function row(p,i)
    local frame=place(CreateFrame("Frame",nil,p),8,67+(i-1)*51,width-16,49)
    local bg=block(frame,0,0,width-16,49,.08,.12,.16)
    local stripe=block(frame,0,0,3,49,.18,.27,.33)
    local icon=place(frame:CreateTexture(nil,"ARTWORK"),8,5,39,39)
    icon:SetTexCoord(.08,.92,.08,.92)
    local cd=place(CreateFrame("Cooldown",nil,frame,"CooldownFrameTemplate"),8,5,39,39)
    cd:EnableMouse(false)
    cd:SetDrawEdge(false)
    local title=label(frame,56,2,167,23,18,white)
    local key=label(frame,224,2,117,23,16,accent,true)
    local reason=label(frame,56,25,290,21,14,soft)
    return {frame=frame,icon=icon,cd=cd,title=title,key=key,reason=reason,bg=bg,stripe=stripe}
end
local function bar(p,x)
    block(p,x,56,132,5,.17,.23,.28)
    local b=place(CreateFrame("StatusBar",nil,p),x,56,132,5)
    b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    b:SetMinMaxValues(0,1)
    return b
end

function BL.createView(dispatch,savePos)
    local f=CreateFrame("Frame","BattleLensPanel",UIParent)
    f:Hide()
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:SetFrameStrata("MEDIUM")
    local bg=f:CreateTexture(nil,"BACKGROUND",nil,-7)
    bg:SetAllPoints()
    bg:SetColorTexture(.027,.053,.083,.94)
    f.edge=block(f,0,0,width,3,.9,.73,.4)
    f.title=label(f,12,5,211,27,17,white)
    f.state=label(f,207,5,112,27,14,accent,true)
    f.meta=label(f,12,30,344,20,14,soft)
    local drag=place(CreateFrame("Frame",nil,f),0,0,322,49)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart",function() f:StartMoving() end)
    drag:SetScript("OnDragStop",function()
        f:StopMovingOrSizing()
        local x,y=f:GetCenter()
        savePos(x*f:GetScale()/UIParent:GetWidth(),y*f:GetScale()/UIParent:GetHeight())
    end)
    f.close=place(button(f,"toggle","隐藏面板。输入 /blens 或使用绑定键恢复。",dispatch),326,6,34,34)
    f.close.text:SetText("×")
    label(f,12,48,34,20,12,dim):SetText("自己")
    f.bar1=bar(f,46)
    f.bar1:SetStatusBarColor(.30,.88,.68)
    label(f,190,48,34,20,12,dim):SetText("目标")
    f.bar2=bar(f,224)
    f.cards={}
    for i=1,4 do f.cards[i]=row(f,i) end
    f.gear=label(f,12,0,345,20,14,soft)
    f.race=label(f,12,0,345,20,14,soft)
    f.buttons={
        button(f,"role","切换自动、输出、治疗、坦克，仅显示本职业支持的职责。",dispatch),
        button(f,"scene","切换单体、群体、应急。按条件选择技能。",dispatch),
        button(f,"page","查看下一页手法。回到第一页可看即时建议。",dispatch),
        button(f,"compact","切换两行或四行。拖动标题可移动面板。",dispatch),
        button(f,"device","切换自动识别、键鼠、手柄和 Steam Deck。",dispatch),
    }
    return f
end

function BL.fit(f,db,device)
    local n=db.compact and 2 or 4
    local bottom=67+n*51
    place(f.gear,12,bottom+1,345,20)
    place(f.race,12,bottom+21,345,20)
    f.race:SetShown(not db.compact)
    local by=bottom+(db.compact and 24 or 46)
    local x=8
    for i,b in ipairs(f.buttons) do
        local w=({84,60,66,60,64})[i]
        place(b,x,by,w,38)
        x=x+w+4
    end
    local h=by+46
    local pw,ph=UIParent:GetWidth(),UIParent:GetHeight()
    local scale=device=="pad" and 1.25 or (device=="deck" and 1.05/(UIParent:GetEffectiveScale() or 1) or 1)
    scale=math.min(scale*db.scale,(pw-16)/width,(ph-16)/h)
    f:SetSize(width,h)
    f:SetScale(scale)
    f:ClearAllPoints()
    if db.x and db.y then
        f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",db.x*pw/scale,db.y*ph/scale)
    else
        f:SetPoint("RIGHT",UIParent,"RIGHT",-25,30)
    end
end

local function keyFor(s,a,device)
    if not a or not s.keys then return "" end
    local map=s.keys[device]
    local key=map[a.id] or map[a.base]
    if not key and device~="pc" then
        key=s.keys.pc[a.id] or s.keys.pc[a.base]
        if key then key="键 "..key end
    end
    return key or "—"
end
function BL.page(s,db,index,pick)
    local n=db.compact and 2 or 4
    local list=s.rows
    if pick then
        list={pick}
        for _,r in ipairs(s.rows) do
            if r.spell~=pick.spell then list[#list+1]=r end
        end
    end
    local pages=math.ceil(#list/n)
    if index>pages then index=1 end
    local rows={}
    for i=1,n do rows[i]=list[(index-1)*n+i] end
    return rows,index,pages
end

-- Send percentages/duration objects straight to native display widgets. Their
-- values are never converted, compared, logged, or fed into the rules.
local function paintHealth(widget,unit)
    widget:SetValue(UnitHealthPercent(unit,false))
end
local function updateBar(widget,unit)
    local ok=UnitHealthPercent and read(UnitExists,unit) and pcall(paintHealth,widget,unit)
    widget:SetShown(ok==true)
end
local function cooldown(v,spell)
    if spell and v.cd.SetCooldownFromDurationObject and C_Spell then
        local duration=read(C_Spell.GetSpellCooldownDuration,spell.id,true)
        if duration and pcall(v.cd.SetCooldownFromDurationObject,v.cd,duration) then
            v.cd:Show()
            return
        end
    end
    v.cd:Hide()
end
function BL.render(f,s,db,device,page,pick,status)
    local rows,index,pages=BL.page(s,db,page,pick)
    local color=palette[s.role]
    f.edge:SetColorTexture(unpack(color))
    local tree=(BL.classes[s.class] or {})[s.spec]
    local header=(tree or s.className).."  /  "..BL.roleNames[s.role].." · "..BL.scenes[s.scene]
    f.title:SetText(header)
    local focus=rows[1] and rows[1].live
    local live=focus and rows[1] or nil
    local note=status=="数据受限" and "受限 · " or (status=="待刷新" and "待刷新 · " or "")
    f.state:SetText(live and status or (note.."条件卡"))
    f.state:SetTextColor(unpack(live and color or accent))
    local points=s.pointsKnown and table.concat(s.points,"/") or (s.level<10 and "天赋未解锁" or "天赋待识别")
    local meta=s.raceName.." "..s.className.."  ·  "..points.."  ·  "..s.level.." 级"
    if live then meta="建议目标  "..live.who.."   ·   "..BL.roleNames[s.role]
    elseif status=="选择敌人" or status=="角色倒地" or status=="待刷新" then meta=meta.."  ·  "..status end
    f.meta:SetText(meta)
    updateBar(f.bar1,"player")
    updateBar(f.bar2,"target")
    if read(UnitCanAttack,"player","target") then f.bar2:SetStatusBarColor(.99,.49,.36)
    else f.bar2:SetStatusBarColor(.35,.78,.91) end
    for i,v in ipairs(f.cards) do
        local r=rows[i]
        v.frame:SetShown(r~=nil)
        if r then
            local art=r.spell or r.item
            v.icon:SetTexture(art and art.icon or 134400)
            -- This is just a display hint. Unknown usability stays neutral.
            local usable=not r.spell or read(C_Spell and C_Spell.IsSpellUsable,r.spell.id)
            v.icon:SetDesaturated(usable==false)
            v.title:SetText(r.name)
            v.key:SetText(keyFor(s,r.spell,device))
            v.reason:SetText(r.reason)
            if r.live then
                v.bg:SetColorTexture(color[1]*.16,color[2]*.19,color[3]*.2,.98)
                v.stripe:SetColorTexture(unpack(color))
            else
                v.bg:SetColorTexture(.08,.12,.16,.94)
                v.stripe:SetColorTexture(.18,.27,.33)
            end
            cooldown(v,r.spell)
        end
    end
    f.gear:SetText(s.dirty and "装备或天赋已改动，脱战后刷新" or BL.gearText(s))
    f.race:SetText(s.raceTip or "按条件选招 · 技能按键来自当前动作条")
    local btn=f.buttons
    btn[1].text:SetText(db.role=="auto" and "自动职责" or BL.roleNames[s.role])
    btn[1].text:SetTextColor(unpack(color))
    btn[2].text:SetText(BL.scenes[s.scene])
    btn[3].text:SetText(index.." / "..pages.." >")
    btn[4].text:SetText(db.compact and "展开" or "精简")
    btn[5].text:SetText((db.device=="auto" and "·" or "")..BL.devices[device])
    return index,pages
end
