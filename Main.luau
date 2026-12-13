-- Tabs\Aimbot\Main.luau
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
local AimbotCat, TrigBotCat, RageBotCat = Pages.AimbotCat, Pages.TrigBotCat, Pages.RageBotCat
local spawn_styled_beam = Fn.spawn_styled_beam

do
    local AimL = AimbotCat:Section({ Name = "Silent Aim", Side = 1 })
    local AimR = AimbotCat:Section({ Name = "Options",    Side = 2 })

    AimL:Toggle({ Name="Silent Aim",           Flag="sa_enabled",        Callback=function(v) silent_aim.enabled=v end })
    AimL:Dropdown({ Name="Aim Part",           Flag="sa_hitreg",          Default="Head", Options={"Head","FaceHitBox","HeadTopHitbox","UpperTorso","LowerTorso","HumanoidRootPart","LeftFoot","LeftLowerLeg","LeftUpperLeg","LeftHand","LeftLowerArm","LeftUpperArm","RightFoot","RightLowerLeg","RightUpperLeg","RightHand","RightLowerArm","RightUpperArm"}, Callback=function(v) silent_aim.part=v end })
    AimL:Toggle({ Name="Auto Switch Hitbox",   Flag="sa_auto_hitbox",     Default=true, Callback=function(v) silent_aim.auto_hitbox=v end })
    AimL:Toggle({ Name="Randomize Hit Part",   Flag="sa_random_part",     Callback=function(v) silent_aim.random_part=v end })
    AimL:Toggle({ Name="Instant Hit",          Flag="sa_instant",         Callback=function(v) silent_aim.instant=v end })
    AimL:Toggle({ Name="Wallbang",             Flag="sa_wallbang",        Callback=function(v) silent_aim.testwallbang=v end })
    AimL:Toggle({ Name="Manipulation",         Flag="sa_corner",          Callback=function(v) silent_aim.corner_shoot=v end })
    AimL:Slider({ Name="Manipulation Distance",Flag="sa_corner_dist",     Min=1,Max=10,Increment=0.5,Decimals=1,Default=10, Callback=function(v) silent_aim.corner_shoot_dist=v end })
    AimL:Toggle({ Name="Underground Scan",     Flag="sa_ug_manip",        Callback=function(v) coincide.ug_manip=v; coincide.ug_manip_dirty=true end })
    AimL:Toggle({ Name="Underground Shoot",    Flag="sa_ug_shoot",        Callback=function(v) silent_aim.ug_shoot=v; if not v then silent_aim.ug_active=false; silent_aim.ug_origin=nil; silent_aim.ug_offset=nil end end })
    AimL:Slider({ Name="Underground Depth",    Flag="sa_ug_depth",        Min=2,Max=10,Increment=0.5,Decimals=1,Default=10, Callback=function(v) silent_aim.ug_depth=math.clamp(v,2,10) end })
    AimL:Toggle({ Name="Team Check",           Flag="sa_teamcheck",       Callback=function(v) coincide.team_check=v end })
    AimL:Toggle({ Name="Target Indicator",     Flag="sa_target_ind",      Callback=function(v) silent_aim.indicator=v end }):Colorpicker({ Flag="sa_target_ind_col", Default=Color3.fromRGB(139,77,255), Callback=function() end })
    AimL:Toggle({ Name="Target AI",            Flag="sa_npcaim",          Callback=function(v) silent_aim.target_npc=v end })
    AimL:Toggle({ Name="Target Heli",          Flag="sa_heliaim",         Callback=function(v) silent_aim.target_heli=v end })
    AimL:Toggle({ Name="Use FOV",              Flag="sa_fov",             Callback=function(v) silent_aim.fov=v end })
    AimL:Toggle({ Name="Show FOV Circle",      Flag="sa_fov_show",        Callback=function(v) silent_aim.fov_show=v end }):Colorpicker({ Flag="sa_fov_color",       Default=Color3.new(1,1,1), Alpha=1, Callback=function(v, a) silent_aim.fov_color=v; if a ~= nil then silent_aim.fov_alpha=a end end })
    AimL:Toggle({ Name="FOV Rainbow",          Flag="sa_fov_rainbow",     Callback=function() end })
    AimL:Toggle({ Name="FOV Outline Glow",     Flag="sa_fov_outline",     Callback=function(v) silent_aim.fov_outline=v end })
    AimL:Slider({ Name="FOV Size",             Flag="sa_fov_size",        Min=10,Max=1000,Increment=1, Default=100, Callback=function(v) silent_aim.fov_size=v end })
    AimL:Slider({ Name="FOV Glow Intensity",   Flag="sa_fov_glow",        Min=1,Max=100,Increment=1, Default=10, Callback=function(v) silent_aim.fov_glow_intensity=v/10 end })
    AimL:Toggle({ Name="Snapline",             Flag="sa_snapline",        Callback=function(v) silent_aim.target_line=v end }):Colorpicker({ Flag="sa_snapline_col",   Default=Color3.new(1,1,1), Callback=function() end })
    AimL:Dropdown({ Name="Snapline Origin",    Flag="sa_snapline_orig",   Default="Mouse", Options={"Mouse","Center"}, Callback=function() end })

    AimR:Toggle({ Name="Bullet Tracer",        Flag="sa_tracer",          Callback=function(v) silent_aim.tracer=v end }):Colorpicker({ Flag="sa_tracer_color",    Default=Color3.new(1,1,1), Alpha=0, Callback=function(v) silent_aim.tracer_color=v end })
    AimR:Label("Tracer Pulse"):Colorpicker({ Flag="sa_tracer_color2",   Default=Color3.fromRGB(0,128,255), Alpha=0, Callback=function(v) silent_aim.tracer_color2=v end })
    AimR:Toggle({ Name="Enemy Tracers",        Flag="sa_enemy_tracers",   Callback=function(v) coincide.enemy_tracers=v end })
    AimR:Dropdown({ Name="Tracer Style",       Flag="sa_tracer_style",    Options={"Tracer 1","Tracer 2","Flat","Classic","Lightning","Laser","Energy","Strand"}, Callback=function(v) silent_aim.tracer_style=v end })
    AimR:Slider({ Name="Tracer Thickness",     Flag="sa_tracer_thick",    Min=1,Max=100,Increment=1, Default=5, Callback=function(v) silent_aim.tracer_thickness=v/10 end })
    AimR:Slider({ Name="Tracer Lifetime",      Flag="sa_tracer_life",     Min=1,Max=50,Increment=1, Default=10, Callback=function(v) silent_aim.tracer_lifetime=v/10 end })
    AimR:Toggle({ Name="Instant Equip",        Flag="instant_equip",      Callback=function(v) S.instant_equip=v end })
    Library:Connect(Camera.ChildAdded, function(child)
        if not S.instant_equip then return end
        if child.Name == Players.LocalPlayer.Name then return end
        if not child:IsA("Model") then return end
        task.spawn(function()
            local deadline = tick() + 0.5
            while not Window.Unloaded and S.instant_equip and child.Parent == workspace.CurrentCamera and tick() < deadline do
                local hum = child:FindFirstChildOfClass("Humanoid")
                -- hum.Animator throws when the child does not exist yet; look it up safely.
                local animator = hum and hum:FindFirstChildOfClass("Animator")
                if animator then
                    for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                        if track.Animation and track.Animation.Name == "Equip" and track.Length > 0 then
                            pcall(function()
                                track:AdjustSpeed(15)
                                 track.TimePosition = math.max(0, track.Length - 0.01)
                            end)
                            return
                        end
                    end
                end
                task.wait(0.03)
            end
        end)
    end)
    AimR:Toggle({ Name="Auto Shoot Packet",    Flag="autoshoot_packet",   Callback=function(v) S.packetautoshoot=v end })
    AimR:Toggle({ Name="Packet Prediction",    Flag="packetpred_tog",     Callback=function(v) S.packetpred=v end })
    AimR:Toggle({ Name="Hitscan",              Flag="packetscan_tog",     Callback=function(v) S.packetscan=v end })
    AimR:Toggle({ Name="Hitscan Walls",        Flag="packetthruscan_tog", Callback=function(v) S.packetthruscan=v end })
    AimR:Slider({ Name="Shoot Speed Mult",     Flag="shootspeed_slider",  Min=1,Max=30,Increment=1, Default=10, Callback=function(v) S.shootspeed=v/10 end })

    -- FOV circle, Snapline & 2D Hitmarker drawings
    local CircleInline  = cheat.utility.new_drawing("Circle", {Transparency=1, Thickness=1.5, NumSides=64, ZIndex=2, Visible=false, Filled=false})
    local SnapLine      = cheat.utility.new_drawing("Line",   {Transparency=1, Thickness=1, ZIndex=2, Visible=false})
    local fov_glow      = {}
    for i=1,16 do fov_glow[i]=cheat.utility.new_drawing("Circle",{Thickness=1,NumSides=64,ZIndex=1,Visible=false,Filled=false}) end
    local hm_arms = {}
    for i=1,4 do hm_arms[i] = cheat.utility.new_drawing("Line", {Thickness=1.5, ZIndex=5, Visible=false}) end
    local _fov_glow_was_visible = false
    local _fov_hue = 0
    local hm_dirs = { Vector2.new(-1,-1), Vector2.new(1,-1), Vector2.new(-1,1), Vector2.new(1,1) }
    cheat.utility.draw_fov = function(dt)
        local flags = Library.Flags
        local active = flags.sa_fov_show
        if type(active) ~= "boolean" then active = silent_aim.fov_show == true end
        active = active and cheat._input_focused ~= false
        CircleInline.Visible = active
        if not active then
            if _fov_glow_was_visible then
                for i = 1, 16 do fov_glow[i].Visible = false end
                _fov_glow_was_visible = false
            end
            return
        end
        local pos = cheat.utility.mouse_viewport()
        local radius = cheat.utility.finite_number(flags.sa_fov_size or silent_aim.fov_size, 100, 10, 1000)
        local color_flag = flags.sa_fov_color
        local color = type(color_flag) == "table" and color_flag.Color or silent_aim.fov_color
        if typeof(color) ~= "Color3" then color = Color3.new(1, 1, 1) end
        local alpha_value = type(color_flag) == "table" and color_flag.Alpha or silent_aim.fov_alpha
        local alpha = cheat.utility.finite_number(alpha_value, 1, 0, 1)
        if flags.sa_fov_rainbow then
            _fov_hue = (_fov_hue + (dt or 0) * 0.35) % 1
            color = Color3.fromHSV(_fov_hue, 0.85, 1)
        end
        CircleInline.Position, CircleInline.Radius = pos, radius
        CircleInline.Color, CircleInline.Transparency = color, alpha
        local outline = flags.sa_fov_outline
        if type(outline) ~= "boolean" then outline = silent_aim.fov_outline == true end
        if outline and alpha > 0 then
            local intensity = cheat.utility.finite_number(silent_aim.fov_glow_intensity, 1, 0.2, 10)
            for i = 1, 8 do
                local outer, inner = fov_glow[i], fov_glow[i + 8]
                outer.Position, inner.Position = pos, pos
                outer.Radius, inner.Radius = radius + i * intensity * 0.5, math.max(0.1, radius - i * intensity * 0.5)
                outer.Color, inner.Color = color, color
                outer.Thickness, inner.Thickness = 1 + intensity * 0.45, 1 + intensity * 0.45
                outer.Transparency = math.clamp((0.24 - i * 0.026) * alpha, 0, 1)
                inner.Transparency = math.clamp((0.20 - i * 0.022) * alpha, 0, 1)
                outer.Visible, inner.Visible = true, true
            end
            _fov_glow_was_visible = true
        elseif _fov_glow_was_visible then
            for i = 1, 16 do fov_glow[i].Visible = false end
            _fov_glow_was_visible = false
        end
    end
    cheat.utility.new_renderstepped(LPH_NO_VIRTUALIZE(function(dt)
        cheat.utility.draw_fov(dt)
        local pos = cheat.utility.mouse_viewport()
        if silent_aim.target_line and silent_aim.target_part and silent_aim.target_part.Parent then
            local sp, onScr = Camera:WorldToViewportPoint(silent_aim.target_part.Position)
            if onScr and sp.Z > 0 then
                local origPt = (Library.Flags.sa_snapline_orig == "Center") and (Camera.ViewportSize * 0.5) or pos
                local sc = Library.Flags.sa_snapline_col
                SnapLine.From = origPt
                SnapLine.To = Vector2.new(sp.X, sp.Y)
                SnapLine.Color = (sc and sc.Color) or Color3.new(1, 1, 1)
                SnapLine.Visible = true
            else
                SnapLine.Visible = false
            end
        else
            SnapLine.Visible = false
        end
        if Library.Flags.fx_hitmarker and #cheat.utility._hitmarker_events > 0 then
            local latest = cheat.utility._hitmarker_events[#cheat.utility._hitmarker_events]
            local life = Library.Flags.fx_hitmarker_life or 0.8
            local age = tick() - latest.created
            if age <= life then
                local alpha = 1 - (age / life)
                local sz = Library.Flags.fx_hitmarker_size or 10
                local gap = 4
                local center = Camera.ViewportSize * 0.5
                if Library.Flags.fx_hitmarker_pos == "Target" and latest.pos then
                    local sp, onScr = Camera:WorldToViewportPoint(latest.pos)
                    if onScr and sp.Z > 0 then center = Vector2.new(sp.X, sp.Y) end
                end
                local hc = Library.Flags.fx_hitmarker_col
                local hcol = (hc and hc.Color) or Color3.new(1, 1, 1)
                for i = 1, 4 do
                    hm_arms[i].From = center + hm_dirs[i] * gap
                    hm_arms[i].To = center + hm_dirs[i] * (gap + sz)
                    hm_arms[i].Color = hcol
                    hm_arms[i].Transparency = alpha
                    hm_arms[i].Visible = true
                end
            else
                table.clear(cheat.utility._hitmarker_events)
                for i = 1, 4 do hm_arms[i].Visible = false end
            end
        else
            for i = 1, 4 do hm_arms[i].Visible = false end
        end
    end))
    do
        local rems = ReplicatedStorage:FindFirstChild("Remotes")
        local projRep = rems and rems:FindFirstChild("ProjectileReplicate")
        if projRep and projRep:IsA("RemoteEvent") then
            Library:Connect(projRep.OnClientEvent, function(origin, direction)
                if silent_aim.tracer and coincide.enemy_tracers and typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
                    spawn_styled_beam(origin, origin + direction * 3500, silent_aim.tracer_color, silent_aim.tracer_color2, silent_aim.tracer_style, silent_aim.tracer_lifetime)
                end
            end)
        end

        local indGui = Instance.new("ScreenGui", Window.ScreenGui.Parent)
        indGui.Name = "AstraTargetIndicator"
        indGui.IgnoreGuiInset = true
        indGui.DisplayOrder = 4
        coincide.target_hud_gui = indGui

        local indHolder = Instance.new("Frame", indGui)
        indHolder.AnchorPoint = Vector2.new(0.5, 0.5)
        indHolder.Position = UDim2.new(0.5, 0, 0.5, 70)
        indHolder.Size = UDim2.fromOffset(180, 36)
        indHolder.BackgroundTransparency = 1
        indHolder.Visible = false

        local indBrand = Instance.new("TextLabel", indHolder)
        indBrand.BackgroundTransparency = 1
        indBrand.Position = UDim2.new(0, 0, 0, 2)
        indBrand.Size = UDim2.new(1, 0, 0, 14)
        indBrand.Font = Enum.Font.GothamBold
        indBrand.TextSize = 11
        indBrand.TextStrokeTransparency = 0
        indBrand.RichText = true

        local indStatus = Instance.new("TextLabel", indHolder)
        indStatus.BackgroundTransparency = 1
        indStatus.Position = UDim2.new(0, 0, 0, 17)
        indStatus.Size = UDim2.new(1, 0, 0, 14)
        indStatus.Font = Enum.Font.Gotham
        indStatus.TextSize = 11
        indStatus.TextStrokeTransparency = 0
        indStatus.RichText = true

        local function richCol(c)
            return string.format("rgb(%d,%d,%d)", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255))
        end

        cheat.utility.new_renderstepped(function()
            if not silent_aim.indicator or not silent_aim.target_part then
                indHolder.Visible = false
                return
            end
            indHolder.Visible = true
            local colFlag = Library.Flags.sa_target_ind_col
            local accent = (colFlag and colFlag.Color) or Window.Theme.Accent
            indBrand.Text = string.format('<font color="rgb(220,220,228)">Astra.</font><font color="%s">WTF</font>', richCol(accent))
            local stateLabel = if S.tpkill_enabled then "Magic Bullet"
                elseif silent_aim.ug_active then string.format("Undershoot (-%.1f)", math.abs(silent_aim.ug_offset and silent_aim.ug_offset.Y or silent_aim.ug_depth or 10))
                elseif silent_aim.manipulated then "Manipulated"
                elseif silent_aim.isvisible then "Target"
                else "Hidden"
            local stateCol = if S.tpkill_enabled then Color3.fromRGB(255, 70, 90)
                elseif silent_aim.ug_active then Color3.fromRGB(255, 50, 50)
                elseif silent_aim.manipulated then Color3.fromRGB(255, 165, 50)
                elseif silent_aim.isvisible then Color3.fromRGB(90, 235, 130)
                else Color3.fromRGB(160, 160, 175)
            local targetName = silent_aim.target_part.Parent and silent_aim.target_part.Parent.Name or ""
            indStatus.Text = string.format('<font color="%s">%s</font> <font color="rgb(140,140,150)">- %s (%s)</font>', richCol(stateCol), stateLabel, targetName, silent_aim.target_part.Name)
        end)
    end
