vrmod.synthesis = vrmod.synthesis or {}
vrmod.synthesis.PipelineStage = {
    DISCOVERY           = 1,
    CLASSIFICATION      = 2,
    PROPERTY_ASSIGNMENT = 3,
    PHYSICS_INIT        = 4,
    CONSTRAINT_RESOLUTION = 5,
    ACTIVE              = 6,
}
local PS = vrmod.synthesis.PipelineStage
local StageNames = {
    [PS.DISCOVERY]             = "Discovery",
    [PS.CLASSIFICATION]        = "Classification",
    [PS.PROPERTY_ASSIGNMENT]   = "PropertyAssignment",
    [PS.PHYSICS_INIT]          = "PhysicsInit",
    [PS.CONSTRAINT_RESOLUTION] = "ConstraintResolution",
    [PS.ACTIVE]                = "Active",
}
vrmod.AddCallbackedConvar("vrmod_synthesis_enabled", nil, "1", FCVAR_REPLICATED + FCVAR_ARCHIVE, "Enable scene synthesis pipeline", 0, 1, tobool)
vrmod.AddCallbackedConvar("vrmod_synthesis_budget_ms", nil, "2", FCVAR_REPLICATED + FCVAR_ARCHIVE, "Max ms per frame for scene synthesis", 0, 10, tonumber)
vrmod.AddCallbackedConvar("vrmod_synthesis_auto", nil, "1", FCVAR_REPLICATED + FCVAR_ARCHIVE, "Auto-synthesize new entities", 0, 1, tobool)
local _, convarValues = vrmod.GetConvars()
local sceneGraph = {
    entities = {},
    entityCount = 0,
    physObjectCount = 0,
    lastFullScan = 0,
    version = 0,
}
local IGNORED_CLASSES = {
    worldspawn = true,
    player = true,
    env_sun = true,
    env_tonemap_controller = true,
    env_fog_controller = true,
    shadow_control = true,
    env_soundscape = true,
    env_soundscape_proxy = true,
    env_soundscape_triggerable = true,
    sky_camera = true,
    light = true,
    light_spot = true,
    light_environment = true,
    light_dynamic = true,
    point_spotlight = true,
    info_player_start = true,
    info_player_terrorist = true,
    info_player_counterterrorist = true,
    info_node = true,
    info_node_air = true,
    info_node_hint = true,
    info_target = true,
    logic_relay = true,
    logic_auto = true,
    logic_timer = true,
    logic_case = true,
    path_corner = true,
    path_track = true,
    ai_networkmanager = true,
    predicted_viewmodel = true,
    gmod_hands = true,
}
local function ShouldSynthesize(ent)
    if not IsValid(ent) then return false end
    if ent:IsWorld() then return false end
    if ent:IsPlayer() then return false end
    if ent:IsWeapon() then return false end
    if ent:GetNWBool("isVRHand", false) then return false end
    local class = ent:GetClass()
    if IGNORED_CLASSES[class] then return false end
    local phys = ent:GetPhysicsObject()
    if not IsValid(phys) then return false end
    return true
end
function vrmod.synthesis.SynthesizeEntity(ent)
    if not convarValues.vrmod_synthesis_enabled then return false, nil end
    if not IsValid(ent) then return false, nil end
    local entIdx = ent:EntIndex()
    if sceneGraph.entities[entIdx] and sceneGraph.entities[entIdx].stage == PS.ACTIVE then
        return true, sceneGraph.entities[entIdx].descriptor
    end
    if not ShouldSynthesize(ent) then return false, nil end
    hook.Run("VRMod_Synthesis_Discovery", ent)
    local materialClass = vrmod.synthesis.ClassifyMaterial(ent)
    hook.Run("VRMod_Synthesis_Classification", ent, materialClass)
    local descriptor = vrmod.synthesis.InferDescriptor(ent)
    local valid, err = vrmod.synthesis.ValidateDescriptor(descriptor)
    if not valid then
        vrmod.logger.Warn("SynthesizeEntity: Invalid descriptor for %s: %s", tostring(ent), err or "unknown")
        return false, nil
    end
    hook.Run("VRMod_Synthesis_PropertyAssignment", ent, descriptor)
    local phys = ent:GetPhysicsObject()
    if not IsValid(phys) then return false, nil end
    local physData = {
        mass = phys:GetMass(),
        material = phys:GetMaterial(),
        motionEnabled = phys:IsMotionEnabled(),
        gravityEnabled = phys:IsGravityEnabled(),
    }
    hook.Run("VRMod_Synthesis_PhysicsInit", ent, descriptor, physData)
    local constraints = {}
    if SERVER and constraint and constraint.GetTable then
        constraints = constraint.GetTable(ent) or {}
    end
    hook.Run("VRMod_Synthesis_ConstraintResolution", ent, descriptor, constraints)
    local isNew = sceneGraph.entities[entIdx] == nil
    sceneGraph.entities[entIdx] = {
        ent = ent,
        descriptor = descriptor,
        stage = PS.ACTIVE,
        timestamp = SysTime(),
        materialClass = materialClass,
        constraints = constraints,
        physData = physData,
    }
    if isNew then
        sceneGraph.entityCount = sceneGraph.entityCount + 1
        if IsValid(phys) then
            sceneGraph.physObjectCount = sceneGraph.physObjectCount + 1
        end
    end
    sceneGraph.version = sceneGraph.version + 1
    hook.Run("VRMod_Synthesis_Active", ent, descriptor)
    return true, descriptor
