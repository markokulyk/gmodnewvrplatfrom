vrmod.synthesis = vrmod.synthesis or {}
vrmod.synthesis.InteractionType = {
    COLLISION     = 1,
    PICKUP        = 2,
    DROP          = 3,
    MELEE_HIT     = 4,
    THROW         = 5,
    CONSTRAINT    = 6,
    PHYSICS_FORCE = 7,
}
local IT = vrmod.synthesis.InteractionType
local InteractionNames = {
    [IT.COLLISION]     = "Collision",
    [IT.PICKUP]        = "Pickup",
    [IT.DROP]          = "Drop",
    [IT.MELEE_HIT]     = "MeleeHit",
    [IT.THROW]         = "Throw",
    [IT.CONSTRAINT]    = "Constraint",
    [IT.PHYSICS_FORCE] = "PhysicsForce",
}
local BUFFER_SIZE = 2048
local buffer = {
    records = {},
    writeIdx = 1,
    count = 0,
    totalCount = 0,
    startTime = SysTime(),
}
local stats = {
    byType = {},
    lastSecondCount = 0,
    lastSecondTime = SysTime(),
    currentSecondCount = 0,
}
for _, v in pairs(IT) do
    stats.byType[v] = 0
end
function vrmod.synthesis.RecordInteraction(record)
    if not record or not record.type then return end
    record.timestamp = record.timestamp or SysTime()
    buffer.records[buffer.writeIdx] = record
    buffer.writeIdx = buffer.writeIdx + 1
    if buffer.writeIdx > BUFFER_SIZE then
        buffer.writeIdx = 1
    end
    buffer.count = math.min(buffer.count + 1, BUFFER_SIZE)
    buffer.totalCount = buffer.totalCount + 1
    stats.byType[record.type] = (stats.byType[record.type] or 0) + 1
    stats.currentSecondCount = stats.currentSecondCount + 1
    hook.Run("VRMod_Synthesis_Interaction", record)
