if SERVER then return end
vrmod.synthesis = vrmod.synthesis or {}
vrmod.synthesis.profiler = vrmod.synthesis.profiler or {}
local cv_hud = CreateClientConVar("vrmod_profiler_hud", "0", true, FCVAR_CLIENTCMD_CAN_EXECUTE + FCVAR_ARCHIVE)
local RING_SIZE = 300 
local function CreateMetric()
    return {
        samples = {},
        idx = 1,
        count = 0,
        sum = 0,
        min = math.huge,
        max = 0,
    }
end
local metrics = {
    totalFrame     = CreateMetric(),
    physicsStep    = CreateMetric(),
    collisionCheck = CreateMetric(),
    networkSync    = CreateMetric(),
    rendering      = CreateMetric(),
    synthesis      = CreateMetric(),
}
local counters = {
    entityCount = 0,
    physObjectCount = 0,
    sceneGraphSize = 0,
    interactionCount = 0,
    interactionsPerSec = 0,
    fps = 0,
}
local function RecordSample(metric, value)
    local m = metrics[metric]
    if not m then return end
    local oldValue = m.samples[m.idx]
    if oldValue then
        m.sum = m.sum - oldValue
    end
    m.samples[m.idx] = value
    m.sum = m.sum + value
    m.idx = m.idx + 1
    if m.idx > RING_SIZE then m.idx = 1 end
    m.count = math.min(m.count + 1, RING_SIZE)
    if value < m.min then m.min = value end
    if value > m.max then m.max = value end
end
local function ComputeStats(metric)
    local m = metrics[metric]
    if not m or m.count == 0 then
        return { avg = 0, min = 0, max = 0, p95 = 0, p99 = 0, count = 0 }
    end
    local avg = m.sum / m.count
    local sorted = {}
    for i = 1, m.count do
        sorted[i] = m.samples[i] or 0
    end
    table.sort(sorted)
    local p95Idx = math.max(1, math.floor(m.count * 0.95))
    local p99Idx = math.max(1, math.floor(m.count * 0.99))
    local actualMin = sorted[1] or 0
    local actualMax = sorted[m.count] or 0
    return {
        avg = avg,
        min = actualMin,
        max = actualMax,
        p95 = sorted[p95Idx] or 0,
        p99 = sorted[p99Idx] or 0,
        count = m.count,
    }
end
function vrmod.synthesis.profiler.GetStats(metric)
    return ComputeStats(metric)
end
function vrmod.synthesis.profiler.GetAllStats()
    local result = {}
    for name in pairs(metrics) do
        result[name] = ComputeStats(name)
    end
    result.counters = table.Copy(counters)
    return result
end
local frameStart = 0
hook.Add("Think", "VRMod_Profiler_FrameStart", function()
    if not cv_hud:GetBool() then return end
    frameStart = SysTime()
end)
hook.Add("PostRender", "VRMod_Profiler_FrameEnd", function()
    if not cv_hud:GetBool() or frameStart == 0 then return end
    local dt = (SysTime() - frameStart) * 1000 
    RecordSample("totalFrame", dt)
end)
local renderStart = 0
hook.Add("PreRender", "VRMod_Profiler_RenderStart", function()
    if not cv_hud:GetBool() then return end
    renderStart = SysTime()
end)
hook.Add("PostRender", "VRMod_Profiler_RenderEnd", function()
    if not cv_hud:GetBool() or renderStart == 0 then return end
    local dt = (SysTime() - renderStart) * 1000
    RecordSample("rendering", dt)
end)
hook.Add("VRMod_Synthesis_Complete", "VRMod_Profiler_SynthesisTime", function(total, processed, elapsedMs)
    RecordSample("synthesis", elapsedMs or 0)
end)
timer.Create("VRMod_Profiler_CounterUpdate", 1, 0, function()
    if not cv_hud:GetBool() then return end
    counters.fps = math.Round(1 / RealFrameTime())
    local allEnts = ents.GetAll()
    counters.entityCount = #allEnts
    local physCount = 0
    for i = 1, #allEnts do
        local phys = allEnts[i]:GetPhysicsObject()
        if IsValid(phys) then physCount = physCount + 1 end
    end
    counters.physObjectCount = physCount
    local sg = vrmod.synthesis.GetSceneGraph()
    if sg then
        counters.sceneGraphSize = sg.entityCount or 0
    end
    if vrmod.synthesis.GetInteractionStats then
        local iStats = vrmod.synthesis.GetInteractionStats()
        if iStats then
            counters.interactionCount = iStats.totalCount or 0
            counters.interactionsPerSec = iStats.interactionsPerSecond or 0
        end
    end
end)
local hudFont = "VRMod_Profiler_Font"
local hudFontSmall = "VRMod_Profiler_FontSmall"
surface.CreateFont(hudFont, {
    font = "Consolas",
    size = 16,
    weight = 500,
})
surface.CreateFont(hudFontSmall, {
    font = "Consolas",
    size = 13,
    weight = 400,
})
local bgColor = Color(0, 0, 0, 180)
local headerColor = Color(100, 200, 255)
local labelColor = Color(200, 200, 200)
local goodColor = Color(0, 255, 100)
local warnColor = Color(255, 200, 0)
local badColor = Color(255, 80, 80)
local dividerColor = Color(80, 80, 80)
local function GetValueColor(ms, thresholdWarn, thresholdBad)
    if ms > thresholdBad then return badColor end
    if ms > thresholdWarn then return warnColor end
    return goodColor
