-- Core/Hooks.luau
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
local coincide, globals, silent_aim = Ctx.coincide, Ctx.globals, Ctx.silent_aim
local Fn = Ctx.Fn
local unpack, rawget = H.unpack, H.rawget
local spawn_styled_beam = Fn.spawn_styled_beam
local manip_get_base_origin = Fn.manip_get_base_origin
local manip_refresh_pen_power = Fn.manip_refresh_pen_power
local manip_get_root_velocity = Fn.manip_get_root_velocity
local manip_flight_time = Fn.manip_flight_time
local manip_aim_solution = Fn.manip_aim_solution
local manip_shot_feasible = Fn.manip_shot_feasible
local make_beam = Fn.make_beam
local create_advanced_tracer = Fn.create_advanced_tracer
local can_penetrate = Fn.can_penetrate
local manip_claim_params = Fn.manip_claim_params
local manip_travel_time = Fn.manip_travel_time
local draw_arc_tracer = Fn.draw_arc_tracer
local manip_body_parts = Fn.manip_body_parts

task.spawn(function() local ok, err = pcall(function()
do
    task.wait()
    local ignorelist = require(ReplicatedStorage.Modules.UniversalTables).ReturnTable("GlobalIgnoreListProjectile")
    local function get_local_weapon()
        local Player = ReplicatedStorage.Players:FindFirstChild(LocalPlayer.Name)
        if Player and Player:FindFirstChild("Status") and Player.Status:FindFirstChild("GameplayVariables")
            and Player.Status.GameplayVariables:FindFirstChild("EquippedTool")
            and Player.Status.GameplayVariables.EquippedTool.Value then
            return tostring(Player.Status.GameplayVariables.EquippedTool.Value.Name)
        end
        return "None"
    end
    local shoot_debounce = tick()
    local rpplrs         = ReplicatedStorage.Players
    task.wait()
    local bulletmodule   = require(ReplicatedStorage.Modules.FPS.Bullet)
    local CreateBullet   = bulletmodule.CreateBullet
    local ProjectileInflict = ReplicatedStorage:WaitForChild("Remotes", 10):WaitForChild("ProjectileInflict", 10)
    local FireProjectile    = ReplicatedStorage:WaitForChild("Remotes", 10):WaitForChild("FireProjectile", 10)

    function cheat.shoot_weapon(speedmult)
        speedmult = speedmult or S.shootspeed
        local weapon    = get_local_weapon()
        local rpinv     = rpplrs[LocalPlayer.Name] and rpplrs[LocalPlayer.Name].Inventory
        local aimpart   = Camera and Camera:FindFirstChild("ViewModel") and Camera.ViewModel:FindFirstChild("AimPart")
        local inv_weapon= rpinv and rpinv:FindFirstChild(weapon)
        local charweapon= LocalPlayer.Character and LocalPlayer.Character:FindFirstChild(weapon)
        local magazine  = inv_weapon and inv_weapon:FindFirstChild("Attachments") and inv_weapon.Attachments:FindFirstChild("Magazine") and inv_weapon.Attachments.Magazine:FindFirstChildOfClass("StringValue")
        local loadedammo= magazine and magazine.ItemProperties:FindFirstChild("LoadedAmmo") and magazine.ItemProperties.LoadedAmmo:FindFirstChildOfClass("Folder")
        if weapon~="None" and rpinv and aimpart and inv_weapon and inv_weapon:FindFirstChild("SettingsModule") and charweapon and loadedammo then
            local weapon_settings = require(inv_weapon:FindFirstChild("SettingsModule"))
            if rawget(weapon_settings,"FireRate") and shoot_debounce<=tick() then
                local bullet_type = loadedammo:GetAttribute("AmmoType")
                CreateBullet(bulletmodule, inv_weapon, LocalPlayer.Character:FindFirstChild(weapon),
                    Camera:FindFirstChild("ViewModel"), "Idle", bullet_type, 0, 1,
                    Camera.ViewModel:FindFirstChild("AimPart"))
                shoot_debounce = tick() + (rawget(weapon_settings,"FireRate") * speedmult)
            end
        end
    end

    function cheat.shoot_weapon_packet(isvis, speedmult, prediction, hitscan, hitscanwalls)
        speedmult = speedmult or S.shootspeed
        -- never claim a shot that can't land: need a live target that is visible or
        -- manipulation-verified, otherwise the server just logs an invalid
        local _fire_part = silent_aim.target_part
        if not (_fire_part and _fire_part.Parent) then return end
        local fire_char = _fire_part.Parent
        local fire_hum = fire_char and fire_char:FindFirstChildOfClass("Humanoid")
        if fire_hum and fire_hum.Health <= 0 then return end
        if not (isvis or silent_aim.manipulated) then return end
        local weapon    = get_local_weapon()
        local rpinv     = rpplrs:FindFirstChild(LocalPlayer.Name) and rpplrs[LocalPlayer.Name].Inventory
        local inv_weapon= rpinv and weapon and rpinv:FindFirstChild(weapon)
        local aimpart   = Camera and Camera:FindFirstChild("ViewModel") and Camera.ViewModel:FindFirstChild("AimPart")
        if inv_weapon and inv_weapon:FindFirstChild("SettingsModule") then
            local weapon_settings = require(inv_weapon:FindFirstChild("SettingsModule"))
            if rawget(weapon_settings,"FireRate") and shoot_debounce<=tick() then
                -- the server simulates the projectile from its own muzzle, so direction and
                -- timing must match the real trajectory; the manipulated origin only gates
                -- whether a shot through cover is possible, it never steers the bullet
                manip_refresh_pen_power()
                -- the server spawns the projectile at the weapon's AimPart, so run
                -- feasibility + direction from there, not the camera: simulating
                -- from the camera passes shots the real muzzle trajectory clips
                local real_orig = (aimpart and aimpart.Position) or Camera.CFrame.p
                if cheat.freecam_enabled then
                    local char = LocalPlayer.Character
                    if char and char:FindFirstChild("Head") then real_orig=char.Head.Position end
                end
                local _fire_pos = _fire_part.Position
                local aim_vel = prediction and (silent_aim.aim_vel or manip_get_root_velocity(fire_char)) or Vector3.zero
                -- confidence gates: no non-visible claims during invalid backoff,
                -- no claims at nonsense target velocities
                if tick() < M.backoff_til and not isvis then return end
                -- a previous claim is still awaiting its InvokeServer reply: firing
                -- more now just queues them server-side and registers seconds late
                if tick() < M.inflight_til then return end
                local aim_pos = nil
                if isvis or (silent_aim.manipulated and silent_aim.manip_shot_ok ~= false) then
                    aim_pos = manip_aim_solution(real_orig, _fire_pos, aim_vel)
                    local _vel_cap = isvis and 100 or 45
                    if aim_vel.Magnitude > _vel_cap then aim_pos = nil end
                    -- non-visible claims must survive the server's penetration sim on the real path
                    if aim_pos and not isvis and not manip_shot_feasible(real_orig, aim_pos, fire_char) then
                        aim_pos = nil
                    end
                end
                -- no verified straight/penetrable path -> do not fire. the server
                -- simulates the projectile STRAIGHT from its own muzzle, so bending the
                -- fire direction around cover just slams the server-side bullet into the
                -- wall and voids the claim. curl stays visual-only on the tracer.
                if not aim_pos then return end
                -- claim the exact surface point + part the trajectory enters first, matching
                -- what the server's own simulation would produce for this projectile
                local claim_part = _fire_part
                local claim_cf   = _fire_part.CFrame:ToObjectSpace(CFrame.new(0,0.0001,0))
                manip_claim_params.FilterDescendantsInstances = { fire_char }
                local entry_from = real_orig
                local entry_to   = aim_pos
                local entry = workspace:Raycast(entry_from, (entry_to - entry_from) * 1.05, manip_claim_params)
                if entry and entry.Instance and entry.Instance:IsDescendantOf(fire_char) then
                    claim_part = entry.Instance
                    claim_cf   = claim_part.CFrame:ToObjectSpace(entry.Position)
                elseif aim_vel.Magnitude > 14 then
                    -- visible shot, but the lead-directed ray missed the (moving)
                    -- target entirely: a blind center claim here is a coin-flip
                    -- invalid, hold fire until the entry ray connects again
                    return
                elseif not isvis then
                    -- non-visible shot with no real surface entry on the validated
                    -- path: claiming the part center blind is what turns into an
                    -- invalid. hold fire instead of gambling the fight on it.
                    return
                end
                -- only claim damageable body parts
                if not manip_body_parts[claim_part.Name] then return end
                local travel_time = manip_travel_time((aim_pos - real_orig).Magnitude)
                local _probe_key = nil
                if not isvis then
                    local _phum = fire_char:FindFirstChildOfClass("Humanoid")
                    local _gate, _rkey = coincide._manip_probe_gate(_phum, claim_part.Name, silent_aim.manipulated_origin)
                    if _gate == 0 then return end
                    if _gate == 1 then
                        _probe_key = _rkey
                        coincide._manip_probe_mark(_phum, _rkey, tick() + travel_time + 1.25)
                    end
                end
                local autoshootdelay = tick() - travel_time
                local rnd = math.random(-10000,10000)
                if silent_aim then silent_aim._exact_fire_tick=tick() end
                local as_dir = (aim_pos - real_orig).Unit
                -- flag: the __namecall hook must not re-aim this claim; direction and
                -- timing below are already validated against the real server trajectory
                silent_aim._packet_claim = true
                -- reserve the fire slot BEFORE invoking: InvokeServer yields for a
                -- full ping round-trip, and without this every heartbeat in that
                -- window fires another claim into the server queue
                M.inflight_til = tick() + 0.6
                shoot_debounce = tick() + (rawget(weapon_settings,"FireRate") * speedmult) + 0.01
                local ok_fire = FireProjectile:InvokeServer(as_dir, rnd, autoshootdelay)
                silent_aim._packet_claim = nil
                M.inflight_til = 0
                if ok_fire then
                    ProjectileInflict:FireServer(
                        claim_part,
                        claim_cf,
                        rnd, tick()
                    )
                    -- fire-result feedback: unresolved claims feed the backoff
                    local fire_hum2 = fire_char:FindFirstChildOfClass("Humanoid")
                    if fire_hum2 then
                        M.fire_log = { tick = tick(), hum = fire_hum2, hp = fire_char:GetAttribute("Health") or fire_hum2.Health, window = 0.5 + travel_time, probe = _probe_key ~= nil, route_key = _probe_key }
                    end
                    -- tracer: drawn by the __namecall hook for every fired bullet
                    -- (auto claims and manual shots alike), so nothing double-draws
                end
            end
        end
    end

    -- GC hook loop: S.norecoil, S.nobob, CreateBullet, updateClient
    local got_that = false
    local hook_status = { bullet = false, update = false, spring = false, firemode = false }
    cheat.hook_status = hook_status
    task.spawn(function()
        if type(getgc) ~= "function" or type(hookfunction) ~= "function" then
            cheat.utility.report_error("Hook discovery", "getgc and hookfunction capabilities are required")
            return
        end
        local attempts = 0
        repeat
        if Window.Unloaded then return end
        attempts = attempts + 1
        local ok_scan, scan_error = pcall(function() LPH_JIT_MAX(function()
        local gc_started = os.clock()
        local gc_list = getgc(true)
        local gc_elapsed = os.clock() - gc_started
        if gc_elapsed >= 0.25 then
            cheat.utility.report_error("Hook discovery", string.format("getgc(true) blocked the frame for %.0f ms (attempt %d, %d objects)", gc_elapsed * 1000, attempts, #gc_list), "gc-scan")
        end
        for i = 1, #gc_list do
            local gc = gc_list[i]
            if type(gc)=="table" then
                if type(rawget(gc,"shove")) == "function" and type(rawget(gc,"update")) == "function" then
                    local shove,update = gc.shove, gc.update
                    local is_exec = type(isexecutorclosure) == "function" and (isexecutorclosure(shove) or isexecutorclosure(update))
                    -- Only hook closures that provably come from the Spring module. The old
                    -- default (true / empty source) hooked any heap table with shove+update,
                    -- and under No Bob every hooked update() returns Vector3.zero.
                    local is_spring = false
                    if not is_exec and type(debug.getinfo) == "function" then
                        local ok_s, info_s = pcall(debug.getinfo, shove)
                        local src = ok_s and type(info_s) == "table" and info_s.short_src or ""
                        is_spring = type(src) == "string" and src:find("Spring", 1, true) ~= nil
                    end
                    if not is_exec and is_spring then
                        cheat.utility.new_hook(shove, function(old,...)
                            if not Window.Unloaded and S.norecoil then return true end
                            return old(...)
                        end, false)
                        cheat.utility.new_hook(update, function(old,...)
                            if not Window.Unloaded and S.nobob then return Vector3.zero end
                            return old(...)
                        end, false)
                        hook_status.spring = hook_status.spring or (type(cheat.hooks[shove]) == "function" and type(cheat.hooks[update]) == "function")
                    end
                end
                local create = rawget(gc, "create")
                local ok_info, info = false, nil
                if type(create) == "function" and type(debug.getinfo) == "function" then
                    ok_info, info = pcall(debug.getinfo, create)
                end
                if ok_info and type(info) == "table" and info.short_src=="ReplicatedStorage.Modules.SpringV2" then
                    local old_create = gc.create
                    cheat.utility.new_hook(old_create, function(old,...)
                        local returns = old(...)
                        if type(returns) ~= "table" then return returns end
                        local shove,update = returns.shove, returns.update
                        if type(shove) == "function" then
                            returns.shove = function(...)
                                if not Window.Unloaded and S.norecoil then return end
                                return shove(...)
                            end
                        end
                        if type(update) == "function" then
                            returns.update = function(...)
                                if not Window.Unloaded and S.nobob then return Vector3.zero end
                                return update(...)
                            end
                        end
                        return returns
                    end, false)
                    hook_status.spring = hook_status.spring or type(cheat.hooks[old_create]) == "function"
                end
                if rawget(gc,"CreateBullet") then
                    local old_bullet = gc.CreateBullet
                    cheat.utility.new_hook(old_bullet, LPH_JIT_MAX(function(old, self, ...)
                        local args      = {...}
                        local argCount  = select("#",...)
                        if silent_aim.enabled or coincide.ragebot then
                            local loadedammo, aimpart_index
                            for i,v in args do
                                if typeof(v)=="Instance" and v.Name=="AimPart" then aimpart_index=i end
                                if type(v)=="string" then
                                    local tmp = ReplicatedStorage.AmmoTypes:FindFirstChild(v)
                                    if tmp then loadedammo=tmp end
                                end
                            end
                            if not (loadedammo and aimpart_index) then return old(self, unpack(args,1,argCount)) end
                            -- Tracer
                            if silent_aim.tracer then
                                if silent_aim.tracer_style=="Tracer 2" then
                                    local t_orig = silent_aim.manipulated_origin or args[aimpart_index].Position
                                    local beams,d1,d2 = create_advanced_tracer(t_orig, silent_aim.target_part and silent_aim.target_part.Position or args[aimpart_index].CFrame.LookVector*10000, silent_aim.tracer_color, silent_aim.tracer_color2, silent_aim.tracer_thickness)
                                    local lifetime = silent_aim.tracer_lifetime; local t=0
                                    local conn; conn=cheat.utility.new_renderstepped(function(delta)
                                        t=t+delta
                                        local trans=math.clamp((t/lifetime)^2,0,1)
                                        local pulse=(math.sin(t*20)+1)/2
                                        for _,b in pairs(beams) do
                                            b.Transparency=NumberSequence.new(trans)
                                            if b.Name=="PulseBeam" then b.Width0=silent_aim.tracer_thickness*(0.5+pulse); b.Width1=silent_aim.tracer_thickness*(0.5+pulse) end
                                        end
                                        if t>=lifetime then for _,b in pairs(beams) do b:Destroy() end; d1:Destroy();d2:Destroy();conn:Disconnect() end
                                    end)
                                elseif silent_aim.tracer_style=="Flat" or silent_aim.tracer_style=="Classic" or silent_aim.tracer_style=="Lightning" or silent_aim.tracer_style=="Laser" or silent_aim.tracer_style=="Energy" or silent_aim.tracer_style=="Strand" then
                                    local t_orig = (silent_aim.corner_shoot and silent_aim.manipulated_origin) or args[aimpart_index].Position
                                    local t_dest = silent_aim.target_part and silent_aim.target_part.Position or (args[aimpart_index].Position + args[aimpart_index].CFrame.LookVector * 3000)
                                    spawn_styled_beam(t_orig, t_dest, silent_aim.tracer_color, silent_aim.tracer_color2, silent_aim.tracer_style, silent_aim.tracer_lifetime)
                                else
                                    local real_orig = Camera.CFrame.p
                                    if silent_aim.corner_shoot and silent_aim.manipulated_origin then real_orig=silent_aim.manipulated_origin
                                    elseif cheat.freecam_enabled then local char=LocalPlayer.Character; if char and char:FindFirstChild("Head") then real_orig=char.Head.Position end end
                                    local t_orig = (silent_aim.corner_shoot and silent_aim.manipulated_origin) and real_orig or args[aimpart_index].Position
                                    local drawing,dm1,dm2 = make_beam(t_orig, silent_aim.target_part and silent_aim.target_part.Position or args[aimpart_index].CFrame.LookVector*10000, silent_aim.tracer_color, silent_aim.tracer_thickness)
                                    local wtf=-1
                                    local conn; conn=cheat.utility.new_renderstepped(function(delta)
                                        wtf=wtf+delta; drawing.Transparency=NumberSequence.new(math.clamp(wtf,0,1))
                                        if wtf>=1 then drawing:Destroy();dm1:Destroy();dm2:Destroy();conn:Disconnect() end
                                    end)
                                end
                            end
                            if not silent_aim.target_part then return old(self, unpack(args,1,argCount)) end
                            local real_aimpart = args[aimpart_index]
                            local old_cf       = real_aimpart.CFrame
                            -- fire from the real muzzle (freecam: character head); the server
                            -- simulates its projectile from its own origin, so the sent direction
                            -- must match the real trajectory or the claim never lands
                            local fire_origin = real_aimpart.Position
                            if cheat.freecam_enabled then
                                local char = LocalPlayer.Character
                                fire_origin = char and char:FindFirstChild("Head") and char.Head.Position or real_aimpart.Position
                            end
                            -- aim at the predicted intercept (velocity lead + drop), not raw position
                            manip_refresh_pen_power()
                            local aim_pos = manip_aim_solution(fire_origin, silent_aim.target_part.Position, manip_get_root_velocity(silent_aim.target_part.Parent))
                            if (aim_pos - fire_origin).Magnitude > 0.001 then
                                real_aimpart.CFrame = CFrame.new(fire_origin, aim_pos)
                            end
                            local ret = old(self, unpack(args,1,argCount))
                            real_aimpart.CFrame = old_cf
                            return ret
                        end
                        return old(self, unpack(args,1,argCount))
                    end), true)
                    hook_status.bullet = hook_status.bullet or type(cheat.hooks[old_bullet]) == "function"
                end

                if rawget(gc,"fireMode") and type(gc.fireMode) == "function" then
                    local old_fm = gc.fireMode
                    cheat.utility.new_hook(old_fm, LPH_NO_VIRTUALIZE(function(old, ...)
                        local args = {...}
                        if S.forceauto and args[1] then
                            cheat.utility.set_owned("gun_force_auto", args[1], "Firemodes", { "Auto" })
                            cheat.utility.set_owned("gun_force_auto", args[1], "FireMode", "Auto")
                        end
                        return old(unpack(args, 1, select("#", ...)))
                    end), false)
                    hook_status.firemode = hook_status.firemode or type(cheat.hooks[old_fm]) == "function"
                end
                if type(rawget(gc,"updateClient")) == "function" then
                    local old_update = gc.updateClient
                    local okEnv, envFn = pcall(getfenv, old_update)
                    local useTypes = okEnv and envFn and rawget(envFn, "useTypes")
                    if type(useTypes) == "table" and type(rawget(useTypes, "RangedWeaponDefault")) == "function" then
                        coincide.ranged_weapon_default = rawget(useTypes, "RangedWeaponDefault")
                    end
                    cheat.utility.new_hook(old_update, LPH_JIT_MAX(function(old,...)
                        local args = {...}; local argCount = select("#",...)
                        local w = args[1]
                        if w then
                            local springs = w.springs
                            if springs then
                                if coincide.remove_move_anim then
                                    if springs.walkCycle then springs.walkCycle.Position = Vector3.zero; springs.walkCycle.Velocity = Vector3.zero end
                                    if springs.sprintCycle then springs.sprintCycle.Position = Vector3.zero; springs.sprintCycle.Velocity = Vector3.zero end
                                end
                                if coincide.remove_sway then
                                    if springs.sway then springs.sway.Position = Vector3.zero; springs.sway.Velocity = Vector3.zero end
                                    if springs.gunSway then springs.gunSway.Position = Vector3.zero; springs.gunSway.Velocity = Vector3.zero end
                                end
                                if coincide.remove_tilt then
                                    if springs.strafeTilt then springs.strafeTilt.Position = Vector3.zero; springs.strafeTilt.Velocity = Vector3.zero end
                                    if springs.jumpTilt then springs.jumpTilt.Position = Vector3.zero; springs.jumpTilt.Velocity = Vector3.zero end
                                    if springs.jumpCameraTilt then springs.jumpCameraTilt.Position = Vector3.zero; springs.jumpCameraTilt.Velocity = Vector3.zero end
                                end
                            end
                            if coincide.remove_occlusions then
                                for _,key in ipairs({"TouchWallPosY","TouchWallPosZ","TouchWallRotX","TouchWallRotY"}) do
                                    cheat.utility.set_owned("gun_occlusions", w, key, 0)
                                end
                            end
                            if S.instantaim then
                                cheat.utility.set_owned("gun_instant_aim", w, "AimInSpeed", 0)
                                cheat.utility.set_owned("gun_instant_aim", w, "AimOutSpeed", 0)
                            end
                            if S.forceauto then cheat.utility.set_owned("gun_force_auto", w, "FireMode", "Auto") end
                            if S.rapid_fire then cheat.utility.set_owned("gun_rapid_fire", w, "FireRate", S.rapid_fire_delay) end
                            if coincide.ragebot and cheat.can_auto_output()
                                and type(coincide.ranged_weapon_default) == "function"
                                and type(w.FireRate) == "number" and w.FireRate > 0
                                and type(w.Bullets) == "number" and w.Bullets > 0 and not w.reloading then
                                local char = LocalPlayer.Character
                                local head = char and char:FindFirstChild("Head")
                                local aimp = w.aimPart
                                local orig = (silent_aim.ug_active and silent_aim.ug_origin)
                                    or (silent_aim.corner_shoot and silent_aim.manipulated_origin)
                                    or (aimp and aimp.Parent and aimp.Position)
                                    or (head and head.Position)
                                    or (Camera and Camera.CFrame.Position)
                                local prepared = silent_aim.isvisible
                                    or (silent_aim.ug_shoot and silent_aim.ug_active and silent_aim.ug_origin ~= nil and silent_aim.manip_shot_ok ~= false)
                                    or (silent_aim.corner_shoot and silent_aim.manipulated and silent_aim.manipulated_origin ~= nil and silent_aim.manip_shot_ok == true)
                                if orig and (prepared or (coincide.autowall and can_penetrate(orig, silent_aim.target_part, true))) then
                                    coincide.ranged_weapon_default(w)
                                end
                            end
                        end
                        return old(unpack(args,1,argCount))
                    end), false)
                    hook_status.update = hook_status.update or type(cheat.hooks[old_update]) == "function"
                end
            end
            if i % 300 == 0 then
                task.wait()
                if Window.Unloaded then return end
            end
        end
    end)() end)
        if not ok_scan then cheat.utility.report_error("Hook discovery", scan_error) end
        got_that = hook_status.bullet and hook_status.update
        if not got_that and attempts < 20 and not Window.Unloaded then task.wait(1) end
        until got_that or Window.Unloaded or attempts >= 20
        if not Window.Unloaded then
            if not hook_status.bullet then cheat.utility.report_error("Hook discovery", "CreateBullet function was not installed; bullet redirection unavailable") end
            if not hook_status.update then cheat.utility.report_error("Hook discovery", "updateClient function was not installed; weapon-update features unavailable") end
            if not hook_status.spring and (S.norecoil or S.nobob) then cheat.utility.report_error("Hook discovery", "Spring methods were not installed; spring suppression unavailable") end
        end
    end)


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

-- Resolve desync renderstepped
    local rep_players = ReplicatedStorage:WaitForChild("Players", 10)
    cheat.utility.new_renderstepped(function()
        if S.resolve_desync then
            for _,player in ipairs(Players:GetPlayers()) do
                if player~=LocalPlayer then
                    local character = player.Character
                    local root = character and character:FindFirstChild("HumanoidRootPart")
                    if root then
                        local p_folder = rep_players:FindFirstChild(player.Name)
                        local status   = p_folder and p_folder:FindFirstChild("Status")
                        local uac      = status and status:FindFirstChild("UAC")
                        if uac then
                            local lastpos = uac:GetAttribute("LastVerifiedPos")
                            if lastpos then root.CFrame = (root.CFrame-root.Position)+lastpos end
                        end
                    end
                end
            end
        end
    end)
end
end)
if not ok then cheat.utility.report_error("Bullet initialization", err) end
end) -- end pcall for game-specific bullet hook

do
    local game_TweenService = game:GetService("TweenService")
    local get_local_weapon_mm = function()
        local Player = ReplicatedStorage.Players:FindFirstChild(LocalPlayer.Name)
        if Player and Player:FindFirstChild("Status") and Player.Status:FindFirstChild("GameplayVariables")
            and Player.Status.GameplayVariables:FindFirstChild("EquippedTool")
            and Player.Status.GameplayVariables.EquippedTool.Value then
            return tostring(Player.Status.GameplayVariables.EquippedTool.Value.Name)
        end
        return "None"
    end

    local function ray_obb_surface(origin, part)
        local cf = part.CFrame
        local rel_o = cf:PointToObjectSpace(origin)
        local rel_d = -rel_o
        local mag = rel_d.Magnitude
        if mag <= 0.001 then
            return part.Position, Vector3.yAxis
        end
        local dir = rel_d / mag
        local hs = part.Size * 0.5
        local t_min = 0
        local hit_axis = 0
        local hit_sign = 1
        local d_x, d_y, d_z = dir.X, dir.Y, dir.Z
        if math.abs(d_x) > 1e-6 then
            local t_near = math.min((-hs.X - rel_o.X) / d_x, (hs.X - rel_o.X) / d_x)
            if t_near > t_min then t_min = t_near; hit_axis = 1; hit_sign = (d_x > 0) and -1 or 1 end
        end
        if math.abs(d_y) > 1e-6 then
            local t_near = math.min((-hs.Y - rel_o.Y) / d_y, (hs.Y - rel_o.Y) / d_y)
            if t_near > t_min then t_min = t_near; hit_axis = 2; hit_sign = (d_y > 0) and -1 or 1 end
        end
        if math.abs(d_z) > 1e-6 then
            local t_near = math.min((-hs.Z - rel_o.Z) / d_z, (hs.Z - rel_o.Z) / d_z)
            if t_near > t_min then t_min = t_near; hit_axis = 3; hit_sign = (d_z > 0) and -1 or 1 end
        end
        local local_hit = rel_o + dir * t_min
        local local_norm = (hit_axis == 1 and Vector3.new(hit_sign, 0, 0))
            or (hit_axis == 2 and Vector3.new(0, hit_sign, 0))
            or (hit_axis == 3 and Vector3.new(0, 0, hit_sign))
            or (-dir)
        return cf:PointToWorldSpace(local_hit), cf:VectorToWorldSpace(local_norm).Unit
    end

    local missing_trails = setmetatable({}, { __mode = "k" })
    local missing_handles = setmetatable({}, { __mode = "k" })
    Window:OnUnload(function()
        for _, object in pairs(missing_trails) do object:Destroy() end
        for _, object in pairs(missing_handles) do object:Destroy() end
        table.clear(missing_trails); table.clear(missing_handles)
    end)
    local __index; __index = hookmetamethod(game, "__index", newcclosure(LPH_NO_VIRTUALIZE(function(self,k)
        if Window.Unloaded then return __index(self,k) end
        if k~="Trail" and k~="Handle" and k~="CFrame" and k~="Position" then return __index(self,k) end
        if (k=="CFrame" or k=="Position") and (not cheat.real_CFrame or self~=cheat._local_root) then return __index(self,k) end
        if checkcaller() then return __index(self,k) end
        if k=="Trail" and typeof(self)=="Instance" and self.Name=="VisualTracer" then
            local rt = self:FindFirstChild("Trail")
            if rt then return rt end
            if not missing_trails[self] then missing_trails[self]=Instance.new("Trail") end
            return missing_trails[self]
        end
        if k=="Handle" and typeof(self)=="Instance" and self:IsA("Accessory") then
            local handle = self:FindFirstChild("Handle")
            if handle then return handle end
            local dummy=missing_handles[self]
            if not dummy then
                dummy=Instance.new("Part"); dummy.Name="Handle"; dummy.Transparency=1
                dummy.CanCollide=false; dummy.CanTouch=false; dummy.CanQuery=false
                missing_handles[self]=dummy
            end
            return dummy
        end
        if (k=="CFrame" or k=="Position") and cheat.real_CFrame and not cheat._ug_vis_active and not cheat.is_dead_or_respawning and not cheat.is_flying_or_tp() then
            local char = LocalPlayer.Character
            if char and typeof(self)=="Instance" and self==char:FindFirstChild("HumanoidRootPart") then
                if k=="CFrame"   then return cheat.real_CFrame end
                if k=="Position" then return cheat.real_CFrame.Position end
            end
        end
        return __index(self,k)
    end)))

    local __newindex; __newindex = hookmetamethod(game, "__newindex", newcclosure(LPH_NO_VIRTUALIZE(function(self,k,v)
        if Window.Unloaded then return __newindex(self,k,v) end
        if self~=Lighting and self~=Camera then return __newindex(self,k,v) end
        if checkcaller() then return __newindex(self,k,v) end
        if self==Lighting then
            if k=="ClockTime"     and globals.EnableTime       then return end
            if k=="GlobalShadows" and globals.noshadows        then return end
            if k=="Ambient"       and globals.gradientenabled  then return end
            if k=="OutdoorAmbient"and globals.gradientenabled  then return end
            if k=="ExposureCompensation" or k=="Brightness"   then return end
        end
        if self==Camera then
            if k=="FieldOfView" and (globals.fov_enabled or globals.zoom_enabled) then return end
        end
        return __newindex(self,k,v)
    end)))

    local __namecall; __namecall = hookmetamethod(game, "__namecall", newcclosure(LPH_NO_VIRTUALIZE(function(self,...)
        if Window.Unloaded or checkcaller() then return __namecall(self,...) end
        local method   = getnamecallmethod()
        local methodstr= tostring(method)
        -- fast path: avoid {…} table alloc for the vast majority of calls we never touch
        if methodstr~="InvokeServer" and methodstr~="invokeServer"
           and methodstr~="FireServer" and methodstr~="fireServer"
           and methodstr~="Create" and methodstr~="Play"
           and methodstr~="GetAttribute" and methodstr~="Raycast" then
            return __namecall(self,...)
        end
        if methodstr=="GetAttribute" then
            local attribute = select(1, ...)
            local interested = attribute=="MuzzleVelocity"
                or (silent_aim.nospread and attribute=="AccuracyDeviation")
                or (coincide.resolve_pitch and attribute=="UpAngle")
                or (coincide.force_ads and attribute=="BlockADS")
                or (coincide.remove_weight and (attribute=="MovementModifer" or attribute=="GearWeight"))
                or (S.norecoil and (attribute=="Recoil" or attribute=="HRecoilMod" or attribute=="VRecoilMod"))
                or (silent_aim.enabled and (attribute=="ProjectileDrop" or attribute=="Drag"))
            if not interested then return __namecall(self,...) end
        elseif methodstr=="Create" then
            if self~=game_TweenService or not (globals.fov_enabled or globals.zoom_enabled)
                or select(1,...)~=Camera then return __namecall(self,...) end
        elseif methodstr=="Play" then
            if not cheat._custom_gs_enabled and not cheat._custom_hs_enabled
                and (Library.Flags.snd_gs_vol or 100)==100 and (Library.Flags.snd_hs_vol or 100)==100 then return __namecall(self,...) end
        elseif methodstr=="Raycast" then
            if not cheat.freecam_enabled and not ((silent_aim.enabled or coincide.ragebot) and silent_aim.target_part) then return __namecall(self,...) end
        elseif methodstr=="InvokeServer" or methodstr=="invokeServer" or methodstr=="FireServer" or methodstr=="fireServer" then
            if typeof(self)~="Instance" then return __namecall(self,...) end
            local name = self.Name
            if name~="Drowning" and name~="ChangeSkin" and name~="ProjectileInflict" and name~="FireProjectile" then return __namecall(self,...) end
        end
        local args     = {...}
        local argCount = select("#",...)

        if methodstr=="InvokeServer" or methodstr=="invokeServer" or methodstr=="FireServer" or methodstr=="fireServer" then
            local success,rname = pcall(function() return self.Name end)
            if success and rname=="Drowning" and coincide.anti_drown then
                return
            end
            if success and rname=="ChangeSkin" then
                local weaponObj=args[1]; local skinName=args[2]
                if weaponObj then
                    if tostring(skinName)=="Default" then pcall(function() weaponObj:SetAttribute("SpoofedSkin","") end)
                    else pcall(function() weaponObj:SetAttribute("SpoofedSkin",tostring(skinName)) end) end
                    return true
                end
            end
            if success and rname=="ProjectileInflict" then
                if args[2] == CFrame.new(1, 1, 1) or args[2] == Vector3.new(-1, -1, -1) or (typeof(args[1]) == "Instance" and args[1].Name == "HumanoidRootPart") then
                    task.defer(function()
                        Library:Notification("Blocked AC report " .. tostring(args[3]), 3, Color3.fromRGB(255, 80, 80))
                    end)
                    return coroutine.yield()
                end
                if args[1] and typeof(args[1])=="Instance" and args[1]:IsA("BasePart") then
                    local target_part = args[1]
                    local target_char = target_part.Parent
                    local hit_pos = target_part.Position
                    if Library.Flags.fx_hiteffect then
                        local fc = Library.Flags.fx_hiteffect_col
                        task.defer(cheat.utility.spawn_hit_effect, hit_pos, Library.Flags.fx_hiteffect_style or "Sparks", (fc and fc.Color) or Window.Theme.Accent, Library.Flags.fx_hiteffect_life or 1.5)
                    end
                    if Library.Flags.fx_impact then
                        local ic = Library.Flags.fx_impact_col
                        task.defer(cheat.utility.spawn_impact_point, hit_pos, (ic and ic.Color) or Window.Theme.Accent, (Library.Flags.fx_impact_size or 4) / 10, Library.Flags.fx_impact_life or 1.5)
                    end
                    if Library.Flags.fx_hitchams and target_char then
                        local hc = Library.Flags.fx_hitchams_col
                        task.defer(cheat.utility.spawn_hit_chams, target_char, (hc and hc.Color) or Window.Theme.Accent, Library.Flags.fx_hitchams_life or 1.2)
                    end
                    if Library.Flags.fx_hitmarker then
                        task.defer(cheat.utility.trigger_hitmarker, hit_pos)
                    end
                end
                if cheat.hitlogs_enabled and args[1] and typeof(args[1])=="Instance" then
                    local target_part = args[1]
                    local target_char = target_part.Parent
                    local target_name = target_char and target_char.Name or "Unknown"
                    local hum = target_char and target_char:FindFirstChild("Humanoid")
                    if target_name ~= "Unknown" and hum and Camera then
                        local dist = math.floor((target_part.Position - Camera.CFrame.p).Magnitude / 2.8)
                        table.insert(cheat.hitlogs.pending, {
                            name = target_name,
                            part = target_part.Name,
                            dist = dist,
                            tick = os.clock(),
                            hum = hum,
                            start_hp = target_char:GetAttribute("Health") or hum.Health
                        })
                    end
                end
            end
        end
        if self==game_TweenService and method=="Create" and args[1]==Camera and rawget(args[3],"FieldOfView") and (globals.fov_enabled or globals.zoom_enabled) then
            args[3]={}; setnamecallmethod(methodstr); return __namecall(self, unpack(args,1,argCount))
        end
        if method=="Play" and typeof(self)=="Instance" and self.ClassName=="Sound" then
            cheat.utility.apply_sound(self)
        end
        if method=="GetAttribute" then
            local attribute = args[1]
            if attribute=="MuzzleVelocity" then
                local res = __namecall(self, unpack(args,1,argCount))
                if type(res) == "number" then coincide.current_bullet_velocity = res end
                return res
            end
            if silent_aim.nospread and attribute=="AccuracyDeviation" then return 0 end
            if coincide.resolve_pitch and attribute=="UpAngle" then return 0 end
            if coincide.force_ads and attribute=="BlockADS" then return false end
            if coincide.remove_weight and (attribute=="MovementModifer" or attribute=="GearWeight") then return 0 end
            if S.norecoil and (attribute=="Recoil" or attribute=="HRecoilMod" or attribute=="VRecoilMod") then return 0 end
            if silent_aim.enabled and not manip_stats_reading then
                if attribute=="ProjectileDrop" then return 0 end
                if attribute=="Drag"           then return 0 end
            end
        end
        if method=="InvokeServer" and self.Name=="FireProjectile" then
            if silent_aim then silent_aim._exact_fire_tick=tick() end
            local is_empty   = false
            local weapon_name= get_local_weapon_mm()
            if weapon_name~="None" then
                local rpplrs_mm = ReplicatedStorage:FindFirstChild("Players")
                local rpinv_mm  = rpplrs_mm and rpplrs_mm:FindFirstChild(LocalPlayer.Name) and rpplrs_mm[LocalPlayer.Name]:FindFirstChild("Inventory")
                local inv_weapon= rpinv_mm and rpinv_mm:FindFirstChild(weapon_name)
                if inv_weapon and inv_weapon:FindFirstChild("SettingsModule") then
                    local magazine  = inv_weapon:FindFirstChild("Attachments") and inv_weapon.Attachments:FindFirstChild("Magazine") and inv_weapon.Attachments.Magazine:FindFirstChildOfClass("StringValue")
                    local loadedammo= magazine and magazine:FindFirstChild("ItemProperties") and magazine.ItemProperties:FindFirstChild("LoadedAmmo")
                    local ammo_count= 0
                    if loadedammo then
                        if loadedammo:IsA("Folder") then ammo_count=#loadedammo:GetChildren()
                        else ammo_count=loadedammo:GetAttribute("LoadedAmmo") or loadedammo:GetAttribute("Ammo") or 0 end
                    end
                    if not magazine or ammo_count<=0 then is_empty=true end
                end
            end
            if is_empty then return end
            -- packet claims carry their own validated direction/timing; the hook must
            -- not re-aim them, that mismatch is what produced invalid claims
            local _packet_claim = silent_aim._packet_claim
            silent_aim._packet_claim = nil
            local real_orig     = Camera.CFrame.p
            local origin_spoofed= false
            if not _packet_claim and silent_aim.corner_shoot and silent_aim.manipulated_origin then
                real_orig=silent_aim.manipulated_origin; origin_spoofed=true
            elseif cheat.freecam_enabled then
                local char=LocalPlayer.Character; if char and char:FindFirstChild("Head") then real_orig=char.Head.Position; origin_spoofed=true end
            end
            if not _packet_claim and origin_spoofed and (silent_aim.enabled or coincide.ragebot) and silent_aim.target_part and silent_aim.target_part.Parent and manip_shot_feasible(real_orig, silent_aim.target_part.Position, silent_aim.target_part.Parent) then
                local _aim_part = silent_aim.target_part
                args[1] = (_aim_part.Position - real_orig).Unit
            elseif not _packet_claim and origin_spoofed and cheat.freecam_enabled then
                local hit_pos = Mouse.Hit.Position
                args[1] = (hit_pos - real_orig).Unit
            end
            if not _packet_claim and (silent_aim.enabled or coincide.ragebot) and silent_aim.instant and silent_aim.target_part then
                -- drag-aware travel time at the weapon's real muzzle velocity; a
                -- hardcoded/underestimated speed makes the claimed fire time wrong
                -- and the server applies the hit late
                local dist=(silent_aim.target_part.Position-real_orig).Magnitude
                args[3]=tick()-manip_travel_time(dist)
            end
            -- tracer for EVERY fired bullet, auto or manual. manipulated shots draw a
            -- smooth curved arc through the peek origin so the bend is visible.
            if silent_aim.tracer and (silent_aim.enabled or coincide.ragebot) and silent_aim.target_part and silent_aim.target_part.Parent then
                local _vp = Camera and Camera:FindFirstChild("ViewModel") and Camera.ViewModel:FindFirstChild("AimPart")
                local t_from = _vp and _vp.Position or real_orig
                local t_dest = silent_aim.target_part.Position
                local via = (silent_aim.manipulated and silent_aim.manipulated_origin) and silent_aim.manipulated_origin or nil
                draw_arc_tracer(t_from, via, t_dest, silent_aim.tracer_color, silent_aim.tracer_color2 or silent_aim.tracer_color, silent_aim.tracer_thickness)
            end
            setnamecallmethod(methodstr); return __namecall(self, unpack(args,1,argCount))
        end
        if method=="Raycast" then
            if args[3] and M.internal_rparams and M.internal_rparams[args[3]] then setnamecallmethod(methodstr); return __namecall(self, unpack(args,1,argCount)) end
            local origin = args[1]
            local dir_vec = args[2]
            local rp = args[3]
            if typeof(origin)=="Vector3" and typeof(dir_vec)=="Vector3" then
                if cheat.freecam_enabled then
                    local char=LocalPlayer.Character; if char and char:FindFirstChild("Head") then origin=char.Head.Position; args[1]=origin end
                end
                local is_weapon_ray = typeof(rp)=="RaycastParams" and rp.CollisionGroup=="WeaponRay"
                if is_weapon_ray and (silent_aim.enabled or coincide.ragebot) and silent_aim.target_part then
                    local hitpart = silent_aim.target_part
                    if hitpart and hitpart.Parent then
                        local use_ug    = silent_aim.ug_shoot and silent_aim.ug_active and silent_aim.ug_origin ~= nil and not silent_aim.isvisible
                        local use_manip = (not use_ug) and silent_aim.corner_shoot and silent_aim.manipulated and silent_aim.manipulated_origin ~= nil and not silent_aim.isvisible
                        local wall_ready = (coincide.autowall or silent_aim.testwallbang)
                            and manip_shot_feasible(origin, hitpart.Position, hitpart.Parent)
                        local can_hit = silent_aim.isvisible or (use_manip and silent_aim.manip_shot_ok ~= false) or use_ug or wall_ready
                        if can_hit then
                            local surf_pos, surf_norm = ray_obb_surface(origin, hitpart)
                            local to_surf = surf_pos - origin
                            local dist = to_surf.Magnitude
                            if silent_aim.instant or dist <= math.max(dir_vec.Magnitude * 1.45, 20) then
                                args[2] = to_surf
                                return { Instance = hitpart, Position = surf_pos, Normal = surf_norm, Material = hitpart.Material, Distance = dist }
                            elseif use_ug then
                                -- Let underground projectile climb cleanly out through ground/terrain without stopping in dirt
                                setnamecallmethod(methodstr)
                                local res = __namecall(self, unpack(args,1,argCount))
                                if res and res.Instance and not res.Instance:IsDescendantOf(hitpart.Parent) then
                                    local from_ug = (origin - silent_aim.ug_origin).Magnitude
                                    local mat = res.Material
                                    if res.Instance == workspace.Terrain or from_ug <= 16
                                        or mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass
                                        or mat == Enum.Material.Ground or mat == Enum.Material.Sand
                                        or mat == Enum.Material.Rock or mat == Enum.Material.Slate
                                        or mat == Enum.Material.Mud or mat == Enum.Material.Snow
                                        or mat == Enum.Material.Concrete or mat == Enum.Material.Asphalt then
                                        return nil
                                    end
                                end
                                return res
                            end
                        end
                    end
                end
            end
        end
        setnamecallmethod(methodstr); return __namecall(self, unpack(args,1,argCount))
    end)))
end

do
    local current_jitter_offset= Vector3.zero
    local fake_lag_CFrame       = nil
    local last_fake_lag_time    = 0
    local hrp_spoofed           = false

    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid")
        and LocalPlayer.Character.Humanoid.Health<=0 then
        cheat.is_dead_or_respawning = true
    end
    Library:Connect(LocalPlayer.CharacterAdded, function()
        cheat.is_dead_or_respawning=true
        hrp_spoofed=false
        cheat.real_CFrame=nil
        cheat._ug_vis_active=false
        cheat._ug_vis_surface_y=nil
        cheat._ug_vis_cam_y=nil
        cheat._ug_applied_x=0
        cheat._ug_applied_z=0
        cheat._ug_vis_until=0
        cheat._ug_cooldown_until=0
        cheat._ug_origin_offset=nil
        cheat._ug_fire_origin=nil
        cheat.invalidate_gun_cache()
        cheat.reset_target()
        if silent_aim then silent_aim._manip_synced_frames = 0; silent_aim._manip_hold_until = 0 end
        task.delay(0.5, function() cheat.is_dead_or_respawning=false end)
    end)

    function cheat.ug_release(cooldown)
        local was_active = cheat._ug_vis_active
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if was_active and root and cheat._ug_vis_surface_y then
            local real_x = root.Position.X - (cheat._ug_applied_x or 0)
            local real_z = root.Position.Z - (cheat._ug_applied_z or 0)
            local _, yaw = root.CFrame:ToOrientation()
            local lv = root.AssemblyLinearVelocity
            root.CFrame = CFrame.new(real_x, cheat._ug_vis_surface_y, real_z) * CFrame.Angles(0, yaw, 0)
            root.AssemblyLinearVelocity = Vector3.new(lv.X, 0, lv.Z)
            if cheat.real_CFrame then cheat.real_CFrame = root.CFrame end
        end
        cheat._ug_vis_active = false
        cheat._ug_vis_surface_y = nil
        cheat._ug_vis_cam_y = nil
        cheat._ug_origin_offset = nil
        cheat._ug_fire_origin = nil
        cheat._ug_vis_depth = nil
        cheat._ug_session_start = nil
        cheat._ug_vis_until = 0
        cheat._ug_applied_x, cheat._ug_applied_z = 0, 0
        if was_active then
            cheat._ug_cooldown_until = math.max(cheat._ug_cooldown_until or 0, tick() + (cooldown or 0.08))
        end
    end

    function cheat.ug_teleport_down(offset_or_depth, hold_sec)
        if not silent_aim.ug_shoot then return false, "feature disabled" end
        if cheat._input_focused == false then return false, "window lost focus" end
        if cheat.is_dead_or_respawning or cheat.is_flying_or_tp() then return false, "character state unavailable" end
        if not (cheat.has_equipped_gun and cheat.has_equipped_gun()) then return false, "equipped gun settings unavailable" end
        local now_t = tick()
        if now_t < (cheat._ug_cooldown_until or 0) then return false, "underground recovery cooldown" end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if not (hum and hrp and hum.Health > 0) then return false, "live character required" end

        local offset
        if typeof(offset_or_depth) == "Vector3" then
            offset = offset_or_depth
        elseif type(offset_or_depth) == "number" then
            offset = Vector3.new(0, -offset_or_depth, 0)
        else
            return false, "underground offset must be a Vector3 or depth"
        end
        if offset.X ~= offset.X or offset.Y ~= offset.Y or offset.Z ~= offset.Z
            or math.abs(offset.X) == math.huge or math.abs(offset.Y) == math.huge or math.abs(offset.Z) == math.huge
            or offset.Y > -2 or offset.Y < -10 or offset.Magnitude > 10.25 then
            return false, "underground offset outside validated 2–10 stud depth / 10.25 stud radius"
        end
        if cheat._ug_vis_active and now_t - (cheat._ug_session_start or now_t) > 0.32 then
            cheat.ug_release(0.16)
            return false, "underground session expired"
        end

        if not cheat._ug_vis_active then
            if hrp_spoofed and cheat.real_CFrame then
                hrp.CFrame = cheat.real_CFrame
                hrp_spoofed = false
            end
            local surface_origin = manip_get_base_origin(Camera)
            cheat._ug_vis_surface_y = hrp.Position.Y
            cheat._ug_vis_cam_y = surface_origin.Y
            cheat._ug_origin_offset = surface_origin - hrp.Position
            cheat._ug_applied_x, cheat._ug_applied_z = 0, 0
            cheat._ug_session_start = now_t
        end
        local shot_base = manip_get_base_origin(Camera)
        local real_x = hrp.Position.X - (cheat._ug_applied_x or 0)
        local real_z = hrp.Position.Z - (cheat._ug_applied_z or 0)
        cheat._ug_applied_x, cheat._ug_applied_z = offset.X, offset.Z
        cheat._ug_vis_depth = -offset.Y
        cheat._ug_vis_until = now_t + math.clamp(hold_sec or 0.14, 0.05, 0.20)
        local lv = hrp.AssemblyLinearVelocity
        local _, yaw = hrp.CFrame:ToOrientation()
        hrp.CFrame = CFrame.new(real_x + offset.X, cheat._ug_vis_surface_y + offset.Y, real_z + offset.Z) * CFrame.Angles(0, yaw, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(lv.X, 0, lv.Z)
        cheat._ug_vis_active = true
        cheat._ug_fire_origin = shot_base + offset
        silent_aim._exact_fire_tick = now_t
        return true, cheat._ug_fire_origin
    end

    function cheat.ug_update()
        if not cheat._ug_vis_active then return end
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local now_t = tick()
        local expired = now_t >= (cheat._ug_vis_until or 0) or now_t - (cheat._ug_session_start or now_t) > 0.35
        if not (hum and hrp and hum.Health > 0) or not silent_aim.ug_shoot
            or not cheat.has_equipped_gun() or cheat.is_dead_or_respawning
            or cheat._input_focused == false or cheat.is_flying_or_tp() or expired then
            cheat.ug_release()
            return
        end
        local _, yaw = hrp.CFrame:ToOrientation()
        local lv = hrp.AssemblyLinearVelocity
        hrp.CFrame = CFrame.new(hrp.Position.X, cheat._ug_vis_surface_y - cheat._ug_vis_depth, hrp.Position.Z) * CFrame.Angles(0, yaw, 0)
        hrp.AssemblyLinearVelocity = Vector3.new(lv.X, 0, lv.Z)
    end

    pcall(RunService.UnbindFromRenderStep, RunService, "UGShootRS")
    RunService:BindToRenderStep("UGShootRS", Enum.RenderPriority.Last.Value + 2, cheat.ug_update)


    Library:Connect(UserInputService.InputBegan, function(input, gp)
        if gp then return end
        if Window and Window.Visible then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            if not (cheat.has_equipped_gun and cheat.has_equipped_gun()) then return end
            
        end
    end)

    Library:Connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            if cheat._ug_vis_active and not (S.packetautoshoot or coincide.ragebot or silent_aim._trigger_held) then
                cheat._ug_vis_until = 0
            end
        end
    end)

    task.wait()
    pcall(RunService.UnbindFromRenderStep, RunService, "AADesyncRestore"); RunService:BindToRenderStep("AADesyncRestore", 0, function()
        if cheat._ug_vis_active then return end
        local active = (S.aa_enabled or S.fake_lag_enabled or silent_aim.corner_shoot) and not cheat.is_dead_or_respawning and not cheat.is_flying_or_tp()
        local char=LocalPlayer.Character
        local hrp=char and char:FindFirstChild("HumanoidRootPart")
        if not active then
            if hrp_spoofed and hrp and cheat.real_CFrame then
                local lv=hrp.AssemblyLinearVelocity; local av=hrp.AssemblyAngularVelocity
                hrp.CFrame=cheat.real_CFrame; hrp.AssemblyLinearVelocity=lv; hrp.AssemblyAngularVelocity=av
            end
            hrp_spoofed = false
            cheat.real_CFrame = nil
            if silent_aim then silent_aim._manip_synced_frames = 0 end
            return
        end
        if hrp and cheat.real_CFrame then
            local lv=hrp.AssemblyLinearVelocity; local av=hrp.AssemblyAngularVelocity
            hrp.CFrame=cheat.real_CFrame; hrp.AssemblyLinearVelocity=lv; hrp.AssemblyAngularVelocity=av
            hrp_spoofed = false
        end
    end)

    cheat.utility.new_heartbeat(function()
        if cheat._ug_vis_active then
            cheat.ug_update()
            return
        end
        local char=LocalPlayer.Character; if not char then hrp_spoofed=false; return end
        local hum=char:FindFirstChild("Humanoid"); local hrp=char:FindFirstChild("HumanoidRootPart")
        if not hum or not hrp then hrp_spoofed=false; return end
        if (not S.aa_enabled and not S.fake_lag_enabled and not silent_aim.corner_shoot) or cheat.is_dead_or_respawning or cheat.is_flying_or_tp() then
            if hrp_spoofed and cheat.real_CFrame then
                local lv=hrp.AssemblyLinearVelocity; local av=hrp.AssemblyAngularVelocity
                hrp.CFrame=cheat.real_CFrame; hrp.AssemblyLinearVelocity=lv; hrp.AssemblyAngularVelocity=av
            end
            hrp_spoofed = false
            cheat.real_CFrame = nil
            if silent_aim then silent_aim._manip_synced_frames = 0 end
            return
        end
        if hum.Health<=0 then cheat.is_dead_or_respawning=true; fake_lag_CFrame=nil; hrp_spoofed=false; return end
        pcall(function()
            if S.aa_enabled then
                hum.AutoRotate=false
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            end
            if not hrp_spoofed then
                cheat.real_CFrame = hrp.CFrame
            end
            if S.fake_lag_enabled then
                local _now_fl = tick()
                if _now_fl-last_fake_lag_time >= S.fake_lag_interval then
                    last_fake_lag_time = _now_fl
                    fake_lag_CFrame    = hrp.CFrame
                    if S.visualize_server_pos then
                        task.spawn(function()
                            local oldA=char.Archivable; char.Archivable=true; local ghost=char:Clone(); char.Archivable=oldA
                            if ghost then
                                ghost.Name="FakeLagGhost_ESP_IGNORE"
                                for _,v in pairs(ghost:GetDescendants()) do
                                    if v:IsA("BasePart") then v.Material=Enum.Material.ForceField;v.Color=S.visualize_color;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.Massless=true;v.Anchored=true;v.Transparency=S.visualize_transparency
                                    elseif v:IsA("Decal") or v:IsA("Texture") or v:IsA("Clothing") or v:IsA("Accessory") or v:IsA("Script") or v:IsA("LocalScript") or v:IsA("SurfaceAppearance") then v:Destroy() end
                                end
                                local gHrp=ghost:FindFirstChild("HumanoidRootPart"); local gHum=ghost:FindFirstChildOfClass("Humanoid"); if gHum then gHum:Destroy() end
                                ghost.Parent=workspace.Terrain; if gHrp then ghost:PivotTo(fake_lag_CFrame) end
                                local fade=0.5; local TweenService=game:GetService("TweenService"); local tweenInfo=TweenInfo.new(fade, Enum.EasingStyle.Linear)
                                for _,v in pairs(ghost:GetDescendants()) do if v:IsA("BasePart") then TweenService:Create(v,tweenInfo,{Transparency=1}):Play() end end
                                task.delay(fade, function() if ghost then ghost:Destroy() end end)
                            end
                        end)
                    end
                end
            else
                fake_lag_CFrame=nil
            end
            local Angle = -math.atan2(Camera.CFrame.LookVector.Z, Camera.CFrame.LookVector.X) + math.rad(-90)
            if S.aa_mode=="Random"     then Angle=-math.atan2(Camera.CFrame.LookVector.Z,Camera.CFrame.LookVector.X)+math.rad(90)+math.rad(math.random(-120,120))
            elseif S.aa_mode=="FlatRandom" then Angle=math.rad(math.random(0,360))
            elseif S.aa_mode=="Spin"   then Angle=-math.atan2(Camera.CFrame.LookVector.Z,Camera.CFrame.LookVector.X)+tick()*100%360
            elseif S.aa_mode=="Reverse"then Angle=-math.atan2(Camera.CFrame.LookVector.Z,Camera.CFrame.LookVector.X)+math.rad(90) end
            local Offset  = math.rad(S.aa_yaw_offset)
            local Angled  = CFrame.new(hrp.Position) * CFrame.Angles(0, Angle+Offset, 0)
            if (S.aa_mode=="Reverse" or S.aa_mode=="Random") and silent_aim and silent_aim.target_part then
                local ao=S.aa_mode=="Random" and math.rad(math.random(-120,120)) or 0
                Angled=CFrame.new(hrp.Position, silent_aim.target_part.Position)*CFrame.Angles(0,math.rad(180)+Offset+ao,0)
            end
            local pos_offset = S.aa_floor_clip and S._aa_floor_v3 or _aa_up_v3
            do
            if S.aa_custom_offset then
                local rx,ry,rz=math.random()-0.5,math.random()-0.5,math.random()-0.5
                local rand_dir=Vector3.new(rx,ry,rz)
                if rand_dir.Magnitude>0 then
                    _aa_custom_filter[1]=char
                    _aa_custom_rp.FilterDescendantsInstances=_aa_custom_filter
                    local dist_v=math.random()*S.aa_custom_offset_radius
                    local rayResult=workspace:Raycast(hrp.Position, rand_dir.Unit*dist_v, _aa_custom_rp)
                    if rayResult then pos_offset=pos_offset+(rand_dir.Unit*math.max(0,(rayResult.Position-hrp.Position).Magnitude-0.5))
                    else pos_offset=pos_offset+(rand_dir.Unit*dist_v) end
                end
            end
            local now_t = tick()
            local hold_until = silent_aim and silent_aim._manip_hold_until or 0
            local recently_shot = silent_aim and silent_aim._exact_fire_tick and ((now_t < hold_until) or (now_t - silent_aim._exact_fire_tick < 0.22))
            local corner_ready = silent_aim and silent_aim.corner_shoot and silent_aim.manipulated and silent_aim.manip_offset and silent_aim.manip_shot_ok ~= false and not silent_aim.isvisible and not silent_aim.ug_active
            local pre_sync_manip = corner_ready and (silent_aim.enabled or coincide.ragebot or S.packetautoshoot or silent_aim.triggerbot)
            local active_manip_offset = (recently_shot and silent_aim._shot_manip_offset) or (pre_sync_manip and silent_aim.manip_offset) or nil
            local base_hrp_pos = (cheat.real_CFrame and cheat.real_CFrame.Position) or hrp.Position
            local spoof_pos
            if active_manip_offset then
                spoof_pos = base_hrp_pos + active_manip_offset
                silent_aim._manip_synced_frames = (silent_aim._manip_synced_frames or 0) + 1
            else
                if silent_aim then silent_aim._manip_synced_frames = 0 end
                if S.fake_lag_enabled and fake_lag_CFrame then
                    spoof_pos = fake_lag_CFrame.Position + pos_offset
                else
                    spoof_pos = base_hrp_pos + pos_offset
                end
            end
            if active_manip_offset then
                if S.aa_enabled then
                    local _X,Y,_Z=Angled:ToOrientation()
                    hrp.CFrame=CFrame.new(spoof_pos)*CFrame.Angles(0,Y,0)
                else
                    hrp.CFrame=CFrame.new(spoof_pos)*CFrame.Angles(0,select(2,hrp.CFrame:ToOrientation()),0)
                end
                hrp_spoofed = true
            elseif S.aa_enabled then
                local _X,Y,_Z=Angled:ToOrientation()
                if S.aa_mode=="FlatRandom" then hrp.CFrame=CFrame.new(spoof_pos)*CFrame.Angles(0,Y,0)*CFrame.Angles(math.rad(90),0,0)
                else hrp.CFrame=CFrame.new(spoof_pos)*CFrame.Angles(0,Y,0) end
                hrp_spoofed = true
            elseif S.fake_lag_enabled and fake_lag_CFrame then
                hrp.CFrame=fake_lag_CFrame
                hrp_spoofed = true
            elseif S.fake_lag_enabled then
                hrp.CFrame=CFrame.new(spoof_pos)*CFrame.Angles(0,select(2,hrp.CFrame:ToOrientation()),0)
                hrp_spoofed = true
            end
            local pitch_to_send = S.aa_pitch_value
            if S.aa_mode=="FlatRandom" then
                pitch_to_send = 250
            elseif coincide.aa_pitch_mode == "Down" then
                pitch_to_send = -1
            elseif coincide.aa_pitch_mode == "Up" then
                pitch_to_send = 1
            elseif coincide.aa_pitch_mode == "Nod" then
                pitch_to_send = math.sin(tick() * 2)
            elseif coincide.aa_pitch_mode == "Random" then
                pitch_to_send = (math.random() * 2 - 1) * 0.5
            end
            local waist = char:FindFirstChild("Waist", true)
            if waist and waist:IsA("Motor6D") then
                if waist:GetAttribute("AstraWaistC0") == nil then waist:SetAttribute("AstraWaistC0", waist.C0) end
                local origC0 = waist:GetAttribute("AstraWaistC0")
                if S.aa_enabled and coincide.aa_visualize_pitch then
                    waist.C0 = origC0 * CFrame.Angles(math.clamp(pitch_to_send, -1, 1), 0, 0)
                else
                    waist.C0 = origC0
                end
            end
            ReplicatedStorage.Remotes.UpdateTilt:FireServer(pitch_to_send)
            end -- do
        end)
    end)
end

end