end
function vrmod.synthesis.GetRecentInteractions(n)
    n = math.min(n or BUFFER_SIZE, buffer.count)
    local results = {}
    local readIdx = buffer.writeIdx - 1
    for i = 1, n do
        if readIdx < 1 then readIdx = BUFFER_SIZE end
        local record = buffer.records[readIdx]
        if record then
            results[#results + 1] = record
        end
        readIdx = readIdx - 1
    end
    return results
end
function vrmod.synthesis.GetInteractionStats()
    local elapsed = SysTime() - buffer.startTime
    local ips = elapsed > 0 and buffer.totalCount / elapsed or 0
    local byTypeName = {}
    for typeId, count in pairs(stats.byType) do
        byTypeName[InteractionNames[typeId] or tostring(typeId)] = count
    end
    return {
        totalCount = buffer.totalCount,
        bufferCount = buffer.count,
        byType = byTypeName,
        interactionsPerSecond = stats.lastSecondCount,
        avgInteractionsPerSecond = ips,
    }
end
function vrmod.synthesis.ClearInteractions()
    buffer.records = {}
    buffer.writeIdx = 1
    buffer.count = 0
    buffer.totalCount = 0
    buffer.startTime = SysTime()
    for k in pairs(stats.byType) do
        stats.byType[k] = 0
    end
    stats.lastSecondCount = 0
    stats.currentSecondCount = 0
    vrmod.logger.Info("Interaction tracker cleared")
end
timer.Create("VRMod_Synthesis_InteractionRate", 1, 0, function()
    stats.lastSecondCount = stats.currentSecondCount
    stats.currentSecondCount = 0
end)
if SERVER then
    hook.Add("PhysicsCollide", "VRMod_Synthesis_TrackCollision", function(ent, data)
        if not IsValid(ent) then return end
        if data.HitSpeed < 50 then return end
        local descA = vrmod.synthesis.GetEntityDescriptor(ent)
        local descB = IsValid(data.HitEntity) and vrmod.synthesis.GetEntityDescriptor(data.HitEntity) or nil
        vrmod.synthesis.RecordInteraction({
            type = IT.COLLISION,
            entityA = ent,
            entityB = data.HitEntity,
            force = data.HitSpeed,
            position = data.HitPos,
            normal = data.HitNormal,
            descriptorA = descA,
            descriptorB = descB,
            materialA = descA and descA.materialClass or nil,
            materialB = descB and descB.materialClass or nil,
            relativeVelocity = data.HitSpeed,
        })
    end)
end
hook.Add("VRMod_Pickup", "VRMod_Synthesis_TrackPickup", function(ply, ent)
    if not IsValid(ply) or not IsValid(ent) then return end
    local desc = vrmod.synthesis.GetEntityDescriptor(ent)
    vrmod.synthesis.RecordInteraction({
        type = IT.PICKUP,
        entityA = ply,
        entityB = ent,
        force = 0,
        position = ent:GetPos(),
        descriptorB = desc,
        materialB = desc and desc.materialClass or nil,
    })
end)
hook.Add("VRMod_Drop", "VRMod_Synthesis_TrackDrop", function(ply, ent)
    if not IsValid(ply) or not IsValid(ent) then return end
    local vel = IsValid(ent) and ent:GetVelocity() or Vector(0, 0, 0)
    local speed = vel:Length()
    local desc = vrmod.synthesis.GetEntityDescriptor(ent)
    local interactionType = speed > 200 and IT.THROW or IT.DROP
    vrmod.synthesis.RecordInteraction({
        type = interactionType,
        entityA = ply,
        entityB = ent,
        force = speed,
        position = ent:GetPos(),
        descriptorB = desc,
        materialB = desc and desc.materialClass or nil,
        relativeVelocity = speed,
    })
end)
hook.Add("VRMod_MeleeHit", "VRMod_Synthesis_TrackMelee", function(hitData, modifyFunc)
    if not hitData then return end
    local materialB = nil
    if hitData.MaterialType then
        materialB = vrmod.synthesis.SourceToMaterialClass[hitData.MaterialType]
    end
    vrmod.synthesis.RecordInteraction({
        type = IT.MELEE_HIT,
        entityA = hitData.Attacker,
        entityB = hitData.HitEntity,
        force = hitData.Damage or 0,
        position = hitData.HitPos,
        materialB = materialB,
        relativeVelocity = hitData.RelativeSpeed or 0,
    })
end)
if SERVER then
    concommand.Add("vrmod_interactions_export", function(ply)
        if IsValid(ply) and not ply:IsAdmin() then
            ply:ChatPrint("Only admins can export interaction data.")
            return
        end
        local filename = string.format("vrmod_logs/interactions_%s_%s.csv",
            game.GetMap(), os.date("%Y%m%d_%H%M%S"))
        local header = "timestamp,type,entityA_class,entityB_class,force,pos_x,pos_y,pos_z,materialA,materialB,relativeVelocity"
        local lines = { header }
        local records = vrmod.synthesis.GetRecentInteractions(BUFFER_SIZE)
        for _, r in ipairs(records) do
            local entAClass = "none"
            if IsValid(r.entityA) then
                entAClass = r.entityA:IsPlayer() and r.entityA:Nick() or r.entityA:GetClass()
            end
            local entBClass = "none"
            if IsValid(r.entityB) then
                entBClass = r.entityB:IsPlayer() and r.entityB:Nick() or r.entityB:GetClass()
            end
            local pos = r.position or Vector(0, 0, 0)
            local matA = r.materialA and vrmod.synthesis.GetMaterialName(r.materialA) or "unknown"
            local matB = r.materialB and vrmod.synthesis.GetMaterialName(r.materialB) or "unknown"
            table.insert(lines, string.format(
                "%.4f,%s,%s,%s,%.2f,%.1f,%.1f,%.1f,%s,%s,%.2f",
                r.timestamp or 0,
                InteractionNames[r.type] or tostring(r.type),
                entAClass, entBClass,
                r.force or 0,
                pos.x, pos.y, pos.z,
                matA, matB,
                r.relativeVelocity or 0
            ))
        end
        file.Write(filename, table.concat(lines, "\n"))
        local msg = string.format("Exported %d interactions to data/%s", #lines - 1, filename)
        vrmod.logger.Info(msg)
        if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
    end)
end
