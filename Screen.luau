-- Tabs\Visuals\Screen.luau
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
local CrossCat, ScreenRemCat, CamEffectCat, HitLogCat = Pages.CrossCat, Pages.ScreenRemCat, Pages.CamEffectCat, Pages.HitLogCat

do
    local cursor = {
        Enabled=false, Speed=0.5, Radius=25, Color=Color3.fromRGB(180,50,255),
        Thickness=1.7, Outline=false, Resize=false, Dot=false, Gap=10, TheGap=false,
        Font=Drawing.Fonts.Monospace, rainbow=false, sussy=false,
        Text = {
            Logo=false, LogoColor=Color3.new(1,1,1),
            Name=false,  NameColor=Color3.new(1,1,1),
            LogoFadingOffset=0,
        }
    }
    local CrL = CrossCat:Section({ Name = "Crosshair", Side = 1 })
    CrL:Toggle({ Name="Enable",    Flag="ch_on",      Callback=function(v) cursor.Enabled=v end }):Colorpicker({ Flag="ch_col",     Default=Color3.new(1,1,1), Alpha=0, Callback=function(v) cursor.Color=v end })
    CrL:Toggle({ Name="Spin",      Flag="ch_spin",    Callback=function(v) cursor.sussy=v end })
    CrL:Toggle({ Name="Rainbow",   Flag="ch_rainbow", Callback=function(v) cursor.rainbow=v end })
    CrL:Toggle({ Name="Outline",   Flag="ch_outline", Callback=function(v) cursor.Outline=v end })
    CrL:Toggle({ Name="Center Dot",Flag="ch_dot",     Callback=function(v) cursor.Dot=v end })
    CrL:Toggle({ Name="Show Logo", Flag="ch_logo",    Callback=function(v) cursor.Text.Logo=v end })
    CrL:Slider({ Name="Speed",     Flag="ch_speed",   Min=1,Max=150,Increment=1, Default=30, Callback=function(v) cursor.Speed=v/100 end })
    CrL:Slider({ Name="Radius",    Flag="ch_radius",  Min=1,Max=100,Increment=1, Default=25, Callback=function(v) cursor.Radius=v end })
    CrL:Slider({ Name="Thickness", Flag="ch_thick",   Min=1,Max=100,Increment=1, Default=15, Callback=function(v) cursor.Thickness=v/10 end })
    CrL:Slider({ Name="Gap",       Flag="ch_gap",     Min=0,Max=50,Increment=1, Default=10, Callback=function(v) cursor.Gap=v end })

    local lines = {}
    local outline    = cheat.utility.new_drawing("Square",{Visible=false,Size=Vector2.new(4,4),Color=Color3.fromRGB(0,0,0),Filled=true,ZIndex=1,Transparency=1})
    local dot        = cheat.utility.new_drawing("Square",{Visible=false,Size=Vector2.new(2,2),Color=cursor.Color,Filled=true,ZIndex=2,Transparency=1})
    local logotext   = cheat.utility.new_drawing("Text",{Visible=false,Font=Drawing.Fonts.Plex,Size=13,Color=Color3.fromRGB(138,128,255),ZIndex=3,Transparency=1,Text="Astra.WTF",Center=true,Outline=true})
    local nametext   = cheat.utility.new_drawing("Text",{Visible=false,Font=Drawing.Fonts.Plex,Size=13,Color=Color3.new(1,1,1),ZIndex=3,Transparency=1,Text=Players.LocalPlayer.Name,Center=true,Outline=true})
    for i=1,4 do
        lines[i] = {
            cheat.utility.new_drawing("Line",{Visible=false,From=Vector2.new(0,0),To=Vector2.new(0,0),Color=cursor.Color,Thickness=cursor.Thickness,ZIndex=2,Transparency=1}),
            cheat.utility.new_drawing("Line",{Visible=false,From=Vector2.new(0,0),To=Vector2.new(0,0),Color=Color3.new(0,0,0),Thickness=cursor.Thickness+2.5,ZIndex=1,Transparency=1}),
        }
    end
    local _rb,_rot = 0,0
    local _transp,_reverse = 0,false
    cheat.utility.new_renderstepped(LPH_NO_VIRTUALIZE(function(delta)
        if not cursor.Enabled then
            for i=1,4 do lines[i][1].Visible=false; lines[i][2].Visible=false end
            dot.Visible=false; outline.Visible=false; logotext.Visible=false; nametext.Visible=false; return
        end
        local pos = cheat.utility.mouse_viewport()
        local col = cursor.Color
        if cursor.rainbow then _rb=(_rb+delta*0.3)%1; col=Color3.fromHSV(_rb,1,1) end
        local gap = cursor.TheGap and cursor.Radius/(cursor.Gap==0 and 1 or cursor.Gap) or cursor.Gap
        local r,th= cursor.Radius, cursor.Thickness
        if cursor.sussy then _rot=(_rot+delta*90)%360 end
        local rad = math.rad(_rot)
        -- Fading text logic
        local logoOffset = cursor.Text.LogoFadingOffset or 0
        if not _reverse then
            _transp = _transp + (cursor.Speed * 10) * delta
            if _transp >= 1.5 + logoOffset then _reverse = true end
        else
            _transp = _transp - (cursor.Speed * 10) * delta
            if _transp <= 0 - logoOffset then _reverse = false end
        end
        local logoPos = Vector2.new(pos.X, pos.Y + r + 5)
        logotext.Position = logoPos
        logotext.Transparency = math.clamp(_transp, 0, 1)
        logotext.Visible = cursor.Text.Logo
        logotext.Color = cursor.Text.LogoColor
        logotext.Font = cursor.Font
        nametext.Position = Vector2.new(pos.X, pos.Y - r - 15)
        nametext.Visible = cursor.Text.Name
        nametext.Color = cursor.Text.NameColor
        nametext.Font = cursor.Font
        local rg, rg8 = r+gap, r+gap+8
        local a1,b1, a2,b2, a3,b3, a4,b4
        if cursor.sussy then
            local cr,sr = math.cos(rad), math.sin(rad)
            a1=Vector2.new( cr*rg, sr*rg);  b1=Vector2.new( cr*rg8, sr*rg8)
            a2=Vector2.new(-cr*rg,-sr*rg);  b2=Vector2.new(-cr*rg8,-sr*rg8)
            a3=Vector2.new(-sr*rg, cr*rg);  b3=Vector2.new(-sr*rg8, cr*rg8)
            a4=Vector2.new( sr*rg,-cr*rg);  b4=Vector2.new( sr*rg8,-cr*rg8)
        else
            a1=Vector2.new(0,-rg);  b1=Vector2.new(0,-rg8)
            a2=Vector2.new(0, rg);  b2=Vector2.new(0, rg8)
            a3=Vector2.new(-rg,0);  b3=Vector2.new(-rg8,0)
            a4=Vector2.new( rg,0);  b4=Vector2.new( rg8,0)
        end
        lines[1][1].From=pos+a1; lines[1][1].To=pos+b1; lines[1][1].Color=col; lines[1][1].Thickness=th; lines[1][1].Visible=true
        lines[2][1].From=pos+a2; lines[2][1].To=pos+b2; lines[2][1].Color=col; lines[2][1].Thickness=th; lines[2][1].Visible=true
        lines[3][1].From=pos+a3; lines[3][1].To=pos+b3; lines[3][1].Color=col; lines[3][1].Thickness=th; lines[3][1].Visible=true
        lines[4][1].From=pos+a4; lines[4][1].To=pos+b4; lines[4][1].Color=col; lines[4][1].Thickness=th; lines[4][1].Visible=true
        local outline_on = cursor.Outline
        lines[1][2].From=pos+a1; lines[1][2].To=pos+b1; lines[1][2].Thickness=th+2; lines[1][2].Visible=outline_on
        lines[2][2].From=pos+a2; lines[2][2].To=pos+b2; lines[2][2].Thickness=th+2; lines[2][2].Visible=outline_on
        lines[3][2].From=pos+a3; lines[3][2].To=pos+b3; lines[3][2].Thickness=th+2; lines[3][2].Visible=outline_on
        lines[4][2].From=pos+a4; lines[4][2].To=pos+b4; lines[4][2].Thickness=th+2; lines[4][2].Visible=outline_on
        if cursor.Dot then
            dot.Color=col; dot.Position=pos-Vector2.new(1,1); dot.Visible=true
            outline.Position=pos-Vector2.new(2,2); outline.Visible=true
        else dot.Visible=false; outline.Visible=false end
    end))
