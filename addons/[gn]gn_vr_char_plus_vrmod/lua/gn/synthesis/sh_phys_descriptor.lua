vrmod.synthesis = vrmod.synthesis or {}
vrmod.synthesis.MaterialClass = {
    METAL    = 1,
    WOOD     = 2,
    GLASS    = 3,
    PLASTIC  = 4,
    ORGANIC  = 5,
    CONCRETE = 6,
    FABRIC   = 7,
    LIQUID   = 8,
    ENERGY   = 9,
}
local MC = vrmod.synthesis.MaterialClass
local MaterialNames = {
    [MC.METAL]    = "Metal",
    [MC.WOOD]     = "Wood",
    [MC.GLASS]    = "Glass",
    [MC.PLASTIC]  = "Plastic",
    [MC.ORGANIC]  = "Organic",
    [MC.CONCRETE] = "Concrete",
    [MC.FABRIC]   = "Fabric",
    [MC.LIQUID]   = "Liquid",
    [MC.ENERGY]   = "Energy",
}
function vrmod.synthesis.GetMaterialName(id)
    return MaterialNames[id] or "Unknown"
end
vrmod.synthesis.SourceToMaterialClass = {
    [MAT_METAL]       = MC.METAL,
    [MAT_WOOD]        = MC.WOOD,
    [MAT_GLASS]       = MC.GLASS,
    [MAT_FLESH]       = MC.ORGANIC,
    [MAT_DIRT]        = MC.CONCRETE,
    [MAT_SAND]        = MC.CONCRETE,
    [MAT_TILE]        = MC.CONCRETE,
    [MAT_PLASTIC]     = MC.PLASTIC,
    [MAT_COMPUTER]    = MC.METAL,
    [MAT_GRATE]       = MC.METAL,
    [MAT_ALIENFLESH]  = MC.ORGANIC,
    [MAT_FOLIAGE]     = MC.ORGANIC,
    [MAT_SLOSH]       = MC.LIQUID,
    [MAT_SNOW]        = MC.CONCRETE,
    [MAT_BLOODYFLESH] = MC.ORGANIC,
    [MAT_CLIP]        = MC.PLASTIC,
    [MAT_CONCRETE]    = MC.CONCRETE,
}
local SurfacePropMapping = {
    metal            = MC.METAL,
    metal_box        = MC.METAL,
    metal_bouncy     = MC.METAL,
    metal_barrel     = MC.METAL,
    metal_panel      = MC.METAL,
    metalpanel       = MC.METAL,
    metalvent        = MC.METAL,
    weapon           = MC.METAL,
    wood             = MC.WOOD,
    wood_box         = MC.WOOD,
    wood_crate       = MC.WOOD,
    wood_plank       = MC.WOOD,
    wood_furniture   = MC.WOOD,
    wood_panel       = MC.WOOD,
    wood_solid       = MC.WOOD,
    glass            = MC.GLASS,
    glassbottle      = MC.GLASS,
    glass_sheet      = MC.GLASS,
    plastic          = MC.PLASTIC,
    plastic_barrel   = MC.PLASTIC,
    plastic_box      = MC.PLASTIC,
    rubber           = MC.PLASTIC,
    rubbertire       = MC.PLASTIC,
    flesh            = MC.ORGANIC,
    watermelon       = MC.ORGANIC,
    zombieflesh      = MC.ORGANIC,
    alienflesh       = MC.ORGANIC,
    antlion          = MC.ORGANIC,
    concrete         = MC.CONCRETE,
    concrete_block   = MC.CONCRETE,
    rock             = MC.CONCRETE,
    brick            = MC.CONCRETE,
    gravel           = MC.CONCRETE,
    sand             = MC.CONCRETE,
    dirt             = MC.CONCRETE,
    mud              = MC.CONCRETE,
    tile             = MC.CONCRETE,
    plaster          = MC.CONCRETE,
    ceiling_tile     = MC.CONCRETE,
    paper            = MC.FABRIC,
    papercup         = MC.FABRIC,
    cardboard        = MC.FABRIC,
    carpet           = MC.FABRIC,
    cloth            = MC.FABRIC,
    water            = MC.LIQUID,
    slime            = MC.LIQUID,
    slosh            = MC.LIQUID,
    wade             = MC.LIQUID,
}
vrmod.synthesis.DefaultPhysProps = {
    [MC.METAL]    = { density = 7800, friction = 0.60, restitution = 0.30 },
    [MC.WOOD]     = { density = 600,  friction = 0.50, restitution = 0.20 },
    [MC.GLASS]    = { density = 2500, friction = 0.40, restitution = 0.50 },
    [MC.PLASTIC]  = { density = 950,  friction = 0.40, restitution = 0.40 },
    [MC.ORGANIC]  = { density = 1000, friction = 0.70, restitution = 0.10 },
    [MC.CONCRETE] = { density = 2300, friction = 0.80, restitution = 0.15 },
    [MC.FABRIC]   = { density = 300,  friction = 0.90, restitution = 0.05 },
    [MC.LIQUID]   = { density = 1000, friction = 0.01, restitution = 0.00 },
    [MC.ENERGY]   = { density = 0,    friction = 0.00, restitution = 1.00 },
}
vrmod.synthesis.CollisionType = {
    NONE   = "none",
    SPHERE = "sphere",
    BOX    = "box",
    CONVEX = "convex",
}
function vrmod.synthesis.CreateDescriptor(data)
    data = data or {}
    local materialClass = data.materialClass or MC.CONCRETE
    local defaults = vrmod.synthesis.DefaultPhysProps[materialClass] or vrmod.synthesis.DefaultPhysProps[MC.CONCRETE]
    local desc = {
        mass          = data.mass or 1,
        friction      = data.friction or defaults.friction,
        restitution   = data.restitution or defaults.restitution,
        materialClass = materialClass,
        collisionType = data.collisionType or vrmod.synthesis.CollisionType.CONVEX,
        surfaceArea   = data.surfaceArea or 0,
        volume        = data.volume or 0,
        density       = data.density or defaults.density,
        centerOfMass  = data.centerOfMass or Vector(0, 0, 0),
        inertiaTensor = data.inertiaTensor or Vector(1, 1, 1),
    }
    return desc
