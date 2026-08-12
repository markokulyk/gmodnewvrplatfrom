if SERVER then return end
vrmod.synthesis = vrmod.synthesis or {}
local cv_enabled = CreateClientConVar("vrmod_haptics_enabled", "1", true, FCVAR_ARCHIVE, "Enable material-based haptic feedback", 0, 1)
local cv_intensity = CreateClientConVar("vrmod_haptics_intensity", "1.0", true, FCVAR_ARCHIVE, "Global haptic intensity multiplier", 0, 2)
local HAPTIC_LEFT  = "vibration_left"
local HAPTIC_RIGHT = "vibration_right"
local FREQ_MIN     = 20    
local FREQ_MAX     = 300   
local DURATION_MIN = 0.03  
local DURATION_MAX = 0.25  
local DENSITY_MAX  = 8000  
local FORCE_MAX    = 500   
local COOLDOWN     = 0.03  
local EventEnvelope = {
    melee_hit    = { amplitude = 1.0,  duration = 1.0, min_amplitude = 0.30 },
    collision    = { amplitude = 0.8,  duration = 0.8, min_amplitude = 0.20 },
    pickup       = { amplitude = 0.8,  duration = 0.6, min_amplitude = 0.20 },
    drop         = { amplitude = 0.5,  duration = 0.5, min_amplitude = 0.15 },
    throw        = { amplitude = 0.7,  duration = 0.6, min_amplitude = 0.20 },
    wall_touch   = { amplitude = 0.6,  duration = 0.3, min_amplitude = 0.15 },
    entity_touch = { amplitude = 0.5,  duration = 0.4, min_amplitude = 0.15 },
    held_impact  = { amplitude = 0.9,  duration = 0.7, min_amplitude = 0.25 },
}
local lastHapticTime = {
    left  = 0,
    right = 0,
}
local hapticFunc = nil
local hapticFuncName = "none"
local ownFunctions = {}
local function DetectHapticFunction()
    if type(VRMOD_TriggerHaptic) == "function" then
        hapticFunc = VRMOD_TriggerHaptic
        hapticFuncName = "VRMOD_TriggerHaptic"
        return true
    end
    local candidates = {"TriggerHaptic", "triggerHaptic", "Haptic", "HapticPulse",
        "TriggerHapticVibration", "triggerHapticVibration", "hapticPulse"}
    for _, name in ipairs(candidates) do
        local fn = _G["VRMOD_" .. name]
        if type(fn) == "function" then
            hapticFunc = fn
            hapticFuncName = "VRMOD_" .. name
            return true
        end
    end
    for k, v in pairs(_G) do
        if type(k) == "string" and type(v) == "function" and k:sub(1, 6) == "VRMOD_" then
            if not ownFunctions[v] then
                local lower = k:lower()
                if lower:find("haptic") or lower:find("vibrat") or lower:find("rumble") then
                    hapticFunc = v
                    hapticFuncName = k
                    return true
                end
            end
        end
    end
    return false
end
local function RawTriggerHaptic(hand, duration, frequency, amplitude)
    if not hapticFunc then return false end
    if not g_VR or not g_VR.active then return false end
    local action = hand == "left" and HAPTIC_LEFT or HAPTIC_RIGHT
    local ok, err = pcall(hapticFunc, action, 0, duration, frequency, amplitude)
    if not ok then
        vrmod.logger.Warn("%s failed: %s", hapticFuncName, tostring(err))
        return false
    end
    return true
end
local function CheckCooldown(hand)
    local now = SysTime()
    if now - lastHapticTime[hand] < COOLDOWN then
        return false
    end
    lastHapticTime[hand] = now
    return true
end
function vrmod.synthesis.ComputeHapticSignal(desc, force)
    if not desc then
        return { duration = 0.1, frequency = 80, amplitude = 0.3 }
    end
    local density     = desc.density or 1000
    local friction    = desc.friction or 0.5
    local restitution = desc.restitution or 0.2
    local densityNorm = math.Clamp(density / DENSITY_MAX, 0, 1)
    local hardness = densityNorm * (1 - friction) * (0.5 + 0.5 * restitution)
    local frequency = FREQ_MIN + hardness * (FREQ_MAX - FREQ_MIN)
    local forceNorm = math.Clamp((force or 100) / FORCE_MAX, 0, 1)
    local amplitude = math.Clamp(forceNorm * (0.3 + 0.7 * restitution), 0.05, 1.0)
    local duration = DURATION_MAX - hardness * (DURATION_MAX - DURATION_MIN)
    return {
        duration  = duration,
        frequency = frequency,
        amplitude = amplitude,
        hardness  = hardness,
    }
