-- From the workspace root: lua BattleLens-dev/tests/keys.lua
-- Load the real secret-value guards, then provide only the APIs used by Keys.
local BL={}
assert(loadfile("BattleLens/Character.lua"))("BattleLens",BL)
assert(loadfile("BattleLens/Keys.lua"))("BattleLens",BL)
local secret={}
issecretvalue=function(v) return v==secret end
local checks=0
local function eq(a,b)
    checks=checks+1
    assert(a==b,("#%d expected %s, got %s"):format(checks,tostring(b),tostring(a)))
end

eq(BL.device(),"pc")
eq(next(BL.scanKeys().pc),nil)
local w,h=1280,800
GetPhysicalScreenSize=function() return w,h end
local native=false
InputUtil={IsGamepadUIEnabled=function() return native end}
eq(BL.device(),"pc") -- small screen alone does not imply a controller
native=true
eq(BL.device(),"deck")
w,h=1920,1080
eq(BL.device(),"pad")
C_GamePad={
    GetActiveDeviceID=function() return 111 end,
    GetDeviceRawState=function() return {name="Steam Deck Input Controller"} end,
}
eq(BL.device(),"deck")
C_GamePad.GetDeviceRawState=function() return {name=secret} end
eq(BL.device(),"pad")
native=false
C_GamePad.IsEnabled=function() return true end
eq(BL.device(),"pc")
C_GamePad.GetDeviceRawState=function() return {name="Controller"} end
eq(BL.device(),"pad")

local slots={
    [1]={"spell",111}, [13]={"spell",222}, [14]={"macro",444}, [15]={"spell",secret},
    [16]={"spell",777}, [17]={"spell",778}, [18]={"spell",779}, [19]={"spell",780},
    [61]={"spell",333}, [49]={"spell",334}, [25]={"spell",335}, [37]={"spell",336},
    [145]={"spell",337}, [157]={"spell",338}, [169]={"spell",339}, [73]={"spell",123},
    [1001]={"spell",405}, [1013]={"spell",406}, [1113]={"spell",406}, [1114]={"spell",408},
    [1119]={"spell",409}, [2010]={"spell",410}, [1105]={"spell",411}, [1229]={"spell",412},
    [1121]={"spell",413}, [1003]={"spell",414},
}
local binds={
    ACTIONBUTTON1={"CTRL-SHIFT-Q","SHIFT-PAD1"}, ACTIONBUTTON2={"X"}, ACTIONBUTTON3={"PAD1"},
    ACTIONBUTTON4={"ALT-NUMPAD1","PADDUP"}, ACTIONBUTTON5={"PADDDOWN","MOUSEWHEELUP"},
    ACTIONBUTTON6={secret}, ["CLICK ActionButton7:LeftButton"]={"BUTTON5"},
    GAMEPADACTIONBUTTON5={"PAD4"}, GAMEPADACTIONBUTTON6={"PAD3"},
}
for i=1,7 do binds["MULTIACTIONBAR"..i.."BUTTON1"]={"F"..i} end
C_ActionBar={GetActionBarPage=function() return 2 end}
GetActionInfo=function(i) if slots[i] then return unpack(slots[i]) end end
GetBindingKey=function(name) if binds[name] then return unpack(binds[name]) end end
ActionButton7={action=19}
local k=BL.scanKeys()
eq(k.pc[111],nil) -- page 1 is not active
eq(k.pc[222],"C+S+Q")
eq(k.pad[222],"S+面下")
eq(k.deck[222],"S+A")
eq(k.pc[444],nil) -- macros are not spells
eq(k.pad[secret],nil)
eq(k.pc[777],"A+N1")
eq(k.pad[777],"十上")
eq(k.pc[778],"滚上")
eq(k.pad[778],"十下")
eq(k.pc[779],nil)
eq(k.pc[780],"鼠5")
for i=1,7 do eq(k.pc[332+i],"F"..i) end
ActionButton1={action=73} -- an active stance overrides the normal bar page
k=BL.scanKeys()
eq(k.pc[222],nil)
eq(k.pc[123],"C+S+Q")

-- A synthetic non-contiguous address space checks that Blizzard's helper
-- supplies the actual slot IDs. The first page contains another copy of 406.
native=true
Constants={GamepadActionBarConstants={NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT=3}}
GamepadActionBarBindingUtil={GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID=function(page,slot)
    if slot>=5 and slot<=8 then return end
    return 1000+(page-1)*100+slot
end}
GamepadMainActionBarFrame={PageUnit={GetCurrentPage=function() return 2 end}}
k=BL.scanKeys()
eq(k.deck[405],"1上栏十左")
eq(k.deck[406],"P2 左+Y")
eq(k.pad[406],"P2 左+面上")
eq(k.deck[408],"P2 左+X")
eq(k.pad[409],"2右栏十右")
eq(k.pad[411],nil) -- reserved slot
eq(k.deck[412],"P3 双+Y")
eq(k.pad[413],"P2 右+面上")
binds.GAMEPADACTIONBUTTON3={"PADDRIGHT"}
eq(BL.scanKeys().pad[414],"P1 十右")

C_ActionBar.HasBonusActionBar=function() return true end
C_GamepadUI={GetFirstGamepadActionBarStorageSlotIndexForActiveStance=function() return 2005 end}
C_CVar={GetCVar=function(key) eq(key,"GamepadStanceBarOverride"); return "5" end}
Enum={GamepadStanceBarOverride={Page2LeftBar=5}}
k=BL.scanKeys()
eq(k.deck[408],nil) -- no stale hint for the covered slot
eq(k.deck[410],"P2 左+X")
eq(k.deck[406],"P1 左+Y")
GetActionInfo=function() error("restricted access") end
eq(next(BL.scanKeys().deck),nil)
print(("Keys OK (%d checks)"):format(checks))
