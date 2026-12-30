local _, BL = ...
local read, clean = BL.read, BL.clean

-- Layout is a hint only. Steam Input may report an Xbox controller or a keyboard.
local function nativePad()
    return read(InputUtil and InputUtil.IsGamepadUIEnabled)
end

function BL.device()
    local pad=C_GamePad or {}
    local id=read(pad.GetActiveDeviceID)
    local state=id and read(pad.GetDeviceRawState,id) or read(pad.GetDeviceMappedState)
    local name=state and clean(state.name)
    if type(name)=="string" and name:lower():find("steam%s*deck") then return "deck" end
    if nativePad() or (read(pad.IsEnabled) and state and name and name~="") then
        local w,h=read(GetPhysicalScreenSize)
        if w and h and w>0 and h>0 and w<=1280 and h<=800 then return "deck" end
        return "pad"
    end
    return "pc"
end

local padNames={
    PAD1="面下", PAD2="面右", PAD3="面左", PAD4="面上",
    PADDLEFT="十左", PADDUP="十上", PADDRIGHT="十右", PADDDOWN="十下",
    PADLTRIGGER="LT", PADRTRIGGER="RT", PADLSHOULDER="LB", PADRSHOULDER="RB",
    PADLSTICK="L3", PADRSTICK="R3", PADBACK="Back", PADFORWARD="Menu",
}
local deckNames={PAD1="A", PAD2="B", PAD3="X", PAD4="Y"}
local function padKey(key,deck)
    return (deck and deckNames[key]) or padNames[key] or key
end

local function spellAt(slot)
    if type(slot)~="number" or slot<=0 then return end
    local kind,id=read(GetActionInfo,slot)
    if kind=="spell" and type(id)=="number" and id>0 then return id end
end

-- Keyboard bars and PAD bindings assigned through the normal keybinding menu.
-- Keep the actual modifiers: Steam Input may remap Shift/Ctrl to any button.
local function capture(keys,id,key)
    if type(key)~="string" or key=="" then return end
    local short=key:gsub("SHIFT%-","S+"):gsub("CTRL%-","C+"):gsub("ALT%-","A+")
    local prefix,button=short:match("^(.-)(PAD%w+)$")
    if button and (prefix=="" or prefix:sub(-1)=="+") then
        keys.pad[id]=keys.pad[id] or prefix..padKey(button,false)
        keys.deck[id]=keys.deck[id] or prefix..padKey(button,true)
    elseif not keys.pc[id] then
        keys.pc[id]=short:gsub("MOUSEWHEELUP","滚上"):gsub("MOUSEWHEELDOWN","滚下")
            :gsub("BUTTON","鼠"):gsub("NUMPAD","N")
    end
end

local extraBars={
    {"MultiBarBottomLeft",6}, {"MultiBarBottomRight",5}, {"MultiBarRight",3},
    {"MultiBarLeft",4}, {"MultiBar5",13}, {"MultiBar6",14}, {"MultiBar7",15},
}
local function regularBars(keys)
    local action=C_ActionBar or {}
    local page=read(action.GetActionBarPage) or read(GetActionBarPage)
    if read(action.HasBonusActionBar) or read(action.HasOverrideActionBar) then
        page=nil -- Only an actual button can identify the visible slot in these states.
    end
    for bar=0,#extraBars do
        local spec=extraBars[bar]
        local base=spec and spec[2] or page
        local command=spec and "MULTIACTIONBAR"..bar.."BUTTON" or "ACTIONBUTTON"
        local name=spec and spec[1].."Button" or "ActionButton"
        for i=1,12 do
            local frame=_G[name..i]
            local slot=frame and clean(frame.action) or (base and (base-1)*12+i)
            local id=spellAt(slot)
            if id then
                local first,second=read(GetBindingKey,command..i)
                capture(keys,id,first)
                capture(keys,id,second)
                if frame then
                    first,second=read(GetBindingKey,"CLICK "..name..i..":LeftButton")
                    capture(keys,id,first)
                    capture(keys,id,second)
                end
            end
        end
    end
end

-- Forever's native controller bars occupy separate storage. Resolve each page
-- through Blizzard's helper, including holes for Interact, Jump, etc.
local bars={"TopBar","LeftBar","RightBar","BottomBar"}
-- These identify the active crossbar layer. Steam Input can remap its triggers.
local modifiers={"","左+","右+","双+"}
local rowNames={"上栏","左栏","右栏","下栏"}
local positions={"PADDLEFT","PADDUP","PADDRIGHT","PADDDOWN","PAD3","PAD4","PAD2","PAD1"}
local function nativeLabel(page,row,col,key,deck)
    if key then return "P"..page.." "..modifiers[row]..padKey(key,deck) end
    -- An inaccessible binding gives us a position on the UI, not a physical key.
    return page..rowNames[row]..padKey(positions[col],deck)
end

local function controllerBars(keys)
    local util=GamepadActionBarBindingUtil
    local constants=Constants and Constants.GamepadActionBarConstants
    if not util or not util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID or not constants then return end
    local count=constants.NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT
    if not count or count<1 then return end
    local binding={}
    for col=1,8 do
        local a,b=read(GetBindingKey,"GAMEPADACTIONBUTTON"..col)
        if type(a)=="string" and a:match("^PAD%w+$") then binding[col]=a
        elseif type(b)=="string" and b:match("^PAD%w+$") then binding[col]=b end
    end
    local first,override
    if read(C_ActionBar and C_ActionBar.HasBonusActionBar) then
        first=read(C_GamepadUI and C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance)
        local setting=read(C_CVar and C_CVar.GetCVar or GetCVar,"GamepadStanceBarOverride")
        override=tonumber(setting)
    end
    local mapping=Enum and Enum.GamepadStanceBarOverride or {}
    local unit=GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    local current=unit and read(unit.GetCurrentPage,unit) or 1
    for offset=0,count-1 do
        local page=(current-1+offset)%count+1
        for row,bar in ipairs(bars) do
            local replaced=override and mapping["Page"..page..bar]==override
            for col=1,8 do
                local slot
                if replaced then
                    if first then slot=first+col-1 end
                else
                    slot=read(util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID,page,(row-1)*8+col)
                end
                local id=spellAt(slot)
                if id and not keys.pad[id] then
                    keys.pad[id]=nativeLabel(page,row,col,binding[col],false)
                    keys.deck[id]=nativeLabel(page,row,col,binding[col],true)
                end
            end
        end
    end
end

function BL.scanKeys()
    local keys={pc={},pad={},deck={}}
    if nativePad() then controllerBars(keys) end
    regularBars(keys)
    return keys
end
