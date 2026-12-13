-- Tabs\Visuals\World.luau
-- Next-gen World Visuals: PBR Shaders, Volumetric Presets, God Rays, DoF,
-- Dynamic Clouds, Multi-Layer Weather + Lightning, Beacon Extractions, Styled Vehicles & Loot ESP.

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
local CrpESPCat, WorldCat, WorldObjCat = Pages.CrpESPCat, Pages.WorldCat, Pages.WorldObjCat

-- ============================================================================
-- 1. CORPSE ESP + CORPSE CHAMS
-- ============================================================================
do
    local es  = cheat.EspLibrary.settings.corpse
    local CrpL= CrpESPCat:Section({ Name = "Corpse ESP", Side = 1 })
    local corpse_chams_on = false
    local corpse_chams_col = Color3.fromRGB(0, 255, 130)
    local corpse_highlights = {} -- [model] = Highlight

    local function clearCorpseChams()
        for obj, hl in pairs(corpse_highlights) do
            pcall(function() hl:Destroy() end)
            corpse_highlights[obj] = nil
        end
    end

    local function syncCorpseChams()
        if not corpse_chams_on then
            clearCorpseChams()
            return
        end
        local dropped = workspace:FindFirstChild("DroppedItems")
        if not dropped then return end
        for obj, hl in pairs(corpse_highlights) do
            if not obj or not obj.Parent then
                pcall(function() hl:Destroy() end)
                corpse_highlights[obj] = nil
            else
                hl.FillColor = corpse_chams_col
                hl.OutlineColor = corpse_chams_col
            end
        end
        for _, model in ipairs(dropped:GetChildren()) do
            if model:IsA("Model") and not corpse_highlights[model] and model:FindFirstChildOfClass("Humanoid") then
                local hl = Instance.new("Highlight")
                hl.Name = "AstraCorpseCham"
                hl.Adornee = model
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.FillColor = corpse_chams_col
                hl.OutlineColor = corpse_chams_col
                hl.FillTransparency = 0.55
                hl.OutlineTransparency = 0.1
                hl.Parent = cheat.EspLibrary.container or Window.ScreenGui.Parent
                corpse_highlights[model] = hl
            end
        end
    end

    local _lastCorpseScan = 0
    cheat.utility.new_heartbeat(function()
        if not corpse_chams_on then return end
        local now = tick()
        if now - _lastCorpseScan < 0.8 then return end
        _lastCorpseScan = now
        pcall(syncCorpseChams)
    end)

    Window:OnUnload(clearCorpseChams)

    CrpL:Toggle({ Name="Enable",          Flag="cesp_on",       Callback=function(v) es.enabled=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="cesp_col",      Default=Color3.fromRGB(0,255,130), Alpha=0, Callback=function(v) es.color=v; cheat.EspLibrary.icaca() end })
    CrpL:Toggle({ Name="Show Name",       Flag="cesp_name",     Default=true, Callback=function(v) es.name=v; cheat.EspLibrary.icaca() end })
    CrpL:Toggle({ Name="Show Distance",   Flag="cesp_dist",     Callback=function(v) es.distance=v; cheat.EspLibrary.icaca() end })
    CrpL:Toggle({ Name="Outline",         Flag="cesp_outline",  Callback=function(v) es.outline=v; cheat.EspLibrary.icaca() end }):Colorpicker({ Flag="cesp_outcol", Default=Color3.new(0,0,0), Alpha=0, Callback=function(v) es.outline_color=v; cheat.EspLibrary.icaca() end })
    CrpL:Toggle({ Name="Corpse Chams",    Flag="cesp_chams",    Callback=function(v) corpse_chams_on=v; if v then syncCorpseChams() else clearCorpseChams() end end }):Colorpicker({ Flag="cesp_chamscol", Default=Color3.fromRGB(0,255,130), Alpha=0, Callback=function(v) corpse_chams_col=v; if corpse_chams_on then syncCorpseChams() end end })
end

