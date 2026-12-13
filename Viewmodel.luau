-- Tabs\Visuals\Viewmodel.luau
return function(Ctx)
Ctx = Ctx or shared.__AstraCtx
local Svc, H = Ctx.Services, Ctx.Helpers
local Players, ReplicatedStorage, RunService = Svc.Players, Svc.ReplicatedStorage, Svc.RunService
local Lighting, TweenService, UserInputService = Svc.Lighting, Svc.TweenService, Svc.UserInputService
local HttpService, GuiService, GuiInset = Svc.HttpService, Svc.GuiService, Svc.GuiInset
local LocalPlayer, Mouse, Workspace, Camera = Svc.LocalPlayer, Svc.Mouse, Svc.Workspace, Svc.Camera
local Window, Library, cheat, Drawing, Notify = Ctx.Window, Ctx.Library, Ctx.cheat, Ctx.Drawing, Ctx.Notify
local LPH_JIT_MAX, LPH_NO_VIRTUALIZE = Ctx.LPH_JIT_MAX, Ctx.LPH_NO_VIRTUALIZE
local S, coincide, silent_aim, globals = Ctx.State, Ctx.coincide, Ctx.silent_aim, Ctx.globals
local Pages, SubTabs, Fn = Ctx.Pages, Ctx.SubTabs, Ctx.Fn
local _Vector2new, _IsKeyDown, _WorldToViewportPoint = H._Vector2new, H._IsKeyDown, H._WorldToViewportPoint
local unpack = H.unpack
local ViewMdCat, OtherCat = Pages.ViewMdCat, Pages.OtherCat

