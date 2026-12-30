local _,BL=...
BINDING_HEADER_BATTLELENS="BattleLens 手法透镜"
BINDING_NAME_BATTLELENS_TOGGLE="显示或隐藏手法卡"
BINDING_NAME_BATTLELENS_SCENE="切换单体、群体、应急"
BINDING_NAME_BATTLELENS_RESCUE="应急手法 / 返回"
BINDING_NAME_BATTLELENS_PAGE="下一页手法"
BINDING_NAME_BATTLELENS_ROLE="切换职责"
BINDING_NAME_BATTLELENS_COMPACT="精简或展开"
BINDING_NAME_BATTLELENS_DEVICE="切换键鼠、手柄、Deck 布局"

local events=CreateFrame("Frame")
local read=BL.read
local db,profile,view,device
local page,pages,previous=1,1,1
local queued,keysDue,retry,attempts,tick=nil,nil,nil,0,0
local function msg(line) print("|cff5cdbc2手法透镜|r  "..line) end
local function combat() return read(InCombatLockdown) or read(UnitAffectingCombat,"player") end
local function settings()
    if type(BattleLensDB)~="table" then BattleLensDB={} end
    db=BattleLensDB
    if not BL.roleNames[db.role] then db.role="auto" end
    if not BL.scenes[db.scene] then db.scene=1 end
    if not BL.devices[db.device] then db.device="auto" end
    db.scale=math.min(1.6,math.max(.7,tonumber(db.scale) or 1))
    if type(db.x)~="number" or type(db.y)~="number" then db.x,db.y=nil,nil end
    if db.scene~=3 then previous=db.scene end
end

local function draw()
    if not profile or db.hidden then view:Hide(); return end
    local pick,status
    if profile.dirty then status="待刷新" else
        local ok,a,b=pcall(BL.live,profile)
        if ok then pick,status=a,b else status="待刷新" end
    end
    page,pages=BL.render(view,profile,db,device,page,pick,status)
    view:Show()
end
local function fit()
    device=db.device=="auto" and BL.device() or db.device
    BL.fit(view,db,device)
end
local function rescan()
    queued,retry=nil,nil
    if combat() then
        if profile then profile.dirty=true end
        return
    end
    profile=BL.profile()
    profile.keys=BL.scanKeys()
    keysDue=nil
    if (profile.known==0 or profile.gear.pending or (profile.level>=10 and not profile.pointsKnown)) and attempts<4 then
        attempts=attempts+1
        retry=GetTime()+attempts
    end
    BL.prepare(profile,db)
    fit()
    draw()
