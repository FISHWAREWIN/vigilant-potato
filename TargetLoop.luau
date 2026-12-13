-- Core/TargetLoop.luau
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
local manip_get_base_origin = Fn.manip_get_base_origin
local manip_refresh_pen_power = Fn.manip_refresh_pen_power
local manip_can_shoot_through = Fn.manip_can_shoot_through
local manip_get_root_velocity = Fn.manip_get_root_velocity
local manip_aim_solution = Fn.manip_aim_solution
local manip_shot_feasible = Fn.manip_shot_feasible
local manip_check_fire_result = Fn.manip_check_fire_result
local get_closest_target = Fn.get_closest_target

local available_random_parts = {"Head", "UpperTorso", "LowerTorso", "LeftUpperLeg", "RightUpperLeg", "LeftLowerArm", "RightLowerArm"}
local manip_fallback_parts = {
    "Head", "UpperTorso", "LowerTorso", "HumanoidRootPart",
    "RightUpperArm", "LeftUpperArm", "RightLowerArm", "LeftLowerArm",
    "RightUpperLeg", "LeftUpperLeg", "FaceHitBox"
}
local _hitbox_priority = {
    Head = 260, FaceHitBox = 240, HeadTopHitbox = 230,
    UpperTorso = 200, LowerTorso = 175, HumanoidRootPart = 160,
    RightUpperArm = 135, LeftUpperArm = 135,
    RightLowerArm = 115, LeftLowerArm = 115,
    RightUpperLeg = 105, LeftUpperLeg = 105,
    CollisionPilot = 260, Mi24_Prop_M = 200,
}
local corner_shoot_params = RaycastParams.new()
corner_shoot_params.FilterType = Enum.RaycastFilterType.Exclude
corner_shoot_params.CollisionGroup = "WeaponRay"
corner_shoot_params.IgnoreWater = true
local ug_noterrain_params = RaycastParams.new()
ug_noterrain_params.FilterType = Enum.RaycastFilterType.Exclude
ug_noterrain_params.CollisionGroup = "WeaponRay"
ug_noterrain_params.IgnoreWater = true
local corner_shoot_filter = {nil, nil, nil}
local ug_noterrain_filter = {nil, nil, nil, nil}
local _cached_dirs    = nil
local _cached_dir_cf  = nil
local _cached_to_dir  = nil
local _cached_nocollision = workspace:FindFirstChild("NoCollision")
local _ug_scan_next   = 0
local _fb_vis_next    = 0
local _fb_vis_target  = nil
local _fb_vis_part    = nil
local _fast_fb_parts  = {"UpperTorso", "LowerTorso", "RightUpperArm", "LeftUpperArm", "HumanoidRootPart"}
local random_part_timer = tick()

