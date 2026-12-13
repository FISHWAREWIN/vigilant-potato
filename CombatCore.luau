-- Core/CombatCore.luau
return function(Ctx)
Ctx = Ctx or shared.__AstraCtx
local Svc, H = Ctx.Services, Ctx.Helpers
local Players, ReplicatedStorage, RunService = Svc.Players, Svc.ReplicatedStorage, Svc.RunService
local Lighting, TweenService, UserInputService = Svc.Lighting, Svc.TweenService, Svc.UserInputService
local LocalPlayer, Mouse, Workspace, Camera = Svc.LocalPlayer, Svc.Mouse, Svc.Workspace, Svc.Camera
local Window, Library, cheat, Notify = Ctx.Window, Ctx.Library, Ctx.cheat, Ctx.Notify
local LPH_JIT_MAX, LPH_NO_VIRTUALIZE = Ctx.LPH_JIT_MAX, Ctx.LPH_NO_VIRTUALIZE
local newcclosure, checkcaller = Ctx.newcclosure, Ctx.checkcaller
local S, M = Ctx.State, Ctx.Manip
local unpack, rawget = H.unpack, H.rawget

-- These are declared upfront so the UI callbacks and GC loop share them
S.norecoil         = false
S.nobob            = false
S.instantaim       = false
S.forceauto        = false
S.packetautoshoot  = false
S.packetpred       = false
S.packetscan       = false
S.packetthruscan   = false
S.shootspeed       = 1
S.instant_equip    = false
S.rapid_fire       = false
S.rapid_fire_delay = 0.05
S.original_recoils = {}

-- Coincide-ported shared state (kept in a single table to preserve Luau local limit)
local coincide = {
    remove_sway = false,
    remove_tilt = false,
    remove_move_anim = false,
    remove_occlusions = false,
    force_ads = false,
    remove_weight = false,
    anti_drown = false,
    ragebot = false,
    autowall = false,
    killaura = false,
    killaura_dist = 8,
    spiderman = false,
    spiderman_speed = 15,
    resolve_pitch = false,
    aa_pitch_mode = "None",
    aa_visualize_pitch = false,
    enemy_tracers = false,
    ug_manip = false,
    team_check = false,
    ranged_weapon_default = nil,
    material_ballistics = nil,
    projectile_ignore = nil,
    current_bullet_velocity = 1000,
    ac_hooked = setmetatable({}, { __mode = "k" }),
    aura_times = setmetatable({}, { __mode = "k" }),
    dropped_world = {},
    target_hud_gui = nil,
}

-- CharacterController AC scanner (Coincide PD.ACBypass)
do
    local function ac_scan()
        if type(getgc) ~= "function" or type(hookfunction) ~= "function" then return false end
        local found = false
        for _, fn in ipairs(getgc(true)) do
            if type(fn) ~= "function" or coincide.ac_hooked[fn] then continue end
            if type(islclosure) == "function" and not islclosure(fn) then continue end
            if type(isexecutorclosure) == "function" and isexecutorclosure(fn) then continue end
            local okInfo, info = pcall(debug.getinfo, fn)
            if okInfo and type(info) == "table" and type(info.source) == "string" and info.source:find("CharacterController") then
                local okConst, constants = pcall(debug.getconstants, fn)
                if okConst and type(constants) == "table" then
                    local fires_remote = false
                    for _, c in ipairs(constants) do
                        if c == "FireServer" then fires_remote = true; break end
                    end
                    if fires_remote and constants[1] == "PrimaryPart" then
                        coincide.ac_hooked[fn] = true
                        found = true
                        hookfunction(fn, function()
                            return coroutine.yield()
                        end)
                    end
                end
            end
        end
        return found
    end
    task.spawn(function()
        pcall(ac_scan)
        Library:Connect(LocalPlayer.CharacterAdded, function()
            for _ = 1, 20 do
                local ok_ac, found_ac = pcall(ac_scan)
                if ok_ac and found_ac then break end
                task.wait(0.25)
            end
        end)
    end)
end

-- set while WE read ammo stats: the __namecall hook spoofs Drag/ProjectileDrop
-- to 0 for game code when silent aim is on. if checkcaller() is unreliable on
-- this executor our own reads get zeroed too, wrecking travel-time/drop math
local manip_stats_reading = false

-- Autowall / Material penetration helper (Coincide CanPenetrate)
local function get_bullet_pen_stats()
    local rp = ReplicatedStorage:FindFirstChild("Players")
    local folder = rp and rp:FindFirstChild(LocalPlayer.Name)
    local status = folder and folder:FindFirstChild("Status")
    local vars = status and status:FindFirstChild("GameplayVariables")
    local eq = vars and vars:FindFirstChild("EquippedTool")
    local tool = eq and eq.Value
    if not tool then return coincide.current_bullet_velocity, 0.013, nil end
    local ammo
    for _, obj in ipairs(tool:GetDescendants()) do
        if obj.Name == "LoadedAmmo" then
            ammo = obj:GetChildren()[1]
            if ammo then break end
        end
    end
    local ammoType = ammo and ammo:GetAttribute("AmmoType")
    local ammoTypes = ReplicatedStorage:FindFirstChild("AmmoTypes")
    local cfg = ammoType and ammoTypes and ammoTypes:FindFirstChild(ammoType)
    local speed = cfg and cfg:GetAttribute("MuzzleVelocity") or coincide.current_bullet_velocity
    manip_stats_reading = true
    local drag = cfg and cfg:GetAttribute("Drag") or 0.013
    manip_stats_reading = false
    return tonumber(speed) or 1000, tonumber(drag) or 0.013, cfg
end