end
function vrmod.synthesis.ClassifyMaterial(ent)
    if not IsValid(ent) then return MC.CONCRETE end
    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        local surfaceProp = phys:GetMaterial()
        if surfaceProp and surfaceProp ~= "" then
            local lower = string.lower(surfaceProp)
            if SurfacePropMapping[lower] then
                return SurfacePropMapping[lower]
            end
            for key, class in pairs(SurfacePropMapping) do
                if string.find(lower, key, 1, true) then
                    return class
                end
            end
        end
    end
    local pos = ent:GetPos()
    local tr = util.TraceLine({
        start = pos + Vector(0, 0, 1),
        endpos = pos - Vector(0, 0, 10),
        filter = ent,
        mask = MASK_SOLID,
    })
    if tr.Hit and tr.MatType then
        local mapped = vrmod.synthesis.SourceToMaterialClass[tr.MatType]
        if mapped then return mapped end
    end
    local model = ent:GetModel()
    if model then
        local lower = string.lower(model)
        if lower:find("metal") or lower:find("steel") or lower:find("iron") then return MC.METAL end
        if lower:find("wood") or lower:find("plank") or lower:find("crate") then return MC.WOOD end
        if lower:find("glass") or lower:find("bottle") then return MC.GLASS end
        if lower:find("plastic") or lower:find("rubber") then return MC.PLASTIC end
        if lower:find("flesh") or lower:find("body") or lower:find("ragdoll") then return MC.ORGANIC end
        if lower:find("concrete") or lower:find("rock") or lower:find("brick") then return MC.CONCRETE end
        if lower:find("cloth") or lower:find("paper") or lower:find("cardboard") then return MC.FABRIC end
    end
    return MC.CONCRETE