end
function vrmod.synthesis.SynthesizeScene()
    if not convarValues.vrmod_synthesis_enabled then return 0 end
    local budgetMs = convarValues.vrmod_synthesis_budget_ms or 2
    local budgetSec = budgetMs / 1000
    local startTime = SysTime()
    local processed = 0
    local allEnts = ents.GetAll()
    for i = 1, #allEnts do
        local ent = allEnts[i]
        local entIdx = ent:EntIndex()
        if sceneGraph.entities[entIdx] and sceneGraph.entities[entIdx].stage == PS.ACTIVE then
            continue
        end
        local success = vrmod.synthesis.SynthesizeEntity(ent)
        if success then processed = processed + 1 end
        if SysTime() - startTime > budgetSec then
            vrmod.logger.Debug("SynthesizeScene: budget exceeded after %d entities (%.2fms)", processed, (SysTime() - startTime) * 1000)
            break
        end
    end
    sceneGraph.lastFullScan = SysTime()
    local elapsed = (SysTime() - startTime) * 1000
    if processed > 0 then
        vrmod.logger.Info("SynthesizeScene: processed %d entities in %.2fms (total: %d)", processed, elapsed, sceneGraph.entityCount)
    end
    hook.Run("VRMod_Synthesis_Complete", sceneGraph.entityCount, processed, elapsed)
    return processed
end
function vrmod.synthesis.GetSceneGraph()
    return sceneGraph
end
function vrmod.synthesis.GetEntityDescriptor(ent)
    if not IsValid(ent) then return nil end
    local entry = sceneGraph.entities[ent:EntIndex()]
    if entry then return entry.descriptor end
    return nil
end
function vrmod.synthesis.RemoveFromScene(ent)
    if not IsValid(ent) then return false end
    local entIdx = ent:EntIndex()
    local entry = sceneGraph.entities[entIdx]
    if not entry then return false end
    sceneGraph.entities[entIdx] = nil
    sceneGraph.entityCount = math.max(0, sceneGraph.entityCount - 1)
    if entry.physData then
        sceneGraph.physObjectCount = math.max(0, sceneGraph.physObjectCount - 1)
    end
    sceneGraph.version = sceneGraph.version + 1
    return true
end
function vrmod.synthesis.QueryByMaterial(materialClass)
    local results = {}
    for _, data in pairs(sceneGraph.entities) do
        if data.descriptor and data.descriptor.materialClass == materialClass and IsValid(data.ent) then
            results[#results + 1] = { ent = data.ent, descriptor = data.descriptor }
        end
    end
    return results
end
function vrmod.synthesis.QueryInSphere(pos, radius)
    local results = {}
    local radiusSqr = radius * radius
    for _, data in pairs(sceneGraph.entities) do
        if IsValid(data.ent) and data.descriptor then
            local dist = data.ent:GetPos():DistToSqr(pos)
            if dist <= radiusSqr then
                results[#results + 1] = {
                    ent = data.ent,
                    descriptor = data.descriptor,
                    distance = math.sqrt(dist),
                }
            end
        end
    end
    table.sort(results, function(a, b) return a.distance < b.distance end)
    return results
end
function vrmod.synthesis.GetMaterialDistribution()
    local dist = {}
    for _, data in pairs(sceneGraph.entities) do
        if data.descriptor then
            local mc = data.descriptor.materialClass
            dist[mc] = (dist[mc] or 0) + 1
        end
    end
    return dist
end
hook.Add("OnEntityCreated", "VRMod_Synthesis_AutoAdd", function(ent)
    if not convarValues.vrmod_synthesis_enabled then return end
    if not convarValues.vrmod_synthesis_auto then return end
    timer.Simple(0.5, function()
        if not IsValid(ent) then return end
        if not ShouldSynthesize(ent) then return end
        vrmod.synthesis.SynthesizeEntity(ent)
    end)
end)
hook.Add("EntityRemoved", "VRMod_Synthesis_AutoRemove", function(ent)
    if not IsValid(ent) then return end
    vrmod.synthesis.RemoveFromScene(ent)
end)
hook.Add("PostCleanupMap", "VRMod_Synthesis_Rescan", function()
    sceneGraph.entities = {}
    sceneGraph.entityCount = 0
    sceneGraph.physObjectCount = 0
    sceneGraph.version = sceneGraph.version + 1
    timer.Simple(1, function()
        vrmod.synthesis.SynthesizeScene()
    end)
end)
timer.Simple(3, function()
    if convarValues.vrmod_synthesis_enabled then
        vrmod.synthesis.SynthesizeScene()
    end
end)
timer.Create("VRMod_Synthesis_IncrementalUpdate", 5, 0, function()
    if not convarValues.vrmod_synthesis_enabled then return end
    local removed = 0
    for entIdx, data in pairs(sceneGraph.entities) do
        if not IsValid(data.ent) then
            sceneGraph.entities[entIdx] = nil
            sceneGraph.entityCount = math.max(0, sceneGraph.entityCount - 1)
            if data.physData then
                sceneGraph.physObjectCount = math.max(0, sceneGraph.physObjectCount - 1)
            end
            removed = removed + 1
        end
    end
    if removed > 0 then
        sceneGraph.version = sceneGraph.version + 1
        vrmod.logger.Debug("Synthesis cleanup: removed %d invalid entities", removed)
    end
    vrmod.synthesis.SynthesizeScene()
end)