end
local function ApplyEnvelope(signal, eventType)
    local env = EventEnvelope[eventType]
    if not env then return signal end
    local amp = signal.amplitude * env.amplitude
    if env.min_amplitude and amp < env.min_amplitude then
        amp = env.min_amplitude
    end
    return {
        duration  = signal.duration * env.duration,
        frequency = signal.frequency,
        amplitude = amp,
        hardness  = signal.hardness,
    }
end
local function FireHaptic(hand, signal, eventLabel)
    if not cv_enabled:GetBool() then return end
    if not CheckCooldown(hand) then return end
    local intensity = cv_intensity:GetFloat()
    local amp = math.Clamp(signal.amplitude * intensity, 0, 1)
    if amp < 0.01 then return end
    local ok = RawTriggerHaptic(hand, signal.duration, signal.frequency, amp)
    if ok then
        vrmod.logger.Debug("%s | hand=%s amp=%.3f freq=%.0fHz dur=%.3fs hard=%.3f",
            eventLabel or "event", hand, amp, signal.frequency, signal.duration, signal.hardness or 0)
    end
end
local function GetOrInferDescriptor(ent)
    if not IsValid(ent) then return nil end
    local desc = vrmod.synthesis.GetEntityDescriptor(ent)
    if desc then return desc end
    return vrmod.synthesis.InferDescriptor(ent)
end
local function DescriptorFromMatType(matType)
    if not matType then return nil end
    local mc = vrmod.synthesis.SourceToMaterialClass[matType]
    if not mc then return nil end
    local defaults = vrmod.synthesis.DefaultPhysProps[mc]
    if not defaults then return nil end
    return {
        density = defaults.density,
        friction = defaults.friction,
        restitution = defaults.restitution,
    }
end
local function GetHandForEntity(ent)
    if not IsValid(ent) or not g_VR then return nil end
    if g_VR.heldEntityLeft == ent then return "left" end
    if g_VR.heldEntityRight == ent then return "right" end
    return nil
end
if vrmod.Pickup then
    local originalPickup = vrmod.Pickup
    vrmod.Pickup = function(bLeftHand, bDrop, ...)
        if bDrop and cv_enabled:GetBool() then
            local hand = bLeftHand and "left" or "right"
            local heldKey = bLeftHand and "heldEntityLeft" or "heldEntityRight"
            local ent = g_VR and g_VR[heldKey]
            local desc = nil
            if IsValid(ent) then
                desc = GetOrInferDescriptor(ent)
            end
            local handVelFunc = bLeftHand
                and vrmod.GetLeftHandVelocityRelative
                or vrmod.GetRightHandVelocityRelative
            local handVel = handVelFunc and handVelFunc() or Vector(0, 0, 0)
            local speed = handVel:Length()
            local eventType = speed > 200 and "throw" or "drop"
            local force = math.max(speed, 20)
            local signal = vrmod.synthesis.ComputeHapticSignal(desc, force)
            signal = ApplyEnvelope(signal, eventType)
            FireHaptic(hand, signal, eventType)
        end
        return originalPickup(bLeftHand, bDrop, ...)
    end
