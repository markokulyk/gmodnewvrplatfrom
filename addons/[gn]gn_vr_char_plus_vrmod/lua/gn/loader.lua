function VRMod_Loader(folder)
    if folder:sub(-1) ~= "/" then folder = folder .. "/" end
    local parts = string.Explode("/", string.TrimRight(folder, "/"))
    local subsystemName = parts[#parts] or folder
    local function includeFile(f)
        local path = folder .. f
        if f:StartWith("sh_") then
            if SERVER then AddCSLuaFile(path) end
            include(path)
            return
        end
        if f:StartWith("sv_") then
            if SERVER then
                include(path)
            end
            return
        end
        if f:StartWith("cl_") then
            if SERVER then
                AddCSLuaFile(path)
            else
                include(path)
            end
            return
        end
    end
    local files, _ = file.Find(folder .. "*.lua", "LUA")
    table.sort(files)
    local sh_files, sv_files, cl_files = {}, {}, {}
    for _, f in ipairs(files) do
        if f ~= "loader.lua" and f ~= "init.lua" then
            if f:StartWith("sh_") then
                table.insert(sh_files, f)
            elseif f:StartWith("sv_") then
                table.insert(sv_files, f)
            elseif f:StartWith("cl_") then
                table.insert(cl_files, f)
            end
        end
    end
    for _, f in ipairs(sh_files) do
        includeFile(f)
    end
    for _, f in ipairs(sv_files) do
        includeFile(f)
    end
    for _, f in ipairs(cl_files) do
        includeFile(f)
    end
    vrmod = vrmod or {}
    vrmod.status = vrmod.status or {}
    vrmod.status[subsystemName] = true
    MsgC(Color(0, 200, 0), "Subsystem initialized: ", color_white, string.upper(subsystemName), "\n")
end
