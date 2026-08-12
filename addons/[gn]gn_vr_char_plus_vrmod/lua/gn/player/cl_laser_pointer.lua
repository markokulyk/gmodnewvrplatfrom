if CLIENT then
    local convars = vrmod.GetConvars()
    local laserColor = Color(255, 0, 0, 255)
    local LaserMaterial = Material("cable/red") 
    do
        local matData = {
            ["$basetexture"] = "color/white",
            ["$additive"] = "1", 
            ["$vertexcolor"] = "1", 
            ["$vertexalpha"] = "1", 
            ["$nocull"] = "1", 
            ["$ignorez"] = "0", 
        }
        local success, customMat = pcall(CreateMaterial, "CustomLaserMaterial", "UnlitGeneric", matData)
        if success and customMat then LaserMaterial = customMat end
    end
    local GlowSprite = Material("sprites/glow04_noz")
    local function UpdateLaserColor(colorString)
        local r, g, b, a = string.match(colorString, "(%d+),(%d+),(%d+),(%d+)")
        if not (r and g and b and a) then return end
        laserColor = Color(tonumber(r), tonumber(g), tonumber(b), tonumber(a))
    end
    vrmod.AddCallbackedConvar("vrmod_laser_color", nil, "255,0,0,255", nil, "", nil, nil, nil, function(newValue) UpdateLaserColor(newValue) end)
    local function getFlickerWidth()
        return 0.05 + math.abs(math.sin(CurTime() * 40)) * 0.05
    end
    local function drawLaser()
        if not g_VR.viewModelMuzzle or g_VR.menuFocus then return end
        local wep = LocalPlayer():GetActiveWeapon()
        if not IsValid(wep) or g_VR.viewModelInfo[wep:GetClass()].noLaser then return end
        local startPos = g_VR.viewModelMuzzle.Pos
        local dir = g_VR.viewModelMuzzle.Ang:Forward()
        local endPos = startPos + dir * 10000
        local tr = util.TraceLine({
            start = startPos,
            endpos = endPos,
            filter = LocalPlayer(),
        })
        local function ScaleAlpha(col, scale)
            return Color(col.r, col.g, col.b, math.Clamp(col.a * scale, 0, 255))
        end
        render.SetMaterial(LaserMaterial)
        render.DrawBeam(startPos, tr.HitPos, getFlickerWidth(), 0, 1, laserColor)
        render.SetMaterial(GlowSprite)
        render.DrawSprite(startPos, 1, 1, laserColor)
        if tr.Hit then render.DrawSprite(tr.HitPos + tr.HitNormal * 1, 8, 8, ScaleAlpha(laserColor, 1.2)) end
    end
    local function setLaserEnabled(enabled)
        if enabled then
            hook.Add("PostDrawTranslucentRenderables", "vrmod_laserpointer", drawLaser)
        else
            hook.Remove("PostDrawTranslucentRenderables", "vrmod_laserpointer")
        end
        RunConsoleCommand("vrmod_laserpointer", enabled and "1" or "0")
    end
    concommand.Add("vrmod_togglelaserpointer", function()
        local enabled = GetConVar("vrmod_laserpointer"):GetBool()
        setLaserEnabled(not enabled)
    end)
    hook.Add("VRMod_Start", "laserOn", function()
        timer.Simple(0.1, function()
            if GetConVar("vrmod_laserpointer"):GetBool() then setLaserEnabled(true) end
            local laserColorConvar = GetConVar("vrmod_laser_color")
            if laserColorConvar then UpdateLaserColor(laserColorConvar:GetString()) end
        end)
    end)
end