end
local function DrawProfilerHUD()
    if not cv_hud:GetBool() then return end
    local x, y = 10, 10
    local w = 320
    local lineH = 18
    local lineHSmall = 15
    local padding = 6
    local totalLines = 20
    local h = totalLines * lineHSmall + padding * 2 + lineH * 3
    draw.RoundedBox(4, x, y, w, h, bgColor)
    local cy = y + padding
    draw.SimpleText("VRMod Scene Synthesis Profiler", hudFont, x + padding, cy, headerColor)
    cy = cy + lineH
    draw.SimpleText(string.format("FPS: %d  |  Entities: %d  |  PhysObj: %d",
        counters.fps, counters.entityCount, counters.physObjectCount),
        hudFontSmall, x + padding, cy, labelColor)
    cy = cy + lineHSmall
    draw.SimpleText(string.format("Scene Graph: %d  |  Interactions: %d (%.1f/s)",
        counters.sceneGraphSize, counters.interactionCount, counters.interactionsPerSec),
        hudFontSmall, x + padding, cy, labelColor)
    cy = cy + lineHSmall + 4
    surface.SetDrawColor(dividerColor)
    surface.DrawLine(x + padding, cy, x + w - padding, cy)
    cy = cy + 4
    draw.SimpleText("Metric", hudFontSmall, x + padding, cy, headerColor)
    draw.SimpleText("Avg", hudFontSmall, x + 130, cy, headerColor)
    draw.SimpleText("Min", hudFontSmall, x + 175, cy, headerColor)
    draw.SimpleText("Max", hudFontSmall, x + 220, cy, headerColor)
    draw.SimpleText("P95", hudFontSmall, x + 265, cy, headerColor)
    cy = cy + lineHSmall
    surface.SetDrawColor(dividerColor)
    surface.DrawLine(x + padding, cy, x + w - padding, cy)
    cy = cy + 2
    local metricOrder = {
        { name = "totalFrame",     label = "Frame",      warnMs = 12, badMs = 18 },
        { name = "rendering",      label = "Render",     warnMs = 8,  badMs = 14 },
        { name = "physicsStep",    label = "Physics",    warnMs = 4,  badMs = 8 },
        { name = "collisionCheck", label = "Collision",  warnMs = 2,  badMs = 5 },
        { name = "networkSync",    label = "Network",    warnMs = 2,  badMs = 5 },
        { name = "synthesis",      label = "Synthesis",  warnMs = 2,  badMs = 5 },
    }
    for _, m in ipairs(metricOrder) do
        local s = ComputeStats(m.name)
        local avgColor = GetValueColor(s.avg, m.warnMs, m.badMs)
        draw.SimpleText(m.label, hudFontSmall, x + padding, cy, labelColor)
        draw.SimpleText(string.format("%.2f", s.avg), hudFontSmall, x + 130, cy, avgColor)
        draw.SimpleText(string.format("%.2f", s.min), hudFontSmall, x + 175, cy, goodColor)
        draw.SimpleText(string.format("%.2f", s.max), hudFontSmall, x + 220, cy, GetValueColor(s.max, m.warnMs, m.badMs))
        draw.SimpleText(string.format("%.2f", s.p95), hudFontSmall, x + 265, cy, GetValueColor(s.p95, m.warnMs, m.badMs))
        cy = cy + lineHSmall
    end
    cy = cy + 4
    surface.SetDrawColor(dividerColor)
    surface.DrawLine(x + padding, cy, x + w - padding, cy)
    cy = cy + 4
    draw.SimpleText("Material Distribution:", hudFontSmall, x + padding, cy, headerColor)
    cy = cy + lineHSmall
    if vrmod.synthesis.GetMaterialDistribution then
        local matDist = vrmod.synthesis.GetMaterialDistribution()
        local matColors = {
            [1] = Color(180, 180, 200), 
            [2] = Color(160, 120, 60),  
            [3] = Color(200, 230, 255), 
            [4] = Color(200, 200, 100), 
            [5] = Color(200, 100, 100), 
            [6] = Color(150, 150, 150), 
            [7] = Color(200, 180, 160), 
            [8] = Color(80, 150, 255),  
            [9] = Color(255, 200, 50),  
        }
        for mc, count in pairs(matDist) do
            local name = vrmod.synthesis.GetMaterialName(mc)
            local col = matColors[mc] or labelColor
            draw.SimpleText(string.format("  %s: %d", name, count), hudFontSmall, x + padding, cy, col)
            cy = cy + lineHSmall
        end
    end
    cy = cy + 4
    draw.SimpleText("(all timing values in ms)", hudFontSmall, x + padding, cy, Color(100, 100, 100))