end
local function cycle(options,key)
    for i,v in ipairs(options) do if v==key then return options[i%#options+1] end end
    return options[1]
end
local function announce()
    local s=profile
    if not s then msg("等待脱战后读取角色。"); return end
    msg(s.raceName.." "..s.className.." · "..(s.pointsKnown and table.concat(s.points,"/") or "天赋未识别")
        .." · 技能 "..s.known.." · "..BL.gearText(s).." · "..BL.devices[device])
    msg("拖动标题可移动。按键设置中搜索「手法透镜」。输入 /blens help 查看命令。")
end
function BattleLensCommand(action,param)
    if not db then return end
    if action=="help" then
        msg("/blens 显隐   role 切职责   auto / dps / heal / tank 固定职责")
        msg("scene 切场景   single / aoe / rescue 单体、群体、应急返回   page 翻页")
        msg("pc / pad / deck / device 布局   compact 精简   scale 0.7–1.6   scan 重读   info 状态   reset 重置")
        return
    elseif action=="info" then announce(); return
    elseif action=="toggle" or action=="" then db.hidden=not db.hidden
    elseif action=="reset" then BattleLensDB={}; settings(); page=1
    elseif action=="scan" then
        attempts=0
        if combat() then msg("已安排脱战后刷新。") else db.hidden=false; rescan(); announce() end
        return
    elseif action=="compact" then db.compact=not db.compact; page=1
    elseif action=="device" then db.device=cycle({"auto","pc","pad","deck"},db.device)
    elseif action=="pc" or action=="pad" or action=="deck" then db.device=action
    elseif action=="scale" then
        local size=tonumber(param)
        if not size or size<.7 or size>1.6 then msg("输入 /blens scale 1.2，范围为 0.7 至 1.6。"); return end
        db.scale=size
    elseif not profile then msg("等待脱战后读取角色。"); return
    elseif action=="page" then page=page%pages+1
    elseif action=="role" or BL.roleNames[action] then
        local roles=BL.roles(profile)
        local selected=action=="role" and cycle(roles,db.role) or action
        if selected~="auto" and BL.role(profile,selected)~=selected then
            msg("当前职业没有这项职责。"); return
        end
        db.role=selected
        page=1
    elseif action=="scene" or action=="single" or action=="aoe" or action=="rescue" then
        if db.scene~=3 then previous=db.scene end
        if action=="scene" then db.scene=db.scene%3+1
        elseif action=="rescue" then db.scene=db.scene==3 and previous or 3
        else db.scene=action=="aoe" and 2 or 1 end
        page=1
    else BattleLensCommand("help"); return end
    if action~="toggle" and action~="" then db.hidden=false end
    if profile then
        BL.prepare(profile,db)
        fit()
        draw()
    else msg("等待脱战后读取角色。") end
end

SLASH_BATTLELENS1="/blens"
SLASH_BATTLELENS2="/battlelens"
SlashCmdList.BATTLELENS=function(input)
    local cmd,arg=input:lower():match("^%s*([^ ]*)%s*(.*)$")
    BattleLensCommand(cmd,arg)
end

local change={
    PLAYER_ENTERING_WORLD=true, PLAYER_LEVEL_UP=true, SPELLS_CHANGED=true, PLAYER_EQUIPMENT_CHANGED=true,
    PLAYER_TALENT_UPDATE=true, TRAIT_CONFIG_UPDATED=true, ACTIVE_TALENT_GROUP_CHANGED=true,
    UPDATE_INVENTORY_DURABILITY=true, PLAYER_REGEN_ENABLED=true,
}
local binding={
    ACTIONBAR_SLOT_CHANGED=true, ACTIONBAR_PAGE_CHANGED=true, UPDATE_BONUS_ACTIONBAR=true,
    GAMEPAD_STANCE_BAR_OVERRIDE_CHANGED=true, UPDATE_BINDINGS=true, GAME_PAD_ACTIVE_CHANGED=true,
    GAME_PAD_CONNECTED=true, GAME_PAD_DISCONNECTED=true, GAME_PAD_CONFIGS_CHANGED=true,
}
local function register(event) pcall(events.RegisterEvent,events,event) end
for event in pairs(change) do register(event) end
for event in pairs(binding) do register(event) end
for _,event in ipairs({"PLAYER_LOGIN","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","PLAYER_TARGET_CHANGED",
    "ITEM_DATA_LOAD_RESULT","UPDATE_SHAPESHIFT_FORM","GROUP_ROSTER_UPDATE","PLAYER_REGEN_DISABLED"}) do register(event) end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        settings()
        view=BL.createView(BattleLensCommand,function(x,y) db.x,db.y=x,y end)
        rescan()
        msg("/blens 显隐，按键设置搜索「手法透镜」。条件卡按需选用。")
        return
    end
    if not db then return end
    local now=GetTime()
    if change[event] then
        if event=="PLAYER_TALENT_UPDATE" or event=="ACTIVE_TALENT_GROUP_CHANGED" then page=1 end
        if (event=="PLAYER_EQUIPMENT_CHANGED" or event=="ACTIVE_TALENT_GROUP_CHANGED") and combat() and profile then
            profile.dirty=true
        end
        attempts=0
        queued=now+.25
    elseif event=="ITEM_DATA_LOAD_RESULT" then
        if profile and profile.gear.pending and attempts<4 then queued=now+.25 end
    elseif event=="UPDATE_SHAPESHIFT_FORM" or event=="GROUP_ROSTER_UPDATE" then
        if profile then
            local old=profile.role
            BL.prepare(profile,db)
            if old~=profile.role then page=1 end
            if event=="UPDATE_SHAPESHIFT_FORM" then
                profile.keys=nil
                keysDue=now+.12
                if not combat() then queued=now+.35 end
            end
        end
    elseif binding[event] then
        if profile then profile.keys=nil end
        keysDue=now+.15
    elseif event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then fit() end
    if event~="ITEM_DATA_LOAD_RESULT" then tick=1 end
end)
events:SetScript("OnUpdate",function(_,dt)
    if not db then return end
    tick=tick+dt
    if tick<.2 then return end
    tick=0
    local now=GetTime()
    if (queued and queued<=now) or (retry and retry<=now) then
        if not combat() then rescan(); return end
        queued,retry=nil,nil -- PLAYER_REGEN_ENABLED schedules a fresh snapshot.
    end
    if not profile or db.hidden then return end
    if keysDue and keysDue<=now then
        keysDue=nil
        profile.keys=BL.scanKeys()
        fit()
    end
    draw()
end)