end
function vrmod.synthesis.InferDescriptor(ent)
    if not IsValid(ent) then
        return vrmod.synthesis.CreateDescriptor()
    end
    local phys = ent:GetPhysicsObject()
    local materialClass = vrmod.synthesis.ClassifyMaterial(ent)
    local defaults = vrmod.synthesis.DefaultPhysProps[materialClass] or vrmod.synthesis.DefaultPhysProps[MC.CONCRETE]
    local mass = 1
    local surfaceArea = 0
    local volume = 0
    local density = defaults.density
    local centerOfMass = Vector(0, 0, 0)
    local inertiaTensor = Vector(1, 1, 1)
    local friction = defaults.friction
    local restitution = defaults.restitution
    local collisionType = vrmod.synthesis.CollisionType.NONE
    if IsValid(phys) then
        mass = phys:GetMass()
        centerOfMass = phys:GetMassCenter()
        inertiaTensor = phys:GetInertia()
        local mins, maxs = phys:GetAABB()
        if mins and maxs then
            local size = maxs - mins
            volume = math.abs(size.x * size.y * size.z)
        end
        if mins and maxs then
            local sx = math.abs(maxs.x - mins.x)
            local sy = math.abs(maxs.y - mins.y)
            local sz = math.abs(maxs.z - mins.z)
            surfaceArea = 2 * (sx * sy + sy * sz + sx * sz)
        end
        if volume > 0 then
            density = mass / volume
        end
        local solidType = ent.GetSolidType and ent:GetSolidType() or SOLID_VPHYSICS
        if solidType == SOLID_VPHYSICS then
            collisionType = vrmod.synthesis.CollisionType.CONVEX
        elseif solidType == SOLID_BBOX then
            collisionType = vrmod.synthesis.CollisionType.BOX
        elseif solidType == SOLID_BSP then
            collisionType = vrmod.synthesis.CollisionType.BOX
        elseif solidType == SOLID_NONE then
            collisionType = vrmod.synthesis.CollisionType.NONE
        else
            collisionType = vrmod.synthesis.CollisionType.CONVEX
        end
    end
    return vrmod.synthesis.CreateDescriptor({
        mass          = mass,
        friction      = friction,
        restitution   = restitution,
        materialClass = materialClass,
        collisionType = collisionType,
        surfaceArea   = surfaceArea,
        volume        = volume,
        density       = density,
        centerOfMass  = centerOfMass,
        inertiaTensor = inertiaTensor,
    })
end
function vrmod.synthesis.ValidateDescriptor(desc)
    if not desc then return false, "Descriptor is nil" end
    if not isnumber(desc.mass) or desc.mass < 0 then return false, "Invalid mass: " .. tostring(desc.mass) end
    if not isnumber(desc.friction) or desc.friction < 0 or desc.friction > 1 then return false, "Invalid friction: " .. tostring(desc.friction) end
    if not isnumber(desc.restitution) or desc.restitution < 0 or desc.restitution > 1 then return false, "Invalid restitution: " .. tostring(desc.restitution) end
    if not desc.materialClass or not MaterialNames[desc.materialClass] then return false, "Invalid materialClass: " .. tostring(desc.materialClass) end
    if not isnumber(desc.volume) or desc.volume < 0 then return false, "Invalid volume: " .. tostring(desc.volume) end
    if not isvector(desc.centerOfMass) then return false, "Invalid centerOfMass" end
    if not isvector(desc.inertiaTensor) then return false, "Invalid inertiaTensor" end
    return true, nil
end
function vrmod.synthesis.SerializeDescriptor(desc)
    net.WriteFloat(desc.mass)
    net.WriteFloat(desc.friction)
    net.WriteFloat(desc.restitution)
    net.WriteUInt(desc.materialClass, 4)
    net.WriteFloat(desc.surfaceArea)
    net.WriteFloat(desc.volume)
    net.WriteFloat(desc.density)
    net.WriteVector(desc.centerOfMass)
    net.WriteVector(desc.inertiaTensor)
    local ctMap = { none = 0, sphere = 1, box = 2, convex = 3 }
    net.WriteUInt(ctMap[desc.collisionType] or 3, 2)
end
function vrmod.synthesis.DeserializeDescriptor()
    local desc = {}
    desc.mass          = net.ReadFloat()
    desc.friction      = net.ReadFloat()
    desc.restitution   = net.ReadFloat()
    desc.materialClass = net.ReadUInt(4)
    desc.surfaceArea   = net.ReadFloat()
    desc.volume        = net.ReadFloat()
    desc.density       = net.ReadFloat()
    desc.centerOfMass  = net.ReadVector()
    desc.inertiaTensor = net.ReadVector()
    local ctIdx = net.ReadUInt(2)
    local ctNames = { [0] = "none", [1] = "sphere", [2] = "box", [3] = "convex" }
    desc.collisionType = ctNames[ctIdx] or "convex"
    return desc
end
function vrmod.synthesis.DescriptorToString(desc)
    if not desc then return "nil" end
    return string.format(
        "{mat=%s, mass=%.1f, vol=%.1f, dens=%.1f, fric=%.2f, rest=%.2f, col=%s, area=%.1f}",
        vrmod.synthesis.GetMaterialName(desc.materialClass),
        desc.mass, desc.volume, desc.density,
        desc.friction, desc.restitution,
        desc.collisionType, desc.surfaceArea
    )
end
