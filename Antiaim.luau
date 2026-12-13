-- Tabs\Aimbot\Antiaim.luau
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
local AntiAimCat = Pages.AntiAimCat

do
    local AAL = AntiAimCat:Section({ Name = "Anti Aim", Side = 1 })
    local AAR = AntiAimCat:Section({ Name = "Options",  Side = 2 })

    AAL:Toggle({ Name="Enabled",  Flag="aa_enabled",  Callback=function(v)
        S.aa_enabled = v
        if not v then
            local c=Players.LocalPlayer.Character
            if c and c:FindFirstChildOfClass("Humanoid") then
                c.Humanoid.AutoRotate=true
            end
        end
    end })
    AAL:Dropdown({ Name="Mode",      Flag="aa_mode",      Options={"Reverse","Spin","Random","FlatRandom","None"}, Callback=function(v) S.aa_mode=v end })
    AAL:Slider({ Name="Yaw Offset",  Flag="aa_yaw",       Min=-360,Max=360,Increment=1, Default=0, Callback=function(v) S.aa_yaw_offset=v end })
    AAL:Dropdown({ Name="Pitch Mode",Flag="aa_pitch_mode",Options={"None","Down","Up","Nod","Random"}, Default="None", Callback=function(v) coincide.aa_pitch_mode=v end })
    AAL:Slider({ Name="Pitch Tilt",  Flag="aa_pitch",     Min=-250,Max=250,Increment=1, Default=0, Callback=function(v) S.aa_pitch_value=v end })
    AAL:Toggle({ Name="Visualize Pitch",Flag="aa_vispitch",Callback=function(v) coincide.aa_visualize_pitch=v end })
    AAL:Toggle({ Name="Resolve Pitch",  Flag="resolve_pitch_tog", Callback=function(v) coincide.resolve_pitch=v end })
    AAL:Toggle({ Name="Fake Lag",    Flag="fakelag_on",   Callback=function(v) S.fake_lag_enabled=v end }):Keybind({ Flag="fakelag_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["fakelag_on"] then Library.SetFlags["fakelag_on"](v) end end })
    AAL:Slider({ Name="Fake Lag Interval",Flag="fakelag_int",Min=1,Max=7,Increment=1, Default=4, Callback=function(v) S.fake_lag_interval=v/10 end })
    AAL:Toggle({ Name="Resolve Desync",   Flag="resolve_desync_tog", Callback=function(v) S.resolve_desync=v end }):Keybind({ Flag="resolve_desync_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["resolve_desync_tog"] then Library.SetFlags["resolve_desync_tog"](v) end end })

    AAR:Toggle({ Name="Visualize Server Pos",   Flag="vis_server_pos",   Callback=function(v) S.visualize_server_pos=v end }):Colorpicker({ Flag="vis_server_color", Default=Color3.fromRGB(255,50,50), Alpha=0, Callback=function(v) S.visualize_color=v end })
    AAR:Slider({ Name="Visualize Transparency", Flag="vis_server_trans", Min=0,Max=100,Increment=1, Default=0, Callback=function(v) S.visualize_transparency=v/100 end })
    AAR:Toggle({ Name="Custom Offset",          Flag="aa_cust_offset",   Callback=function(v) S.aa_custom_offset=v end })
    AAR:Slider({ Name="Offset Radius",          Flag="aa_cust_rad",      Min=1,Max=50,Increment=1, Default=5, Callback=function(v) S.aa_custom_offset_radius=v/10 end })
    AAR:Toggle({ Name="Floor Clip",             Flag="aa_floor_clip",    Callback=function(v) S.aa_floor_clip=v end })
    AAR:Slider({ Name="Floor Clip Depth",       Flag="aa_floor_depth",   Min=0,Max=50,Increment=1, Default=30, Callback=function(v) S.aa_floor_clip_depth=v/10; S._aa_floor_v3=Vector3.new(0,-S.aa_floor_clip_depth,0) end })
    AAR:Toggle({ Name="UG Resolver (Hold X)",   Flag="ug_resolver_tog",  Callback=function(v) S.ug_resolver_enabled=v; if not v then cheat.release_ug_resolver() end end })
    AAR:Slider({ Name="UG Resolver Depth",      Flag="ug_resolver_d",    Min=5,Max=100,Increment=1, Default=30, Callback=function(v) S.ug_resolver_depth=v end })
end

end