end

do
    local TrigL = TrigBotCat:Section({ Name = "Triggerbot", Side = 1 })
    TrigL:Toggle({ Name="Enabled",              Flag="triggerbot_on",    Callback=function(v) silent_aim.triggerbot=v end }):Keybind({ Flag="triggerbot_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["triggerbot_on"] then Library.SetFlags["triggerbot_on"](v) end end })
    TrigL:Toggle({ Name="Shoot On Manipulated",  Flag="triggerbot_manip", Callback=function(v) silent_aim.triggerbot_manipulation=v end })
end

do
    local KAL = AimbotCat:Section({ Name = "Kill Aura", Side = 1 })
    KAL:Toggle({ Name="Kill Aura", Flag="ka_enabled", Callback=function(v) coincide.killaura = v end }):Keybind({ Flag="ka_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["ka_enabled"] then Library.SetFlags["ka_enabled"](v) end end })
    KAL:Slider({ Name="Distance",  Flag="ka_dist",    Min=1, Max=30, Increment=1, Default=8, Suffix="m", Callback=function(v) coincide.killaura_dist = v end })

    local RBL = RageBotCat:Section({ Name = "Ragebot", Side = 2 })
    RBL:Toggle({ Name="Enabled",  Flag="rb_enabled", Callback=function(v) coincide.ragebot = v end }):Keybind({ Flag="rb_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["rb_enabled"] then Library.SetFlags["rb_enabled"](v) end end })
    RBL:Toggle({ Name="Autowall", Flag="rb_autowall", Callback=function(v) coincide.autowall = v end })
end

end