do
    local VML  = ViewMdCat:Section({ Name = "Viewmodel", Side = 1 })
    local VML2 = OtherCat:Section({ Name = "Chams",      Side = 2 })
    local vmchams = function(_force: boolean?) end
    local function refreshVM()
        task.defer(function() vmchams(true) end)
    end

    VML:Slider({ Name="X Offset",Flag="vm_x",Min=-50,Max=50,Increment=1,Default=0,Callback=function() end })
    VML:Slider({ Name="Y Offset",Flag="vm_y",Min=-50,Max=50,Increment=1,Default=0,Callback=function() end })
    VML:Slider({ Name="Z Offset",Flag="vm_z",Min=-50,Max=50,Increment=1,Default=0,Callback=function() end })

    VML2:Toggle({ Name="Arm Chams",       Flag="vm_armchams",  Callback=refreshVM }):Colorpicker({ Flag="vm_armcol",    Default=Color3.new(1,1,1), Alpha=0, Callback=refreshVM })
    VML2:Dropdown({ Name="Arm Material",  Flag="vm_armmat",    Options={"SmoothPlastic","ForceField","Neon","Plastic","Glass"}, Callback=refreshVM })
    VML2:Toggle({ Name="Gun Chams",       Flag="vm_gunchams",  Callback=refreshVM }):Colorpicker({ Flag="vm_guncol",    Default=Color3.new(1,1,1), Alpha=0, Callback=refreshVM })
    VML2:Dropdown({ Name="Gun Material",  Flag="vm_gunmat",    Options={"SmoothPlastic","ForceField","Neon","Plastic","Glass"}, Callback=refreshVM })
    VML2:Toggle({ Name="Shirt Chams",     Flag="vm_shirtchams",Callback=refreshVM }):Colorpicker({ Flag="vm_shirtcol",  Default=Color3.fromRGB(180,180,180), Alpha=0, Callback=refreshVM })
    VML2:Dropdown({ Name="Shirt Material",Flag="vm_shirtmat",  Options={"SmoothPlastic","ForceField","Neon","Plastic","Glass"}, Callback=refreshVM })
    VML2:Toggle({ Name="Gloves Chams",    Flag="vm_glovechams",Callback=refreshVM }):Colorpicker({ Flag="vm_glovecol",  Default=Color3.fromRGB(120,120,120), Alpha=0, Callback=refreshVM })
    VML2:Dropdown({ Name="Gloves Material",Flag="vm_glovemat", Options={"SmoothPlastic","ForceField","Neon","Plastic","Glass"}, Callback=refreshVM })
    VML2:Toggle({ Name="Remove VM Clothing", Flag="vm_remclothing", Callback=refreshVM })
    VML2:Toggle({ Name="Hide VM In Combat",  Flag="vm_combathide",  Callback=refreshVM })
    local unlock_all_skins_enabled = false
    VML2:Toggle({ Name="Unlock All Skins", Flag="vm_unlockskins", Callback=function(v)
        unlock_all_skins_enabled = v
    end })

    task.spawn(function()
        local ok, err = pcall(function()
            local modules = ReplicatedStorage:WaitForChild("Modules", 10)
            local module = modules and modules:WaitForChild("FunctionLibraryExtension", 10)
            if not module or Window.Unloaded then return end
            local fl = require(module)
            if type(fl) ~= "table" or Window.Unloaded then return end
            local original_access, original_skin = fl.IsItemAccessibleToPlayer, fl.UpdateSkin
            local access_wrapper, skin_wrapper
            if type(original_access) == "function" then
                access_wrapper = function(self, ...)
                    if not Window.Unloaded and unlock_all_skins_enabled then return true end
                    return original_access(self, ...)
                end
                fl.IsItemAccessibleToPlayer = access_wrapper
            end
            if type(original_skin) == "function" then
                skin_wrapper = function(self, ...)
                    local args = table.pack(...)
                    local weapon = args[1]
                    if not Window.Unloaded and typeof(weapon) == "Instance" and weapon:IsA("ObjectValue") then
                        -- This runs inside the game's own equip/skin path: a lookup error here
                        -- must never propagate into it (that aborts the weapon being built).
                        pcall(function()
                            local players = ReplicatedStorage:FindFirstChild("Players")
                            local player = players and players:FindFirstChild(LocalPlayer.Name)
                            local inventory = player and player:FindFirstChild("Inventory")
                            if inventory then
                                for _, item in ipairs(inventory:GetChildren()) do
                                    if item:IsA("ObjectValue") and item.Value == weapon.Value then
                                        local forced = item:GetAttribute("SpoofedSkin")
                                        if forced ~= nil then
                                            if forced == "" then args[3] = nil else args[3] = forced end
                                            args.n = math.max(args.n, 3)
                                        end
                                        break
                                    end
                                end
                            end
                        end)
                    end
                    return original_skin(self, unpack(args, 1, args.n))
                end
                fl.UpdateSkin = skin_wrapper
            end
            -- Preserve the game's FindDeepAncestor implementation and equip rules.
            Window:OnUnload(function()
                if access_wrapper and fl.IsItemAccessibleToPlayer == access_wrapper then fl.IsItemAccessibleToPlayer = original_access end
                if skin_wrapper and fl.UpdateSkin == skin_wrapper then fl.UpdateSkin = original_skin end
            end)
        end)
        if not ok then cheat.utility.report_error("Skin hooks", err) end
    end)

    task.spawn(function()
        local rep = ReplicatedStorage
        while not Window.Unloaded and task.wait(2) do
            if Window.Unloaded then break end
            if unlock_all_skins_enabled then
                pcall(function()
                    local p_purchases = rep:FindFirstChild("Players") and rep.Players:FindFirstChild(LocalPlayer.Name) and rep.Players[LocalPlayer.Name]:FindFirstChild("Status") and rep.Players[LocalPlayer.Name].Status:FindFirstChild("Purchases")
                    if p_purchases then
                        if not p_purchases:FindFirstChild("Skins") then
                            local s = Instance.new("Folder")
                            s.Name = "Skins"
                            s.Parent = p_purchases
                        end
                        local p_skins = p_purchases.Skins

                        local function unlock_from(folder_name)
                            local f = rep:FindFirstChild(folder_name)
                            if f then
                                for _, weapon_skins in pairs(f:GetChildren()) do
                                    local p_weapon = p_skins:FindFirstChild(weapon_skins.Name)
                                    if not p_weapon then
                                        p_weapon = Instance.new("Folder")
                                        p_weapon.Name = weapon_skins.Name
                                        p_weapon.Parent = p_skins
                                    end
                                    for _, skin in pairs(weapon_skins:GetChildren()) do
                                        if not p_weapon:FindFirstChild(skin.Name) then
                                            local mock = Instance.new("Folder")
                                            mock.Name = skin.Name
                                            mock.Parent = p_weapon
                                        end
                                    end
                                end
                            end
                        end
                        unlock_from("Skins")
                        unlock_from("SkinPacks")
                    end
                end)
            end
        end
    end)

    task.spawn(function()
        local rep = ReplicatedStorage
        local _fl_cache = nil
        while not Window.Unloaded and task.wait(0.1) do
            if Window.Unloaded then break end
            pcall(function()
                local p_inv = rep:FindFirstChild("Players") and rep.Players:FindFirstChild(LocalPlayer.Name) and rep.Players[LocalPlayer.Name]:FindFirstChild("Inventory")
                local p_holding = rep:FindFirstChild("Players") and rep.Players:FindFirstChild(LocalPlayer.Name) and rep.Players[LocalPlayer.Name]:FindFirstChild("Holding")
                if p_inv and p_holding and p_holding.Value and p_holding.Value:IsA("ObjectValue") then
                    local active_weapon = p_holding.Value
                    local weapon_name = active_weapon.Value and active_weapon.Value.Name
                    for _, item in ipairs(p_inv:GetChildren()) do
                        if item:IsA("ObjectValue") and item.Value == active_weapon.Value then
                            local forced_skin = item:GetAttribute("SpoofedSkin")
                            if forced_skin ~= nil then
                                local target_skin
                                if forced_skin ~= "" then target_skin = forced_skin end
                                if active_weapon:GetAttribute("Skin") ~= target_skin then
                                    active_weapon:SetAttribute("Skin", target_skin)
                                end

                                if target_skin and weapon_name then
                                    if not _fl_cache then _fl_cache = require(rep:WaitForChild("Modules"):WaitForChild("FunctionLibraryExtension")) end
                                    local fl = _fl_cache
                                    local function paint_model(parent)
                                        if not parent then return end
                                        local w_model = parent:FindFirstChild(weapon_name)
                                        if w_model and w_model:IsA("Model") and w_model:GetAttribute("SpoofSkinApplied") ~= target_skin then
                                            pcall(function()
                                                fl:UpdateSkin(nil, w_model, target_skin)
                                                w_model:SetAttribute("SpoofSkinApplied", target_skin)
                                            end)
                                        end
                                    end
                                    paint_model(LocalPlayer.Character)
                                    local cam = workspace.CurrentCamera
                                    if cam then
                                        for _, child in ipairs(cam:GetChildren()) do
                                            if child:GetAttribute("Temp") or child.Name == LocalPlayer.Name then
                                                paint_model(child)
                                            end
                                        end
                                    end
                                end
                            end
                            break
                        end
                    end
                end
            end)
        end
    end)

    -- Viewmodel offset + chams
    local last_vm_item = nil
    local last_vm_update = 0
    local is_chamming = false
    local last_char_chams = 0
    local cached_vm = cheat.utility.get_viewmodel()

    local vm_offset_active = false
    local vm_offset_model = nil
    local vm_offset_joints = setmetatable({}, { __mode = "k" })
    local function vmpos(vm)
        local x, y, z = Library.Flags.vm_x or 0, Library.Flags.vm_y or 0, Library.Flags.vm_z or 0
        if not vm or (x == 0 and y == 0 and z == 0) then
            if vm_offset_active then
                cheat.utility.restore_owned("viewmodel-offset")
                table.clear(vm_offset_joints)
                vm_offset_active, vm_offset_model = false, nil
            end
            return
        end
        if vm ~= vm_offset_model then
            cheat.utility.restore_owned("viewmodel-offset")
            table.clear(vm_offset_joints)
            vm_offset_model = vm
        end
        local root = vm:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local offset = Vector3.new(x / 10, y / 10, z / 10)
        for _, name in ipairs({"LeftUpperArm", "RightUpperArm", "ItemRoot", "Motor6D"}) do
            local joint = root:FindFirstChild(name)
            if joint and joint:IsA("Motor6D") then
                local state = vm_offset_joints[joint]
                if not state then state = { base = joint.C0 }; vm_offset_joints[joint] = state end
                if state.last and joint.C0 ~= state.last then state.base = joint.C0 end
                state.last = state.base + offset
                if cheat.utility.set_owned("viewmodel-offset", joint, "C0", state.last) then vm_offset_active = true end
            end
        end
    end

    local vm_orig = setmetatable({}, { __mode = "k" })
    local char_orig = setmetatable({}, { __mode = "k" })
    local function savePartOrig(store, part)
        if not store[part] then
            store[part] = {
                Material = part.Material,
                Color = part.Color,
                TextureID = if part:IsA("MeshPart") then part.TextureID else nil,
                LocalTransparencyModifier = part.LocalTransparencyModifier,
                appearances = {},
            }
        end
    end
    local function detachAppearance(part)
        local original = vm_orig[part] or char_orig[part]
        if not original then return end
        local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
        if appearance then
            if original.appearances[appearance] == nil then original.appearances[appearance] = appearance.Parent end
            cheat.utility.set_owned("viewmodel-appearance", appearance, "Parent", nil)
        end
    end
    local function restorePartOrig(store, part)
        local original = store[part]
        if not original then return end
        local ok, err = pcall(function()
            part.Material, part.Color = original.Material, original.Color
            part.LocalTransparencyModifier = original.LocalTransparencyModifier
            if original.TextureID ~= nil and part:IsA("MeshPart") then part.TextureID = original.TextureID end
            for appearance, parent in pairs(original.appearances) do
                if appearance.Parent == nil then
                    local restored, restore_error = pcall(function() appearance.Parent = parent end)
                    if not restored then cheat.utility.report_error("Viewmodel appearance restore", restore_error, appearance) end
                end
            end
        end)
        store[part] = nil
        if not ok then cheat.utility.report_error("Viewmodel style restore", err, part) end
    end

    vmchams = function(force) LPH_JIT_MAX(function()
        if Window.Unloaded or is_chamming then return end
        local flags = Library.Flags
        local enabled = flags.vm_gunchams or flags.vm_armchams or flags.vm_shirtchams
            or flags.vm_glovechams or flags.vm_remclothing or flags.vm_combathide
        if not enabled then
            if next(vm_orig) ~= nil then for part in pairs(vm_orig) do restorePartOrig(vm_orig, part) end end
            if next(char_orig) ~= nil then for part in pairs(char_orig) do restorePartOrig(char_orig, part) end end
            cheat.utility.restore_owned("viewmodel-hidden")
            cheat.utility.restore_owned("viewmodel-appearance")
            cheat.utility.restore_owned("character-clothing")
            return
        end
        local cam = workspace.CurrentCamera
        local vm = cheat.utility.get_viewmodel()
        cached_vm = vm
        if not vm then return end
        local ItemView = vm:FindFirstChild("Item")
        if not force and ItemView == last_vm_item and tick() - last_vm_update < 0.5 then return end
        last_vm_item = ItemView
        last_vm_update = tick()
        is_chamming = true
        task.spawn(function()
            local chams_started = os.clock()
            local ok, err = pcall(function()
            if Window.Unloaded or not vm.Parent then return end
            local gun_on   = Library.Flags.vm_gunchams
            local arm_on   = Library.Flags.vm_armchams
            local shirt_on = Library.Flags.vm_shirtchams
            local glove_on = Library.Flags.vm_glovechams
            local rem_cloth = Library.Flags.vm_remclothing
            local hide_vm = Library.Flags.vm_combathide and
                (silent_aim._trigger_held or (silent_aim._exact_fire_tick and tick() - silent_aim._exact_fire_tick < 0.25))
            if not hide_vm and not rem_cloth then cheat.utility.restore_owned("viewmodel-hidden") end
            if not rem_cloth then cheat.utility.restore_owned("character-clothing") end
            local _guncf   = Library.Flags.vm_guncol
            local gun_col  = (_guncf and _guncf.Color) or Color3.new(1,1,1)
            local gun_mat  = Library.Flags.vm_gunmat or "SmoothPlastic"
            local _armcf   = Library.Flags.vm_armcol
            local arm_col  = (_armcf and _armcf.Color) or Color3.new(1,1,1)
            local arm_mat  = Library.Flags.vm_armmat or "SmoothPlastic"
            local _shcf    = Library.Flags.vm_shirtcol
            local sh_col   = (_shcf and _shcf.Color) or Color3.fromRGB(180,180,180)
            local sh_mat   = Library.Flags.vm_shirtmat or "SmoothPlastic"
            local _glcf    = Library.Flags.vm_glovecol
            local gl_col   = (_glcf and _glcf.Color) or Color3.fromRGB(120,120,120)
            local gl_mat   = Library.Flags.vm_glovemat or "SmoothPlastic"
            for _, v in pairs(vm:GetDescendants()) do
                if v:IsA("BasePart") then
                    if v.Name == "HumanoidRootPart" or v.Name == "Root" or v.Name == "Motor6D" or v.Name == "ItemRoot" then
                        continue
                    end
                    local isCloth = v:FindFirstAncestor("CamoShirt") or v:FindFirstAncestor("CivilianShirt") or v:FindFirstAncestor("GhillieShirt") or v:FindFirstAncestor("GorkaShirt") or v:FindFirstAncestor("WastelandShirt") or v:FindFirstAncestor("LiquidatorSuitUpper")
                    local isGlove = v:FindFirstAncestor("CombatGloves") or v:FindFirstAncestor("HandWraps")
                    if hide_vm or (rem_cloth and isCloth) then savePartOrig(vm_orig, v) end
                    if hide_vm then
                        v:SetAttribute("AstraVMHidden", true)
                        cheat.utility.set_owned("viewmodel-hidden", v, "LocalTransparencyModifier", 1)
                        continue
                    elseif v:GetAttribute("AstraVMHidden") then
                        v:SetAttribute("AstraVMHidden", nil)
                        local original = vm_orig[v]
                        if original then v.LocalTransparencyModifier = original.LocalTransparencyModifier end
                    end
                    if rem_cloth and isCloth then
                        cheat.utility.set_owned("viewmodel-hidden", v, "LocalTransparencyModifier", 1)
                        continue
                    elseif isCloth then
                        local original = vm_orig[v]
                        if original then v.LocalTransparencyModifier = original.LocalTransparencyModifier end
                    end
                    if shirt_on and isCloth then
                        savePartOrig(vm_orig, v)
                        v.Material = Enum.Material[sh_mat] or Enum.Material.SmoothPlastic
                        v.Color = sh_col
                        detachAppearance(v)
                    elseif isCloth then
                        restorePartOrig(vm_orig, v)
                    elseif glove_on and isGlove then
                        savePartOrig(vm_orig, v)
                        v.Material = Enum.Material[gl_mat] or Enum.Material.SmoothPlastic
                        v.Color = gl_col
                        detachAppearance(v)
                    elseif isGlove then
                        restorePartOrig(vm_orig, v)
                    end
                end
            end
            if ItemView then
                for _, v in pairs(ItemView:GetDescendants()) do
                    if (v:IsA("MeshPart") or v:IsA("BasePart")) and v.Transparency < 1
                        and v.Name ~= "Muzzle" and v.Name ~= "SightMark" and v.Name ~= "AimPart"
                        and v.Name ~= "SmokePart" and v.Name ~= "FirePoint" and v.Name ~= "Flash" and v.Name ~= "Flame" then
                        if gun_on then
                            savePartOrig(vm_orig, v)
                            v.Material = Enum.Material[gun_mat] or Enum.Material.SmoothPlastic
                            v.Color = gun_col
                            detachAppearance(v)
                        else
                            restorePartOrig(vm_orig, v)
                        end
                    end
                end
            end
            for _, vm_item in pairs(vm:GetChildren()) do
                if vm_item:IsA("MeshPart") then
                    if vm_item.Name:find("Hand") or vm_item.Name:find("Arm") then
                        if arm_on then
                            savePartOrig(vm_orig, vm_item)
                            vm_item.Material = Enum.Material[arm_mat] or Enum.Material.SmoothPlastic
                            vm_item.Color = arm_col
                        else
                            restorePartOrig(vm_orig, vm_item)
                        end
                    end
                elseif vm_item:IsA("Model") and (vm_item:FindFirstChild("LL") or vm_item:FindFirstChild("LH")) then
                    for _, shirt_item in pairs(vm_item:GetChildren()) do
                        if shirt_item:IsA("BasePart") then
                            if arm_on then
                                savePartOrig(vm_orig, shirt_item)
                                detachAppearance(shirt_item)
                                shirt_item.Material = Enum.Material[arm_mat] or Enum.Material.SmoothPlastic
                                shirt_item.Color = arm_col
                            else
                                restorePartOrig(vm_orig, shirt_item)
                            end
                        end
                    end
                end
            end
            end)
            is_chamming = false
            local chams_elapsed = os.clock() - chams_started
            if chams_elapsed >= 0.05 then
                cheat.utility.report_error("Slow callback", string.format("Viewmodel chams pass blocked the frame for %.0f ms", chams_elapsed * 1000), "slow:vmchams")
            end
            if not ok then
                last_vm_update = 0
                cheat.utility.report_error("Viewmodel chams", err, vm)
            end
        end)
    end)() end

    Library:Connect(Camera.ChildAdded, function(child)
        local flags = Library.Flags
        local enabled = flags.vm_gunchams or flags.vm_armchams or flags.vm_shirtchams
            or flags.vm_glovechams or flags.vm_remclothing or flags.vm_combathide
            or (flags.vm_x or 0) ~= 0 or (flags.vm_y or 0) ~= 0 or (flags.vm_z or 0) ~= 0
        if enabled and child == cheat.utility.get_viewmodel() then
            cached_vm = child
            task.spawn(function()
                child:WaitForChild("HumanoidRootPart", 1)
                task.wait()
                if Window.Unloaded then return end
                vmpos(child)
            end)
            vmchams(true)
        end
    end)
    Library:Connect(Camera.ChildRemoved, function(child)
        if child == cached_vm then cached_vm = cheat.utility.get_viewmodel() end
    end)
    local _vm_debounce = false
    Library:Connect(Camera.DescendantAdded, function(d)
        local flags = Library.Flags
        if Window.Unloaded or not (flags.vm_gunchams or flags.vm_armchams or flags.vm_shirtchams
            or flags.vm_glovechams or flags.vm_remclothing or flags.vm_combathide) then return end
        if not cached_vm then return end
        local item = cached_vm:FindFirstChild("Item")
        if not item then return end
        if d ~= item and not d:IsDescendantOf(item) then return end
        if _vm_debounce then return end
        _vm_debounce = true
        task.delay(0.15, function()
            _vm_debounce = false
            vmchams(true)
        end)
    end)

    local function _strip_clothing(v)
        if not Library.Flags.vm_remclothing or Window.Unloaded then return end
        if v:IsA("Shirt") then cheat.utility.set_owned("character-clothing", v, "ShirtTemplate", "")
        elseif v:IsA("Pants") then cheat.utility.set_owned("character-clothing", v, "PantsTemplate", "")
        elseif v:IsA("ShirtGraphic") then cheat.utility.set_owned("character-clothing", v, "Graphic", "") end
    end
    local function _connect_clothing_strip(char)
        for _, v in char:GetChildren() do _strip_clothing(v) end
        Library:Connect(char.ChildAdded, _strip_clothing)
    end
    Library:Connect(Players.LocalPlayer.CharacterAdded, _connect_clothing_strip)
    local _cc = Players.LocalPlayer.Character
    if _cc then _connect_clothing_strip(_cc) end
    Window:OnUnload(function()
        for part in pairs(vm_orig) do restorePartOrig(vm_orig, part) end
        for part in pairs(char_orig) do restorePartOrig(char_orig, part) end
        for _, owner in ipairs({"viewmodel-appearance", "viewmodel-hidden", "viewmodel-offset", "character-clothing"}) do
            pcall(cheat.utility.restore_owned, owner)
        end
        local vm = cached_vm or cheat.utility.get_viewmodel()
        if vm then
            for _, object in ipairs(vm:GetDescendants()) do
                pcall(function()
                    if object:IsA("BasePart") and object:GetAttribute("AstraVMHidden") then
                        object:SetAttribute("AstraVMHidden", nil)
                    end
                end)
            end
        end
        is_chamming = false
    end)

    cheat.utility.new_heartbeat(LPH_NO_VIRTUALIZE(function()
        cached_vm = cheat.utility.get_viewmodel()
        if cached_vm then vmpos(cached_vm) end
        local now = tick()
        if now - last_char_chams < 0.5 then return end
        last_char_chams = now
        local char = Players.LocalPlayer.Character
        local gun_on  = Library.Flags.vm_gunchams
        local arm_on  = Library.Flags.vm_armchams
        if char and (gun_on or arm_on or next(char_orig) ~= nil) then
            local _guncf  = Library.Flags.vm_guncol
            local gun_col = (_guncf and _guncf.Color) or Color3.new(1,1,1)
            local gun_mat = Library.Flags.vm_gunmat or "SmoothPlastic"
            local _armcf  = Library.Flags.vm_armcol
            local arm_col = (_armcf and _armcf.Color) or Color3.new(1,1,1)
            local arm_mat = Library.Flags.vm_armmat or "SmoothPlastic"
            for _, v in pairs(char:GetDescendants()) do
                if v:IsA("BasePart") or v:IsA("MeshPart") then
                    local is_weapon = v:FindFirstAncestor("Item") or v:FindFirstAncestor("Weapon") or v.Name:find("Gun") or v.Name:find("Handle")
                    local is_arm = (not is_weapon) and (v.Name:find("Arm") or v.Name:find("Hand"))
                    if is_weapon then
                        if gun_on then
                            savePartOrig(char_orig, v)
                            if v.Color ~= gun_col or v.Material ~= (Enum.Material[gun_mat] or Enum.Material.SmoothPlastic) or (v:IsA("MeshPart") and v.TextureID ~= "") then
                                v.Material = Enum.Material[gun_mat] or Enum.Material.SmoothPlastic
                                v.Color = gun_col
                                if v:IsA("MeshPart") then v.TextureID = "" end
                                detachAppearance(v)
                            end
                        else
                            restorePartOrig(char_orig, v)
                        end
                    elseif is_arm then
                        if arm_on then
                            savePartOrig(char_orig, v)
                            if v.Color ~= arm_col or v.Material ~= (Enum.Material[arm_mat] or Enum.Material.SmoothPlastic) or (v:IsA("MeshPart") and v.TextureID ~= "") then
                                v.Material = Enum.Material[arm_mat] or Enum.Material.SmoothPlastic
                                v.Color = arm_col
                                if v:IsA("MeshPart") then v.TextureID = "" end
                                detachAppearance(v)
                            end
                        else
                            restorePartOrig(char_orig, v)
                        end
                    end
                end
            end
        end
        vmchams()
    end))
end

end