local function can_penetrate(origin, part, autowall)
    if not part or not part.Parent then return false end
    if autowall and coincide.material_ballistics == nil then
        local ok, ut = pcall(function()
            return require(ReplicatedStorage.Modules.UniversalTables).UniversalTable
        end)
        coincide.material_ballistics = (ok and ut and ut.MaterialBallistics) or false
        coincide.projectile_ignore = ok and ut and ut.GlobalIgnoreListProjectile
    end
    local power = 0
    if autowall and coincide.material_ballistics then
        local _, _, bstats = get_bullet_pen_stats()
        power = bstats and tonumber(bstats:GetAttribute("ArmorPen")) or 0
    end
    local character = part.Parent
    local dir = part.Position - origin
    if dir.Magnitude <= 0 then return false end
    dir = dir.Unit

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.CollisionGroup = "WeaponRay"
    if M.internal_rparams then M.internal_rparams[params] = true end
    local filter = {}
    if LocalPlayer.Character then filter[#filter + 1] = LocalPlayer.Character end
    if Camera then filter[#filter + 1] = Camera end
    if type(coincide.projectile_ignore) == "table" then
        for _, obj in ipairs(coincide.projectile_ignore) do
            if typeof(obj) == "Instance" then filter[#filter + 1] = obj end
        end
    else
        local nc = workspace:FindFirstChild("NoCollision")
        if nc then filter[#filter + 1] = nc end
    end
    params.FilterDescendantsInstances = filter

    local exitParams = RaycastParams.new()
    exitParams.FilterType = Enum.RaycastFilterType.Include
    exitParams.IgnoreWater = true
    exitParams.CollisionGroup = "WeaponRay"
    if M.internal_rparams then M.internal_rparams[exitParams] = true end

    for _ = 1, 40 do
        local remaining = (part.Position - origin).Magnitude + part.Size.Magnitude
        local res = workspace:Raycast(origin, dir * remaining, params)
        if not res then return false end
        if res.Instance:IsDescendantOf(character) then return true end
        if not autowall or power <= 0 or not coincide.material_ballistics or res.Instance:GetAttribute("NoPen") then
            return false
        end
        exitParams.FilterDescendantsInstances = { res.Instance }
        local exitRes = workspace:Raycast(res.Position + dir * 5, -dir * 5, exitParams)
        if not exitRes then return false end
        local mat = coincide.material_ballistics[exitRes.Material.Name]
        if not mat then return false end
        local thickness = (exitRes.Position - res.Position).Magnitude
        local resistance = res.Instance:GetAttribute("PenResistance")
        local strength = tonumber(resistance or mat.StrengthPerStud)
        if not strength then return false end
        power -= strength * thickness
        if power <= 0 then return false end
        origin = exitRes.Position + dir * 0.03
    end
    return false
end

-- Styled beam tracer helper (supports Flat, Classic, Lightning, Laser, Energy, Strand)
local function spawn_styled_beam(origin, destination, c1, c2, style, lifetime)
    if typeof(origin) ~= "Vector3" or typeof(destination) ~= "Vector3" then return end
    local vfx = workspace:FindFirstChild("VFX")
    local nc = workspace:FindFirstChild("NoCollision")
    local parent = (vfx and vfx:FindFirstChild("VMs")) or nc or workspace

    local a = Instance.new("Part")
    local b = Instance.new("Part")
    local a0 = Instance.new("Attachment", a)
    local a1 = Instance.new("Attachment", b)
    for _, p in ipairs({ a, b }) do
        p.Anchored = true
        p.CanCollide = false
        p.CanQuery = false
        p.Transparency = 1
        p.Size = Vector3.one * 0.05
        p.Parent = parent
    end
    a.Position = origin
    b.Position = destination

    local colSeq = ColorSequence.new({
        ColorSequenceKeypoint.new(0, c1 or Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, c2 or c1 or Color3.new(1, 1, 1)),
    })
    local beam = Instance.new("Beam", a)
    beam.Brightness = 5
    beam.Color = colSeq
    beam.LightEmission = 1
    beam.LightInfluence = 0
    beam.Attachment0 = a0
    beam.Attachment1 = a1
    beam.FaceCamera = true
    beam.TextureSpeed = 10
    beam.Transparency = NumberSequence.new(0)

    if style == "Flat" then
        beam.Texture = ""; beam.TextureLength = 1; beam.TextureMode = Enum.TextureMode.Stretch
        beam.Width0 = 0.1; beam.Width1 = 0.1
    elseif style == "Classic" then
        beam.Texture = "http://www.roblox.com/asset/?id=446111271"; beam.TextureLength = 12
        beam.TextureMode = Enum.TextureMode.Static; beam.Width0 = 0.5; beam.Width1 = 0.5; beam.ZOffset = -1
    elseif style == "Lightning" then
        beam.Texture = "rbxassetid://7151778302"; beam.TextureLength = 3
        beam.TextureMode = Enum.TextureMode.Static; beam.Width0 = 0.5; beam.Width1 = 0.5
    elseif style == "Laser" then
        beam.Texture = "rbxassetid://18654087326"; beam.TextureLength = 1
        beam.TextureMode = Enum.TextureMode.Static; beam.Width0 = 0.2; beam.Width1 = 0.2
    elseif style == "Energy" then
        beam.Texture = "rbxassetid://13832105797"; beam.TextureLength = 1
        beam.TextureMode = Enum.TextureMode.Static; beam.Width0 = 0.25; beam.Width1 = 0.25
    elseif style == "Strand" then
        beam.Texture = "rbxassetid://119094363918228"; beam.TextureLength = 5
        beam.TextureMode = Enum.TextureMode.Static; beam.Width0 = 0.2; beam.Width1 = 0.2
    else
        beam.Texture = ""; beam.TextureLength = 1; beam.TextureMode = Enum.TextureMode.Stretch
        beam.Width0 = 0.1; beam.Width1 = 0.1
    end

    local ts = game:GetService("TweenService")
    ts:Create(beam, TweenInfo.new(5, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), { TextureSpeed = 2 }):Play()
    task.delay(lifetime or 1, function()
        if not beam or not beam.Parent then return end
        local fade = ts:Create(beam, TweenInfo.new(0.5, Enum.EasingStyle.Quint), {
            Width0 = 0, Width1 = 0, TextureSpeed = 1, Brightness = 0,
        })
        fade:Play()
        fade.Completed:Connect(function()
            if a and a.Parent then a:Destroy() end
            if b and b.Parent then b:Destroy() end
        end)
    end)
end

-- Manipulation / shot-validation helpers: the corner scan treats cover inside the
-- current ammo's ArmorPen budget as clear, chains a second hop around thick cover,
-- and builds intercept solutions the server trajectory can actually land.
local manip_exit_params = RaycastParams.new()
manip_exit_params.FilterType = Enum.RaycastFilterType.Include
manip_exit_params.IgnoreWater = true
manip_exit_params.CollisionGroup = "WeaponRay"

local manip_feas_params = RaycastParams.new()
manip_feas_params.FilterType = Enum.RaycastFilterType.Exclude
manip_feas_params.IgnoreWater = true
manip_feas_params.CollisionGroup = "WeaponRay"

local manip_claim_params = RaycastParams.new()
manip_claim_params.FilterType = Enum.RaycastFilterType.Include
manip_claim_params.IgnoreWater = true

-- internal-validation raycast params (feasibility sim, entry claim, scans, etc.):
-- registered here as each params object is declared, and checked by the __namecall
-- raycast hook so internal raycasts are never fabricated into target hits
M.internal_rparams = M.internal_rparams or {}
M.internal_rparams[manip_exit_params] = true
M.internal_rparams[manip_feas_params] = true
M.internal_rparams[manip_claim_params] = true

M.ballistics  = nil
M.pen_power   = 0
M.ball_speed  = 1000
M.ball_drop   = 0
M.ball_drag   = 0.013
M.pen_cache_t = 0
M.deep_next   = 0
M.scan_next   = 0
M.feas_next   = 0
M.pen_checks      = 0
M.last_vel_t      = 0
M.last_vel_target = nil
M.candidates  = {}
M.inflight_til = 0
M.last_scan_sig    = nil
M.last_scan_failed = false
M.fire_log    = nil
M.on_reject   = nil
M.invalid_ct  = 0
M.ok_streak   = 0
M.backoff_til = 0
M.last_backoff_t = 0

local _cached_gun_tool, _cached_gun_ok, _cached_gun_retry = nil, false, 0
function cheat.has_equipped_gun()
    local rp = ReplicatedStorage:FindFirstChild("Players")
    local folder = rp and rp:FindFirstChild(LocalPlayer.Name)
    local status = folder and folder:FindFirstChild("Status")
    local vars = status and status:FindFirstChild("GameplayVariables")
    local eq = vars and vars:FindFirstChild("EquippedTool")
    local tool = eq and eq.Value
    if not tool then _cached_gun_tool = nil; _cached_gun_ok = false; _cached_gun_retry = 0; return false end
    if tool == _cached_gun_tool and (_cached_gun_retry == math.huge or tick() < _cached_gun_retry) then
        return _cached_gun_ok
    end
    local inv = folder:FindFirstChild("Inventory")
    local inv_tool = inv and inv:FindFirstChild(tostring(tool.Name))
    local settings_mod = inv_tool and inv_tool:FindFirstChild("SettingsModule")
    local ok, ws = false, nil
    if settings_mod and settings_mod:IsA("ModuleScript") then
        ok, ws = pcall(require, settings_mod)
    end
    _cached_gun_tool = tool
    if settings_mod and ok then
        -- ModuleScript table is static once resolved; avoid re-calling require on equip/render.
        _cached_gun_ok = (type(ws) == "table" and rawget(ws, "FireRate") ~= nil) or false
        _cached_gun_retry = math.huge
    else
        _cached_gun_ok = false
        _cached_gun_retry = tick() + 0.25
    end
    return _cached_gun_ok
end

function cheat.invalidate_gun_cache()
    _cached_gun_tool, _cached_gun_ok, _cached_gun_retry = nil, false, 0
end

local function manip_get_base_origin(cam)
    cam = cam or workspace.CurrentCamera
    local char = LocalPlayer.Character
    -- During an underground shot, all callers need the same surface-space origin.
    if cheat._ug_vis_active and cheat._ug_origin_offset and cheat._ug_vis_cam_y then
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            local off = cheat._ug_origin_offset
            return Vector3.new(root.Position.X - (cheat._ug_applied_x or 0) + off.X,
                cheat._ug_vis_cam_y, root.Position.Z - (cheat._ug_applied_z or 0) + off.Z)
        end
    end
    local head = char and char:FindFirstChild("Head")
    if head then
        if cheat.freecam_enabled or not cam or (cam.CFrame.Position - head.Position).Magnitude > 2.5 then
            return head.Position
        end
    end
    return cam and cam.CFrame.Position or Vector3.zero
end

local function manip_get_ballistics()
    if M.ballistics == nil then
        M.ballistics = false
        local ok, ut = pcall(function()
            return require(ReplicatedStorage.Modules.UniversalTables).UniversalTable
        end)
        if ok and ut then
            M.ballistics = ut.MaterialBallistics or false
        end
    end
    return M.ballistics
end

local function manip_refresh_pen_power()
    if tick() - M.pen_cache_t < 0.25 then return M.pen_power end
    local ok, speed, drag, cfg = pcall(get_bullet_pen_stats)
    if ok and cfg then
        M.pen_cache_t = tick()
    else
        M.pen_cache_t = tick() - 0.15 -- retry in ~0.1s, don't cache the fallback
    end
    M.pen_power  = (ok and cfg and tonumber(cfg:GetAttribute("ArmorPen"))) or 0
    M.ball_speed = (ok and tonumber(speed)) or 1000
    manip_stats_reading = true
    local _drop_val = ok and cfg and tonumber(cfg:GetAttribute("ProjectileDrop"))
    manip_stats_reading = false
    M.ball_drop  = _drop_val or 0
    M.ball_drag  = (ok and tonumber(drag)) or 0
    manip_get_ballistics()
    return M.pen_power
end

local function manip_can_shoot_through(hit, dir, power)
    -- per-frame budget: pen checks are 2 raycasts each, don't let scans spam them
    M.pen_checks = M.pen_checks + 1
    if M.pen_checks > 10 then return false end
    if power <= 0 or not M.ballistics then return false end
    local inst = hit.Instance
    if inst:GetAttribute("NoPen") then return false end
    manip_exit_params.FilterDescendantsInstances = { inst }
    local exitRes = workspace:Raycast(hit.Position + dir * 5, -dir * 5, manip_exit_params)
    if not exitRes then return false end
    local mat = M.ballistics[exitRes.Material.Name]
    if not mat then return false end
    local thickness = (exitRes.Position - hit.Position).Magnitude * 1.1
    local strength = tonumber(inst:GetAttribute("PenResistance") or mat.StrengthPerStud)
    if not strength then return false end
    return power - strength * thickness > power * 0.15
end

-- target velocity for lead prediction
local function manip_get_root_velocity(model)
    if not model then return Vector3.zero end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    if not root then
        for _, p in ipairs(model:GetChildren()) do
            if p:IsA("BasePart") then root = p break end
        end
    end
    local v = root and root.AssemblyLinearVelocity
    if typeof(v) == "Vector3" then return v end
    return Vector3.zero
end

-- intercept: lead the target by velocity and compensate drop over the real flight
-- time, iterated so lead and drop converge
local function manip_travel_time(dist)
    local sp = (M.ball_speed > 0) and M.ball_speed or 1000
    local dr = M.ball_drag
    local t
    if dr and dr > 0 then
        -- exponential-decay flight: t = (e^(drag*dist) - 1) / (drag * v0)
        local x = math.min(dr * dist, 3.0)
        t = (math.exp(x) - 1) / (dr * sp)
    else
        t = dist / sp
    end
    if t ~= t or t < 0 then t = dist / sp end
    if t > 2.0 then t = 2.0 end
    return t
end

local function manip_aim_solution(origin, target_pos, target_vel)
    local aim = target_pos
    for _ = 1, 3 do
        local t = manip_travel_time((aim - origin).Magnitude)
        if t ~= t or t <= 0 or t > 4 then break end
        aim = target_pos + target_vel * t
        local drop = math.abs(M.ball_drop or 0) * t * t
        if drop ~= drop then drop = 0 end
        if drop > 6 then drop = 6 end
        aim = aim + Vector3.new(0, drop, 0)
    end
    return aim
end

local function manip_set_feas_filter()
    local filter = {}
    if LocalPlayer.Character then filter[#filter + 1] = LocalPlayer.Character end
    if Camera then filter[#filter + 1] = Camera end
    local nc = workspace:FindFirstChild("NoCollision")
    if nc then filter[#filter + 1] = nc end
    manip_feas_params.FilterDescendantsInstances = filter
end

-- does the REAL server trajectory (origin -> aim point) actually reach the target,
-- clear or penetrable within the current ammo budget? prevents impossible claims
coincide._manip_is_other_character = function(inst, target_model)
    local o = inst and inst.Parent
    for _ = 1, 5 do
        if not o then break end
        if o == target_model then return false end
        if o:IsA("Model") and o:FindFirstChildOfClass("Humanoid") then return true end
        o = o.Parent
    end
    return false
end

local function manip_shot_feasible(origin, aim_pos, target_model)
    local dir = aim_pos - origin
    local dist = dir.Magnitude
    if dist <= 0 then return false end
    dir = dir / dist
    manip_set_feas_filter()
    local pos = origin
    local budget = M.pen_power
    local power = budget
    for _ = 1, 6 do
        local remaining = dist - (pos - origin).Magnitude
        if remaining <= 0 then return true end
        local hit = workspace:Raycast(pos, dir * remaining, manip_feas_params)
        if not hit then return true end
        if hit.Instance and hit.Instance:IsDescendantOf(target_model) then return true end
        if coincide._manip_is_other_character(hit.Instance, target_model) then return false end
        if power <= 0 or not M.ballistics then return false end
        if hit.Instance:GetAttribute("NoPen") then return false end
        manip_exit_params.FilterDescendantsInstances = { hit.Instance }
        local exitRes = workspace:Raycast(hit.Position + dir * 5, -dir * 5, manip_exit_params)
        if not exitRes then return false end
        local mat = M.ballistics[exitRes.Material.Name]
        if not mat then return false end
        local thickness = (exitRes.Position - hit.Position).Magnitude * 1.1
        local strength = tonumber(hit.Instance:GetAttribute("PenResistance") or mat.StrengthPerStud)
        if not strength then return false end
        power = power - strength * thickness
        -- 25% reserve: the server's pen sim is stricter than the raw table, and
        -- borderline layers are exactly what gets claims invalidated
        if power <= budget * (0.35 + math.min(0.15, dist / 2000)) then return false end
        pos = exitRes.Position + dir * 0.03
    end
    return false
end

-- same multi-layer walk as the feasibility sim, but returns the pen power LEFT
-- after all layers (-1 = blocked). used to score candidate aim parts by route
-- safety: the highest remaining margin is the least likely to invalid.
local function manip_pen_remaining(origin, aim_pos, target_model)
    local dir = aim_pos - origin
    local dist = dir.Magnitude
    if dist <= 0 then return -1 end
    dir = dir / dist
    manip_set_feas_filter()
    local pos = origin
    local budget = M.pen_power
    local power = budget
    for _ = 1, 6 do
        local remaining = dist - (pos - origin).Magnitude
        if remaining <= 0 then return power end
        local hit = workspace:Raycast(pos, dir * remaining, manip_feas_params)
        if not hit then return power end
        if hit.Instance and hit.Instance:IsDescendantOf(target_model) then return power end
        if coincide._manip_is_other_character(hit.Instance, target_model) then return -1 end
        if power <= 0 or not M.ballistics then return -1 end
        if hit.Instance:GetAttribute("NoPen") then return -1 end
        manip_exit_params.FilterDescendantsInstances = { hit.Instance }
        local exitRes = workspace:Raycast(hit.Position + dir * 5, -dir * 5, manip_exit_params)
        if not exitRes then return -1 end
        local mat = M.ballistics[exitRes.Material.Name]
        if not mat then return -1 end
        local thickness = (exitRes.Position - hit.Position).Magnitude * 1.1
        local strength = tonumber(hit.Instance:GetAttribute("PenResistance") or mat.StrengthPerStud)
        if not strength then return -1 end
        power = power - strength * thickness
        if power <= budget * (0.35 + math.min(0.15, dist / 2000)) then return -1 end
        pos = exitRes.Position + dir * 0.03
    end
    return -1
end


-- parts a damage claim is accepted on (helis included)
local manip_body_parts = {
    Head = true, FaceHitBox = true, HeadTopHitbox = true,
    UpperTorso = true, LowerTorso = true, HumanoidRootPart = true,
    LeftFoot = true, LeftLowerLeg = true, LeftUpperLeg = true,
    LeftHand = true, LeftLowerArm = true, LeftUpperArm = true,
    RightFoot = true, RightLowerLeg = true, RightUpperLeg = true,
    RightHand = true, RightLowerArm = true, RightUpperArm = true,
    Torso = true, ["Left Arm"] = true, ["Right Arm"] = true,
    ["Left Leg"] = true, ["Right Leg"] = true,
    CollisionPilot = true, Mi24_Prop_M = true,
}

-- fire-result feedback: pending claims are resolved against real HP drops;
-- consecutive silent rejects trigger a backoff that blocks non-visible claims

-- assigned once silent_aim exists; called on rejected claims so the cached
-- feasibility verdict is dropped and the next shot must re-verify






-- probe gating: the FIRST non-visible shot on a new route (aim part + 5-stud
-- origin cell) is a probe. full-auto only continues once that probe lands;
-- a rejected probe blacklists the route for 6s. caps invalids at 1 per route
-- instead of a stream of them while a bad angle is being sprayed down
coincide._manip_probe_routes = setmetatable({}, { __mode = "k" })
-- returns 0 = hold fire, 1 = fire as probe (+key), 2 = route validated (+key)
coincide._manip_probe_gate = function(hum, part_name, origin)
    if not hum or not origin then return 2, nil end
    local st = coincide._manip_probe_routes[hum]
    if not st then st = {}; coincide._manip_probe_routes[hum] = st end
    local _c = 5
    local key = part_name .. "|" .. math.floor(origin.X / _c) .. "," .. math.floor(origin.Y / _c) .. "," .. math.floor(origin.Z / _c)
    if st.bad_key == key and tick() < (st.bad_until or 0) then return 0, key end
    if st.pending_key == key then
        if tick() < (st.pending_until or 0) then return 0, key end
        st.pending_key = nil -- probe window expired unresolved: allow a fresh probe
    end
    if st.ok_key == key then return 2, key end
    return 1, key
end
coincide._manip_probe_mark = function(hum, key, until_t)
    if not hum or not key then return end
    local st = coincide._manip_probe_routes[hum]
    if not st then st = {}; coincide._manip_probe_routes[hum] = st end
    st.pending_key = key
    st.pending_until = until_t
end

local function manip_is_backoff()
    return tick() < M.backoff_til
end

local function manip_check_fire_result()
    local f = M.fire_log
    if not f then return end
    local hum = f.hum
    if not (hum and hum.Parent) then
        if f.probe and f.hum then local st = coincide._manip_probe_routes[f.hum]; if st then st.pending_key = nil end end
        M.fire_log = nil return
    end
    local hp = hum.Parent:GetAttribute("Health") or hum.Health
    if hp < f.hp then
        -- landed
        M.invalid_ct = 0
        M.ok_streak = M.ok_streak + 1
        if f.hum then
            local st = coincide._manip_probe_routes[f.hum]
            if st and (f.probe or st.pending_key) then
                st.ok_key = f.route_key or st.pending_key
                st.pending_key = nil
            end
        end
        M.fire_log = nil
        return
    end
    if tick() - f.tick > (f.window or 0.9) then
        -- claim never registered on the server (window covers HP replication lag,
        -- otherwise landed shots false-reject and backoff stops us firing)
        M.invalid_ct = M.invalid_ct + 1
        M.ok_streak = 0
        if M.on_reject then M.on_reject() end
        if M.invalid_ct >= 2 then
            local _bdur = (tick() - M.last_backoff_t < 10) and 4 or 2
            M.last_backoff_t = tick()
            M.backoff_til = tick() + _bdur
            M.invalid_ct = 0
        end
        if f.probe and f.route_key and f.hum then
            local st = coincide._manip_probe_routes[f.hum]
            if st then st.bad_key = f.route_key; st.bad_until = tick() + 6; st.pending_key = nil end
        end
        M.fire_log = nil
    end
end


local manip_flight_time = manip_travel_time
local manip_find_curl = function() return nil end

-- Resolve desync
S.resolve_desync   = false

-- Anti-aim
S.aa_enabled              = false
S.aa_mode                 = "Reverse"
S.aa_yaw_offset           = 0
S.aa_pitch_value          = 0
S.fake_lag_enabled        = false
S.fake_lag_interval       = 0.4
S.visualize_server_pos    = false
S.visualize_color         = Color3.fromRGB(255,50,50)
S.visualize_transparency  = 0
S.aa_custom_offset        = false
S.aa_custom_offset_radius = 0.5
S.aa_floor_clip           = false
S.aa_floor_clip_depth     = 3
local _aa_up_v3               = Vector3.new(0,0.2,0)
S._aa_floor_v3            = Vector3.new(0,-3,0)
local _aa_custom_rp           = RaycastParams.new()
if M.internal_rparams then M.internal_rparams[_aa_custom_rp] = true end
local _aa_custom_filter       = {nil, nil}
_aa_custom_rp.FilterType      = Enum.RaycastFilterType.Exclude
_aa_custom_rp.IgnoreWater     = true
_aa_custom_filter[2]          = Camera
S.ug_resolver_enabled     = false
S.ug_resolver_holding     = false
S.ug_resolver_depth       = 30
S.ug_resolver_entry_cf    = nil  -- real above-ground CFrame when X was pressed

-- TP Kill state
S.tpkill_enabled      = false
S.tpkill_height       = 200
S._tpkill_h_v3        = Vector3.new(0,200,0)
S._tpkill_plat_v3     = Vector3.new(0,-3.5,0)
S.tpkill_start_time   = 0
S.tpkill_last_used    = 0
S.tpkill_original_cf  = nil
S.current_tp_target   = nil
S.fake_platform       = nil
S.tpkill_show_bar     = false
S.tpkill_autolook     = false
S.tpkill_autotbot     = false

-- Hit logs
cheat.hitlogs_enabled     = false
cheat.hitlogs_valid_color = Color3.fromRGB(0,200,100)
cheat.hitlogs_invalid_color=Color3.fromRGB(200,80,80)
cheat.hitlogs_font        = 2
cheat.hitlogs_size        = 14
cheat.hitlogs_y           = 400
cheat.hitlogs_list        = {}
cheat.hitlogs             = { pending = {}, active = {} }

-- Volume accessors used in __namecall
cheat._gun_sounds_volume = function()
    return Library and Library.Flags.snd_gs_vol or 100
end
cheat._hitmarker_sounds_volume = function()
    return Library and Library.Flags.snd_hs_vol or 100
end

-- World globals (shared with __newindex hook)
local globals = {
    EnableTime    = false,
    Time          = 12,
    noshadows     = false,
    gradientenabled = false,
    fov_enabled   = false,
    zoom_enabled  = false,
}

-- Flying/TP state tracker
cheat.is_dead_or_respawning = false
cheat.last_fly_or_tp_time   = 0
cheat.real_CFrame           = nil
cheat.is_flying_or_tp = function()
    local tp_active  = Library.Flags.tpkill_on
    local fly_active = Library.Flags.fly_on
    if tp_active or fly_active then
        cheat.last_fly_or_tp_time = tick()
        cheat.real_CFrame = nil
        return true
    elseif cheat.last_fly_or_tp_time > 0 and (tick()-cheat.last_fly_or_tp_time < 1.2) then
        cheat.real_CFrame = nil
        return true
    end
    return false
end


-- UG Resolver — position is driven by the AA heartbeat via S.ug_resolver_holding flag
local function UGRESOLVER() end
function cheat.release_ug_resolver()
    S.ug_resolver_holding=false
    local char=LocalPlayer.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if root and root==coincide.ug_resolver_entry_root and S.ug_resolver_entry_cf then
        local position=Vector3.new(root.Position.X,S.ug_resolver_entry_cf.Position.Y,root.Position.Z)
        pcall(function() root.CFrame=CFrame.new(position)*CFrame.Angles(0,select(2,root.CFrame:ToOrientation()),0) end)
    end
    S.ug_resolver_entry_cf=nil
    coincide.ug_resolver_entry_root=nil
end

local vischeck_params = RaycastParams.new()
if M.internal_rparams then M.internal_rparams[vischeck_params] = true end
vischeck_params.FilterType = Enum.RaycastFilterType.Exclude

local function is_pos_visible(posfrom, posto, target)
    local target_part = silent_aim and silent_aim.target_part
    if not (target and target_part) then return false end
    local char = LocalPlayer.Character
    local nc   = workspace:FindFirstChild("NoCollision")
    vischeck_params.FilterDescendantsInstances = { nc, Camera, char }
    local castresults = workspace:Raycast(posfrom, posto-posfrom, vischeck_params)
    return (
        castresults and castresults.Instance and castresults.Instance:IsDescendantOf(target) or
        not (castresults and castresults.Instance)
    )
end

local function predict_velocity(Origin, Destination, DestinationVelocity, ProjectileSpeed)
    local Distance  = (Destination-Origin).Magnitude
    local TimeToHit = Distance/ProjectileSpeed
    local Predicted = Destination + DestinationVelocity*TimeToHit
    local Delta     = (Predicted-Origin).Magnitude/ProjectileSpeed
    TimeToHit       = TimeToHit + Delta/ProjectileSpeed
    local Actual    = Destination + DestinationVelocity*TimeToHit
    return Actual
end

local function predict_drop(Origin, Destination, ProjectileSpeed, ProjectileDrop)
    if ProjectileDrop==0 then return 0 end
    local Distance  = (Destination-Origin).Magnitude
    local TimeToHit = Distance/ProjectileSpeed
    local DropTime  = ProjectileDrop * TimeToHit^2
    if DropTime ~= DropTime or Distance<=100 then return 0 end
    return DropTime
end

local silent_aim = {
    enabled          = false,
    triggerbot       = false,
    target_ai        = false,
    target_npc       = false,
    target_heli      = false,
    testwallbang     = false,
    part             = "Head",
    random_part      = false,
    fov              = false,
    fov_show         = false,
    fov_color        = Color3.new(1,1,1),
    fov_alpha        = 1,
    fov_outline      = false,
    fov_size         = 100,
    fov_glow_intensity= 1,
    indicator        = false,
    indicator_text   = "",
    nospread         = false,
    instant          = false,
    auto_hitbox      = true,
    corner_shoot     = false,
    corner_shoot_dist= 10,
    ug_shoot         = false,
    ug_depth         = 10,
    ug_active        = false,
    ug_origin        = nil,
    ug_offset        = nil,
    crosshair_status = false,
    manipulated             = false,
    manipulated_origin      = nil,
    manip_offset            = nil,
    manip_hop               = nil,   -- first-hop point when deep (2-hop) manipulation is active
    _shot_manip_offset      = nil,
    _manip_hold_until       = 0,
    _manip_synced_frames    = 0,
    _pending_fire_origin    = nil,
    _pending_aim_pos        = nil,
    _pending_target_part    = nil,
    _pending_shot_tick      = 0,

    target_part             = nil,
    is_npc           = false,
    isvisible        = false,
    tracer           = false,
    tracer_style     = "Tracer 1",
    tracer_color     = Color3.new(1,1,1),
    tracer_color2    = Color3.new(0,0.5,1),
    tracer_thickness = 0.5,
    tracer_lifetime  = 1,
    tipanel_x        = 20,
    tipanel_y        = 350,
    target_line      = false,
    triggerbot_manipulation = false,
}

function cheat.stop_trigger()
    if silent_aim._trigger_held then
        silent_aim._trigger_held = false
        if type(mouse1release) == "function" then pcall(mouse1release) end
    end
end

function cheat.clear_pending_shot()
    silent_aim._pending_fire_origin = nil
    silent_aim._pending_aim_pos = nil
    silent_aim._pending_target_part = nil
    silent_aim._pending_shot_tick = 0
end

function cheat.reset_target()
    silent_aim.target_part = nil
    silent_aim.is_npc = false
    silent_aim.isvisible = false
    silent_aim.manipulated = false
    silent_aim.manipulated_origin = nil
    silent_aim.manip_offset = nil
    silent_aim.manip_hop = nil
    silent_aim.manip_shot_ok = nil
    silent_aim.ug_active = false
    silent_aim.ug_origin = nil
    silent_aim.ug_offset = nil
    silent_aim._snapshot_tick = nil
    silent_aim._shot_manip_offset = nil
    silent_aim._manip_hold_until = 0
    silent_aim._manip_synced_frames = 0
    silent_aim._exact_fire_tick = nil
    coincide.manip_scan_model, coincide.manip_scan_dirs, coincide.manip_scan_cursors = nil, nil, nil
    coincide.manip_feas_part = nil
    cheat.clear_pending_shot()
    cheat.stop_trigger()
    if cheat.ug_release then cheat.ug_release() end
end

function cheat.can_auto_output()
    if Window.Unloaded or Window.Visible or cheat._input_focused == false then return false end
    local part = silent_aim.target_part
    if not (part and part.Parent) then return false end
    local age = tick() - (silent_aim._snapshot_tick or 0)
    if age < 0 or age > 0.25 then return false end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    local target_hum = part.Parent:FindFirstChildOfClass("Humanoid")
    return not target_hum or target_hum.Health > 0
end

cheat._input_focused = true
Library:Connect(UserInputService.WindowFocusReleased, function()
    cheat._input_focused = false
    cheat.reset_target()
end)
Library:Connect(UserInputService.WindowFocused, function()
    cheat._input_focused = true
end)

-- reusable raycast params/filter for is_triggerable — avoids a RaycastParams +
-- filter-table allocation on every triggerbot candidate
local _gct_trig_rp = RaycastParams.new()
if M.internal_rparams then M.internal_rparams[_gct_trig_rp] = true end
_gct_trig_rp.FilterType = Enum.RaycastFilterType.Exclude
local _gct_trig_filter = {nil, nil, nil}
local function get_closest_target(usefov, fov_size, aimpart, npc, target_heli, require_triggerable, allow_manip, manip_origin)
    local is_visible_fn = cheat.utility.is_visible
    aimpart   = aimpart or silent_aim.part or "Head"
    if usefov == nil then usefov = silent_aim.fov end
    fov_size  = fov_size or silent_aim.fov_size or 100
    if npc == nil then npc = silent_aim.target_npc end
    local heli = target_heli
    if heli == nil then heli = silent_aim.target_heli end
    if allow_manip == nil then allow_manip = silent_aim.corner_shoot end
    manip_origin = manip_origin ~= nil and manip_origin or silent_aim.manipulated_origin

    local ermm_part, isnpc = nil, false
    local maximum_distance = usefov and fov_size or math.huge
    local mousepos = cheat.utility.mouse_viewport()

    local function is_triggerable(parent, part)
        if is_visible_fn(Camera.CFrame, parent, part) then return true end
        if allow_manip and manip_origin then
            _gct_trig_filter[1] = LocalPlayer.Character
            _gct_trig_filter[2] = Camera
            _gct_trig_filter[3] = workspace:FindFirstChild("NoCollision")
            _gct_trig_rp.FilterDescendantsInstances = _gct_trig_filter
            local res = workspace:Raycast(manip_origin, part.Position-manip_origin, _gct_trig_rp)
            if not res or (res.Instance and res.Instance:IsDescendantOf(parent)) then return true end
        end
        return false
    end

    LPH_NO_VIRTUALIZE(function()
        if npc then
            local aiZones = workspace:FindFirstChild("AiZones")
            if aiZones then
                for _, zone in pairs(aiZones:GetChildren()) do
                    for _, npcs in pairs(zone:GetChildren()) do
                        local part = npcs:FindFirstChild(aimpart)
                        local is_heli = false
                        if heli and (npcs.Name=="MI24V" or npcs.Name=="BTR80") then
                            is_heli = true
                            part = npcs:FindFirstChild("CollisionPilot",true) or npcs:FindFirstChild("Mi24_Prop_M",true)
                        end
                        if not is_heli and (npcs.Name=="MI24V" or npcs.Name=="BTR80") then continue end
                        local humanoid = npcs:FindFirstChildOfClass("Humanoid")
                        if part and (is_heli or (humanoid and humanoid.Health>0)) then
                            if (Camera.CFrame.p-part.Position).Magnitude < 2500 then
                                local position, onscreen = Camera:WorldToViewportPoint(part.Position)
                                local distance = (Vector2.new(position.X, position.Y) - mousepos).Magnitude
                                if (usefov and onscreen or not usefov) and distance < maximum_distance then
                                    if require_triggerable then
                                        if is_triggerable(npcs, part) then
                                            ermm_part = part; maximum_distance = distance; isnpc = true
                                        end
                                    else
                                        ermm_part = part; maximum_distance = distance; isnpc = true
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        for _, plr in Players:GetPlayers() do
            if coincide.team_check and LocalPlayer.Team ~= nil and plr.Team ~= nil and plr.Team == LocalPlayer.Team then
                continue
            end
            local character = plr.Character
            if plr~=LocalPlayer and character then
                local part = character:FindFirstChild(aimpart)
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if part and humanoid and humanoid.Health>0 then
                    local position, onscreen = Camera:WorldToViewportPoint(part.Position)
                    local distance = (Vector2.new(position.X, position.Y) - mousepos).Magnitude
                    if (usefov and onscreen or not usefov) and distance<=maximum_distance then
                        if require_triggerable then
                            if is_triggerable(character, part) then
                                ermm_part=part; maximum_distance=distance; isnpc=false
                            end
                        else
                            ermm_part=part; maximum_distance=distance; isnpc=false
                        end
                    end
                end
            end
        end
    end)()
    return ermm_part, isnpc
end

local function make_beam(Origin, Position, Color, Thickness)
    local part1 = Instance.new("Part", workspace.NoCollision)
    local part2 = Instance.new("Part", workspace.NoCollision)
    part1.Position=Origin;   part2.Position=Position
    part1.Transparency=1;    part2.Transparency=1
    part1.CanCollide=false;  part2.CanCollide=false
    part1.Size=Vector3.zero; part2.Size=Vector3.zero
    part1.Anchored=true;     part2.Anchored=true
    local oa = Instance.new("Attachment",part1)
    local pa = Instance.new("Attachment",part2)
    local Beam = Instance.new("Beam", workspace.NoCollision)
    Beam.Name="Beam"
    Beam.Color=ColorSequence.new{ColorSequenceKeypoint.new(0,Color),ColorSequenceKeypoint.new(1,Color)}
    Beam.LightEmission=1; Beam.LightInfluence=1
    Beam.TextureMode=Enum.TextureMode.Static; Beam.TextureSpeed=0
    Beam.Texture="http://www.roblox.com/asset/?id=446111271"
    Beam.Transparency=NumberSequence.new(0)
    Beam.Attachment0=oa; Beam.Attachment1=pa
    Beam.FaceCamera=true; Beam.Segments=1
    Beam.Width0=Thickness or 0.25; Beam.Width1=Thickness or 0.25
    return Beam, part1, part2
end

-- curved tracer: one smooth quadratic-bezier arc split into 8 short segments so it
-- reads as a real curve, half in the tracer color and half in the pulse color,
-- fading out as one piece. Via=nil draws a straight single-segment beam.
local function draw_arc_tracer(From, Via, Dest, col1, col2, thickness)
    local fade_set = {}
    local pts
    local segs
    if Via then
        -- Catmull-Rom spline THROUGH the verified peek point: the curve passes
        -- exactly through Via (free space with line-of-sight to the target) and
        -- bows AWAY from the direct chord, i.e. away from the cover. no bulge
        -- offset is applied, so nothing ever pushes the arc into the wall.
        local chain = { From, Via, Dest }
        local per = 6
        pts = table.create(per * 2 + 1)
        local idx = 1
        for i = 1, 2 do
            local p0 = chain[math.max(i - 1, 1)]
            local p1 = chain[i]
            local p2v = chain[i + 1]
            local p3 = chain[math.min(i + 2, 3)]
            for s = 0, per - 1 do
                local t = s / per
                local t2 = t * t
                local t3 = t2 * t
                pts[idx] = 0.5 * ((p1 * 2) + (p2v - p0) * t + (p0 * 2 - p1 * 5 + p2v * 4 - p3) * t2 + (p0 * -1 + p1 * 3 - p2v * 3 + p3) * t3)
                idx = idx + 1
            end
        end
        pts[idx] = Dest
        segs = #pts - 1
    else
        pts = { From, Dest }
        segs = 1
    end
    for s = 1, segs do
        local col = (s <= segs * 0.5) and col1 or col2
        local b, ba, bb = make_beam(pts[s], pts[s + 1], col, thickness or 0.25)
        fade_set[#fade_set + 1] = { b, ba, bb }
    end
    local wtf = -1
    local conn
    conn = cheat.utility.new_renderstepped(function(delta)
        wtf = wtf + delta
        local tr = math.clamp(wtf, 0, 1)
        for _, b in ipairs(fade_set) do
            b[1].Transparency = NumberSequence.new(tr)
        end
        if wtf >= 1 then
            for _, b in ipairs(fade_set) do b[1]:Destroy(); b[2]:Destroy(); b[3]:Destroy() end
            conn:Disconnect()
        end
    end)
end

local function create_advanced_tracer(Origin, Position, Color1, Color2, Thickness)
    local part1 = Instance.new("Part", workspace.NoCollision)
    local part2 = Instance.new("Part", workspace.NoCollision)
    part1.Position=Origin;   part2.Position=Position
    part1.Transparency=1;    part2.Transparency=1
    part1.CanCollide=false;  part2.CanCollide=false
    part1.Size=Vector3.zero; part2.Size=Vector3.zero
    part1.Anchored=true;     part2.Anchored=true
    local oa = Instance.new("Attachment",part1)
    local pa = Instance.new("Attachment",part2)
    local colorSeq = ColorSequence.new{ColorSequenceKeypoint.new(0,Color1),ColorSequenceKeypoint.new(0.3,Color2),ColorSequenceKeypoint.new(1,Color2)}
    local CoreBeam = Instance.new("Beam", workspace.NoCollision)
    CoreBeam.Name="CoreBeam"; CoreBeam.Color=colorSeq; CoreBeam.Width0=Thickness; CoreBeam.Width1=Thickness
    CoreBeam.Texture=""; CoreBeam.TextureSpeed=0; CoreBeam.LightEmission=1; CoreBeam.LightInfluence=0
    CoreBeam.TextureMode=Enum.TextureMode.Stretch; CoreBeam.Attachment0=oa; CoreBeam.Attachment1=pa
    CoreBeam.FaceCamera=true; CoreBeam.Segments=1; CoreBeam.Transparency=NumberSequence.new(0)
    local PulseBeam = Instance.new("Beam", workspace.NoCollision)
    PulseBeam.Name="PulseBeam"; PulseBeam.Color=colorSeq
    PulseBeam.Width0=Thickness*0.5; PulseBeam.Width1=Thickness*0.5
    PulseBeam.Texture="rbxassetid://446111271"; PulseBeam.TextureSpeed=0; PulseBeam.LightEmission=1; PulseBeam.LightInfluence=0
    PulseBeam.TextureMode=Enum.TextureMode.Stretch; PulseBeam.Attachment0=oa; PulseBeam.Attachment1=pa
    PulseBeam.FaceCamera=true; PulseBeam.Segments=1; PulseBeam.Transparency=NumberSequence.new(0)
    return {CoreBeam, PulseBeam}, part1, part2
end



Ctx.coincide = coincide
Ctx.globals = globals
Ctx.silent_aim = silent_aim
Ctx.Fn.get_bullet_pen_stats = get_bullet_pen_stats
Ctx.Fn.can_penetrate = can_penetrate
Ctx.Fn.spawn_styled_beam = spawn_styled_beam
Ctx.Fn.manip_get_base_origin = manip_get_base_origin
Ctx.Fn.manip_get_ballistics = manip_get_ballistics
Ctx.Fn.manip_refresh_pen_power = manip_refresh_pen_power
Ctx.Fn.manip_can_shoot_through = manip_can_shoot_through
Ctx.Fn.manip_get_root_velocity = manip_get_root_velocity
Ctx.Fn.manip_flight_time = manip_flight_time
Ctx.Fn.manip_aim_solution = manip_aim_solution
Ctx.Fn.manip_shot_feasible = manip_shot_feasible
Ctx.Fn.manip_is_backoff = manip_is_backoff
Ctx.Fn.manip_check_fire_result = manip_check_fire_result
Ctx.Fn.manip_find_curl = manip_find_curl
Ctx.Fn.is_pos_visible = is_pos_visible
Ctx.Fn.predict_velocity = predict_velocity
Ctx.Fn.predict_drop = predict_drop
Ctx.Fn.get_closest_target = get_closest_target
Ctx.Fn.make_beam = make_beam
Ctx.Fn.create_advanced_tracer = create_advanced_tracer
Ctx.Fn.manip_travel_time = manip_travel_time
Ctx.Fn.manip_pen_remaining = manip_pen_remaining
Ctx.Fn.manip_body_parts = manip_body_parts
Ctx.Fn.manip_claim_params = manip_claim_params
Ctx.Fn.manip_exit_params = manip_exit_params
Ctx.Fn.manip_feas_params = manip_feas_params
Ctx.Fn.draw_arc_tracer = draw_arc_tracer
end