-- ============================================================================
-- 2. LIGHTING, PBR SHADERS, CLOUDS, WATER, ATMOSPHERE & VOLUMETRIC WEATHER
-- ============================================================================
do
    local WL = WorldCat:Section({ Name = "Lighting & Shaders", Side = 1 })
    local world_globals = { EnableTime=false, Time=12, noshadows=false, gradientenabled=false }
    local grad_col1, grad_col2 = Color3.fromRGB(165, 175, 215), Color3.fromRGB(125, 145, 200)
    local extreme_potato_mode = false
    local foliage_generation, potato_generation = 0, 0
    local decoration_original, decoration_owned = nil, false
    local tech_original, tech_owned = nil, false

    local function setWorldOwned(owner, object, key, value)
        local ok, err = pcall(cheat.utility.set_owned, owner, object, key, value)
        if not ok then cheat.utility.report_error(owner .. "." .. key, err) end
    end
    local function readDecoration()
        if type(gethiddenproperty) == "function" then return gethiddenproperty(workspace.Terrain, "Decoration") end
        return workspace.Terrain.Decoration
    end
    local function writeDecoration(value)
        if type(sethiddenproperty) == "function" then return sethiddenproperty(workspace.Terrain, "Decoration", value) end
        workspace.Terrain.Decoration = value
    end
    local function setTerrainDecoration(disabled)
        if disabled then
            if not decoration_owned then
                local ok, value = pcall(readDecoration)
                if not ok or type(value) ~= "boolean" then
                    cheat.utility.report_error("Terrain decoration", ok and "original state unavailable" or value)
                    return
                end
                decoration_original = value
            end
            local ok, err = pcall(writeDecoration, false)
            if ok then decoration_owned = true else cheat.utility.report_error("Terrain decoration", err) end
        elseif decoration_owned then
            local readable, current = pcall(readDecoration)
            if readable and current == false then
                local ok, err = pcall(writeDecoration, decoration_original)
                if not ok then cheat.utility.report_error("Terrain decoration restore", err); return end
            end
            decoration_owned, decoration_original = false, nil
        end
    end

    local function setLightingTech(modeName)
        if modeName == "Default" or not modeName then
            if tech_owned and tech_original and type(sethiddenproperty) == "function" then
                pcall(sethiddenproperty, Lighting, "Technology", tech_original)
            end
            tech_owned, tech_original = false, nil
            return
        end
        if type(gethiddenproperty) ~= "function" or type(sethiddenproperty) ~= "function" then return end
        local enumVal = Enum.Technology[modeName]
        if not enumVal then return end
        if not tech_owned then
            local ok, orig = pcall(gethiddenproperty, Lighting, "Technology")
            if ok and orig then tech_original = orig end
            tech_owned = true
        end
        pcall(sethiddenproperty, Lighting, "Technology", enumVal)
    end

    local function applyPotatoInstance(object)
        if Window.Unloaded or not extreme_potato_mode then return end
        local ancestor = object.Parent
        while ancestor and ancestor ~= workspace and ancestor ~= Lighting do
            if ancestor == Camera or (ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid")) then return end
            ancestor = ancestor.Parent
        end
        if object:IsA("BasePart") then
            setWorldOwned("world-potato", object, "Material", Enum.Material.SmoothPlastic)
            setWorldOwned("world-potato", object, "Reflectance", 0)
            setWorldOwned("world-potato", object, "CastShadow", false)
        elseif object:IsA("Decal") or object:IsA("Texture") then
            setWorldOwned("world-potato", object, "Transparency", 1)
        elseif object:IsA("PostEffect") then
            if object.Name:sub(1, 5) ~= "Astra" then
                setWorldOwned("world-potato", object, "Enabled", false)
            end
        elseif object:IsA("Atmosphere") then
            setWorldOwned("world-potato", object, "Density", 0)
            setWorldOwned("world-potato", object, "Haze", 0)
            setWorldOwned("world-potato", object, "Glare", 0)
        end
    end

    local SkyBoxes = {
        ["Default"] = {
            SkyboxLf = "rbxassetid://148943339", SkyboxBk = "rbxassetid://148943390",
            SkyboxDn = "rbxassetid://148943362", SkyboxFt = "rbxassetid://148943404",
            SkyboxRt = "rbxassetid://148943379", SkyboxUp = "rbxassetid://148943410"
        },
        ["Nebula"] = {
            SkyboxLf = "rbxassetid://159454286", SkyboxBk = "rbxassetid://159454299",
            SkyboxDn = "rbxassetid://159454296", SkyboxFt = "rbxassetid://159454293",
            SkyboxRt = "rbxassetid://159454300", SkyboxUp = "rbxassetid://159454288"
        },
        ["Blue Nebula"] = {
            SkyboxBk = "rbxassetid://79187608916257",  SkyboxDn = "rbxassetid://79187608916257",
            SkyboxFt = "rbxassetid://135345543970829", SkyboxLf = "rbxassetid://130684897818024",
            SkyboxRt = "rbxassetid://134117814265945", SkyboxUp = "rbxassetid://128019898265074"
        },
        ["Setting Hills"] = {
            SkyboxLf = "rbxassetid://264909758", SkyboxBk = "rbxassetid://264908339",
            SkyboxDn = "rbxassetid://264907909", SkyboxFt = "rbxassetid://264909420",
            SkyboxRt = "rbxassetid://264908886", SkyboxUp = "rbxassetid://264907379"
        },
        ["Blue Aurora"] = {
            SkyboxBk = "rbxassetid://12064107", SkyboxDn = "rbxassetid://12064152",
            SkyboxFt = "rbxassetid://12064121", SkyboxLf = "rbxassetid://12063984",
            SkyboxRt = "rbxassetid://12064115", SkyboxUp = "rbxassetid://12064131"
        },
        ["Red Aurora"] = {
            SkyboxBk = "rbxassetid://401664839", SkyboxDn = "rbxassetid://401664862",
            SkyboxFt = "rbxassetid://401664960", SkyboxLf = "rbxassetid://401664881",
            SkyboxRt = "rbxassetid://401664901", SkyboxUp = "rbxassetid://401664936"
        },
        ["Red Sky"] = {
            SkyboxBk = "rbxassetid://401664839", SkyboxDn = "rbxassetid://401664862",
            SkyboxFt = "rbxassetid://401664960", SkyboxLf = "rbxassetid://401664881",
            SkyboxRt = "rbxassetid://401664901", SkyboxUp = "rbxassetid://401664936"
        },
        ["Purple Dream"] = {
            SkyboxBk = "rbxassetid://6593929026", SkyboxDn = "rbxassetid://6593930140",
            SkyboxFt = "rbxassetid://6593931249", SkyboxLf = "rbxassetid://6593932587",
            SkyboxRt = "rbxassetid://6593933789", SkyboxUp = "rbxassetid://6593935319"
        },
        ["Pink Vision"] = {
            SkyboxBk = "rbxassetid://6593929026", SkyboxDn = "rbxassetid://6593930140",
            SkyboxFt = "rbxassetid://6593931249", SkyboxLf = "rbxassetid://6593932587",
            SkyboxRt = "rbxassetid://6593933789", SkyboxUp = "rbxassetid://6593935319"
        },
        ["Twilight"] = {
            SkyboxBk = "rbxassetid://570557514", SkyboxDn = "rbxassetid://570557775",
            SkyboxFt = "rbxassetid://570557559", SkyboxLf = "rbxassetid://570557620",
            SkyboxRt = "rbxassetid://570557672", SkyboxUp = "rbxassetid://570557727"
        },
        ["Distopia"] = {
            SkyboxBk = "rbxassetid://2240134413", SkyboxDn = "rbxassetid://2240136039",
            SkyboxFt = "rbxassetid://2240130790", SkyboxLf = "rbxassetid://2240133550",
            SkyboxRt = "rbxassetid://2240132643", SkyboxUp = "rbxassetid://2240135222"
        },
        ["Peaceful"] = {
            SkyboxBk = "rbxassetid://73252679982122",  SkyboxDn = "rbxassetid://101074061181553",
            SkyboxFt = "rbxassetid://112572775732134", SkyboxLf = "rbxassetid://126931573973019",
            SkyboxRt = "rbxassetid://135908172504233", SkyboxUp = "rbxassetid://124514468649717"
        },
        ["Night Stars"] = {
            SkyboxBk = "rbxassetid://159454299", SkyboxDn = "rbxassetid://159454296",
            SkyboxFt = "rbxassetid://159454293", SkyboxLf = "rbxassetid://159454286",
            SkyboxRt = "rbxassetid://159454300", SkyboxUp = "rbxassetid://159454288"
        },
        ["Solar Flare"] = {
            SkyboxBk = "rbxassetid://264908339", SkyboxDn = "rbxassetid://264907909",
            SkyboxFt = "rbxassetid://264909420", SkyboxLf = "rbxassetid://264909758",
            SkyboxRt = "rbxassetid://264908886", SkyboxUp = "rbxassetid://264907379"
        },
    }

    local _owned_sky = nil
    local _owned_clouds = nil
    local function applySkybox(name)
        if name == "None" then
            cheat.utility.restore_owned("world-sky")
            if _owned_sky then
                pcall(function() _owned_sky:Destroy() end)
                _owned_sky = nil
            end
            return
        end
        local assets = SkyBoxes[name]
        if not assets then return end
        local sky = Lighting:FindFirstChildOfClass("Sky")
        if not sky then
            sky = Instance.new("Sky")
            sky.Parent = Lighting
            _owned_sky = sky
        end
        for property, id in pairs(assets) do setWorldOwned("world-sky", sky, property, id) end
    end

    local _last_skybox = "None"
    local _fb_active = false
    local _cloud_active = false
    local _water_active = false
    local _ambient_hue = 0
    local time_cycle_val = 12

    WL:Toggle({ Name="Fullbright", Flag="w_fullbright", Callback=function(v)
        if not v and _fb_active then
            _fb_active = false
            cheat.utility.restore_owned("world-fullbright")
        end
    end })
    WL:Toggle({ Name="Time Changer",  Flag="w_timeon",    Callback=function(v)
        world_globals.EnableTime=v
        globals.EnableTime=v or (Library.Flags.w_timecycle == true)
        if not v and not Library.Flags.w_timecycle then cheat.utility.restore_owned("world-time") end
    end })
    WL:Slider({ Name="Time",          Flag="w_time",      Min=0,Max=240,Increment=1, Default=120, Callback=function(v) world_globals.Time=v/10; globals.Time=v/10; time_cycle_val=v/10 end })
    WL:Toggle({ Name="Cycle Time",    Flag="w_timecycle", Callback=function(v)
        globals.EnableTime = v or world_globals.EnableTime
        if not v and not world_globals.EnableTime then cheat.utility.restore_owned("world-time") end
    end })
    WL:Slider({ Name="Cycle Speed",   Flag="w_cyclespd",  Min=1, Max=50, Increment=1, Default=6, Callback=function() end })
    WL:Toggle({ Name="Ambient Color", Flag="w_ambient",   Callback=function(v)
        world_globals.gradientenabled=v
        globals.gradientenabled=v or (Library.Flags.w_amb_rainbow == true)
        if not v and not Library.Flags.w_amb_rainbow then cheat.utility.restore_owned("world-ambient") end
    end }):Colorpicker({ Flag="w_ambcol1", Default=Color3.fromRGB(165, 175, 215), Alpha=0, Callback=function(v) grad_col1=v end })
    WL:Label("Outdoor Ambient"):Colorpicker({ Flag="w_ambcol2", Default=Color3.fromRGB(125, 145, 200), Alpha=0, Callback=function(v) grad_col2=v end })
    WL:Toggle({ Name="Rainbow Ambient", Flag="w_amb_rainbow", Callback=function(v)
        globals.gradientenabled = v or world_globals.gradientenabled
        if not v and not world_globals.gradientenabled then cheat.utility.restore_owned("world-ambient") end
    end })
    WL:Dropdown({ Name="Lighting Engine", Flag="w_tech", Default="Default", Options={"Default","Future","ShadowMap","Voxel","Compatibility"}, Callback=setLightingTech })
    WL:Dropdown({ Name="Custom Skybox", Flag="w_skybox", Options={"None","Default","Red Sky","Purple Dream","Nebula","Blue Nebula","Setting Hills","Blue Aurora","Red Aurora","Pink Vision","Twilight","Distopia","Peaceful","Night Stars","Solar Flare"}, Callback=function() _last_skybox=nil end })
    WL:Divider()
    WL:Toggle({ Name="Volumetric Clouds", Flag="w_clouds_on", Callback=function(v)
        if not v then
            _cloud_active = false
            cheat.utility.restore_owned("world-cloud-fx")
            if _owned_clouds then pcall(function() _owned_clouds:Destroy() end); _owned_clouds = nil end
        end
    end }):Colorpicker({ Flag="w_clouds_col", Default=Color3.fromRGB(235, 240, 255), Callback=function() end })
    WL:Slider({ Name="Cloud Cover",   Flag="w_clouds_cover",   Min=0, Max=100, Increment=2, Default=68, Suffix="%", Callback=function() end })
    WL:Slider({ Name="Cloud Density", Flag="w_clouds_density", Min=0, Max=100, Increment=2, Default=72, Suffix="%", Callback=function() end })
    WL:Toggle({ Name="Crystal Water", Flag="w_water_fx", Callback=function(v)
        if not v and _water_active then
            _water_active = false
            cheat.utility.restore_owned("world-water")
        end
    end }):Colorpicker({ Flag="w_water_col", Default=Color3.fromRGB(45, 165, 215), Callback=function() end })
    WL:Slider({ Name="PBR Specular",  Flag="w_pbr_spec", Min=0, Max=100, Increment=5, Default=0, Suffix="%", Callback=function(v)
        if v <= 0 then cheat.utility.restore_owned("world-pbr") end
    end })
    WL:Divider()
    WL:Toggle({ Name="No Fog",        Flag="w_nofog",     Callback=function(v) if not v and not extreme_potato_mode then cheat.utility.restore_owned("world-fog") end end })
    WL:Toggle({ Name="No Grass",      Flag="w_nograss",   Callback=function(v) setTerrainDecoration(v or extreme_potato_mode) end })
    WL:Toggle({ Name="No Clouds",     Flag="w_noclouds",  Callback=function(v)
        local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
        if v or extreme_potato_mode then
            if clouds then setWorldOwned("world-clouds", clouds, "Enabled", false) end
        else cheat.utility.restore_owned("world-clouds") end
    end })
    WL:Toggle({ Name="No Shadows",    Flag="w_noshadow",  Callback=function(v) world_globals.noshadows=v; globals.noshadows=v or extreme_potato_mode; if not v and not extreme_potato_mode then cheat.utility.restore_owned("world-shadows") end end })
    WL:Toggle({ Name="No Leafs",      Flag="w_noleafs",   Callback=function(v)
        foliage_generation = foliage_generation + 1
        local generation = foliage_generation
        local function applyLeafs()
            if Window.Unloaded or not Library.Flags.w_noleafs or generation ~= foliage_generation then return end
            local zones = workspace:FindFirstChild("SpawnerZones")
            local foliage = zones and zones:FindFirstChild("Foliage")
            if foliage then
                for i, part in ipairs(foliage:GetDescendants()) do
                    if Window.Unloaded or not Library.Flags.w_noleafs or generation ~= foliage_generation then return end
                    if part:IsA("BasePart") and part:FindFirstChildOfClass("SurfaceAppearance") then
                        setWorldOwned("world-foliage", part, "Transparency", 1)
                    end
                    if i % 300 == 0 then task.wait() end
                end
            end
        end
        if not v then cheat.utility.restore_owned("world-foliage"); return end
        applyLeafs()
        task.spawn(function()
            while not Window.Unloaded and Library.Flags.w_noleafs and generation == foliage_generation do
                task.wait(10)
                if Window.Unloaded or not Library.Flags.w_noleafs or generation ~= foliage_generation then return end
                applyLeafs()
            end
        end)
    end })
    WL:Toggle({ Name="Extreme Potato Mode", Flag="ov_potato", Callback=function(v)
        extreme_potato_mode = v
        potato_generation = potato_generation + 1
        local generation = potato_generation
        globals.noshadows = v or world_globals.noshadows
        setTerrainDecoration(v or Library.Flags.w_nograss)
        if not v then
            cheat.utility.restore_owned("world-potato")
            if not Library.Flags.w_nofog then cheat.utility.restore_owned("world-fog") end
            if not world_globals.noshadows then cheat.utility.restore_owned("world-shadows") end
            if not Library.Flags.w_noclouds then cheat.utility.restore_owned("world-clouds") end
            return
        end
        setWorldOwned("world-potato", workspace.Terrain, "WaterWaveSize", 0)
        setWorldOwned("world-potato", workspace.Terrain, "WaterWaveSpeed", 0)
        setWorldOwned("world-potato", workspace.Terrain, "WaterReflectance", 0)
        setWorldOwned("world-potato", workspace.Terrain, "WaterTransparency", 0)
        for _, object in ipairs(Lighting:GetChildren()) do applyPotatoInstance(object) end
        task.spawn(function()
            for i, object in ipairs(workspace:GetDescendants()) do
                if Window.Unloaded or not extreme_potato_mode or generation ~= potato_generation then return end
                applyPotatoInstance(object)
                if i % 300 == 0 then task.wait() end
            end
        end)
    end })
    Library:Connect(workspace.DescendantAdded, applyPotatoInstance)
    Library:Connect(Lighting.ChildAdded, applyPotatoInstance)

    Window:OnUnload(function()
        extreme_potato_mode = false
        foliage_generation, potato_generation = foliage_generation + 1, potato_generation + 1
        setTerrainDecoration(false)
        setLightingTech("Default")
        applySkybox("None")
        if _owned_clouds then pcall(function() _owned_clouds:Destroy() end); _owned_clouds = nil end
        for _, owner in ipairs({
            "world-time", "world-ambient", "world-fullbright", "world-pbr",
            "world-fog", "world-shadows", "world-clouds", "world-cloud-fx",
            "world-water", "world-foliage", "world-potato"
        }) do
            pcall(cheat.utility.restore_owned, owner)
        end
    end)

    cheat.utility.new_heartbeat(function(dt)
        local sky = Library.Flags.w_skybox
        if sky and sky ~= _last_skybox then _last_skybox = sky; applySkybox(sky) end

        if Library.Flags.w_nofog or extreme_potato_mode then
            setWorldOwned("world-fog", Lighting, "FogEnd", 9e9)
        end

        globals.noshadows = world_globals.noshadows or extreme_potato_mode
        if globals.noshadows then
            setWorldOwned("world-shadows", Lighting, "GlobalShadows", false)
        end

        if Library.Flags.w_noclouds or extreme_potato_mode then
            local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
            if clouds then setWorldOwned("world-clouds", clouds, "Enabled", false) end
        elseif Library.Flags.w_clouds_on then
            local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
            if not clouds then
                clouds = Instance.new("Clouds")
                clouds.Parent = workspace.Terrain
                _owned_clouds = clouds
            end
            _cloud_active = true
            local cc = Library.Flags.w_clouds_col
            setWorldOwned("world-cloud-fx", clouds, "Enabled", true)
            setWorldOwned("world-cloud-fx", clouds, "Cover", (Library.Flags.w_clouds_cover or 68) / 100)
            setWorldOwned("world-cloud-fx", clouds, "Density", (Library.Flags.w_clouds_density or 72) / 100)
            if cc and cc.Color then setWorldOwned("world-cloud-fx", clouds, "Color", cc.Color) end
        end

        if Library.Flags.w_water_fx and not extreme_potato_mode then
            _water_active = true
            local wc = Library.Flags.w_water_col
            if wc and wc.Color then setWorldOwned("world-water", workspace.Terrain, "WaterColor", wc.Color) end
            setWorldOwned("world-water", workspace.Terrain, "WaterReflectance", 0.92)
            setWorldOwned("world-water", workspace.Terrain, "WaterTransparency", 0.35)
            setWorldOwned("world-water", workspace.Terrain, "WaterWaveSize", 0.18)
            setWorldOwned("world-water", workspace.Terrain, "WaterWaveSpeed", 14)
        end

        local specPct = Library.Flags.w_pbr_spec or 0
        if specPct > 0 then
            local s = specPct / 100
            setWorldOwned("world-pbr", Lighting, "EnvironmentSpecularScale", s)
            setWorldOwned("world-pbr", Lighting, "EnvironmentDiffuseScale", math.clamp(0.4 + s * 0.6, 0, 1))
        end

        if Library.Flags.w_fullbright then
            _fb_active = true
            setWorldOwned("world-fullbright", Lighting, "Brightness", 2.6)
            setWorldOwned("world-fullbright", Lighting, "ExposureCompensation", 0.45)
            if not world_globals.gradientenabled and not Library.Flags.w_amb_rainbow then
                setWorldOwned("world-fullbright", Lighting, "Ambient", Color3.fromRGB(190, 195, 210))
                setWorldOwned("world-fullbright", Lighting, "OutdoorAmbient", Color3.fromRGB(185, 190, 205))
            end
        end

        if Library.Flags.w_amb_rainbow then
            _ambient_hue = (_ambient_hue + (dt or 0.016) * 0.08) % 1
            local c1 = Color3.fromHSV(_ambient_hue, 0.72, 0.95)
            local c2 = Color3.fromHSV((_ambient_hue + 0.14) % 1, 0.68, 0.85)
            setWorldOwned("world-ambient", Lighting, "Ambient", c1)
            setWorldOwned("world-ambient", Lighting, "OutdoorAmbient", c2)
        elseif world_globals.gradientenabled then
            setWorldOwned("world-ambient", Lighting, "Ambient", grad_col1)
            setWorldOwned("world-ambient", Lighting, "OutdoorAmbient", grad_col2)
        end

        if Library.Flags.w_timecycle then
            local spd = (Library.Flags.w_cyclespd or 6) * 0.15
            time_cycle_val = (time_cycle_val + (dt or 0.016) * spd) % 24
            setWorldOwned("world-time", Lighting, "ClockTime", time_cycle_val)
        elseif world_globals.EnableTime then
            setWorldOwned("world-time", Lighting, "ClockTime", world_globals.Time)
        end
    end)

    -- ========================================================================
    -- 2B. ATMOSPHERE, VOLUMETRIC SHADERS & MULTI-LAYER WEATHER ENGINE
    -- ========================================================================
    local WAtmo = WorldObjCat:Section({ Name = "Atmosphere & Shaders", Side = 2 })
    local origFogColor = Lighting.FogColor
    local origShiftTop = Lighting.ColorShift_Top
    local origShiftBot = Lighting.ColorShift_Bottom
    local origAtmoState = nil
    local createdAtmo = false
    local vantaCC = nil
    local vantaBloom = nil
    local vantaSunRays = nil
    local vantaDOF = nil

    local weatherPart = nil
    local weatherEmitters = {} -- {near, far, ambient}
    local lightningFlash = 0
    local nextLightningAt = 0

    local AtmoPresets = {
        ["Blood Red"] = {
            Color = Color3.fromRGB(215, 38, 52), Decay = Color3.fromRGB(115, 12, 22),
            Density = 0.42, Haze = 3.2, Glare = 1.4,
            Tint = Color3.fromRGB(255, 188, 194), Sat = 0.48, Contrast = 0.14, Bloom = 0.85, Rays = 0.18,
            ShiftTop = Color3.fromRGB(230, 50, 62), ShiftBot = Color3.fromRGB(95, 10, 18),
            Sky = "Red Sky",
        },
        ["Purple Haze"] = {
            Color = Color3.fromRGB(168, 112, 255), Decay = Color3.fromRGB(118, 62, 198),
            Density = 0.40, Haze = 3.6, Glare = 1.0,
            Tint = Color3.fromRGB(238, 212, 255), Sat = 0.52, Contrast = 0.12, Bloom = 0.90, Rays = 0.15,
            ShiftTop = Color3.fromRGB(185, 115, 255), ShiftBot = Color3.fromRGB(70, 35, 125),
            Sky = "Purple Dream",
        },
        ["Crimson Sunset"] = {
            Color = Color3.fromRGB(255, 116, 88), Decay = Color3.fromRGB(132, 46, 94),
            Density = 0.36, Haze = 2.8, Glare = 1.8,
            Tint = Color3.fromRGB(255, 222, 206), Sat = 0.42, Contrast = 0.10, Bloom = 0.78, Rays = 0.30,
            ShiftTop = Color3.fromRGB(255, 130, 90), ShiftBot = Color3.fromRGB(95, 36, 72),
            Sky = "Setting Hills",
        },
        ["Cyber Neon"] = {
            Color = Color3.fromRGB(64, 152, 255), Decay = Color3.fromRGB(178, 52, 224),
            Density = 0.38, Haze = 2.6, Glare = 1.2,
            Tint = Color3.fromRGB(215, 232, 255), Sat = 0.62, Contrast = 0.16, Bloom = 1.05, Rays = 0.12,
            ShiftTop = Color3.fromRGB(70, 165, 255), ShiftBot = Color3.fromRGB(150, 42, 200),
            Sky = "Blue Nebula",
        },
        ["Arctic Frost"] = {
            Color = Color3.fromRGB(175, 222, 255), Decay = Color3.fromRGB(108, 160, 210),
            Density = 0.35, Haze = 2.4, Glare = 0.7,
            Tint = Color3.fromRGB(228, 244, 255), Sat = 0.20, Contrast = 0.10, Bloom = 0.60, Rays = 0.20,
            ShiftTop = Color3.fromRGB(190, 230, 255), ShiftBot = Color3.fromRGB(95, 140, 185),
            Sky = "Blue Aurora",
        },
        ["Toxic Emerald"] = {
            Color = Color3.fromRGB(68, 220, 132), Decay = Color3.fromRGB(18, 92, 56),
            Density = 0.42, Haze = 3.0, Glare = 0.9,
            Tint = Color3.fromRGB(212, 255, 226), Sat = 0.48, Contrast = 0.12, Bloom = 0.80, Rays = 0.14,
            ShiftTop = Color3.fromRGB(75, 230, 138), ShiftBot = Color3.fromRGB(16, 75, 44),
            Sky = "Nebula",
        },
        ["Golden Hour"] = {
            Color = Color3.fromRGB(255, 186, 102), Decay = Color3.fromRGB(176, 98, 42),
            Density = 0.34, Haze = 2.2, Glare = 2.2,
            Tint = Color3.fromRGB(255, 236, 206), Sat = 0.38, Contrast = 0.10, Bloom = 0.72, Rays = 0.38,
            ShiftTop = Color3.fromRGB(255, 198, 120), ShiftBot = Color3.fromRGB(120, 72, 34),
            Sky = "Solar Flare",
        },
        ["Midnight Abyss"] = {
            Color = Color3.fromRGB(36, 52, 98), Decay = Color3.fromRGB(12, 16, 36),
            Density = 0.48, Haze = 3.8, Glare = 0.3,
            Tint = Color3.fromRGB(188, 204, 248), Sat = 0.32, Contrast = 0.18, Bloom = 0.85, Rays = 0.05,
            ShiftTop = Color3.fromRGB(54, 78, 148), ShiftBot = Color3.fromRGB(14, 18, 42),
            Sky = "Night Stars",
        },
        ["Vaporwave"] = {
            Color = Color3.fromRGB(255, 110, 208), Decay = Color3.fromRGB(68, 190, 255),
            Density = 0.37, Haze = 2.9, Glare = 1.4,
            Tint = Color3.fromRGB(250, 214, 255), Sat = 0.65, Contrast = 0.14, Bloom = 1.10, Rays = 0.22,
            ShiftTop = Color3.fromRGB(255, 118, 212), ShiftBot = Color3.fromRGB(58, 175, 255),
            Sky = "Pink Vision",
        },
        ["Solar Storm"] = {
            Color = Color3.fromRGB(255, 88, 36), Decay = Color3.fromRGB(142, 28, 12),
            Density = 0.44, Haze = 3.4, Glare = 2.5,
            Tint = Color3.fromRGB(255, 210, 175), Sat = 0.55, Contrast = 0.16, Bloom = 1.00, Rays = 0.34,
            ShiftTop = Color3.fromRGB(255, 110, 48), ShiftBot = Color3.fromRGB(95, 22, 10),
            Sky = "Red Aurora",
        },
    }

    local function ensureAtmo(): Atmosphere
        local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
        if not atmo then
            atmo = Instance.new("Atmosphere")
            atmo.Parent = Lighting
            createdAtmo = true
        elseif not origAtmoState then
            origAtmoState = {
                Color = atmo.Color, Decay = atmo.Decay,
                Density = atmo.Density, Haze = atmo.Haze,
                Glare = atmo.Glare, Offset = atmo.Offset,
            }
        end
        return atmo
    end

    local function ensurePostFX()
        if not vantaCC or not vantaCC.Parent then
            vantaCC = Instance.new("ColorCorrectionEffect")
            vantaCC.Name = "AstraAtmoCC"
            vantaCC.Parent = Lighting
        end
        if not vantaBloom or not vantaBloom.Parent then
            vantaBloom = Instance.new("BloomEffect")
            vantaBloom.Name = "AstraAtmoBloom"
            vantaBloom.Threshold = 0.85
            vantaBloom.Size = 28
            vantaBloom.Parent = Lighting
        end
        if not vantaSunRays or not vantaSunRays.Parent then
            vantaSunRays = Instance.new("SunRaysEffect")
            vantaSunRays.Name = "AstraAtmoSunRays"
            vantaSunRays.Spread = 0.72
            vantaSunRays.Parent = Lighting
        end
    end

    local function syncDOF()
        local dofOn = Library.Flags.w_dof_on == true
        if dofOn then
            if not vantaDOF or not vantaDOF.Parent then
                vantaDOF = Instance.new("DepthOfFieldEffect")
                vantaDOF.Name = "AstraAtmoDOF"
                vantaDOF.Parent = Lighting
            end
            vantaDOF.Enabled = true
            vantaDOF.FocusDistance = 65
            vantaDOF.InFocusRadius = 90
            vantaDOF.NearIntensity = 0
            vantaDOF.FarIntensity = (Library.Flags.w_dof_amt or 25) / 100
        elseif vantaDOF then
            vantaDOF:Destroy()
            vantaDOF = nil
        end
    end

    local function resetAtmosphere()
        local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmo then
            if createdAtmo then
                atmo:Destroy()
                createdAtmo = false
            elseif origAtmoState then
                pcall(function()
                    atmo.Color = origAtmoState.Color
                    atmo.Decay = origAtmoState.Decay
                    atmo.Density = origAtmoState.Density
                    atmo.Haze = origAtmoState.Haze
                    atmo.Glare = origAtmoState.Glare
                    atmo.Offset = origAtmoState.Offset
                end)
            end
        end
        Lighting.FogColor = origFogColor
        Lighting.ColorShift_Top = origShiftTop
        Lighting.ColorShift_Bottom = origShiftBot
        if vantaCC then vantaCC:Destroy(); vantaCC = nil end
        if vantaBloom then vantaBloom:Destroy(); vantaBloom = nil end
        if vantaSunRays then vantaSunRays:Destroy(); vantaSunRays = nil end
        if vantaDOF then vantaDOF:Destroy(); vantaDOF = nil end
    end

    local function syncAtmosphere()
        local presetName = Library.Flags.w_atmo_preset or "None"
        local customAtmo = Library.Flags.w_atmo_on == true
        local customFX   = Library.Flags.w_postfx_on == true
        syncDOF()

        if presetName == "None" and not customAtmo and not customFX then
            resetAtmosphere()
            syncDOF()
            return
        end

        local preset = AtmoPresets[presetName]
        if preset or customAtmo then
            local atmo = ensureAtmo()
            local colCf   = Library.Flags.w_atmo_col
            local decayCf = Library.Flags.w_atmo_decay
            local col   = (customAtmo and colCf and colCf.Color) or (preset and preset.Color) or Color3.fromRGB(168, 112, 255)
            local decay = (customAtmo and decayCf and decayCf.Color) or (preset and preset.Decay) or Color3.fromRGB(118, 62, 198)
            local dens  = if customAtmo then (Library.Flags.w_atmo_density or 0.38) elseif preset then preset.Density else 0.38
            local haze  = if customAtmo then (Library.Flags.w_atmo_haze or 2.4) elseif preset then preset.Haze else 2.4
            local glare = if customAtmo then (Library.Flags.w_atmo_glare or 0.8) elseif preset then preset.Glare else 0.8

            atmo.Color = col
            atmo.Decay = decay
            atmo.Density = dens
            atmo.Haze = haze
            atmo.Glare = glare
            Lighting.FogColor = col
            Lighting.ColorShift_Top = preset and preset.ShiftTop or col
            Lighting.ColorShift_Bottom = preset and preset.ShiftBot or decay
        end

        if preset or customFX then
            ensurePostFX()
            local tintCf = Library.Flags.w_postfx_tint
            local tint     = (customFX and tintCf and tintCf.Color) or (preset and preset.Tint) or Color3.new(1, 1, 1)
            local sat      = if customFX then (Library.Flags.w_postfx_sat or 0.45) elseif preset then preset.Sat else 0.45
            local contrast = if customFX then (Library.Flags.w_postfx_contrast or 0.12) elseif preset then preset.Contrast else 0.12
            local bloom    = if customFX then (Library.Flags.w_postfx_bloom or 0.70) elseif preset then preset.Bloom else 0.70
            local rays     = if customFX then (Library.Flags.w_postfx_rays or 0.18) elseif preset then preset.Rays else 0.18

            vantaCC.Enabled = true
            vantaCC.TintColor = tint
            vantaCC.Saturation = sat
            vantaCC.Contrast = contrast
            vantaBloom.Enabled = bloom > 0
            vantaBloom.Intensity = bloom
            vantaSunRays.Enabled = rays > 0
            vantaSunRays.Intensity = rays
        else
            if vantaCC then vantaCC.Enabled = false end
            if vantaBloom then vantaBloom.Enabled = false end
            if vantaSunRays then vantaSunRays.Enabled = false end
        end
    end

    local function destroyWeather()
        if weatherPart then
            pcall(function() weatherPart:Destroy() end)
            weatherPart = nil
        end
        table.clear(weatherEmitters)
        lightningFlash = 0
    end

    local function makeWeatherEmitter(name)
        local em = Instance.new("ParticleEmitter")
        em.Name = name
        em.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        em.LockedToPart = false
        em.Parent = weatherPart
        return em
    end

    local function configureEmitter(em, opts)
        em.Enabled = true
        em.EmissionDirection = opts.dir
        em.Orientation = opts.orient
        em.Color = opts.colorSeq
        em.Squash = opts.squash
        em.Size = opts.size
        em.Transparency = opts.trans
        em.Speed = opts.speed
        em.Lifetime = opts.life
        em.Acceleration = opts.accel
        em.Drag = opts.drag
        em.LightEmission = opts.glow
        em.RotSpeed = opts.rot
        em.Rate = opts.rate
    end

    local function syncWeather()
        local mode = Library.Flags.w_weather or "None"
        if mode == "None" then
            destroyWeather()
            return
        end

        if not weatherPart or not weatherPart.Parent then
            weatherPart = Instance.new("Part")
            weatherPart.Name = "AstraWeatherVolume"
            weatherPart.Anchored = true
            weatherPart.CanCollide = false
            weatherPart.CanQuery = false
            weatherPart.CanTouch = false
            weatherPart.CastShadow = false
            weatherPart.Transparency = 1
            weatherPart.Size = Vector3.new(125, 2, 125)
            weatherPart.Parent = workspace.Terrain

            weatherEmitters.near = makeWeatherEmitter("WeatherNear")
            weatherEmitters.far  = makeWeatherEmitter("WeatherFar")
        end

        local intensity = math.clamp((Library.Flags.w_weather_intensity or 75) / 100, 0.1, 1.5)
        local wind = Library.Flags.w_weather_wind or 6
        local colCf = Library.Flags.w_weather_col
        local finalCol = (colCf and colCf.Color) or Color3.fromRGB(210, 225, 255)
        local altCol = finalCol:Lerp(Color3.new(1, 1, 1), 0.35)
        local seq = ColorSequence.new({ ColorSequenceKeypoint.new(0, altCol), ColorSequenceKeypoint.new(1, finalCol) })

        local nearEm, farEm = weatherEmitters.near, weatherEmitters.far

        if mode == "Embers" or mode == "Ashfall" or mode == "Fireflies" then
            local rising = (mode ~= "Ashfall")
            local dir = rising and Enum.NormalId.Top or Enum.NormalId.Bottom
            local ay = (mode == "Fireflies") and 1.8 or (rising and 9 or -5)
            configureEmitter(nearEm, {
                dir = dir, orient = Enum.ParticleOrientation.FacingCamera, colorSeq = seq,
                squash = NumberSequence.new(0),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(0.45, 0.42), NumberSequenceKeypoint.new(1, 0) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.75, 0.25), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(3, 10), life = NumberRange.new(2.8, 4.8),
                accel = Vector3.new(wind * 0.65, ay, wind * 0.3), drag = 1.4,
                glow = (mode == "Ashfall") and 0.15 or 1.0, rot = NumberRange.new(-55, 55),
                rate = math.floor(75 * intensity),
            })
            configureEmitter(farEm, {
                dir = dir, orient = Enum.ParticleOrientation.FacingCamera, colorSeq = seq,
                squash = NumberSequence.new(0),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.30), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(2, 7), life = NumberRange.new(3.5, 5.5),
                accel = Vector3.new(wind * 0.9, ay * 0.8, wind * 0.4), drag = 1.6,
                glow = (mode == "Ashfall") and 0.1 or 0.85, rot = NumberRange.new(-35, 35),
                rate = math.floor(45 * intensity),
            })
        elseif mode == "Snow" or mode == "Blizzard" or mode == "Sakura" then
            local heavy = (mode == "Blizzard")
            configureEmitter(nearEm, {
                dir = Enum.NormalId.Bottom, orient = Enum.ParticleOrientation.FacingCamera, colorSeq = seq,
                squash = NumberSequence.new(mode == "Sakura" and 0.25 or 0),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, heavy and 0.42 or 0.34), NumberSequenceKeypoint.new(1, 0.18) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.85, 0.25), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(heavy and 24 or 10, heavy and 38 or 18), life = NumberRange.new(2.6, 4.4),
                accel = Vector3.new(wind * (heavy and 2.3 or 0.95), -5.5, wind * 0.45), drag = 0.75,
                glow = mode == "Sakura" and 0.55 or 0.45, rot = NumberRange.new(-110, 110),
                rate = math.floor((heavy and 220 or 110) * intensity),
            })
            configureEmitter(farEm, {
                dir = Enum.NormalId.Bottom, orient = Enum.ParticleOrientation.FacingCamera, colorSeq = seq,
                squash = NumberSequence.new(0),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, heavy and 0.58 or 0.48), NumberSequenceKeypoint.new(1, 0.24) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(heavy and 18 or 8, heavy and 30 or 15), life = NumberRange.new(3.2, 5.2),
                accel = Vector3.new(wind * (heavy and 2.6 or 1.2), -4.5, wind * 0.55), drag = 0.9,
                glow = 0.35, rot = NumberRange.new(-60, 60),
                rate = math.floor((heavy and 140 or 75) * intensity),
            })
        else
            -- Rain / Heavy Rain / Thunderstorm / Blood Rain / Purple Rain
            local heavy = (mode == "Heavy Rain" or mode == "Thunderstorm")
            configureEmitter(nearEm, {
                dir = Enum.NormalId.Bottom, orient = Enum.ParticleOrientation.VelocityParallel, colorSeq = seq,
                squash = NumberSequence.new(2.8),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, heavy and 0.20 or 0.15), NumberSequenceKeypoint.new(1, 0.10) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.10), NumberSequenceKeypoint.new(0.85, 0.22), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(heavy and 105 or 76, heavy and 138 or 98), life = NumberRange.new(0.48, 0.85),
                accel = Vector3.new(wind * 1.4, -38, wind * 0.5), drag = 0,
                glow = 0.78, rot = NumberRange.new(0, 0),
                rate = math.floor((heavy and 260 or 145) * intensity),
            })
            configureEmitter(farEm, {
                dir = Enum.NormalId.Bottom, orient = Enum.ParticleOrientation.VelocityParallel, colorSeq = seq,
                squash = NumberSequence.new(3.2),
                size = NumberSequence.new({ NumberSequenceKeypoint.new(0, heavy and 0.28 or 0.22), NumberSequenceKeypoint.new(1, 0.14) }),
                trans = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 1) }),
                speed = NumberRange.new(heavy and 92 or 66, heavy and 120 or 88), life = NumberRange.new(0.65, 1.05),
                accel = Vector3.new(wind * 1.7, -34, wind * 0.6), drag = 0,
                glow = 0.55, rot = NumberRange.new(0, 0),
                rate = math.floor((heavy and 160 or 90) * intensity),
            })
        end
    end

    WAtmo:Dropdown({ Name="Atmosphere Preset", Flag="w_atmo_preset", Default="None", Options={
        "None","Blood Red","Purple Haze","Crimson Sunset","Cyber Neon","Arctic Frost",
        "Toxic Emerald","Golden Hour","Midnight Abyss","Vaporwave","Solar Storm"
    }, Callback=function(v)
        local p = AtmoPresets[v]
        if p and Library.SetFlags["w_skybox"] then
            Library.SetFlags["w_skybox"](p.Sky)
        elseif v == "None" and Library.SetFlags["w_skybox"] then
            Library.SetFlags["w_skybox"]("None")
        end
        syncAtmosphere()
    end })
    WAtmo:Toggle({ Name="Custom Atmosphere", Flag="w_atmo_on", Callback=syncAtmosphere }):Colorpicker({ Flag="w_atmo_col", Default=Color3.fromRGB(168,112,255), Callback=syncAtmosphere })
    WAtmo:Label("Sky / Decay Color"):Colorpicker({ Flag="w_atmo_decay", Default=Color3.fromRGB(118,62,198), Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Atmosphere Density", Flag="w_atmo_density", Min=0, Max=1, Increment=0.02, Decimals=2, Default=0.40, Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Atmosphere Haze",    Flag="w_atmo_haze",    Min=0, Max=10, Increment=0.2, Decimals=1, Default=3.0, Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Sun Glare",          Flag="w_atmo_glare",   Min=0, Max=5, Increment=0.1, Decimals=1, Default=0.8, Callback=syncAtmosphere })
    WAtmo:Toggle({ Name="Colorful Shaders",   Flag="w_postfx_on",    Callback=syncAtmosphere }):Colorpicker({ Flag="w_postfx_tint", Default=Color3.fromRGB(240,220,255), Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Color Saturation",   Flag="w_postfx_sat",   Min=-1, Max=2, Increment=0.05, Decimals=2, Default=0.45, Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Contrast",           Flag="w_postfx_contrast", Min=-0.5, Max=1, Increment=0.02, Decimals=2, Default=0.12, Callback=syncAtmosphere })
    WAtmo:Slider({ Name="Bloom Glow",         Flag="w_postfx_bloom", Min=0, Max=3, Increment=0.05, Decimals=2, Default=0.75, Callback=syncAtmosphere })
    WAtmo:Slider({ Name="God Rays",           Flag="w_postfx_rays",  Min=0, Max=1, Increment=0.02, Decimals=2, Default=0.18, Callback=syncAtmosphere })
    WAtmo:Toggle({ Name="Depth Of Field",     Flag="w_dof_on",       Callback=syncAtmosphere })
    WAtmo:Slider({ Name="DoF Blur",           Flag="w_dof_amt",      Min=0, Max=100, Increment=5, Default=25, Suffix="%", Callback=syncAtmosphere })
    WAtmo:Divider()
    WAtmo:Dropdown({ Name="Weather", Flag="w_weather", Default="None", Options={
        "None","Rain","Heavy Rain","Thunderstorm","Snow","Blizzard","Blood Rain","Purple Rain","Embers","Ashfall","Sakura","Fireflies"
    }, Callback=function(v)
        local presetColors = {
            ["Blood Rain"]   = Color3.fromRGB(235, 45, 58),
            ["Purple Rain"]  = Color3.fromRGB(185, 115, 255),
            ["Embers"]       = Color3.fromRGB(255, 130, 50),
            ["Ashfall"]      = Color3.fromRGB(185, 185, 195),
            ["Sakura"]       = Color3.fromRGB(255, 170, 215),
            ["Fireflies"]    = Color3.fromRGB(190, 255, 110),
            ["Snow"]         = Color3.fromRGB(238, 245, 255),
            ["Blizzard"]     = Color3.fromRGB(238, 245, 255),
            ["Rain"]         = Color3.fromRGB(205, 222, 255),
            ["Heavy Rain"]   = Color3.fromRGB(205, 222, 255),
            ["Thunderstorm"] = Color3.fromRGB(185, 208, 255),
        }
        if presetColors[v] and Library.SetFlags["w_weather_col"] then
            Library.SetFlags["w_weather_col"](presetColors[v], 1)
        end
        nextLightningAt = tick() + math.random(4, 10)
        syncWeather()
    end })
    WAtmo:Label("Weather Color"):Colorpicker({ Flag="w_weather_col", Default=Color3.fromRGB(210,225,255), Callback=syncWeather })
    WAtmo:Slider({ Name="Weather Intensity",  Flag="w_weather_intensity", Min=10, Max=150, Increment=5, Default=75, Suffix="%", Callback=syncWeather })
    WAtmo:Slider({ Name="Wind Speed",         Flag="w_weather_wind", Min=-30, Max=30, Increment=1, Default=6, Callback=syncWeather })

    cheat.utility.new_renderstepped(function(dt)
        local mode = Library.Flags.w_weather or "None"
        if weatherPart and weatherPart.Parent then
            local cam = workspace.CurrentCamera
            if cam then
                local yOff = (mode == "Embers" or mode == "Fireflies") and -7 or 40
                local pos = cam.CFrame.Position + cam.CFrame.LookVector * 26 + Vector3.new(0, yOff, 0)
                weatherPart.CFrame = CFrame.new(pos)
            end
        end
        if mode == "Thunderstorm" and not extreme_potato_mode then
            local now = tick()
            if now >= nextLightningAt then
                nextLightningAt = now + math.random(5, 14)
                lightningFlash = 1
                ensurePostFX()
            end
            if lightningFlash > 0 then
                lightningFlash = math.max(0, lightningFlash - (dt or 0.016) * 3.8)
                if vantaBloom then
                    vantaBloom.Enabled = true
                    vantaBloom.Intensity = math.max(vantaBloom.Intensity, 1.8 * lightningFlash)
                end
                if vantaCC then
                    vantaCC.Enabled = true
                    vantaCC.Brightness = 0.28 * lightningFlash
                end
            elseif vantaCC and Library.Flags.w_atmo_preset == "None" and not Library.Flags.w_postfx_on then
                vantaCC.Brightness = 0
                vantaCC.Enabled = false
                if vantaBloom then vantaBloom.Enabled = false end
            end
        elseif lightningFlash > 0 then
            lightningFlash = 0
            if vantaCC then vantaCC.Brightness = 0 end
        end
    end)

    Window:OnUnload(function()
        destroyWeather()
        resetAtmosphere()
    end)

    -- ========================================================================
    -- 3. WORLD OBJECTS: EXTRACT BEACONS, STYLED VEHICLES & RARITY LOOT CARDS
    -- ========================================================================
    local WR = WorldObjCat:Section({ Name = "World ESP", Side = 2 })

    local extract_enabled    = false
    local extract_beams_on   = true
    local extract_highlights = {}
    local extract_beacons    = {}
    local extract_labels     = {}
    local extract_watch_conn = nil
    local extract_color      = Color3.fromRGB(0, 255, 130)

    local function get_extract_part(obj)
        if obj:IsA("BasePart") then return obj end
        if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChildOfClass("BasePart") end
        if obj:IsA("Folder") then return obj:FindFirstChildOfClass("BasePart") end
    end

    local function add_extraction(obj)
        if extract_highlights[obj] then return end
        local part = get_extract_part(obj)
        if not part then return end

        local hl = Instance.new("Highlight")
        hl.Name = "AstraExtractHL"
        hl.FillColor           = extract_color
        hl.OutlineColor        = extract_color
        hl.FillTransparency    = 0.55
        hl.OutlineTransparency = 0.05
        hl.DepthMode           = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = obj
        hl.Parent  = cheat.EspLibrary.container or Window.ScreenGui.Parent
        extract_highlights[obj] = hl

        if extract_beams_on then
            local beacon = Instance.new("Part")
            beacon.Name = "AstraExtractBeacon"
            beacon.Anchored = true
            beacon.CanCollide = false
            beacon.CanQuery = false
            beacon.CanTouch = false
            beacon.CastShadow = false
            beacon.Shape = Enum.PartType.Cylinder
            beacon.Material = Enum.Material.Neon
            beacon.Color = extract_color
            beacon.Transparency = 0.72
            beacon.Size = Vector3.new(260, 1.4, 1.4)
            beacon.CFrame = CFrame.new(part.Position + Vector3.new(0, 130, 0)) * CFrame.Angles(0, 0, math.rad(90))
            beacon.Parent = workspace:FindFirstChild("NoCollision") or workspace.Terrain
            extract_beacons[obj] = beacon
        end

        local cleanName = (obj.Name ~= "" and obj.Name ~= "Part" and obj.Name ~= "Exit") and obj.Name or "Extraction"
        local name_draw = cheat.utility.new_drawing("Text", {
            Visible = false, Text = "[EXTRACT] " .. cleanName, Color = extract_color,
            Size = cheat.EspLibrary.main_settings.textSize,
            Font = cheat.EspLibrary.main_settings.textFont,
            Center = true, Outline = true, OutlineColor = Color3.new(0,0,0), ZIndex = 5,
        })
        local dist_draw = cheat.utility.new_drawing("Text", {
            Visible = false, Text = "", Color = Color3.fromRGB(220, 230, 240),
            Size = math.max(11, cheat.EspLibrary.main_settings.textSize - 1),
            Font = cheat.EspLibrary.main_settings.textFont,
            Center = true, Outline = true, OutlineColor = Color3.new(0,0,0), ZIndex = 5,
        })
        extract_labels[obj] = { part=part, name=name_draw, dist=dist_draw, title=cleanName }
    end

    local function clear_extractions()
        for _, hl in pairs(extract_highlights) do pcall(function() hl:Destroy() end) end
        for _, bc in pairs(extract_beacons) do pcall(function() bc:Destroy() end) end
        for _, t  in pairs(extract_labels) do
            cheat.utility.remove_drawing(t.name)
            cheat.utility.remove_drawing(t.dist)
        end
        extract_highlights = {}
        extract_beacons    = {}
        extract_labels     = {}
    end
    Window:OnUnload(clear_extractions)

    local function scan_extractions()
        local nc = workspace:FindFirstChild("NoCollision")
        local exits = nc and nc:FindFirstChild("ExitLocations")
        if exits then
            for _, obj in ipairs(exits:GetChildren()) do pcall(add_extraction, obj) end
        end
        local az = workspace:FindFirstChild("AiZones")
        if az then
            for _, obj in ipairs(az:GetChildren()) do
                if obj.Name:lower():find("exit") then pcall(add_extraction, obj) end
            end
        end
    end

    cheat.utility.new_heartbeat(function()
        if not extract_enabled then return end
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        local cam  = workspace.CurrentCamera
        if not cam then return end
        local originPos = hrp and hrp.Position or cam.CFrame.Position
        local ms = cheat.EspLibrary.main_settings
        local pulse = 0.45 + 0.25 * math.sin(tick() * 3.5)

        for obj, hl in pairs(extract_highlights) do
            if not obj or not obj.Parent then
                pcall(function() hl:Destroy() end)
                extract_highlights[obj] = nil
                if extract_beacons[obj] then pcall(function() extract_beacons[obj]:Destroy() end); extract_beacons[obj] = nil end
            else
                hl.FillColor = extract_color
                hl.OutlineColor = extract_color
                hl.FillTransparency = pulse
                local bc = extract_beacons[obj]
                if bc then
                    bc.Color = extract_color
                    bc.Transparency = 0.62 + 0.20 * math.sin(tick() * 3.5)
                end
            end
        end

        for _, t in pairs(extract_labels) do
            pcall(function()
                if not (t.part and t.part.Parent) then
                    t.name.Visible = false; t.dist.Visible = false; return
                end
                local top_pos = t.part.Position + Vector3.new(0, t.part.Size.Y / 2 + 1.2, 0)
                local screen, vis = cam:WorldToViewportPoint(top_pos)
                if not vis or screen.Z <= 0 then
                    t.name.Visible = false; t.dist.Visible = false; return
                end
                local sz = ms.textSize
                local fn = ms.textFont
                local sx, sy = screen.X, screen.Y
                t.name.Color    = extract_color
                t.name.Position = Vector2.new(sx, sy)
                t.name.Size     = sz
                t.name.Font     = fn
                t.name.Visible  = true
                local dist = math.floor((t.part.Position - originPos).Magnitude / 2.8)
                t.dist.Text     = dist .. "m"
                t.dist.Position = Vector2.new(sx, sy + sz + 1)
                t.dist.Size     = math.max(11, sz - 1)
                t.dist.Font     = fn
                t.dist.Visible  = true
            end)
        end
    end)

    WR:Toggle({ Name="Show Extractions", Flag="w_extractions", Callback=function(v)
        extract_enabled = v
        if v then scan_extractions() else clear_extractions() end
    end }):Colorpicker({ Flag="w_extract_col", Default=extract_color, Callback=function(v) extract_color = v end })
    WR:Toggle({ Name="Extract Sky Beacons", Flag="w_extract_beam", Default=true, Callback=function(v)
        extract_beams_on = v
        if not v then
            for _, bc in pairs(extract_beacons) do pcall(function() bc:Destroy() end) end
            extract_beacons = {}
        elseif extract_enabled then
            clear_extractions()
            scan_extractions()
        end
    end })

    -- Car ESP + Vehicle Chams
    local car_esp_enabled = false
    local car_chams_enabled = true
    local car_esp_color   = Color3.fromRGB(255, 165, 50)
    local car_esp_objs    = {}  -- [model] = {part, name, dist, hl}

    local function car_esp_add(model)
        if car_esp_objs[model] then return end
        local part = model.PrimaryPart or model:FindFirstChildOfClass("BasePart")
        if not part then return end
        local nd = cheat.utility.new_drawing("Text", {
            Visible=false, Text="[CAR] " .. model.Name, Color=car_esp_color,
            Size=cheat.EspLibrary.main_settings.textSize,
            Font=cheat.EspLibrary.main_settings.textFont,
            Center=true, Outline=true, OutlineColor=Color3.new(0,0,0), ZIndex=5,
        })
        local dd = cheat.utility.new_drawing("Text", {
            Visible=false, Color=Color3.fromRGB(230, 235, 245),
            Size=math.max(11, cheat.EspLibrary.main_settings.textSize - 2),
            Font=cheat.EspLibrary.main_settings.textFont,
            Center=true, Outline=true, OutlineColor=Color3.new(0,0,0), ZIndex=5,
        })
        local hl
        if car_chams_enabled then
            hl = Instance.new("Highlight")
            hl.Name = "AstraCarCham"
            hl.Adornee = model
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillColor = car_esp_color
            hl.OutlineColor = car_esp_color
            hl.FillTransparency = 0.65
            hl.OutlineTransparency = 0.15
            hl.Parent = cheat.EspLibrary.container or Window.ScreenGui.Parent
        end
        car_esp_objs[model] = { part=part, name=nd, dist=dd, hl=hl }
    end

    local function car_esp_clear()
        for _, t in pairs(car_esp_objs) do
            cheat.utility.remove_drawing(t.name)
            cheat.utility.remove_drawing(t.dist)
            if t.hl then pcall(function() t.hl:Destroy() end) end
        end
        car_esp_objs = {}
    end

    local function car_esp_scan()
        local veh = workspace:FindFirstChild("Vehicles")
        if not veh then return end
        for _, v in ipairs(veh:GetChildren()) do
            if v:IsA("Model") then pcall(car_esp_add, v) end
        end
    end

    local car_esp_watch = nil
    WR:Toggle({ Name="Show Cars", Flag="w_caresp", Callback=function(v)
        car_esp_enabled = v
        if v then
            car_esp_scan()
            local veh = workspace:FindFirstChild("Vehicles")
            if veh then
                car_esp_watch = Library:Connect(veh.ChildAdded, function(c)
                    if c:IsA("Model") then pcall(car_esp_add, c) end
                end)
            end
        else
            if car_esp_watch then car_esp_watch:Disconnect(); car_esp_watch=nil end
            car_esp_clear()
        end
    end }):Colorpicker({ Flag="w_carcol", Default=car_esp_color, Callback=function(v) car_esp_color = v end })
    WR:Toggle({ Name="Vehicle Chams", Flag="w_carchams", Default=true, Callback=function(v)
        car_chams_enabled = v
        if car_esp_enabled then
            car_esp_clear()
            car_esp_scan()
        end
    end })

    cheat.utility.new_heartbeat(function()
        if not car_esp_enabled then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local lp_char = Players.LocalPlayer.Character
        local lp_hrp  = lp_char and lp_char:FindFirstChild("HumanoidRootPart")
        local lp_pos  = lp_hrp and lp_hrp.Position or cam.CFrame.Position
        local fs = cheat.EspLibrary.main_settings.textSize
        local fn = cheat.EspLibrary.main_settings.textFont
        for model, t in pairs(car_esp_objs) do
            pcall(function()
                if not model or not model.Parent then
                    cheat.utility.remove_drawing(t.name); cheat.utility.remove_drawing(t.dist)
                    if t.hl then pcall(function() t.hl:Destroy() end) end
                    car_esp_objs[model] = nil
                    return
                end
                if t.hl then
                    t.hl.FillColor = car_esp_color
                    t.hl.OutlineColor = car_esp_color
                end
                local part = t.part
                if not part or not part.Parent then return end
                local pos3 = part.Position
                local screen, vis = cam:WorldToViewportPoint(pos3)
                if not vis or screen.Z <= 0 then
                    t.name.Visible = false
                    t.dist.Visible = false
                    return
                end
                local d = math.floor((pos3 - lp_pos).Magnitude / 2.8)
                t.name.Color    = car_esp_color
                t.name.Position = Vector2.new(screen.X, screen.Y - 20)
                t.name.Text     = "[CAR] " .. model.Name
                t.name.Size     = fs
                t.name.Font     = fn
                t.name.Visible  = true
                t.dist.Position = Vector2.new(screen.X, screen.Y - 6)
                t.dist.Text     = d .. "m"
                t.dist.Size     = math.max(11, fs - 2)
                t.dist.Font     = fn
                t.dist.Visible  = true
            end)
        end
    end)

    -- Dropped Item Loot Cards
    local dropped_on = false
    local dropped_col = Color3.fromRGB(255, 220, 120)
    local world_max_dist = 5000
    local dropped_chams_on = false
    local dropped_highlights = {}

    local function clearDroppedWorld()
        for _, g in pairs(coincide.dropped_world) do pcall(function() g:Destroy() end) end
        table.clear(coincide.dropped_world)
        for _, hl in pairs(dropped_highlights) do pcall(function() hl:Destroy() end) end
        table.clear(dropped_highlights)
    end
    Window:OnUnload(function()
        clearDroppedWorld()
        car_esp_clear()
        if car_esp_watch then car_esp_watch:Disconnect(); car_esp_watch = nil end
    end)

    WR:Toggle({ Name="Show Dropped Items", Flag="w_dropped_items", Callback=function(v)
        dropped_on = v
        if not v then clearDroppedWorld() end
    end }):Colorpicker({ Flag="w_dropped_col", Default=dropped_col, Callback=function(v) dropped_col = v end })
    WR:Toggle({ Name="Loot Glow Chams", Flag="w_dropped_chams", Callback=function(v)
        dropped_chams_on = v
        if not v then
            for _, hl in pairs(dropped_highlights) do pcall(function() hl:Destroy() end) end
            table.clear(dropped_highlights)
        end
    end })
    WR:Slider({ Name="World Distance", Flag="w_world_dist", Min=100, Max=20000, Increment=100, Default=5000, Suffix="m", Callback=function(v)
        world_max_dist = v
        for _, g in pairs(coincide.dropped_world) do
            if g and g.Parent then g.MaxDistance = v end
        end
    end })

    local _last_drop_scan = 0
    cheat.utility.new_heartbeat(function()
        if not dropped_on then return end
        local now = tick()
        if now - _last_drop_scan < 0.75 then return end
        _last_drop_scan = now

        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local originPos = hrp and hrp.Position or (Camera and Camera.CFrame.Position) or Vector3.zero

        for obj, gui in pairs(coincide.dropped_world) do
            if not obj or not obj.Parent then
                pcall(function() gui:Destroy() end)
                coincide.dropped_world[obj] = nil
                if dropped_highlights[obj] then
                    pcall(function() dropped_highlights[obj]:Destroy() end)
                    dropped_highlights[obj] = nil
                end
            end
        end

        local dropped = workspace:FindFirstChild("DroppedItems")
        if dropped then
            for _, obj in ipairs(dropped:GetChildren()) do
                local adornee = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                if adornee then
                    local distM = math.floor((adornee.Position - originPos).Magnitude / 2.8)
                    local gui = coincide.dropped_world[obj]
                    if not gui then
                        local bg = Instance.new("BillboardGui")
                        bg.Name = "AstraWorldItem"
                        bg.Adornee = adornee
                        bg.AlwaysOnTop = true
                        bg.Size = UDim2.fromOffset(175, 22)
                        bg.StudsOffset = Vector3.new(0, 1.6, 0)
                        bg.MaxDistance = world_max_dist
                        bg.Parent = Window.ScreenGui.Parent

                        local pill = Instance.new("Frame", bg)
                        pill.Name = "Pill"
                        pill.BackgroundColor3 = Color3.fromRGB(16, 17, 22)
                        pill.BackgroundTransparency = 0.28
                        pill.BorderSizePixel = 0
                        pill.Size = UDim2.fromScale(1, 1)
                        local corner = Instance.new("UICorner", pill)
                        corner.CornerRadius = UDim.new(0, 5)
                        local stroke = Instance.new("UIStroke", pill)
                        stroke.Name = "Stroke"
                        stroke.Color = dropped_col
                        stroke.Transparency = 0.45
                        stroke.Thickness = 1

                        local lbl = Instance.new("TextLabel", pill)
                        lbl.Name = "Text"
                        lbl.BackgroundTransparency = 1
                        lbl.Size = UDim2.fromScale(1, 1)
                        lbl.Font = Enum.Font.GothamMedium
                        lbl.TextSize = 11
                        lbl.TextStrokeTransparency = 0.3
                        lbl.TextColor3 = dropped_col
                        lbl.Text = string.format("%s [%dm]", obj.Name, distM)
                        coincide.dropped_world[obj] = bg
                    else
                        local pill = gui:FindFirstChild("Pill")
                        if pill then
                            local lbl = pill:FindFirstChild("Text")
                            local st = pill:FindFirstChild("Stroke")
                            if lbl then
                                lbl.TextColor3 = dropped_col
                                lbl.Text = string.format("%s [%dm]", obj.Name, distM)
                            end
                            if st then st.Color = dropped_col end
                        end
                    end

                    if dropped_chams_on and not dropped_highlights[obj] and not obj:FindFirstChildOfClass("Humanoid") then
                        local hl = Instance.new("Highlight")
                        hl.Name = "AstraLootCham"
                        hl.Adornee = obj
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.FillColor = dropped_col
                        hl.OutlineColor = dropped_col
                        hl.FillTransparency = 0.68
                        hl.OutlineTransparency = 0.1
                        hl.Parent = cheat.EspLibrary.container or Window.ScreenGui.Parent
                        dropped_highlights[obj] = hl
                    elseif dropped_highlights[obj] then
                        dropped_highlights[obj].FillColor = dropped_col
                        dropped_highlights[obj].OutlineColor = dropped_col
                    end
                end
            end
        end
    end)
end

end
