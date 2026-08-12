if CLIENT then return end
vrmod.synthesis = vrmod.synthesis or {}
util.AddNetworkString("vrmod_synthesis_descriptor")
util.AddNetworkString("vrmod_synthesis_remove")
util.AddNetworkString("vrmod_synthesis_stats")
local function BroadcastDescriptor(ent, descriptor)
    if not IsValid(ent) or not descriptor then return end
    net.Start("vrmod_synthesis_descriptor")
    net.WriteEntity(ent)
    vrmod.synthesis.SerializeDescriptor(descriptor)
    net.Broadcast()
end
local function SendDescriptorToPlayer(ply, ent, descriptor)
    if not IsValid(ply) or not IsValid(ent) or not descriptor then return end
    net.Start("vrmod_synthesis_descriptor")
    net.WriteEntity(ent)
    vrmod.synthesis.SerializeDescriptor(descriptor)
    net.Send(ply)
end
hook.Add("PlayerInitialSpawn", "VRMod_Synthesis_SyncScene", function(ply)
    timer.Simple(5, function()
        if not IsValid(ply) then return end
        local sg = vrmod.synthesis.GetSceneGraph()
        if not sg or not sg.entities then return end
        local count = 0
        for _, data in pairs(sg.entities) do
            if IsValid(data.ent) and data.descriptor then
                SendDescriptorToPlayer(ply, data.ent, data.descriptor)
                count = count + 1
            end
        end
        if count > 0 then
            vrmod.logger.Info("Synced %d scene descriptors to %s", count, ply:Nick())
        end
    end)
end)
hook.Add("VRMod_Synthesis_Active", "VRMod_Synthesis_ServerBroadcast", function(ent, descriptor)
    if not IsValid(ent) or not descriptor then return end
    BroadcastDescriptor(ent, descriptor)
end)
hook.Add("EntityRemoved", "VRMod_Synthesis_ServerCleanup", function(ent)
    if not IsValid(ent) then return end
    local sg = vrmod.synthesis.GetSceneGraph()
    if not sg or not sg.entities then return end
    local entIdx = ent:EntIndex()
    if sg.entities[entIdx] then
        net.Start("vrmod_synthesis_remove")
        net.WriteUInt(entIdx, 16)
        net.Broadcast()
    end
end)
function vrmod.synthesis.ServerSetDescriptor(ent, descriptor)
    if not IsValid(ent) then return false end
    local valid, err = vrmod.synthesis.ValidateDescriptor(descriptor)
    if not valid then
        vrmod.logger.Warn("ServerSetDescriptor: Invalid descriptor: %s", err or "unknown")
        return false
    end
    local sg = vrmod.synthesis.GetSceneGraph()
    local entIdx = ent:EntIndex()
    sg.entities[entIdx] = {
        ent = ent,
        descriptor = descriptor,
        stage = vrmod.synthesis.PipelineStage.ACTIVE,
        timestamp = SysTime(),
        materialClass = descriptor.materialClass,
    }
    sg.version = sg.version + 1
    BroadcastDescriptor(ent, descriptor)
    return true
end
function vrmod.synthesis.ServerQueryScene(filter)
    filter = filter or {}
    local sg = vrmod.synthesis.GetSceneGraph()
    local results = {}
    for _, data in pairs(sg.entities) do
        if not IsValid(data.ent) or not data.descriptor then continue end
        local match = true
        if filter.materialClass and data.descriptor.materialClass ~= filter.materialClass then
            match = false
        end
        if match and filter.minMass and data.descriptor.mass < filter.minMass then
            match = false
        end
        if match and filter.maxMass and data.descriptor.mass > filter.maxMass then
            match = false
        end
        if match and filter.center and filter.radius then
            local dist = data.ent:GetPos():Distance(filter.center)
            if dist > filter.radius then match = false end
        end
        if match then
            results[#results + 1] = { ent = data.ent, descriptor = data.descriptor }
        end
    end
    return results
end
concommand.Add("vrmod_synthesis_rescan", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then
        ply:ChatPrint("Only admins can trigger scene rescan.")
        return
    end
    local sg = vrmod.synthesis.GetSceneGraph()
    sg.entities = {}
    sg.entityCount = 0
    sg.physObjectCount = 0
    sg.version = sg.version + 1
    local count = vrmod.synthesis.SynthesizeScene()
    local msg = string.format("Scene rescan complete: %d entities synthesized", count)
    vrmod.logger.Info(msg)
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end)
concommand.Add("vrmod_synthesis_stats", function(ply)
    local sg = vrmod.synthesis.GetSceneGraph()
    local lines = {
        "=== VRMod Scene Synthesis Statistics ===",
        string.format("Entities in scene graph: %d", sg.entityCount),
        string.format("Physics objects: %d", sg.physObjectCount),
        string.format("Scene version: %d", sg.version),
        string.format("Last full scan: %.1f sec ago", SysTime() - sg.lastFullScan),
    }
    local matDist = vrmod.synthesis.GetMaterialDistribution()
    if next(matDist) then
        table.insert(lines, "--- Material Distribution ---")
        for mc, count in pairs(matDist) do
            table.insert(lines, string.format("  %s: %d", vrmod.synthesis.GetMaterialName(mc), count))
        end
    end
    if vrmod.synthesis.GetInteractionStats then
        local stats = vrmod.synthesis.GetInteractionStats()
        if stats then
            table.insert(lines, "--- Interaction Statistics ---")
            table.insert(lines, string.format("  Total interactions: %d", stats.totalCount))
            table.insert(lines, string.format("  Interactions/sec: %.1f", stats.interactionsPerSecond))
            if stats.byType then
                for typeName, count in pairs(stats.byType) do
                    table.insert(lines, string.format("    %s: %d", typeName, count))
                end
            end
        end
    end
    table.insert(lines, "========================================")
    for _, line in ipairs(lines) do
        if IsValid(ply) then
            ply:ChatPrint(line)
        else
            print(line)
        end
    end
end)
concommand.Add("vrmod_synthesis_export_scene", function(ply)
    if IsValid(ply) and not ply:IsAdmin() then
        ply:ChatPrint("Only admins can export scene data.")
        return
    end
    local sg = vrmod.synthesis.GetSceneGraph()
    local header = "entIndex,class,model,material,mass,volume,density,friction,restitution,surfaceArea,collisionType,posX,posY,posZ"
    local lines = { header }
    for entIdx, data in pairs(sg.entities) do
        if IsValid(data.ent) and data.descriptor then
            local pos = data.ent:GetPos()
            local d = data.descriptor
            table.insert(lines, string.format(
                "%d,%s,%s,%s,%.2f,%.2f,%.4f,%.2f,%.2f,%.2f,%s,%.1f,%.1f,%.1f",
                entIdx,
                data.ent:GetClass(),
                data.ent:GetModel() or "",
                vrmod.synthesis.GetMaterialName(d.materialClass),
                d.mass, d.volume, d.density, d.friction, d.restitution, d.surfaceArea,
                d.collisionType,
                pos.x, pos.y, pos.z
            ))
        end
    end
    local filename = string.format("vrmod_logs/scene_%s_%s.csv", game.GetMap(), os.date("%Y%m%d_%H%M%S"))
    file.Write(filename, table.concat(lines, "\n"))
    local msg = string.format("Scene exported: %d entities to data/%s", #lines - 1, filename)
    vrmod.logger.Info(msg)
    if IsValid(ply) then ply:ChatPrint(msg) else print(msg) end
end)
