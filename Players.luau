-- Tabs\Visuals\Players.luau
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
local PlrESPCat = Pages.PlrESPCat

do
    local es    = cheat.EspLibrary.settings.enemy
    local ESPL  = PlrESPCat:Section({ Name = "Player ESP", Side = 1 })
    local ESPR  = PlrESPCat:Section({ Name = "Options",    Side = 2 })

    ESPL:Dropdown({ Name="Font",            Flag="esp_font",         Options={"UI","System","Plex","Monospace"}, Callback=function(v) cheat.EspLibrary.main_settings.textFont=Drawing.Fonts[v]; cheat.EspLibrary.icaca() end })
    ESPL:Slider({ Name="Font Size",         Flag="esp_fontsize",     Min=1,Max=30,Increment=1,Default=14, Callback=function(v) cheat.EspLibrary.main_settings.textSize=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Force Render All",  Flag="ov_forcerender",Callback=function(v)
        if v then task.spawn(function()
            local last_req={}
            while Library.Flags.ov_forcerender do
                task.wait(0.5)
                pcall(function()
                    local rp  = ReplicatedStorage:FindFirstChild("Players")
                    local mc  = Players.LocalPlayer.Character
                    local mp  = mc and mc:FindFirstChild("HumanoidRootPart") and mc.HumanoidRootPart.Position
                    if rp and mp then
                        for _,p in pairs(Players:GetPlayers()) do
                            if p~=Players.LocalPlayer and (not p.Character or not p.Character:FindFirstChild("HumanoidRootPart")) then
                                local rpp = rp:FindFirstChild(p.Name)
                                local st  = rpp and rpp:FindFirstChild("Status")
                                local uac = st and st:FindFirstChild("UAC")
                                local pos = uac and uac:GetAttribute("LastVerifiedPos")
                                if pos and typeof(pos)=="Vector3" and (pos-mp).Magnitude<=12000 then
                                    local now = tick()
                                    if not last_req[p] or now-last_req[p]>1.5 then
                                        last_req[p]=now
                                        task.spawn(function() pcall(function() Players.LocalPlayer:RequestStreamAroundAsync(pos,0.5) end) end)
                                        task.wait(0.2)
                                    end
                                end
                            end
                        end
                    end
                end)
            end
        end) end
    end }):Keybind({ Flag="ov_forcerender_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["ov_forcerender"] then Library.SetFlags["ov_forcerender"](v) end end })
    ESPL:Toggle({ Name="Infinite Range",    Flag="esp_infinite",     Callback=function(v) cheat.EspLibrary.main_settings.infiniterange=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Enable ESP",        Flag="esp_on",           Callback=function(v) es.enabled=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Box ESP",              Flag="esp_box",          Callback=function(v) es.box=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_boxcol",         Default=Color3.new(1,1,1), Alpha=1,   Callback=function(v) local f=Library.Flags.esp_boxcol;         es.box_color[1]=v;             es.box_color[2]=(f and f.Alpha or 1);             cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Box Fill",             Flag="esp_boxfill",      Callback=function(v) es.box_fill=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_boxfillcol",     Default=Color3.new(1,1,1), Alpha=0.5, Callback=function(v) local f=Library.Flags.esp_boxfillcol;     es.box_fill_color[1]=v;        es.box_fill_color[2]=(f and f.Alpha or 0.5);       cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Name ESP",             Flag="esp_name",         Callback=function(v) es.realname=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_namecol",        Default=Color3.new(1,1,1), Alpha=1,   Callback=function(v) local f=Library.Flags.esp_namecol;        es.realname_color[1]=v;        es.realname_color[2]=(f and f.Alpha or 1);         cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Health Bar",           Flag="esp_health",       Callback=function(v) es.health=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Distance",             Flag="esp_dist",         Callback=function(v) es.dist=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_distcol",        Default=Color3.new(1,1,1), Alpha=1,   Callback=function(v) local f=Library.Flags.esp_distcol;        es.dist_color[1]=v;            es.dist_color[2]=(f and f.Alpha or 1);             cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Text Outline",         Flag="esp_dist_outline", Callback=function(v) es.dist_outline=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_dist_outcol",   Default=Color3.new(0,0,0), Alpha=1,   Callback=function(v) es.dist_outline_color=v;     cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Weapon ESP",           Flag="esp_weapon",       Callback=function(v) es.weapon=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_wpcol",         Default=Color3.new(1,1,1), Alpha=1,   Callback=function(v) local f=Library.Flags.esp_wpcol;         es.weapon_color[1]=v;          es.weapon_color[2]=(f and f.Alpha or 1);           cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Skeleton",             Flag="esp_skeleton",     Callback=function(v) es.skeleton=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_skelcol",       Default=Color3.new(1,1,1), Alpha=1,   Callback=function(v) local f=Library.Flags.esp_skelcol;       es.skeleton_color[1]=v;        es.skeleton_color[2]=(f and f.Alpha or 1);         cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Chams",                Flag="esp_chams",        Callback=function(v) es.chams=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_chamscol",    Default=Color3.fromRGB(130,110,255), Alpha=0.35, Callback=function(v) local f=Library.Flags.esp_chamscol;    es.chams_fill_color[1]=v;   es.chams_fill_color[2]=(f and f.Alpha or 0.35); cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Chams Outline",        Flag="esp_chams_outline", Callback=function(v) es.chams_outline=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_chamsoutcol", Default=Color3.fromRGB(255,255,255), Alpha=0, Callback=function(v) local f=Library.Flags.esp_chamsoutcol; es.chamsoutline_color[1]=v; es.chamsoutline_color[2]=(f and f.Alpha or 0); cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Chams Visible Only",   Flag="esp_chams_vis",    Callback=function(v) es.chams_visible_only=v; cheat.EspLibrary.icaca() end })
    ESPL:Dropdown({ Name="Chams Material",     Flag="esp_chams_mat",    Default="Glow", Options={"Glow","ForceField","Neon","Glass","Flat","Wireframe"}, Callback=function(v) es.chams_material=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Rainbow Chams",        Flag="esp_chams_rainbow", Callback=function(v) es.chams_rainbow=v end })
    ESPL:Toggle({ Name="Pulse Chams",          Flag="esp_chams_pulse",   Callback=function(v) es.chams_pulse=v end })
    ESPL:Toggle({ Name="Visible Split Chams",  Flag="esp_chams_split",   Callback=function(v) es.chams_visible_split=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="esp_chams_occ_col", Default=Color3.fromRGB(255,50,50), Alpha=0.5, Callback=function(v) local f=Library.Flags.esp_chams_occ_col; es.chams_occluded_color[1]=v; es.chams_occluded_color[2]=(f and f.Alpha or 0.5); cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Health Color Chams",   Flag="esp_chams_health",  Callback=function(v) es.chams_health_reactive=v; cheat.EspLibrary.icaca() end })
    ESPL:Toggle({ Name="Outline Pulse Chams",  Flag="esp_chams_outpulse",Callback=function(v) es.chams_outline_pulse=v end })
    ESPL:Toggle({ Name="Strobe Chams",         Flag="esp_chams_strobe",  Callback=function(v) es.chams_strobe=v end })
    ESPL:Toggle({ Name="Team Color Chams",     Flag="esp_chams_team",    Callback=function(v) es.chams_team_color=v; cheat.EspLibrary.icaca() end })
    ESPL:Slider({ Name="Chams Intensity (0=solid, 0.5=default, 1=fade)", Flag="esp_chams_intensity", Min=0, Max=1, Increment=0.01, Default=0.5, Callback=function(v) es.chams_intensity=v; cheat.EspLibrary.icaca() end })
    ESPL:Slider({ Name="Chams Saturation",     Flag="esp_chams_sat",      Min=0,Max=1,Increment=0.01,Default=1, Callback=function(v) es.chams_saturation=v end })

    ESPR:Label("Health Top"):Colorpicker({ Flag="esp_htop",    Default=Color3.new(0,1,0), Alpha=1, Callback=function(v) es.health_color_top=v;    cheat.EspLibrary.icaca() end })
    ESPR:Label("Health Bottom"):Colorpicker({ Flag="esp_hbottom", Default=Color3.new(1,0,0), Alpha=1, Callback=function(v) es.health_color_bottom=v; cheat.EspLibrary.icaca() end })
    ESPR:Slider({ Name="Health Bar Thickness", Flag="esp_hthick",    Min=1,Max=10,Increment=1, Default=2, Callback=function(v) es.health_thickness=v;   cheat.EspLibrary.icaca() end })
    ESPR:Slider({ Name="Health Glow Size",     Flag="esp_hglowsize", Min=1,Max=20,Increment=1, Default=5, Callback=function(v) es.health_glow_size=v;   cheat.EspLibrary.icaca() end })
    ESPR:Toggle({ Name="Performance Mode (FPS)", Flag="esp_perf_mode", Default=false, Callback=function(v)
        cheat.EspLibrary.main_settings.perf_mode = v
        cheat.EspLibrary.icaca()
    end })
    ESPR:Toggle({ Name="Limit Max Distance", Flag="esp_distlimit", Default=false, Callback=function(v)
        cheat.EspLibrary.main_settings.distancelimit = v
    end })
    ESPR:Slider({ Name="Max Distance", Flag="esp_maxdist", Min=50, Max=3000, Increment=50, Default=1000, Suffix="m", Callback=function(v)
        cheat.EspLibrary.main_settings.maxdistance = v
    end })
end

end