end
hook.Add("VRMod_MeleeHitClient", "VRMod_Haptics_MeleeHit", function(hitData)
    if not hitData then return end
    if not cv_enabled:GetBool() then return end
    local hand = hitData.Hand
    if hand ~= "left" and hand ~= "right" then return end
    local desc = nil
    if IsValid(hitData.HitEntity) then
        desc = GetOrInferDescriptor(hitData.HitEntity)
    end
    if not desc then
        desc = DescriptorFromMatType(hitData.MaterialType)
    end
    local force = hitData.RelativeSpeed or 100
    local signal = vrmod.synthesis.ComputeHapticSignal(desc, force)
    signal = ApplyEnvelope(signal, "melee_hit")
    FireHaptic(hand, signal, "melee_hit")
end)
hook.Add("VRMod_Pickup", "VRMod_Haptics_Pickup", function(ply, ent)
    if not cv_enabled:GetBool() then return end
    if not IsValid(ply) or ply ~= LocalPlayer() then return end
    if not IsValid(ent) then return end
    timer.Simple(0, function()
        if not IsValid(ent) then return end
        local hand = GetHandForEntity(ent) or "right"
        local desc = GetOrInferDescriptor(ent)
        local mass = desc and desc.mass or 1
        local force = math.Clamp(mass * 2, 10, 300)
        local signal = vrmod.synthesis.ComputeHapticSignal(desc, force)
        signal = ApplyEnvelope(signal, "pickup")
        FireHaptic(hand, signal, "pickup")
    end)
end)
local COLLISION_COOLDOWN = 0.10
local COLLISION_HAND_SPEED_MIN = 30
local COLLISION_DIST_DELTA = 1.5
local ENTITY_TOUCH_COOLDOWN = 0.15
local HELD_TRACE_COOLDOWN = 0.08
local HELD_TRACE_RADIUS = 4
local lastCollisionTime = { left = 0, right = 0 }
local lastWallTouchTime = { left = 0, right = 0 }
local lastEntityTouchTime = { left = 0, right = 0 }
local lastHeldTraceTime = { left = 0, right = 0 }
local prevHandEntDist = { left = 0, right = 0 }
local wasClipped = { left = false, right = false }
local wasTouchingEntity = { left = nil, right = nil }
local prevHeldEntPos = { left = nil, right = nil }
local handPoseKeys = { left = "pose_lefthand", right = "pose_righthand" }
local wallDescriptor = {
    density = 2300,
    friction = 0.80,
    restitution = 0.15,
}
local function TraceHeldObjectCollision(ent, hand, ply)
    if not IsValid(ent) then return nil end
    local entPos = ent:GetPos()
    local prevPos = prevHeldEntPos[hand]
    prevHeldEntPos[hand] = Vector(entPos.x, entPos.y, entPos.z)
    if not prevPos then return nil end
    local moveDir = entPos - prevPos
    local moveDist = moveDir:Length()
    if moveDist < 0.5 then return nil end
    local hullSize = Vector(HELD_TRACE_RADIUS, HELD_TRACE_RADIUS, HELD_TRACE_RADIUS)
    local filter = { ply, ent }
    if IsValid(g_VR.heldEntityLeft) and g_VR.heldEntityLeft ~= ent then
        filter[#filter + 1] = g_VR.heldEntityLeft
    end
    if IsValid(g_VR.heldEntityRight) and g_VR.heldEntityRight ~= ent then
        filter[#filter + 1] = g_VR.heldEntityRight
    end
    local tr = util.TraceHull({
        start = entPos,
        endpos = entPos,
        mins = -hullSize,
        maxs = hullSize,
        mask = MASK_SOLID,
        filter = filter,
    })
    if tr.Hit then
        return tr
    end
    return nil
end
hook.Add("Think", "VRMod_Haptics_Collision", function()
    if not cv_enabled:GetBool() then return end
    if not g_VR or not g_VR.active then return end
    if not g_VR.tracking then return end
    local now = SysTime()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    for _, hand in ipairs({ "left", "right" }) do
        local pose = g_VR.tracking[handPoseKeys[hand]]
        if not pose or not pose.pos then continue end
        local handVelFunc = hand == "left"
            and vrmod.GetLeftHandVelocityRelative
            or vrmod.GetRightHandVelocityRelative
        local handVel = handVelFunc and handVelFunc() or Vector(0, 0, 0)
        local handSpeed = handVel:Length()
        local shape = vrmod._collisionShapeByHand and vrmod._collisionShapeByHand[hand]
        local isClipped = shape and shape.isClipped
        if isClipped and not wasClipped[hand] then
            if (now - lastWallTouchTime[hand]) > COLLISION_COOLDOWN then
                lastWallTouchTime[hand] = now
                local desc = wallDescriptor
                if shape.hitNormal and shape.pos then
                    local wallTrace = util.TraceLine({
                        start = shape.pos,
                        endpos = shape.pos - shape.hitNormal * 10,
                        mask = MASK_SOLID_BRUSHONLY,
                    })
                    if wallTrace.Hit and wallTrace.MatType then
                        local matDesc = DescriptorFromMatType(wallTrace.MatType)
                        if matDesc then desc = matDesc end
                    end
                end
                local signal = vrmod.synthesis.ComputeHapticSignal(desc, math.max(handSpeed * 0.5, 30))
                signal = ApplyEnvelope(signal, "wall_touch")
                FireHaptic(hand, signal, "wall_touch")
            end
        end
        wasClipped[hand] = isClipped or false
        if vrmod.utils and vrmod.utils.SphereCollidesWithProp then
            local heldKey = hand == "left" and "heldEntityLeft" or "heldEntityRight"
            local heldEnt = g_VR[heldKey]
            local handFilter = { ply }
            if IsValid(ply:GetActiveWeapon()) then handFilter[#handFilter + 1] = ply:GetActiveWeapon() end
            if IsValid(heldEnt) then handFilter[#handFilter + 1] = heldEnt end
            local otherHeldKey = hand == "left" and "heldEntityRight" or "heldEntityLeft"
            local otherHeld = g_VR[otherHeldKey]
            if IsValid(otherHeld) then handFilter[#handFilter + 1] = otherHeld end
            local touchedEnt, touchNormal = vrmod.utils.SphereCollidesWithProp(
                pose.pos, vrmod.DEFAULT_RADIUS or 2.75, handFilter)
            if touchedEnt and touchedEnt ~= wasTouchingEntity[hand] then
                if (now - lastEntityTouchTime[hand]) > ENTITY_TOUCH_COOLDOWN then
                    lastEntityTouchTime[hand] = now
                    local desc = GetOrInferDescriptor(touchedEnt)
                    local force = math.max(handSpeed * 0.5, 20)
                    local signal = vrmod.synthesis.ComputeHapticSignal(desc, force)
                    signal = ApplyEnvelope(signal, "entity_touch")
                    FireHaptic(hand, signal, "entity_touch")
                end
            end
            wasTouchingEntity[hand] = touchedEnt or nil
        end
        local heldKey = hand == "left" and "heldEntityLeft" or "heldEntityRight"
        local ent = g_VR[heldKey]
        if IsValid(ent) then
            local dist = pose.pos:Distance(ent:GetPos())
            local prevDist = prevHandEntDist[hand]
            local deltaDist = dist - prevDist
            if prevDist > 0 and deltaDist > COLLISION_DIST_DELTA
                and handSpeed > COLLISION_HAND_SPEED_MIN
                and (now - lastCollisionTime[hand]) > COLLISION_COOLDOWN then
                lastCollisionTime[hand] = now
                local desc = GetOrInferDescriptor(ent)
                local signal = vrmod.synthesis.ComputeHapticSignal(desc, handSpeed * 0.5)
                signal = ApplyEnvelope(signal, "collision")
                FireHaptic(hand, signal, "collision")
            end
            prevHandEntDist[hand] = dist
            if (now - lastHeldTraceTime[hand]) > HELD_TRACE_COOLDOWN then
                local tr = TraceHeldObjectCollision(ent, hand, ply)
                if tr then
                    lastHeldTraceTime[hand] = now
                    local desc
                    if IsValid(tr.Entity) and not tr.Entity:IsWorld() then
                        desc = GetOrInferDescriptor(tr.Entity)
                    elseif tr.MatType then
                        desc = DescriptorFromMatType(tr.MatType)
                    end
                    if not desc then desc = wallDescriptor end
                    local force = math.max(handSpeed * 0.4, 40)
                    local signal = vrmod.synthesis.ComputeHapticSignal(desc, force)
                    signal = ApplyEnvelope(signal, "held_impact")
                    FireHaptic(hand, signal, "held_impact")
                end
            end
        else
            prevHandEntDist[hand] = 0
            prevHeldEntPos[hand] = nil
        end
    end
end)
function vrmod.TriggerHaptic(hand, duration, frequency, amplitude)
    if not cv_enabled:GetBool() then return end
    if hand ~= "left" and hand ~= "right" then return end
    FireHaptic(hand, {
        duration  = duration or 0.1,
        frequency = frequency or 100,
        amplitude = amplitude or 0.5,
    }, "api_direct")
end
function vrmod.TriggerMaterialHaptic(hand, descriptor, force)
    if not cv_enabled:GetBool() then return end
    if hand ~= "left" and hand ~= "right" then return end
    local signal = vrmod.synthesis.ComputeHapticSignal(descriptor, force)
    FireHaptic(hand, signal, "api_material")
end
concommand.Add("vrmod_haptics_diag", function()
    print("========== VRMOD HAPTICS DIAGNOSTIC ==========")
    print("g_VR exists:    " .. tostring(g_VR ~= nil))
    print("g_VR.active:    " .. tostring(g_VR and g_VR.active or false))
    print("hapticFunc:     " .. tostring(hapticFunc ~= nil))
    print("hapticFuncName: " .. hapticFuncName)
    print("Enabled:        " .. tostring(cv_enabled:GetBool()))
    print("Intensity:      " .. tostring(cv_intensity:GetFloat()))
    print("")
    print("--- All VRMOD_* functions ---")
    local count = 0
    for k, v in SortedPairs(_G) do
        if type(k) == "string" and k:sub(1, 6) == "VRMOD_" and type(v) == "function" then
            print("  " .. k)
            count = count + 1
        end
    end
    print("Total: " .. count .. " functions")
    print("")
    print("--- Re-detecting haptic function ---")
    local found = DetectHapticFunction()
    print("Found: " .. tostring(found) .. " -> " .. hapticFuncName)
    print("")
    if hapticFunc and g_VR and g_VR.active then
        print("--- Direct call test ---")
        local action = HAPTIC_RIGHT
        print("Calling: " .. hapticFuncName .. "('" .. action .. "', 0, 0.5, 160, 1.0)")
        local ok, err = pcall(hapticFunc, action, 0, 0.5, 160, 1.0)
        print("pcall result: ok=" .. tostring(ok) .. " err=" .. tostring(err))
        if ok then
            print("Call succeeded! You should feel vibration in RIGHT hand.")
            timer.Simple(0.7, function()
                print("Testing LEFT hand...")
                pcall(hapticFunc, HAPTIC_LEFT, 0, 0.5, 160, 1.0)
            end)
        end
    elseif not g_VR or not g_VR.active then
        print("Cannot test: VR not active")
    else
        print("Cannot test: no haptic function found")
    end
    print("==============================================")
end)
concommand.Add("vrmod_haptics_test", function(_, _, args)
    if not g_VR or not g_VR.active then
        print("VR not active. Start VR first.")
        return
    end
    if not hapticFunc then DetectHapticFunction() end
    if not hapticFunc then
        print("No haptic function found! Run vrmod_haptics_diag for details.")
        return
    end
    print("Using: " .. hapticFuncName)
    local testHand = args[1] 
    if testHand == "right" or not testHand then
        print(">>> Testing RIGHT hand NOW (1s, amp=1.0, freq=160Hz) <<<")
        local ok = RawTriggerHaptic("right", 1.0, 160, 1.0)
        print("Right hand pcall: " .. (ok and "OK" or "FAILED"))
    end
    if testHand == "left" or not testHand then
        local delay = testHand and 0 or 1.5
        timer.Simple(delay, function()
            print(">>> Testing LEFT hand NOW (1s, amp=1.0, freq=160Hz) <<<")
            local ok2 = RawTriggerHaptic("left", 1.0, 160, 1.0)
            print("Left hand pcall: " .. (ok2 and "OK" or "FAILED"))
        end)
    end
end)
concommand.Add("vrmod_haptics_pulse", function(_, _, args)
    if not g_VR or not g_VR.active then print("VR not active") return end
    if not hapticFunc then DetectHapticFunction() end
    if not hapticFunc then print("No function. Run vrmod_haptics_diag") return end
    local hand = args[1] or "right"
    local amp = tonumber(args[2]) or 1.0
    local freq = tonumber(args[3]) or 160
    local dur = tonumber(args[4]) or 0.5
    local ok = RawTriggerHaptic(hand, dur, freq, amp)
    print(string.format("Pulse %s: hand=%s amp=%.2f freq=%.0f dur=%.3f",
        ok and "OK" or "FAIL", hand, amp, freq, dur))
end)
ownFunctions[vrmod.TriggerHaptic] = true
ownFunctions[vrmod.TriggerMaterialHaptic] = true
local function InitHaptics()
    local found = DetectHapticFunction()
    if found then
        vrmod.logger.Info("Ready: %s", hapticFuncName)
    else
        vrmod.logger.Warn("VRMOD_TriggerHaptic not found. Run 'vrmod_haptics_diag' in console for details.")
    end
end
InitHaptics()
hook.Add("VRMod_Start", "VRMod_Haptics_Init", function()
    if not hapticFunc then
        InitHaptics()
    end
    if hapticFunc then
        vrmod.logger.Info("VR started, haptics active via %s", hapticFuncName)
    end
end)