end

do
    local RemL = ScreenRemCat:Section({ Name = "Screen Removals", Side = 1 })
    RemL:Toggle({ Name="Enable Removals", Flag="rem_enabled", Callback=function() end })
    RemL:Dropdown({ Name="Removals", Flag="rem_list", Multi=true, Options={"Visor","Flashbang","Parallax","WeaponInfo","ServerInfo","NightVision"}, Callback=function() end })

    local OL  = CamEffectCat:Section({ Name = "Camera/Effects", Side = 2 })
    local OHR = HitLogCat:Section({ Name = "Hit Logs",      Side = 1 })
    local zoom_size_ov=10; local fov_size_ov=70

    OL:Toggle({ Name="FOV Override",          Flag="ov_fov",       Callback=function(v) globals.fov_enabled=v end })
    OL:Slider({ Name="FOV Size",              Flag="ov_fovsize",   Min=10,Max=120,Increment=1,Default=70, Callback=function(v) fov_size_ov=v end })
    OL:Toggle({ Name="Zoom",                  Flag="ov_zoom",      Callback=function(v) globals.zoom_enabled=v end }):Keybind({ Flag="ov_zoomkey", Mode="Toggle", Callback=function(v) if Library.SetFlags["ov_zoom"] then Library.SetFlags["ov_zoom"](v) end end })
    OL:Slider({ Name="Zoom Size",             Flag="ov_zoomsize",  Min=1,Max=90,Increment=1,Default=10, Callback=function(v) zoom_size_ov=v end })
    OL:Toggle({ Name="No Screen Effects",     Flag="ov_noscreenfx",Callback=function() end })
    OL:Toggle({ Name="Remove Muzzle Flash",   Flag="ov_nomuzzle",  Callback=function() end })
    OL:Toggle({ Name="Hit/Kill Effect",       Flag="killeffect",        Callback=function() end })
    OL:Slider({ Name="Hit Effect Stars",      Flag="killeffect_amount", Min=50,Max=200,Increment=1,Default=100, Callback=function() end })
    OL:Toggle({ Name="Hit Effects",           Flag="fx_hiteffect",      Callback=function() end }):Colorpicker({ Flag="fx_hiteffect_col", Default=Color3.fromRGB(139,77,255), Callback=function() end })
    OL:Dropdown({ Name="Hit Effect Style",    Flag="fx_hiteffect_style",Default="Sparks", Options={"Sparks","Dots","Catalyst","Mist","Chiral"}, Callback=function() end })
    OL:Slider({ Name="Hit Effect Lifetime",   Flag="fx_hiteffect_life", Min=0.5,Max=5,Increment=0.5,Decimals=1,Default=1.5, Callback=function() end })
    OL:Toggle({ Name="Impact Points",         Flag="fx_impact",         Callback=function() end }):Colorpicker({ Flag="fx_impact_col", Default=Color3.fromRGB(139,77,255), Callback=function() end })
    OL:Slider({ Name="Impact Size",           Flag="fx_impact_size",    Min=1,Max=20,Increment=1,Default=4, Callback=function() end })
    OL:Slider({ Name="Impact Lifetime",       Flag="fx_impact_life",    Min=0.5,Max=5,Increment=0.5,Decimals=1,Default=1.5, Callback=function() end })
    OL:Toggle({ Name="Hit Chams",             Flag="fx_hitchams",       Callback=function() end }):Colorpicker({ Flag="fx_hitchams_col", Default=Color3.fromRGB(139,77,255), Callback=function() end })
    OL:Slider({ Name="Hit Chams Lifetime",    Flag="fx_hitchams_life",  Min=0.2,Max=5,Increment=0.2,Decimals=1,Default=1.2, Callback=function() end })
    OL:Toggle({ Name="Hitmarkers",            Flag="fx_hitmarker",      Callback=function() end }):Colorpicker({ Flag="fx_hitmarker_col", Default=Color3.new(1,1,1), Callback=function() end })
    OL:Dropdown({ Name="Hitmarker Pos",       Flag="fx_hitmarker_pos",  Default="Center", Options={"Center","Target"}, Callback=function() end })
    OL:Slider({ Name="Hitmarker Size",        Flag="fx_hitmarker_size", Min=4,Max=30,Increment=1,Default=10, Callback=function() end })
    OL:Slider({ Name="Hitmarker Lifetime",    Flag="fx_hitmarker_life", Min=0.2,Max=3,Increment=0.2,Decimals=1,Default=0.8, Callback=function() end })
    local _last_fov, _fov_camera
    cheat.utility.new_renderstepped(function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        if cam ~= _fov_camera then
            cheat.utility.restore_owned("camera-fov")
            _fov_camera = cam
        end
        local zoom = Library.Flags.ov_zoom
        local fov = Library.Flags.ov_fov
        local target_fov = zoom and zoom_size_ov or fov and fov_size_ov
        if target_fov then
            _last_fov = target_fov
            cheat.utility.set_owned("camera-fov", cam, "FieldOfView", target_fov)
        elseif _last_fov then
            _last_fov = nil
            cheat.utility.restore_owned("camera-fov")
        end
    end)
    Window:OnUnload(function()
        cheat.utility.restore_owned("camera-fov")
        cheat.utility.restore_owned("screen-removals")
        cheat.utility.restore_owned("muzzle-removal")
    end)
    local function remove_muzzle(v)
        if not Library.Flags.ov_nomuzzle or Window.Unloaded then return end
        if v:IsA("ParticleEmitter") or v:IsA("Light") or v:IsA("Beam") then
            local name = v.Name:lower()
            local parent_name = v.Parent and v.Parent.Name:lower() or ""
            if name:find("flash") or name:find("muzzle") or parent_name:find("muzzle") or parent_name:find("aimpart") then
                cheat.utility.set_owned("muzzle-removal", v, "Enabled", false)
                if v:IsA("ParticleEmitter") then
                    v:Clear()
                    cheat.utility.set_owned("muzzle-removal", v, "Transparency", NumberSequence.new(1))
                end
            end
        end
    end
    Library:Connect(Camera.DescendantAdded, remove_muzzle)
    local last_nomuzzle_scan = 0
    local _se_cache = nil
    local function _find_se()
        local pg = Players.LocalPlayer.PlayerGui
        local ni = pg and pg:FindFirstChild("NoInsetGui")
        local mf = ni and ni:FindFirstChild("MainFrame")
        return mf and mf:FindFirstChild("ScreenEffects")
    end
    Library:Connect(Players.LocalPlayer.PlayerGui.DescendantAdded, function(d)
        if d.Name == "ScreenEffects" then _se_cache = d end
    end)
    _se_cache = _find_se()
    local _screen_signature, _screen_instance, _muzzle_active
    cheat.utility.new_heartbeat(function()
        local muzzle_active = Library.Flags.ov_nomuzzle == true
        if not muzzle_active and _muzzle_active then cheat.utility.restore_owned("muzzle-removal") end
        _muzzle_active = muzzle_active
        if muzzle_active and tick() - last_nomuzzle_scan >= 0.1 then
            last_nomuzzle_scan = tick()
            local cam = workspace.CurrentCamera
            if cam then
                local scan_started = os.clock()
                for _, object in ipairs(cam:GetDescendants()) do
                    local ok, err = pcall(remove_muzzle, object)
                    if not ok then cheat.utility.report_error("Muzzle removal", err, object) end
                end
                local scan_elapsed = os.clock() - scan_started
                if scan_elapsed >= 0.05 then
                    cheat.utility.report_error("Slow callback", string.format("Muzzle removal scan blocked the frame for %.0f ms", scan_elapsed * 1000), "slow:muzzle")
                end
            end
        end
        if not _se_cache or not _se_cache.Parent then _se_cache = _find_se() end
        local removals = Library.Flags.rem_list or {}
        local function selected(name)
            return Library.Flags.rem_enabled == true and type(removals) == "table"
                and (removals[name] == true or table.find(removals, name) ~= nil)
        end
        local no_effects = Library.Flags.ov_noscreenfx == true
        local signature = tostring(no_effects)
        for _, name in ipairs({"Visor", "Flashbang", "Parallax", "WeaponInfo", "ServerInfo", "NightVision"}) do
            signature = signature .. ":" .. tostring(selected(name))
        end
        if signature ~= _screen_signature or _screen_instance ~= _se_cache then
            cheat.utility.restore_owned("screen-removals")
            _screen_signature, _screen_instance = signature, _se_cache
        end
        local function set(object, key, value)
            if not object then return end
            local ok, err = pcall(cheat.utility.set_owned, "screen-removals", object, key, value)
            if not ok then cheat.utility.report_error("Screen removal." .. key, err, object) end
        end
        if _se_cache then
            if no_effects then
                set(_se_cache, "Visible", false)
            else
                if selected("Flashbang") then set(_se_cache:FindFirstChild("Flashbang"), "Visible", false) end
                if selected("Parallax") then set(_se_cache:FindFirstChild("Parallax"), "Visible", false) end
                if selected("NightVision") then set(_se_cache:FindFirstChild("NightVisionTube"), "ImageTransparency", 1) end
                if selected("Visor") then
                    for _, name in ipairs({"Visor", "HelmetMask", "Mask"}) do
                        set(_se_cache:FindFirstChild(name), "Visible", false)
                    end
                end
            end
        end
        local pg = LocalPlayer.PlayerGui
        if pg and selected("ServerInfo") then
            local info = pg:FindFirstChild("ServerInfo")
            if info and info:IsA("ScreenGui") then set(info, "Enabled", false) end
        end
        if pg and selected("WeaponInfo") then
            local gui = pg:FindFirstChild("MainGui")
            local frame = gui and gui:FindFirstChild("MainFrame")
            local interaction = frame and frame:FindFirstChild("InteractionFrame")
            set(interaction and interaction:FindFirstChild("FireMode"), "Visible", false)
        end
    end)

    OHR:Toggle({ Name="Hit Logs",         Flag="hl_on",      Callback=function(v) cheat.hitlogs_enabled=v end }):Colorpicker({ Flag="hl_valcol",  Default=cheat.hitlogs_valid_color,   Callback=function(v) cheat.hitlogs_valid_color=v end })
    OHR:Label("Invalid Color"):Colorpicker({ Flag="hl_invcol", Default=cheat.hitlogs_invalid_color, Callback=function(v) cheat.hitlogs_invalid_color=v end })
    OHR:Dropdown({ Name="Font",           Flag="hl_font",    Options={"UI","System","Plex","Monospace"}, Callback=function(v) local fm={UI=0,System=1,Plex=2,Monospace=3}; cheat.hitlogs_font=(Drawing and Drawing.Fonts and Drawing.Fonts[v]) or fm[v] or 2 end })
    OHR:Slider({ Name="Text Size",        Flag="hl_size",    Min=10,Max=30,Increment=1, Default=14, Callback=function(v) cheat.hitlogs_size=v end })
    OHR:Slider({ Name="Y Position",       Flag="hl_y",       Min=0,Max=1500,Increment=1, Default=400, Callback=function(v) cheat.hitlogs_y=v end })