end
hook.Add("HUDPaint", "VRMod_Profiler_HUD", DrawProfilerHUD)
hook.Add("VRMod_PreRender", "VRMod_Profiler_VR", function()
    if not cv_hud:GetBool() then return end
    if not g_VR or not g_VR.active then return end
    DrawProfilerHUD()
end)
concommand.Add("vrmod_profiler_export", function()
    local filename = string.format("vrmod_logs/profiler_%s_%s.csv",
        game.GetMap(), os.date("%Y%m%d_%H%M%S"))
    local header = "metric,sample_idx,value_ms"
    local lines = { header }
    for metricName, m in pairs(metrics) do
        for i = 1, m.count do
            local value = m.samples[i]
            if value then
                table.insert(lines, string.format("%s,%d,%.4f", metricName, i, value))
            end
        end
    end
    table.insert(lines, "")
    table.insert(lines, "metric,avg_ms,min_ms,max_ms,p95_ms,p99_ms,sample_count")
    for metricName in pairs(metrics) do
        local s = ComputeStats(metricName)
        table.insert(lines, string.format("%s,%.4f,%.4f,%.4f,%.4f,%.4f,%d",
            metricName, s.avg, s.min, s.max, s.p95, s.p99, s.count))
    end
    table.insert(lines, "")
    table.insert(lines, "counter,value")
    for name, value in pairs(counters) do
        table.insert(lines, string.format("%s,%s", name, tostring(value)))
    end
    file.Write(filename, table.concat(lines, "\n"))
    vrmod.logger.Info("Profiler data exported to data/%s", filename)
    chat.AddText(Color(0, 255, 100), "[VRMod] ", Color(255, 255, 255), "Profiler exported to data/" .. filename)
end)
function vrmod.synthesis.profiler.RecordSample(metric, value)
    RecordSample(metric, value)
end
function vrmod.synthesis.profiler.StartTimer(metric)
    metrics["_timer_" .. metric] = SysTime()
end
function vrmod.synthesis.profiler.StopTimer(metric)
    local key = "_timer_" .. metric
    local start = metrics[key]
    if start then
        local dt = (SysTime() - start) * 1000
        RecordSample(metric, dt)
        metrics[key] = nil
    end
end