cheat._target_update = LPH_JIT_MAX(function(delta)
    if silent_aim.random_part and tick() - random_part_timer > (1 / 50) then
        random_part_timer = tick()
        silent_aim.part = available_random_parts[math.random(1, #available_random_parts)]
    end

    -- Only scan for a target when something actually consumes one. When idle
    -- (aim/triggerbot/tpkill/packet-shoot/inv-viewer/crosshair-status all off and
    -- AA isn't facing a target) this skips a full per-frame players+NPC scan with a
    -- WorldToViewportPoint per candidate — the biggest idle-CPU cost in the loop.
    local need_target = silent_aim.enabled
        or coincide.ragebot
        or silent_aim.triggerbot
        or silent_aim.corner_shoot
        or silent_aim.ug_shoot
        or S.packetautoshoot
        or S.tpkill_enabled
        or silent_aim.crosshair_status
        or silent_aim.indicator
        or silent_aim.target_line
        or Library.Flags.inv_on
        or (S.aa_enabled and (S.aa_mode == "Reverse" or S.aa_mode == "Random"))
    if not need_target or Window.Visible or cheat._input_focused == false then
        cheat.reset_target()
        return
    end

    -- resolve pending fire claims against real HP drops (invalid feedback / backoff)
    manip_check_fire_result()

    local indtxt = ""
    silent_aim.target_part, silent_aim.is_npc = get_closest_target(silent_aim.fov, silent_aim.fov_size, silent_aim.part, silent_aim.target_npc, silent_aim.target_heli)
    -- velocity lead refresh: only when the target changes or every 0.15s
    if silent_aim.target_part ~= M.last_vel_target or tick() - M.last_vel_t > 0.15 then
        M.last_vel_target = silent_aim.target_part
        M.last_vel_t = tick()
        silent_aim.aim_vel = manip_get_root_velocity(silent_aim.target_part and silent_aim.target_part.Parent)
    end

    silent_aim.manipulated = false
    local old_origin = silent_aim.manipulated_origin
    local old_hop = silent_aim.manip_hop
    local old_ug_origin = silent_aim.ug_origin
    silent_aim.manipulated_origin = nil
    silent_aim.manip_offset = nil
    silent_aim.manip_hop = nil
    silent_aim.ug_active = false
    silent_aim.ug_origin = nil
    silent_aim.ug_offset = nil
    if silent_aim.target_part then
        local tp_active = S.tpkill_enabled
        local camera = workspace.CurrentCamera
        if (silent_aim.corner_shoot or silent_aim.ug_shoot or silent_aim.auto_hitbox) and not tp_active and camera then
            local hitpart = silent_aim.target_part
            local base_pos = manip_get_base_origin(camera)
            local target_pos = hitpart.Position
            local char_model = hitpart.Parent
            table.clear(M.candidates)
            manip_refresh_pen_power()
            M.pen_checks = 0
            table.clear(corner_shoot_filter)
            if LocalPlayer.Character then corner_shoot_filter[#corner_shoot_filter + 1] = LocalPlayer.Character end
            corner_shoot_filter[#corner_shoot_filter + 1] = camera
            if not _cached_nocollision or not _cached_nocollision.Parent then _cached_nocollision = workspace:FindFirstChild("NoCollision") end
            if _cached_nocollision then corner_shoot_filter[#corner_shoot_filter + 1] = _cached_nocollision end
            corner_shoot_params.FilterDescendantsInstances = corner_shoot_filter

            local function has_clear_los(origin, dest_part, model, allow_penetration)
                local los_dir = dest_part.Position - origin
                if los_dir.Magnitude <= 0 then return false end
                local res = workspace:Raycast(origin, los_dir, corner_shoot_params)
                if not res then return true end
                if res.Instance and res.Instance:IsDescendantOf(model) then return true end
                if allow_penetration == nil then
                    allow_penetration = coincide.autowall or silent_aim.testwallbang
                end
                if allow_penetration and M.pen_power > 0 then
                    return manip_shot_feasible(origin, dest_part.Position, model)
                end
                return false
            end

            local direct_vis = has_clear_los(base_pos, hitpart, char_model, false)
            if not direct_vis and silent_aim.auto_hitbox and char_model then
                -- Verify last known exposed hitbox in 1 raycast; full 5-part scan throttled to 10 Hz
                if _fb_vis_target == char_model and _fb_vis_part and _fb_vis_part.Parent == char_model and has_clear_los(base_pos, _fb_vis_part, char_model, false) then
                    silent_aim.target_part = _fb_vis_part
                    hitpart = _fb_vis_part
                    target_pos = _fb_vis_part.Position
                    direct_vis = true
                elseif tick() >= _fb_vis_next then
                    _fb_vis_next = tick() + 0.10
                    _fb_vis_target = char_model
                    _fb_vis_part = nil
                    for _, fb_name in ipairs(_fast_fb_parts) do
                        if fb_name ~= hitpart.Name then
                            local fb = char_model:FindFirstChild(fb_name)
                            if fb and fb:IsA("BasePart") and has_clear_los(base_pos, fb, char_model, false) then
                                _fb_vis_part = fb
                                silent_aim.target_part = fb
                                hitpart = fb
                                target_pos = fb.Position
                                direct_vis = true
                                break
                            end
                        end
                    end
                end
            else
                _fb_vis_part = nil
            end

            if direct_vis then
                silent_aim.isvisible = true
            elseif silent_aim.corner_shoot or silent_aim.ug_shoot then
                silent_aim.isvisible = false
                local found_origin, found_hop = nil, nil
                local resolved_part = hitpart
                local max_dist = math.max(1, silent_aim.corner_shoot_dist or 10)

                    -- Verify cached corner origin every frame (when corner_shoot is enabled)
                    if silent_aim.corner_shoot and old_origin and old_origin ~= old_ug_origin and old_hop then
                        local h1 = old_hop - base_pos
                        local h2 = old_origin - old_hop
                        if h1.Magnitude > 0.05 and h1.Magnitude <= max_dist + 0.1
                            and h2.Magnitude > 0.05 and h2.Magnitude <= max_dist + 0.1
                            and (target_pos - old_origin).Magnitude < 600
                            and not workspace:Raycast(base_pos, h1, corner_shoot_params)
                            and not workspace:Raycast(old_hop, h2, corner_shoot_params) then
                            if has_clear_los(old_origin, hitpart, char_model) then
                                found_origin, found_hop = old_origin, old_hop
                            else
                                for _, fb_name in ipairs(manip_fallback_parts) do
                                    local fb = char_model and char_model:FindFirstChild(fb_name)
                                    if fb and fb:IsA("BasePart") and has_clear_los(old_origin, fb, char_model) then
                                        found_origin, found_hop = old_origin, old_hop
                                        resolved_part = fb
                                        break
                                    end
                                end
                            end
                        end
                    elseif silent_aim.corner_shoot and old_origin and old_origin ~= old_ug_origin then
                        local offset = old_origin - base_pos
                        local omag = offset.Magnitude
                        if omag > 0.05 and omag <= max_dist + 0.1 and (target_pos - old_origin).Magnitude < 600 then
                            local cam_res = workspace:Raycast(base_pos, offset, corner_shoot_params)
                            if not cam_res then
                                if has_clear_los(old_origin, hitpart, char_model) then
                                    found_origin = old_origin
                                else
                                    for _, fb_name in ipairs(manip_fallback_parts) do
                                        local fb = char_model and char_model:FindFirstChild(fb_name)
                                        if fb and fb:IsA("BasePart") and has_clear_los(old_origin, fb, char_model) then
                                            found_origin = old_origin
                                            resolved_part = fb
                                            break
                                        end
                                    end
                                end
                            end
                        end
                    end

                    if silent_aim.corner_shoot and not found_origin and tick() >= M.scan_next then
                        M.scan_next = tick() + 0.12
                        -- Build ~26-direction 3D corner-peek sphere, re-sorted when camera or target shifts >5 deg
                        local cam_cf = camera.CFrame
                        local to_target_dir = (target_pos - base_pos).Unit
                        if not _cached_dirs or not _cached_dir_cf or not _cached_to_dir
                            or coincide.ug_manip_dirty
                            or math.abs(_cached_dir_cf.RightVector:Dot(cam_cf.RightVector)) < 0.996
                            or _cached_to_dir:Dot(to_target_dir) < 0.996 then
                            coincide.ug_manip_dirty = false
                            local right = cam_cf.RightVector
                            local up    = cam_cf.UpVector
                            local fwd   = to_target_dir
                            _cached_dirs = {
                                right, -right, up, -up,
                                (right + up).Unit,  (-right + up).Unit,
                                (right - up).Unit,  (-right - up).Unit,
                                (right + fwd * 0.65).Unit, (-right + fwd * 0.65).Unit,
                                (right - fwd * 0.35).Unit, (-right - fwd * 0.35).Unit,
                                (up + fwd * 0.65).Unit,    (-up + fwd * 0.5).Unit,
                                (right + up * 0.6 + fwd * 0.5).Unit,  (-right + up * 0.6 + fwd * 0.5).Unit,
                                (right - up * 0.4 + fwd * 0.5).Unit,  (-right - up * 0.4 + fwd * 0.5).Unit,
                                (right * 0.4 + fwd * 0.9).Unit,       (-right * 0.4 + fwd * 0.9).Unit,
                                (up * 0.45 + fwd * 0.85).Unit,        (right * 0.7 + up * 0.7 + fwd * 0.35).Unit,
                                -- lateral-heavy set: slides along wall faces where thick cover blocks the direct line
                                (right * 1.4 + up * 0.35).Unit,       (-right * 1.4 + up * 0.35).Unit,
                                (right * 1.4 - up * 0.35).Unit,       (-right * 1.4 - up * 0.35).Unit,
                            }
                            if coincide.ug_manip then
                                local down = -up
                                table.insert(_cached_dirs, (right * 0.6 + down * 0.8).Unit)
                                table.insert(_cached_dirs, (-right * 0.6 + down * 0.8).Unit)
                                table.insert(_cached_dirs, (down + fwd * 0.5).Unit)
                                table.insert(_cached_dirs, (down * 0.9 + right * 0.3).Unit)
                                table.insert(_cached_dirs, (down * 0.9 - right * 0.3).Unit)
                            end
                            table.sort(_cached_dirs, function(a, b)
                                return a:Dot(to_target_dir) > b:Dot(to_target_dir)
                            end)
                            _cached_dir_cf = cam_cf
                            _cached_to_dir = to_target_dir
                        end

                        local raw_dirs = _cached_dirs
                        local n_dirs = #raw_dirs
                        local scan_steps = {}
                        local step_list = { 0.5, 1.0, 1.75, 2.5, 3.5, 5.0, 7.0, 9.0, max_dist }
                        for _, sd in ipairs(step_list) do
                            if sd <= max_dist and scan_steps[#scan_steps] ~= sd then
                                scan_steps[#scan_steps + 1] = sd
                            end
                        end
                        if scan_steps[#scan_steps] ~= max_dist then
                            scan_steps[#scan_steps + 1] = max_dist
                        end

                        if coincide.manip_scan_model ~= char_model or coincide.manip_scan_dirs ~= raw_dirs
                            or coincide.manip_scan_distance ~= max_dist then
                            coincide.manip_scan_model = char_model
                            coincide.manip_scan_dirs = raw_dirs
                            coincide.manip_scan_distance = max_dist
                            coincide.manip_scan_cursors = {}
                        end
                        local scan_rays = 0
                        local function scan_part(dest_part, steps_to_use, candidate_budget)
                            local total = #steps_to_use * n_dirs
                            if total == 0 then return nil end
                            local state = coincide.manip_scan_cursors[dest_part]
                            if not state or state.total ~= total then
                                state = { total = total, next_index = 1 }
                                coincide.manip_scan_cursors[dest_part] = state
                            end
                            local count = math.min(total, candidate_budget, 90 - scan_rays)
                            for _ = 1, count do
                                local index = state.next_index
                                state.next_index = index % total + 1
                                scan_rays = scan_rays + 1
                                local d = steps_to_use[math.floor((index - 1) / n_dirs) + 1]
                                local dir = raw_dirs[(index - 1) % n_dirs + 1]
                                local offset = dir * d
                                local origin = base_pos + offset
                                local cam_res = workspace:Raycast(base_pos, offset, corner_shoot_params)
                                if not cam_res then
                                    local los_ok = has_clear_los(origin, dest_part, char_model)
                                    if not los_ok and #M.candidates < 6 then
                                        M.candidates[#M.candidates + 1] = origin
                                    end
                                    if los_ok then
                                        local buf_d = math.min(d + 0.45, max_dist)
                                        if buf_d > d then
                                            local buf_offset = dir * buf_d
                                            local buf_origin = base_pos + buf_offset
                                            local buf_res = workspace:Raycast(base_pos, buf_offset, corner_shoot_params)
                                            if not buf_res and has_clear_los(buf_origin, dest_part, char_model) then
                                                return buf_origin
                                            end
                                        end
                                        return origin
                                    end
                                end
                            end
                            return nil
                        end

                        found_origin = scan_part(hitpart, scan_steps, 48)
                        if not found_origin and char_model and scan_rays < 90 then
                            local fb_steps = { math.min(3.5, max_dist), max_dist }
                            for _, fb_name in ipairs(_fast_fb_parts) do
                                if fb_name ~= hitpart.Name and scan_rays < 90 then
                                    local fb = char_model:FindFirstChild(fb_name)
                                    if fb and fb:IsA("BasePart") then
                                        local fb_origin = scan_part(fb, fb_steps, 8)
                                        if fb_origin then
                                            found_origin = fb_origin
                                            resolved_part = fb
                                            break
                                        end
                                    end
                                end
                            end
                        end

                        -- Deep (2-hop) manipulation: bounded scan on UpperTorso/primary hitpart only
                        if not found_origin and #M.candidates > 0 and tick() >= M.deep_next then
                            M.deep_next = tick() + 0.30
                            local deep_steps = { 1.0, 2.0 }
                            local deep_dirs = math.min(n_dirs, 6)
                            local fb_torso = char_model and char_model:FindFirstChild("UpperTorso")
                            for ci = 1, math.min(#M.candidates, 4) do
                                local hop = M.candidates[ci]
                                local done = false
                                for _, d in ipairs(deep_steps) do
                                    for _di = 1, deep_dirs do
                                        local dir = raw_dirs[_di]
                                        local off = dir * d
                                        if not workspace:Raycast(hop, off, corner_shoot_params) then
                                            local p2 = hop + off
                                            if (p2 - base_pos).Magnitude <= max_dist + 0.1 then
                                                if has_clear_los(p2, hitpart, char_model) then
                                                    found_origin, found_hop = p2, hop
                                                    done = true
                                                elseif fb_torso and fb_torso ~= hitpart and has_clear_los(p2, fb_torso, char_model) then
                                                    found_origin, found_hop, resolved_part = p2, hop, fb_torso
                                                    done = true
                                                end
                                            end
                                        end
                                        if done then break end
                                    end
                                    if done then break end
                                end
                                if done then break end
                            end
                        end
                    end

                    -- Predictive Underground Calculator: pre-computes best spot while holding a gun (only teleports when Mouse1/shooting)
                    local ug_found_origin = nil
                    local ug_resolved_part = hitpart
                    local ug_armed = silent_aim.ug_shoot and (cheat.has_equipped_gun and cheat.has_equipped_gun())
                    if not found_origin and ug_armed then
                        table.clear(ug_noterrain_filter)
                        if LocalPlayer.Character then ug_noterrain_filter[#ug_noterrain_filter + 1] = LocalPlayer.Character end
                        ug_noterrain_filter[#ug_noterrain_filter + 1] = camera
                        if _cached_nocollision then ug_noterrain_filter[#ug_noterrain_filter + 1] = _cached_nocollision end
                        ug_noterrain_filter[#ug_noterrain_filter + 1] = workspace.Terrain
                        ug_noterrain_params.FilterDescendantsInstances = ug_noterrain_filter

                        local function is_terrain_mat(mat)
                            return mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass
                                or mat == Enum.Material.Ground or mat == Enum.Material.Sand
                                or mat == Enum.Material.Rock or mat == Enum.Material.Slate
                                or mat == Enum.Material.Mud or mat == Enum.Material.Snow
                                or mat == Enum.Material.Pebble or mat == Enum.Material.Basalt
                                or mat == Enum.Material.Concrete or mat == Enum.Material.Asphalt
                        end

                        -- Returns (ok, tier): 3=pure clear ray, 2=terrain-stepped clear, 1=terrain+pen
                        local function ug_has_los(ug_pos, dest_part, model)
                            local los_dir = dest_part.Position - ug_pos
                            local los_len = los_dir.Magnitude
                            if los_len <= 0.05 then return false, 0 end
                            local los_unit = los_dir / los_len
                            local res = workspace:Raycast(ug_pos, los_dir, corner_shoot_params)
                            if not res then return true, 3 end
                            if res.Instance and res.Instance:IsDescendantOf(model) then return true, 3 end
                            local nt_res = workspace:Raycast(ug_pos, los_dir, ug_noterrain_params)
                            if not nt_res then return true, 2 end
                            if nt_res.Instance and nt_res.Instance:IsDescendantOf(model) then return true, 2 end
                            if nt_res.Distance <= 16 or is_terrain_mat(nt_res.Material) then
                                local step_start = nt_res.Position + los_unit * 0.35
                                local rem = dest_part.Position - step_start
                                if rem.Magnitude > 0.1 then
                                    local res2 = workspace:Raycast(step_start, rem, ug_noterrain_params)
                                    if not res2 or (res2.Instance and res2.Instance:IsDescendantOf(model)) then return true, 2 end
                                    if is_terrain_mat(res2.Material) and res2.Distance <= 25 then
                                        local step2 = res2.Position + los_unit * 0.35
                                        local rem2 = dest_part.Position - step2
                                        if rem2.Magnitude > 0.1 then
                                            local res3 = workspace:Raycast(step2, rem2, ug_noterrain_params)
                                            if not res3 or (res3.Instance and res3.Instance:IsDescendantOf(model)) then return true, 2 end
                                        end
                                    elseif M.pen_power > 0 and manip_can_shoot_through(res2, los_unit, M.pen_power) then
                                        return true, 1
                                    end
                                end
                            elseif M.pen_power > 0 and manip_can_shoot_through(nt_res, los_unit, M.pen_power) then
                                return true, 1
                            end
                            return false, 0
                        end

                        local ug_parts = { hitpart }
                        if silent_aim.auto_hitbox and char_model then
                            for _, fb_name in ipairs(_fast_fb_parts) do
                                if #ug_parts >= 4 then break end
                                if fb_name ~= hitpart.Name then
                                    local fb = char_model:FindFirstChild(fb_name)
                                    if fb and fb:IsA("BasePart") then ug_parts[#ug_parts + 1] = fb end
                                end
                            end
                        end

                        local ug_max = math.clamp(silent_aim.ug_depth or 10, 2, 10)
                        if old_ug_origin and (old_ug_origin - base_pos).Magnitude <= 10.25
                            and old_ug_origin.Y <= base_pos.Y - 2 and old_ug_origin.Y >= base_pos.Y - ug_max
                            and (target_pos - old_ug_origin).Magnitude < 600 then
                            for _, part in ipairs(ug_parts) do
                                local ok_los, tier = ug_has_los(old_ug_origin, part, char_model)
                                if ok_los then
                                    ug_found_origin = old_ug_origin
                                    ug_resolved_part = part
                                    break
                                end
                            end
                        end

                        if not ug_found_origin and tick() >= _ug_scan_next then
                            _ug_scan_next = tick() + 0.12
                            local d1 = math.max(2, math.round(ug_max * 0.45 * 2) / 2)
                            local d2 = math.max(2, math.round(ug_max * 0.75 * 2) / 2)
                            local ug_steps = (d1 < ug_max - 0.5) and { d1, d2, ug_max } or { ug_max }

                            local right_vec = camera.CFrame.RightVector
                            local lat_offsets = { Vector3.zero, right_vec * 1.5, -right_vec * 1.5 }

                            local best_score = -math.huge
                            for _, d in ipairs(ug_steps) do
                                for _, lat in ipairs(lat_offsets) do
                                    local cand = base_pos + lat - Vector3.new(0, d, 0)
                                    local off_mag = (cand - base_pos).Magnitude
                                    if off_mag <= 10.25 then
                                        for _, part in ipairs(ug_parts) do
                                            local ok_los, tier = ug_has_los(cand, part, char_model)
                                            if ok_los then
                                                local margin_bonus = (d + 0.5 <= ug_max) and 80 or 0
                                                local score = (tier * 400) + (_hitbox_priority[part.Name] or 90) + margin_bonus - (off_mag * 14)
                                                if score > best_score then
                                                    best_score = score
                                                    ug_found_origin = cand
                                                    ug_resolved_part = part
                                                end
                                                if tier >= 2 then break end
                                            end
                                        end
                                    end
                                    if best_score >= 900 then break end
                                end
                                if best_score >= 900 then break end
                            end
                        end
                    end

                    if found_origin then
                        silent_aim.manipulated = true
                        silent_aim.manipulated_origin = found_origin
                        silent_aim.manip_offset = found_origin - base_pos
                        silent_aim.manip_hop = found_hop
                        silent_aim.target_part = resolved_part
                        -- validate shot trajectory from the ACTUAL manipulated origin
                        if old_origin ~= found_origin or coincide.manip_feas_part ~= resolved_part or tick() >= M.feas_next then
                            coincide.manip_feas_part = resolved_part
                            M.feas_next = tick() + 0.2
                            M.pen_checks = 0
                            silent_aim.manip_shot_ok = manip_shot_feasible(found_origin, resolved_part.Position, char_model)
                        end
                    elseif ug_found_origin then
                        silent_aim.ug_active = true
                        silent_aim.ug_origin = ug_found_origin
                        silent_aim.ug_offset = ug_found_origin - base_pos
                        silent_aim.manipulated = true
                        silent_aim.manipulated_origin = ug_found_origin
                        silent_aim.manip_offset = ug_found_origin - base_pos
                        silent_aim.target_part = ug_resolved_part
                        silent_aim.manip_shot_ok = true
                    else
                        silent_aim.manipulated_origin = nil
                        silent_aim.manip_offset = nil
                        silent_aim.manip_hop = nil
                        silent_aim.manip_shot_ok = nil
                    end
            else
                silent_aim.isvisible = false
            end
        else
            silent_aim.isvisible = cheat.utility.is_visible(Camera.CFrame, silent_aim.target_part.Parent, silent_aim.target_part) or false
        end
    else
        silent_aim.isvisible = false
    end

    if silent_aim.crosshair_status then
        if silent_aim.target_part then
            local _tag = silent_aim.ug_active and " (undershoot)" or (silent_aim.manipulated and " (manipulated)" or (silent_aim.is_npc and " (ai)" or ""))
            silent_aim.indicator_text = silent_aim.target_part.Parent.Name.._tag
        else
            silent_aim.indicator_text = ""
        end
    end

    silent_aim._snapshot_tick = tick()
    if S.packetautoshoot and cheat.shoot_weapon_packet then
        cheat.shoot_weapon_packet(silent_aim.isvisible, S.shootspeed, S.packetpred, S.packetscan, S.packetthruscan)
    end

    local triggerable = silent_aim.isvisible
    if (silent_aim.triggerbot_manipulation or silent_aim.ug_shoot) and (silent_aim.manipulated_origin ~= nil or silent_aim.ug_origin ~= nil) and silent_aim.manip_shot_ok ~= false then
        triggerable = true
    end
    if silent_aim.triggerbot and not triggerable then
        local alt_part, alt_npc = get_closest_target(silent_aim.fov, silent_aim.fov_size, silent_aim.part, silent_aim.target_npc, silent_aim.target_heli, true, silent_aim.triggerbot_manipulation or silent_aim.ug_shoot, (silent_aim.ug_active and silent_aim.ug_origin) or silent_aim.manipulated_origin)
        if alt_part then
            local alt_origin = (silent_aim.ug_active and silent_aim.ug_origin) or silent_aim.manipulated_origin
            local alt_was_ug = silent_aim.ug_active
            local alt_hop = silent_aim.manip_hop
            local alt_visible = cheat.utility.is_visible(Camera.CFrame, alt_part.Parent, alt_part)
            local alt_velocity = manip_get_root_velocity(alt_part.Parent)
            local alt_feasible = false
            if not alt_visible and alt_origin then
                M.pen_checks = 0
                local alt_aim = manip_aim_solution(alt_origin, alt_part.Position, alt_velocity)
                alt_feasible = manip_shot_feasible(alt_origin, alt_aim, alt_part.Parent)
            end
            cheat.reset_target()
            silent_aim.target_part = alt_part
            silent_aim.is_npc = alt_npc
            silent_aim.isvisible = alt_visible
            silent_aim.aim_vel = alt_velocity
            M.last_vel_target, M.last_vel_t = alt_part, tick()
            if not alt_visible and alt_feasible then
                silent_aim.manipulated = true
                silent_aim.manipulated_origin = alt_origin
                silent_aim.manip_offset = alt_origin - manip_get_base_origin(Camera)
                silent_aim.manip_hop = alt_hop
                silent_aim.manip_shot_ok = true
                if alt_was_ug and silent_aim.ug_shoot then
                    silent_aim.ug_active = true
                    silent_aim.ug_origin = alt_origin
                    silent_aim.ug_offset = silent_aim.manip_offset
                end
            end
            silent_aim._snapshot_tick = tick()
            triggerable = alt_visible or alt_feasible
        end
    end

    if silent_aim.ug_active and tick() < (cheat._ug_cooldown_until or 0) then triggerable = false end
    local tp_tbot = S.tpkill_enabled and S.tpkill_autotbot
    if (silent_aim.triggerbot or tp_tbot) and cheat.can_auto_output() and silent_aim.target_part and triggerable then
        if not silent_aim._trigger_held then
            silent_aim._trigger_held = true
            if mouse1press then mouse1press() end
        end
    else
        cheat.stop_trigger()
    end
end)
cheat.utility.new_heartbeat(cheat._target_update)


Window:OnUnload(function()
	pcall(RunService.UnbindFromRenderStep, RunService, "CrazyChamsRS")
	pcall(RunService.UnbindFromRenderStep, RunService, "AADesyncRestore")
	pcall(RunService.UnbindFromRenderStep, RunService, "UGShootRS")
	pcall(RunService.UnbindFromRenderStep, RunService, "TPKillAutoLook")
	pcall(RunService.UnbindFromRenderStep, RunService, "UGResolverRS")
	pcall(cheat.stop_trigger)
	pcall(cheat.clear_pending_shot)
	pcall(function() cheat.ug_release(0) end)
	pcall(function() if cheat.EspLibrary and cheat.EspLibrary.__loaded then cheat.EspLibrary.unload() end end)
	pcall(function() if cheat.EspLibrary and cheat.EspLibrary.container then cheat.EspLibrary.container:Destroy() end end)
	pcall(function() if cheat.tpk_gui then cheat.tpk_gui:Destroy() end end)
	pcall(function() if cheat.inv_gui then cheat.inv_gui:Destroy() end end)
	pcall(function() if coincide.target_hud_gui then coincide.target_hud_gui:Destroy() end end)
	pcall(function()
		for _, g in pairs(coincide.dropped_world) do if g then g:Destroy() end end
		table.clear(coincide.dropped_world)
	end)
	pcall(function()
		local c = Players.LocalPlayer.Character
		local w = c and c:FindFirstChild("Waist", true)
		if w and w:IsA("Motor6D") and w:GetAttribute("AstraWaistC0") then
			w.C0 = w:GetAttribute("AstraWaistC0")
		end
	end)
	pcall(function() if S.fake_platform then S.fake_platform:Destroy() end end)
	pcall(function() if cheat.utility and cheat.utility.unload then cheat.utility.unload() end end)
	if shared.__AstraCtx == Ctx then shared.__AstraCtx = nil end
end)

do
    local ok, err = pcall(cheat.EspLibrary.load)
    if not ok then
        cheat.utility.report_error("ESP initialization", err)
        Window:Notify("ESP initialization failed; see diagnostics.", 6)
    end
end
Window:Notify("Astra.WTF loaded.", 4)

end