end


local _hl_last_size, _hl_last_font
cheat.utility.new_renderstepped(LPH_NO_VIRTUALIZE(function()
    if not cheat.hitlogs_enabled then
        for _, log in ipairs(cheat.hitlogs.active) do
            if log.drawing then cheat.utility.remove_drawing(log.drawing) end
            if log.bg then cheat.utility.remove_drawing(log.bg) end
            if log.line then cheat.utility.remove_drawing(log.line) end
        end
        cheat.hitlogs.active = {}
        cheat.hitlogs.pending = {}
        return
    end

    local current_time = os.clock()
    for i = #cheat.hitlogs.pending, 1, -1 do
        local pending = cheat.hitlogs.pending[i]
        local is_valid = false
        local is_resolved = false

        local current_hp = 0
        if pending.hum and pending.hum.Parent then
            current_hp = pending.hum.Parent:GetAttribute("Health") or pending.hum.Health
        else
            is_valid = true
            is_resolved = true
        end

        if not is_resolved and current_hp < pending.start_hp then
            is_valid = true
            is_resolved = true
        end

        if not is_resolved and current_time - pending.tick > 0.4 then
            is_valid = false
            is_resolved = true
        end

        if is_resolved then
            local str = string.format("%s hit %s on %dm", pending.name, pending.part, pending.dist)
            local log_color = is_valid and cheat.hitlogs_valid_color or cheat.hitlogs_invalid_color

            local bg = cheat.utility.new_drawing("Square", {
                Size = _Vector2new(0, 0), Position = _Vector2new(-300, cheat.hitlogs_y),
                Color = Color3.fromRGB(20, 20, 20), Filled = true, Transparency = 1,
                Visible = true, ZIndex = 98
            })
            local line = cheat.utility.new_drawing("Square", {
                Size = _Vector2new(3, 0), Position = _Vector2new(-300, cheat.hitlogs_y),
                Color = log_color, Filled = true, Transparency = 1,
                Visible = true, ZIndex = 99
            })
            local text = cheat.utility.new_drawing("Text", {
                Text = str, Size = cheat.hitlogs_size, Font = cheat.hitlogs_font,
                Center = false, Outline = true, Color = Color3.new(1, 1, 1),
                Position = _Vector2new(-300, cheat.hitlogs_y), Visible = true, ZIndex = 100
            })
            table.insert(cheat.hitlogs.active, 1, {
                drawing = text, bg = bg, line = line, str = str, spawn_tick = current_time,
                target_y = cheat.hitlogs_y, current_x = -300
            })
            table.remove(cheat.hitlogs.pending, i)
        end
    end

    local base_y = cheat.hitlogs_y
    for i = #cheat.hitlogs.active, 1, -1 do
        local log = cheat.hitlogs.active[i]
        local age = current_time - log.spawn_tick
        if age > 5 then
            if log.drawing then cheat.utility.remove_drawing(log.drawing) end
            if log.bg then cheat.utility.remove_drawing(log.bg) end
            if log.line then cheat.utility.remove_drawing(log.line) end
            table.remove(cheat.hitlogs.active, i)
        else
            if log.current_x < 20 then
                log.current_x = log.current_x + (20 - log.current_x) * 0.15
            end

            if log.drawing.Size ~= cheat.hitlogs_size then log.drawing.Size = cheat.hitlogs_size end
            if log.drawing.Font ~= cheat.hitlogs_font then log.drawing.Font = cheat.hitlogs_font end
            local text_bounds = log.drawing.TextBounds
            local box_height = text_bounds.Y + 8
            local box_width = text_bounds.X + 16

            log.target_y = base_y + ((i - 1) * (box_height + 4))
            local current_y = log.drawing.Position.Y
            local new_y = current_y + (log.target_y - current_y) * 0.2
            local alpha = 1
            if age > 4 then alpha = 1 - (age - 4) end

            log.drawing.Position = _Vector2new(log.current_x + 8, new_y + 4)
            log.drawing.Transparency = alpha


            log.bg.Position = _Vector2new(log.current_x, new_y)
            log.bg.Size = _Vector2new(box_width, box_height)
            log.bg.Transparency = alpha

            log.line.Position = _Vector2new(log.current_x, new_y)
            log.line.Size = _Vector2new(3, box_height)
            log.line.Transparency = alpha
        end
    end
end))

end
