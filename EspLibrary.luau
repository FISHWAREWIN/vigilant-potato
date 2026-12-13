-- Core/EspLibrary.luau
return function(Ctx)
Ctx = Ctx or shared.__AstraCtx
local Svc = Ctx.Services
local H = Ctx.Helpers
local Players, ReplicatedStorage, RunService = Svc.Players, Svc.ReplicatedStorage, Svc.RunService
local Workspace, Camera = Svc.Workspace, Svc.Camera
local Window, Library, cheat, Drawing = Ctx.Window, Ctx.Library, Ctx.cheat, Ctx.Drawing
local cloneref, LPH_NO_VIRTUALIZE = Ctx.cloneref, Ctx.LPH_NO_VIRTUALIZE
local _Vector2new, _Vector3new = H._Vector2new, H._Vector3new
local _FindFirstChild, _FindFirstChildOfClass = H._FindFirstChild, H._FindFirstChildOfClass
local _WorldToViewportPoint, _IsA = H._WorldToViewportPoint, H._IsA
local mathfloor, mathround = H.mathfloor, H.mathround

cheat.EspLibrary = {} LPH_NO_VIRTUALIZE(function()
    local esp_table = {}
    local workspace = cloneref(Workspace)
    local plrs = cloneref(Players)
    local lplr = plrs.LocalPlayer
    local success, coregui = pcall(game.GetService, game, "CoreGui")
    local chamParent = (Window and Window.ScreenGui and Window.ScreenGui.Parent)
        or (success and (coregui:FindFirstChild("RobloxGui") or coregui))
        or lplr:WaitForChild("PlayerGui", 2)
    local container = Instance.new("Folder", chamParent)
    container.Name = "AstraESP_Chams"
    esp_table = {
        container = container,
        __loaded = false,
        main_settings = {
            textSize = 14,
            textFont = Drawing.Fonts.Monospace,
            distancelimit = false,
            maxdistance = 1000,
            fadetime = 1,
            infiniterange = false,
            perf_mode = false,
        },
        main_object_settings = {
            textSize = 15,
            textFont = Drawing.Fonts.Monospace,
            distancelimit = false,
            maxdistance = 200,
            useteamcolor = false,
            teamcheck = false,
            sleepcheck = false,
            allowed = {}
        },
        settings = {
            enemy = {
                enabled = false,
                box = false,
                box_fill = false,
                realname = false,
                health = false,
                dist = false,
                weapon = false,
                skeleton = false,
                health_outline = false,
                dist_outline = false,
                box_color = { Color3.new(1, 1, 1), 1 },
                box_fill_color = { Color3.new(1, 0, 0), 0.5 },
                realname_color = { Color3.new(1, 1, 1), 1 },
                health_color = { Color3.new(1, 1, 1), 1 },
                dist_color = { Color3.new(1, 1, 1), 1 },
                weapon_color = { Color3.new(1, 1, 1), 1 },
                skeleton_color = { Color3.new(1, 1, 1), 1 },
                health_color_top = Color3.new(0, 1, 0),
                health_color_bottom = Color3.new(1, 0, 0),
                health_thickness = 2,
                health_glow_size = 5,
                dist_outline_color = Color3.new(),
                chams = false,
                chams_visible_only = false,
                chams_fill_color        = { Color3.fromRGB(130, 110, 255), 0.35 },
                chamsoutline_color      = { Color3.fromRGB(255, 255, 255), 0 },
                chams_outline           = false,
                chams_material          = "Glow",
                chams_rainbow           = false,
                chams_pulse             = false,
                chams_health_reactive   = false,
                chams_visible_split     = false,
                chams_occluded_color    = { Color3.fromRGB(255, 55, 90), 0.45 },
                chams_outline_pulse     = false,
                chams_strobe            = false,
                chams_team_color        = false,
                chams_intensity         = 0.5,   -- 0=max opacity, 0.5=natural alpha, 1=invisible
                chams_saturation        = 1.0
            },
            corpse = {
                enabled = false,
                name = true,
                distance = false,
                color = Color3.fromRGB(0, 255, 0),
                outline = false,
                outline_color = Color3.new()
            }
        }
    }
    local loaded_plrs = {}
    local camera = workspace.CurrentCamera
    local viewportsize = camera.ViewportSize
    local VERTICES = {
        _Vector3new(-1, -1, -1),
        _Vector3new(-1, 1, -1),
        _Vector3new(-1, 1, 1),
        _Vector3new(-1, -1, 1),
        _Vector3new(1, -1, -1),
        _Vector3new(1, 1, -1),
        _Vector3new(1, 1, 1),
        _Vector3new(1, -1, 1)
    }
    local skeleton_order = {
        ["LeftFoot"] = "LeftLowerLeg",
        ["LeftLowerLeg"] = "LeftUpperLeg",
        ["LeftUpperLeg"] = "LowerTorso",
        ["RightFoot"] = "RightLowerLeg",
        ["RightLowerLeg"] = "RightUpperLeg",
        ["RightUpperLeg"] = "LowerTorso",
        ["LeftHand"] = "LeftLowerArm",
        ["LeftLowerArm"] = "LeftUpperArm",
        ["LeftUpperArm"] = "UpperTorso",
        ["RightHand"] = "RightLowerArm",
        ["RightLowerArm"] = "RightUpperArm",
        ["RightUpperArm"] = "UpperTorso",
        ["LowerTorso"] = "UpperTorso",
        ["UpperTorso"] = "Head"
    }
    local esp = {}
    esp.create_obj = function(kind, args)
        return cheat.utility.new_drawing(kind, args)
    end
    local function isBodyPart(name)
        return name == "Head" or name:find("Torso") or name:find("Leg") or name:find("Arm") or name:find("Foot") or name:find("Hand") or name:find("Mi24") or name:find("Prop_") or name:find("Hull") or name:find("BTR") or name:find("Pilot")
    end
    local function getBoundingBox(parts)
        local minimum, maximum
        for _, part in ipairs(parts) do
            if part.Parent then
                local cframe, half = part.CFrame, part.Size * 0.5
                for _, vertex in ipairs(VERTICES) do
                    local point = cframe:PointToWorldSpace(half * vertex)
                    minimum = minimum and minimum:Min(point) or point
                    maximum = maximum and maximum:Max(point) or point
                end
            end
        end
        if not minimum then return nil end
        return CFrame.new((minimum + maximum) * 0.5), maximum - minimum
    end
    local function worldToScreen(world)
        local screen, inBounds = camera:WorldToViewportPoint(world)
        return Vector2.new(screen.X, screen.Y), inBounds, screen.Z
    end
    local function calculateCorners(cframe, size)
        local viewport = camera.ViewportSize
        local minimum, maximum
        for _, vertex in ipairs(VERTICES) do
            local screen, _, depth = worldToScreen(cframe:PointToWorldSpace(size * 0.5 * vertex))
            if depth > 0.01 then
                minimum = minimum and minimum:Min(screen) or screen
                maximum = maximum and maximum:Max(screen) or screen
            end
        end
        if not minimum then return nil end
        minimum = Vector2.new(math.clamp(minimum.X, 0, viewport.X), math.clamp(minimum.Y, 0, viewport.Y))
        maximum = Vector2.new(math.clamp(maximum.X, 0, viewport.X), math.clamp(maximum.Y, 0, viewport.Y))
        if maximum.X <= minimum.X or maximum.Y <= minimum.Y then return nil end
        return {
            topLeft = Vector2.new(math.floor(minimum.X), math.floor(minimum.Y)),
            topRight = Vector2.new(math.floor(maximum.X), math.floor(minimum.Y)),
            bottomLeft = Vector2.new(math.floor(minimum.X), math.floor(maximum.Y)),
            bottomRight = Vector2.new(math.floor(maximum.X), math.floor(maximum.Y)),
        }
    end
    local get_mainpart = function(model, modelname)
        if modelname == "corpse" then
            return _FindFirstChild(model, "UpperTorso")
        end
    end
    local identify_model = function(model, modelname)
        if not model then return false, false end
        if modelname == "corpse" and _FindFirstChildOfClass(model, "Humanoid") then
            return model.Name.."'s corpse"
        end
        return false, false
    end
    local function create_esp(player, isnpc)
        if not player or loaded_plrs[player] then return end
        if player.ClassName == "Model" then isnpc = true end
        loaded_plrs[player] = {
            obj = {}, chams_active = false, chams_original = {},
            last_chams_update = 0, plr_instance = player,
        }
        local record = loaded_plrs[player]
        record.chams_object = Instance.new("Highlight", container)
        record.obj.box_fill = esp.create_obj("Square", { Filled = true, Visible = false })
        record.obj.box = esp.create_obj("Square", { Filled = false, Thickness = 1, Visible = false })
        record.obj.realname = esp.create_obj("Text", { Center = true, Visible = false, Text = player.Name })
        record.obj.healthtext = esp.create_obj("Text", { Center = false, Visible = false })
        record.obj.health_bar_cap_top = esp.create_obj("Circle", { Visible = false, Filled = true, ZIndex = 2 })
        record.obj.health_bar_cap_bottom = esp.create_obj("Circle", { Visible = false, Filled = true, ZIndex = 2 })
        record.obj.dist = esp.create_obj("Text", { Center = true, Visible = false })
        record.obj.weapon = esp.create_obj("Text", { Center = true, Visible = false })
        for required, _ in next, skeleton_order do
            loaded_plrs[player].obj["skeleton_" .. required] = esp.create_obj("Line", { Visible = false })
        end
        for i = 1, 10 do
            loaded_plrs[player].obj["health_bar_" .. i] = esp.create_obj("Line", { Visible = false, Thickness = 2, ZIndex = 2 })
        end
        for i = 1, 6 do
            loaded_plrs[player].obj["health_bar_glow_" .. i] = esp.create_obj("Line", { Visible = false, ZIndex = 1 })
            loaded_plrs[player].obj["health_bar_glow_cap_top_" .. i] = esp.create_obj("Circle", { Visible = false, Filled = true, ZIndex = 1 })
            loaded_plrs[player].obj["health_bar_glow_cap_bottom_" .. i] = esp.create_obj("Circle", { Visible = false, Filled = true, ZIndex = 1 })
        end
        local plr = loaded_plrs[player]
        local obj = plr.obj
        local esp = plr.esp
        local box = obj.box
        local box_fill = obj.box_fill
        local healthtext = obj.healthtext
        local realname = obj.realname
        local dist = obj.dist
        local weapon = obj.weapon
        local cham = plr.chams_object
        local cham_original = plr.chams_original
        local settings = esp_table.settings.enemy
        local main_settings = esp_table.main_settings
        local character = isnpc and player or not isnpc and player.Character
        local head = character and _FindFirstChild(character, "Head")
        local humanoid = character and _FindFirstChildOfClass(character, "Humanoid")
        local setvis_cache = false
        local fadetime = main_settings.fadetime
        local fadethread
        function plr:forceupdate()
            fadetime = main_settings.fadetime
            local isWireframe = settings.chams_material == "Wireframe"
            cham.DepthMode = settings.chams_visible_only and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
            cham.FillColor = settings.chams_fill_color[1]
            cham.FillTransparency = isWireframe and 1 or settings.chams_fill_color[2]
            cham.OutlineColor = settings.chamsoutline_color[1]
            cham.OutlineTransparency = settings.chams_outline and settings.chamsoutline_color[2] or 1
            box.Color = settings.box_color[1]
            box_fill.Color = settings.box_fill_color[1]
            realname.Size = main_settings.textSize
            realname.Font = main_settings.textFont
            realname.Color = settings.realname_color[1]
            realname.Outline = settings.dist_outline
            realname.OutlineColor = settings.dist_outline_color
            dist.Size = main_settings.textSize
            dist.Font = main_settings.textFont
            dist.Color = settings.dist_color[1]
            dist.Outline = settings.dist_outline
            dist.OutlineColor = settings.dist_outline_color
            weapon.Size = main_settings.textSize
            weapon.Font = main_settings.textFont
            weapon.Color = settings.weapon_color[1]
            weapon.Outline = settings.dist_outline
            weapon.OutlineColor = settings.dist_outline_color
            for required, _ in next, skeleton_order do
                local skeletonobj = obj["skeleton_" .. required]
                if skeletonobj then
                    skeletonobj.Color = settings.skeleton_color[1]
                end
            end
            box.Transparency = settings.box_color[2]
            box_fill.Transparency = settings.box_fill_color[2]
            realname.Transparency = settings.realname_color[2]
            dist.Transparency = settings.dist_color[2]
            weapon.Transparency = settings.weapon_color[2]
            for required, _ in next, skeleton_order do
                obj["skeleton_" .. required].Transparency = settings.skeleton_color[2]
            end

            if settings.health then
            for i = 1, 10 do
                local bar = obj["health_bar_"..i]
                if bar then
                    bar.Thickness = settings.health_thickness
                    bar.Color = settings.health_color_top:Lerp(settings.health_color_bottom, 1 - i / 10)
                end
            end
            local glow_color = settings.health_color_top:Lerp(settings.health_color_bottom, 0.5)
            for i = 1, 6 do
                local glow = obj["health_bar_glow_"..i]
                local cap_top = obj["health_bar_glow_cap_top_"..i]
                local cap_bottom = obj["health_bar_glow_cap_bottom_"..i]
                local thickness = (i / 6) * settings.health_glow_size
                local transparency = 0.3 - i * 0.04
                glow.Color = glow_color
                glow.Thickness = thickness
                glow.Transparency = transparency
                cap_top.Color, cap_bottom.Color = glow_color, glow_color
                cap_top.Radius, cap_bottom.Radius = thickness / 2, thickness / 2
                cap_top.Transparency, cap_bottom.Transparency = transparency, transparency
            end
            obj.health_bar_cap_top.Radius = settings.health_thickness / 2
            obj.health_bar_cap_bottom.Radius = settings.health_thickness / 2
            obj.health_bar_cap_bottom.Color = settings.health_color_bottom
            end -- settings.health styling
            if setvis_cache then
                local perf = main_settings.perf_mode == true
                cham.Enabled = settings.chams
                box.Visible = settings.box
                box_fill.Visible = settings.box_fill and not perf
                realname.Visible = settings.realname
                obj.health_bar_cap_top.Visible = settings.health and not perf
                obj.health_bar_cap_bottom.Visible = settings.health and not perf
                for i = 1, 6 do
                    if obj["health_bar_glow_"..i] then
                        obj["health_bar_glow_"..i].Visible = settings.health and not perf
                        obj["health_bar_glow_cap_top_"..i].Visible = settings.health and not perf
                        obj["health_bar_glow_cap_bottom_"..i].Visible = settings.health and not perf
                    end
                end
                for i = 1, 10 do
                    if obj["health_bar_"..i] then
                        obj["health_bar_"..i].Visible = settings.health and (not perf or i == 1)
                    end
                end
                dist.Visible = settings.dist
                weapon.Visible = settings.weapon
                for required, _ in next, skeleton_order do
                    local skeletonobj = obj["skeleton_" .. required]
                    if (skeletonobj) then
                        skeletonobj.Visible = settings.skeleton and not perf
                    end
                end
            end
        end
        function plr:togglevis(bool, fade)
            if setvis_cache ~= bool then
                setvis_cache = bool
                if not bool then
                        for _, v in obj do v.Visible = false end
                        cham.Enabled = false
                else
                    local perf = main_settings.perf_mode == true
                    cham.Enabled = settings.chams
                    box.Visible = settings.box
                    box_fill.Visible = settings.box_fill and not perf
                    realname.Visible = settings.realname
                    healthtext.Visible = false -- disabled for neon bar
                    obj.health_bar_cap_top.Visible = settings.health and not perf
                    obj.health_bar_cap_bottom.Visible = settings.health and not perf
                    for i = 1, 6 do
                        if obj["health_bar_glow_"..i] then 
                            obj["health_bar_glow_"..i].Visible = settings.health and not perf
                            obj["health_bar_glow_cap_top_"..i].Visible = settings.health and not perf
                            obj["health_bar_glow_cap_bottom_"..i].Visible = settings.health and not perf
                        end
                    end
                    for i = 1, 10 do
                        obj["health_bar_"..i].Visible = settings.health and (not perf or i == 1)
                    end
                    dist.Visible = settings.dist
                    weapon.Visible = settings.weapon
                    for required, _ in next, skeleton_order do
                        local skeletonobj = obj["skeleton_" .. required]
                        if (skeletonobj) then
                            skeletonobj.Visible = settings.skeleton and not perf
                        end
                    end
                end
            end
        end
        local function restore_chams()
            if not plr.chams_active then return end
            for part, orig in pairs(cham_original) do
                if part and part.Parent then
                    pcall(function()
                        part.Material = orig.Material
                        part.Color = orig.Color
                        part.Transparency = orig.Transparency
                        if orig.sa and not orig.sa.Parent then
                            orig.sa.Parent = part
                        end
                    end)
                end
                cham_original[part] = nil
            end
            plr.chams_active = false
            plr.chams_cached_char = nil
            plr.last_chams_update = 0
        end
        plr.restore_chams = restore_chams
        plr.connection = cheat.utility.new_renderstepped(function(delta)
            local plr = loaded_plrs[player]
            if not plr then return end
            camera = workspace.CurrentCamera or camera
            if not camera then
                return plr:togglevis(false)
            end
            if not settings.enabled then
                restore_chams()
                return plr:togglevis(false)
            end
            plr._esp_elapsed = (plr._esp_elapsed or 0) + delta
            local interval = main_settings.perf_mode and (1 / 30) or (1 / 60)
            if plr._esp_elapsed < interval then return end
            plr._esp_elapsed = plr._esp_elapsed % interval
            character = isnpc and player or not isnpc and player.Character
            humanoid = character and _FindFirstChildOfClass(character, "Humanoid")
            head = character and _FindFirstChild(character, "Head")
            
            local is_heli = isnpc and character and (character.Name == "MI24V" or character.Name == "BTR80")
            if is_heli then
                head = character:FindFirstChild("CollisionPilot", true) or character:FindFirstChild("Mi24_Prop_M", true)
                humanoid = humanoid or { Health = character:GetAttribute("Health") or 1000, MaxHealth = 1000, Parent = character }
            end
            
            if not (character and head and humanoid and character.Parent and (head.Parent or is_heli) and (humanoid.Parent or is_heli)) then
                restore_chams()
                if main_settings.infiniterange and not isnpc then
                    local res = (function()
                        local rp_folder = _FindFirstChild(ReplicatedStorage, "Players")
                        local rp_plr = rp_folder and _FindFirstChild(rp_folder, player.Name)
                        local plrstatus = rp_plr and _FindFirstChild(rp_plr, "Status")
                        local uac = plrstatus and _FindFirstChild(plrstatus, "UAC")
                        local worldpos = uac and uac:GetAttribute("LastVerifiedPos")
                        if typeof(worldpos) ~= "Vector3" then return false end
                        local screenpos, onscreen = worldToScreen(worldpos)
                        if not onscreen then return false end
                        realname.Position = screenpos
                        realname.Text = player.Name .. " ["..mathround((worldpos - camera.CFrame.p).Magnitude / 3).."]"
                        return true
                    end)()
                    plr:togglevis(false)
                    realname.Visible = res and settings.realname
                    return
                else
                    realname.Visible = false
                    return plr:togglevis(false)
                end
            end
            local _, onScreen = _WorldToViewportPoint(camera, head.Position)
            if not onScreen then
                return plr:togglevis(false)
            end
            local humanoid_distance = (camera.CFrame.p - head.Position).Magnitude
            if main_settings.distancelimit and not main_settings.infiniterange and (humanoid_distance / 3) > (main_settings.maxdistance or 1000) then
                restore_chams()
                return plr:togglevis(false)
            end
            local humanoid_health = humanoid.Health
            
            if plr.last_health and humanoid_health < plr.last_health then
                local hitmarker_recent = cheat.utility.last_hitmarker_tick and (tick() - cheat.utility.last_hitmarker_tick < 0.25)
                if hitmarker_recent and Library.Flags.killeffect then
                    cheat.utility.spawn_kill_effect(head.Position)
                end
            end
            plr.last_health = humanoid_health
            
            if humanoid_health <= 0 then
                if not plr.was_dead then
                    plr.was_dead = true
                end
                restore_chams()
                return plr:togglevis(false)
            else
                plr.was_dead = false
            end
            local perf = main_settings.perf_mode == true
            local humanoid_max_health = humanoid.MaxHealth
            plr:togglevis(true)
            local needs_2d = settings.box or settings.box_fill or settings.realname
                or settings.dist or settings.weapon or settings.health or (settings.skeleton and not perf)
            if needs_2d then
            local corners do
                if perf then
                    local rootPart = _FindFirstChild(character, "HumanoidRootPart") or head
                    local topScreen = worldToScreen(head.Position + _Vector3new(0, 0.85, 0))
                    local botScreen = worldToScreen(rootPart.Position - _Vector3new(0, 3.1, 0))
                    local h = math.max(botScreen.Y - topScreen.Y, 6)
                    local w = h * 0.58
                    local cx = (topScreen.X + botScreen.X) * 0.5
                    local x0, x1 = mathfloor(cx - w * 0.5), mathfloor(cx + w * 0.5)
                    local y0, y1 = mathfloor(topScreen.Y), mathfloor(botScreen.Y)
                    corners = {
                        topLeft = _Vector2new(x0, y0),
                        topRight = _Vector2new(x1, y0),
                        bottomLeft = _Vector2new(x0, y1),
                        bottomRight = _Vector2new(x1, y1),
                    }
                else
                    local needs_rescan = (plr.last_character ~= character)
                        or (not plr.body_parts or #plr.body_parts == 0)
                        or (#plr.body_parts < 6 and (tick() - (plr._parts_scan_tick or 0) > 1.0))
                    if needs_rescan then
                        plr.last_character = character
                        plr._parts_scan_tick = tick()
                        plr.body_parts = {}
                        plr._skel_parts = nil
                        local check_descendants = isnpc and (character.Name == "MI24V" or character.Name == "BTR80")
                        local parts_to_check = check_descendants and character:GetDescendants() or character:GetChildren()
                        for _, part in parts_to_check do
                            if _IsA(part, "BasePart") and isBodyPart(part.Name) then
                                plr.body_parts[#plr.body_parts + 1] = part
                            end
                        end
                    end
                    local cache = plr.body_parts
                    if not cache or #cache <= 0 then return plr:togglevis(false) end
                    local bounds, size = getBoundingBox(cache)
                    if not bounds then return plr:togglevis(false) end
                    corners = calculateCorners(bounds, size)
                    if not corners then return plr:togglevis(false) end
                end
            end
            plr:togglevis(true)
            if cham.Adornee ~= character then cham.Adornee = character end
            
            
            if settings.box or (settings.box_fill and not perf) then
                local pos = corners.topLeft
                local size = corners.bottomRight - corners.topLeft
                if settings.box then
                    box.Position = pos
                    box.Size = size
                end
                if settings.box_fill and not perf then
                    box_fill.Position = pos
                    box_fill.Size = size
                end
            end
            if settings.realname then
                local min_healthbar_height = 5
                local healthbar_top_y = corners.topLeft.Y
                if (corners.bottomLeft.Y - corners.topLeft.Y) < min_healthbar_height then
                    healthbar_top_y = corners.bottomLeft.Y - min_healthbar_height
                end
                local top_text_y = math.min(corners.topLeft.Y, healthbar_top_y)
                
                local pos = _Vector2new((corners.topLeft.X + corners.topRight.X) * 0.5, top_text_y) - Vector2.yAxis
                realname.Position = pos - (Vector2.yAxis * realname.TextBounds.Y) - _Vector2new(0, 2)
                realname.Text = player.Name
                realname.OutlineColor = settings.dist_outline_color
            end
            if settings.dist or settings.weapon then
                local pos = (corners.bottomLeft + corners.bottomRight) * 0.5
                if settings.dist then
                    local text = mathround(humanoid_distance / 3) .. " meters"
                    if dist.Text ~= text then dist.Text = text end
                    dist.Position = pos
                end
                if settings.weapon then
                    local now = os.clock()
                    local gunInterval = perf and 2.0 or 0.5
                    if not plr._gun_cache_time or now - plr._gun_cache_time > gunInterval then
                        plr._gun_cache_time = now
                        plr._gun_cache_text = isnpc and "" or esp_table.get_gun(player)
                        weapon.Text = plr._gun_cache_text or ""
                    end
                    weapon.Position = pos + (settings.dist and Vector2.yAxis * dist.TextBounds.Y - _Vector2new(0, 2) or Vector2.zero)
                end
            end
            -- Health Bar (Simple 1-line in Performance Mode, Neon Gradient normally)
            if settings.health then
            healthtext.Visible = false
            local h_percent = math.clamp(humanoid_health / humanoid_max_health, 0, 1)
            local bar_start = corners.bottomLeft - _Vector2new(6, 0)
            local bar_end = corners.topLeft - _Vector2new(6, 0)
            
            local min_healthbar_height = 5
            if (bar_start.Y - bar_end.Y) < min_healthbar_height then
                bar_end = bar_start - _Vector2new(0, min_healthbar_height)
            end

            if perf then
                local bar1 = obj["health_bar_1"]
                if settings.health and h_percent > 0 and bar1 then
                    bar1.Visible = true
                    bar1.From = bar_start
                    bar1.To = bar_start:Lerp(bar_end, h_percent)
                    bar1.Color = settings.health_color_bottom:Lerp(settings.health_color_top, h_percent)
                elseif bar1 then
                    bar1.Visible = false
                end
            else
                for i = 1, 6 do
                    local glow = obj["health_bar_glow_"..i]
                    local cap_top = obj["health_bar_glow_cap_top_"..i]
                    local cap_bottom = obj["health_bar_glow_cap_bottom_"..i]
                    
                    if settings.health and h_percent > 0 then
                        glow.Visible = true
                        glow.From = bar_start
                        glow.To = bar_start:Lerp(bar_end, h_percent)
                        
                        cap_top.Visible = true
                        cap_top.Position = bar_start:Lerp(bar_end, h_percent)
                        
                        cap_bottom.Visible = true
                        cap_bottom.Position = bar_start
                    else
                        glow.Visible = false
                        cap_top.Visible = false
                        cap_bottom.Visible = false
                    end
                end
                
                if settings.health and h_percent > 0 then
                    obj.health_bar_cap_top.Visible = true
                    obj.health_bar_cap_top.Position = bar_start:Lerp(bar_end, h_percent)
                    obj.health_bar_cap_top.Color = settings.health_color_top:Lerp(settings.health_color_bottom, 1 - h_percent)

                    obj.health_bar_cap_bottom.Visible = true
                    obj.health_bar_cap_bottom.Position = bar_start
                else
                    obj.health_bar_cap_top.Visible = false
                    obj.health_bar_cap_bottom.Visible = false
                end
                
                for i = 1, 10 do
                    local seg_line = obj["health_bar_"..i]
                    if settings.health and i <= math.ceil(h_percent * 10) then
                        seg_line.Visible = true
                        local seg_start = bar_start:Lerp(bar_end, (i - 1) / 10)
                        local seg_end = bar_start:Lerp(bar_end, i / 10)
                        if i == math.ceil(h_percent * 10) then
                            seg_end = bar_start:Lerp(bar_end, h_percent)
                        end
                        seg_line.From = seg_start
                        seg_line.To = seg_end
                    else
                        seg_line.Visible = false
                    end
                end
            end
            end -- settings.health
            if settings.skeleton and not perf then
                if not plr._skel_parts then
                    plr._skel_parts = {}
                    for _, part in next, character:GetChildren() do
                        local parent_name = skeleton_order[part.Name]
                        if parent_name then
                            local parent_instance = _FindFirstChild(character, parent_name)
                            local line = obj["skeleton_" .. part.Name]
                            if parent_instance and line then
                                plr._skel_parts[#plr._skel_parts + 1] = { part = part, parent = parent_instance, line = line }
                            end
                        end
                    end
                end
                for i = 1, #plr._skel_parts do
                    local entry = plr._skel_parts[i]
                    if entry.part.Parent and entry.parent.Parent then
                        local part_position = _WorldToViewportPoint(camera, entry.part.Position)
                        local parent_part_position = _WorldToViewportPoint(camera, entry.parent.Position)
                        if part_position.Z > 0 and parent_part_position.Z > 0 then
                            entry.line.From = _Vector2new(part_position.X, part_position.Y)
                            entry.line.To = _Vector2new(parent_part_position.X, parent_part_position.Y)
                            entry.line.Visible = true
                        else
                            entry.line.Visible = false
                        end
                    else
                        entry.line.Visible = false
                    end
                end
            end
            end -- needs_2d
            if cham.Adornee ~= character then cham.Adornee = character end
            if cham.Enabled ~= settings.chams then cham.Enabled = settings.chams end
            if settings.chams then
                local matName = settings.chams_material or "Glow"
                local isWireframe = matName == "Wireframe"
                -- Depth mode: split overrides visible-only
                if settings.chams_visible_split then
                    cham.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                else
                    cham.DepthMode = settings.chams_visible_only
                        and Enum.HighlightDepthMode.Occluded
                        or  Enum.HighlightDepthMode.AlwaysOnTop
                end

                -- intensity 0-1: 0=fully opaque, 0.5=natural configured alpha, 1=invisible
                local _int_off = (math.clamp(settings.chams_intensity or 0.5, 0, 1) - 0.5) * 2
                local activeFillColor = settings.chams_fill_color[1]
                local activeOutlineColor = settings.chamsoutline_color[1]

                -- Fill color priority: health-reactive -> visible-split -> team-color -> standard
                -- (rainbow + pulse are handled per-frame in CrazyChamsRS)
                if settings.chams_health_reactive and not settings.chams_rainbow then
                    local hp_pct = math.clamp(humanoid_health / math.max(humanoid_max_health, 1), 0, 1)
                    local sat = math.clamp(settings.chams_saturation or 1, 0, 1)
                    activeFillColor       = Color3.fromHSV(hp_pct * (1/3), sat, 1)
                    cham.FillColor        = activeFillColor
                    cham.FillTransparency = isWireframe and 1 or math.clamp(settings.chams_fill_color[2] + _int_off, 0, 0.99)
                elseif settings.chams_visible_split then
                    local is_vis = plr._vis_cache or false
                    local nowVis = tick()
                    if not plr._vis_tick or (nowVis - plr._vis_tick) >= (perf and 0.25 or 0.05) then
                        plr._vis_tick = nowVis
                        is_vis = cheat.utility.is_visible(camera.CFrame, character, head)
                        plr._vis_cache = is_vis
                    end
                    if is_vis then
                        activeFillColor       = settings.chams_fill_color[1]
                        cham.FillColor        = activeFillColor
                        cham.FillTransparency = isWireframe and 1 or math.clamp(settings.chams_fill_color[2] + _int_off, 0, 0.99)
                        activeOutlineColor    = settings.chamsoutline_color[1]
                    else
                        activeFillColor       = settings.chams_occluded_color[1]
                        cham.FillColor        = activeFillColor
                        cham.FillTransparency = isWireframe and 1 or math.clamp(settings.chams_occluded_color[2] + _int_off, 0, 0.99)
                        activeOutlineColor    = settings.chams_occluded_color[1]
                    end
                elseif settings.chams_team_color then
                    local tc = (not isnpc) and player.TeamColor or lplr.TeamColor
                    activeFillColor       = tc and tc.Color or settings.chams_fill_color[1]
                    cham.FillColor        = activeFillColor
                    cham.FillTransparency = isWireframe and 1 or math.clamp(settings.chams_fill_color[2] + _int_off, 0, 0.99)
                elseif not settings.chams_rainbow and not settings.chams_pulse then
                    activeFillColor       = settings.chams_fill_color[1]
                    cham.FillColor        = activeFillColor
                    cham.FillTransparency = isWireframe and 1 or math.clamp(settings.chams_fill_color[2] + _int_off, 0, 0.99)
                elseif isWireframe then
                    cham.FillTransparency = 1
                end

                -- Outline (CrazyChamsRS handles outline_pulse; set base values here)
                cham.OutlineColor        = activeOutlineColor
                cham.OutlineTransparency = settings.chams_outline
                    and math.clamp(settings.chamsoutline_color[2] + _int_off, 0, 0.99)
                    or 1

                -- Material pass (cached per character, throttled 0.75s or 2.0s in Performance Mode)
                if tick() - plr.last_chams_update >= (perf and 2.0 or 0.75) then
                    plr.chams_active = true
                    local targetMat = Enum.Material.SmoothPlastic
                    if matName == "Glow" or matName == "ForceField" then
                        targetMat = Enum.Material.ForceField
                    elseif matName == "Neon" then
                        targetMat = Enum.Material.Neon
                    elseif matName == "Glass" then
                        targetMat = Enum.Material.Glass
                    elseif matName == "Flat" or matName == "SmoothPlastic" then
                        targetMat = Enum.Material.SmoothPlastic
                    end
                    if plr.chams_cached_char ~= character or next(cham_original) == nil then
                        restore_chams()
                        plr.chams_active = true
                        plr.chams_cached_char = character
                        for _, part in pairs(character:GetDescendants()) do
                            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                                local sa = part:FindFirstChildOfClass("SurfaceAppearance")
                                cham_original[part] = {
                                    Material = part.Material,
                                    Color = part.Color,
                                    Transparency = part.Transparency,
                                    sa = sa,
                                }
                                if sa then sa.Parent = nil end
                            end
                        end
                    end
                    for part in pairs(cham_original) do
                        if part and part.Parent then
                            if isWireframe then
                                if part.Transparency ~= 0.99 then part.Transparency = 0.99 end
                            elseif matName == "Glow" then
                                local tr = math.clamp(settings.chams_fill_color[2] * 0.45, 0, 0.65)
                                if part.Material ~= targetMat then part.Material = targetMat end
                                if part.Color ~= activeFillColor then part.Color = activeFillColor end
                                if part.Transparency ~= tr then part.Transparency = tr end
                            elseif matName == "ForceField" then
                                local tr = math.clamp(settings.chams_fill_color[2] * 0.6, 0, 0.75)
                                if part.Material ~= Enum.Material.ForceField then part.Material = Enum.Material.ForceField end
                                if part.Color ~= activeFillColor then part.Color = activeFillColor end
                                if part.Transparency ~= tr then part.Transparency = tr end
                            elseif matName == "Neon" then
                                local tr = math.clamp(settings.chams_fill_color[2] * 0.5, 0, 0.5)
                                if part.Material ~= Enum.Material.Neon then part.Material = Enum.Material.Neon end
                                if part.Color ~= activeFillColor then part.Color = activeFillColor end
                                if part.Transparency ~= tr then part.Transparency = tr end
                            else
                                if part.Material ~= targetMat then part.Material = targetMat end
                                if part.Color ~= activeFillColor then part.Color = activeFillColor end
                                if part.Transparency ~= 0 then part.Transparency = 0 end
                            end
                        end
                    end
                    plr.last_chams_update = tick()
                end
            elseif plr.chams_active then
                restore_chams()
            end
        end)
        plr:forceupdate()
    end
    local function create_object_esp(model, modelname)
        if not model or loaded_plrs[model] then return end
        local espname = identify_model(model, modelname)
        if not (espname) then return end
        loaded_plrs[model] = {
            obj = {
                name = esp.create_obj("Text", { Center = true, Visible = false, Text = espname }),
            }
        }
        local plr = loaded_plrs[model]
        local obj = plr.obj
        local realname = obj.name
        
        local main_settings = esp_table.main_settings
        local enemy_settings = esp_table.settings.enemy
        local corpse_settings = esp_table.settings.corpse
        
        local setvis_cache = false
        function plr:forceupdate()
            realname.Size = main_settings.textSize
            realname.Font = main_settings.textFont
            realname.Color = corpse_settings.color
            realname.Outline = corpse_settings.outline
            realname.OutlineColor = corpse_settings.outline_color
            realname.Transparency = 1
        end
        function plr:togglevis(bool)
            if setvis_cache ~= bool then
                for _, v in obj do v.Visible = bool end
                setvis_cache = bool
            end
        end
        plr.connection = cheat.utility.new_heartbeat(function(delta)
            local plr = loaded_plrs[model]
            if not plr then return end
            camera = workspace.CurrentCamera or camera
            if not camera or not corpse_settings.enabled then
                return plr:togglevis(false)
            end
            
            local mainpart = get_mainpart(model, modelname)
            local worldPos = mainpart and mainpart.Position or model:GetPivot().Position
            local position, onscreen = worldToScreen(worldPos)
            if not onscreen then
                return plr:togglevis(false)
            end
            
            local str = ""
            if corpse_settings.name then str = espname end
            if corpse_settings.distance then
                local dist = math.floor((camera.CFrame.p - worldPos).Magnitude / 4)
                if str ~= "" then str = str .. " [" .. dist .. "m]" else str = "[" .. dist .. "m]" end
            end
            
            if str == "" then
                return plr:togglevis(false)
            end
            
            realname.Text = str
            realname.Position = position
            plr:togglevis(true)
        end)
        plr:forceupdate()
    end
    local function destroy_esp(player)
        local record = loaded_plrs[player]
        if not record then return end
        loaded_plrs[player] = nil
        if record.connection then record.connection:Disconnect() end
        if record.restore_chams then pcall(record.restore_chams) end
        for _, drawing in pairs(record.obj or {}) do cheat.utility.remove_drawing(drawing) end
        if record.chams_object then pcall(function() record.chams_object:Destroy() end) end
    end
    function esp_table.load()
        if esp_table.__loaded then return end
        esp_table.objectAdded, esp_table.objectRemoving = {}, {}
        esp_table.__loaded = true
        local function add(model, kind)
            local ok, err = pcall(function()
                if kind == "corpse" then create_object_esp(model, kind) else create_esp(model) end
            end)
            if not ok then
                destroy_esp(model)
                cheat.utility.report_error("ESP actor initialization", err, model)
            end
        end
        local function added(signal, callback)
            esp_table.objectAdded[#esp_table.objectAdded + 1] = signal:Connect(callback)
        end
        local function removed(signal, callback)
            esp_table.objectRemoving[#esp_table.objectRemoving + 1] = signal:Connect(callback)
        end
        added(plrs.PlayerAdded, function(player) add(player) end)
        removed(plrs.PlayerRemoving, destroy_esp)
        for _, player in ipairs(plrs:GetPlayers()) do if player ~= lplr then add(player) end end
        local dropped = workspace:FindFirstChild("DroppedItems")
        if dropped then
            added(dropped.ChildAdded, function(model) add(model, "corpse") end)
            removed(dropped.ChildRemoved, destroy_esp)
            for _, model in ipairs(dropped:GetChildren()) do add(model, "corpse") end
        end
        local zones = workspace:FindFirstChild("AiZones")
        if zones then
            local watched = setmetatable({}, { __mode = "k" })
            local function watch(zone)
                if watched[zone] then return end
                watched[zone] = true
                added(zone.ChildAdded, function(model) if model:IsA("Model") then add(model) end end)
                removed(zone.ChildRemoved, destroy_esp)
                for _, model in ipairs(zone:GetChildren()) do if model:IsA("Model") then add(model) end end
            end
            added(zones.ChildAdded, watch)
            removed(zones.ChildRemoved, function(zone)
                for model in pairs(loaded_plrs) do
                    if model:IsA("Model") and model:IsDescendantOf(zone) then destroy_esp(model) end
                end
            end)
            for _, zone in ipairs(zones:GetChildren()) do watch(zone) end
        end
    end
    function esp_table.unload()
        if not esp_table.__loaded then return end
        for player, _ in next, loaded_plrs do
            destroy_esp(player)
        end
        for _, connection in next, esp_table.objectAdded do
            connection:Disconnect()
        end
        for _, connection in next, esp_table.objectRemoving do
            connection:Disconnect()
        end
        esp_table.__loaded = false;
    end
    function esp_table.get_gun(player)
        local rpPlayers = _FindFirstChild(ReplicatedStorage, "Players")
        local Player = rpPlayers and _FindFirstChild(rpPlayers, player.Name)
        if Player and _FindFirstChild(Player, "Status") and _FindFirstChild(Player.Status, "GameplayVariables") and _FindFirstChild(Player.Status.GameplayVariables, "EquippedTool") and Player.Status.GameplayVariables.EquippedTool.Value then
            local Equipped = Player.Status.GameplayVariables.EquippedTool.Value
            return tostring(Equipped)
        end
        return "None"
    end
    function esp_table.icaca()
        for _, v in loaded_plrs do
            v.last_chams_update = 0
            v._esp_elapsed = 1
            local ok, err = pcall(v.forceupdate, v)
            if not ok then cheat.utility.report_error("ESP settings update", err, v) end
        end
    end
    do
        local _chams_hue    = 0
        local _outline_hue  = 0
        local _strobe_phase = 0
        local _chams_elapsed = 0
        pcall(RunService.UnbindFromRenderStep, RunService, "CrazyChamsRS"); RunService:BindToRenderStep("CrazyChamsRS", Enum.RenderPriority.Last.Value + 2, function(delta)
            if not esp_table.__loaded then return end
            local settings = esp_table.settings and esp_table.settings.enemy
            if not settings or not settings.enabled or not settings.chams then return end
            local anyActive = settings.chams_rainbow
                or settings.chams_pulse
                or settings.chams_outline_pulse
                or settings.chams_strobe
            if not anyActive then _chams_elapsed = 0; return end
            _chams_elapsed = _chams_elapsed + delta
            local interval = esp_table.main_settings.perf_mode and (1 / 30) or (1 / 60)
            if _chams_elapsed < interval then return end
            delta = _chams_elapsed
            _chams_elapsed = 0

            _chams_hue    = (_chams_hue    + delta * 0.3) % 1
            _outline_hue  = (_outline_hue  + delta * 0.5) % 1
            _strobe_phase = (_strobe_phase + delta * 12)  % (2 * math.pi)

            local sat            = math.clamp(settings.chams_saturation or 1, 0, 1)
            local rainbowColor   = Color3.fromHSV(_chams_hue,  sat, 1)
            local outlineColor   = Color3.fromHSV(_outline_hue, sat, 1)
            local pulseAlpha     = (math.sin(tick() * 3) + 1) / 2
            local strobeAlpha    = (math.sin(_strobe_phase) > 0) and 0.0 or 0.99
            local isWireframe    = settings.chams_material == "Wireframe"
            -- bidirectional: 0=max opaque, 0.5=no change to base alpha, 1=invisible
            local int_offset     = (math.clamp(settings.chams_intensity or 0.5, 0, 1) - 0.5) * 2

            for _, plrdata in next, loaded_plrs do
                local cham = plrdata.chams_object
                if not (cham and cham.Enabled) then continue end

                if settings.chams_strobe then
                    if not isWireframe then
                        cham.FillTransparency = strobeAlpha
                    end
                    if settings.chams_outline then
                        cham.OutlineTransparency = strobeAlpha
                    end
                    if settings.chams_rainbow then
                        cham.FillColor = rainbowColor
                        if settings.chams_outline then cham.OutlineColor = rainbowColor end
                    end
                    continue
                end

                if settings.chams_rainbow and not settings.chams_health_reactive then
                    cham.FillColor = rainbowColor
                    if not (esp_table.main_settings and esp_table.main_settings.perf_mode) and plrdata.chams_original then
                        for part in pairs(plrdata.chams_original) do
                            if part and part.Parent then part.Color = rainbowColor end
                        end
                    end
                end

                if settings.chams_outline_pulse and settings.chams_outline then
                    local pulse_out = (math.sin(tick() * 5) + 1) / 2
                    cham.OutlineColor        = outlineColor
                    cham.OutlineTransparency = math.clamp(pulse_out * 0.75 + int_offset, 0, 0.99)
                elseif settings.chams_rainbow and settings.chams_outline then
                    cham.OutlineColor = rainbowColor
                end

                if settings.chams_pulse
                    and not isWireframe
                    and not settings.chams_health_reactive
                    and not settings.chams_visible_split then
                    local p_alpha = math.clamp(0.15 + pulseAlpha * 0.65 + int_offset, 0, 0.99)
                    cham.FillTransparency = p_alpha
                end
            end
        end)
    end
    cheat.EspLibrary = esp_table
end)()

end
