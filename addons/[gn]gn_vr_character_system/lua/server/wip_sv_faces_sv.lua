util.AddNetworkString('DrawFaces')
util.AddNetworkString('CreateFaceChangingMenu')
util.AddNetworkString('UpdateCharacterVisual')
util.AddNetworkString("ChangeBodygroup")

local ListOfFacesPlyBase = {}
local ListOfFacesPly = {}

--[[ if file.Exists("ListOfFacesPly.json", "DATA") then
    ListOfFacesPlyBase = (util.JSONToTable(file.Read('ListOfFacesPly.json')) or {})

    for v, k in pairs(player.GetAll()) do
        ListOfFacesPly[k:SteamID()] = (ListOfFacesPlyBase[k:SteamID()] or {1,1,1,1})
    end
end ]]

function DkstFacesAddPlayer(ply)
    if sql.QueryValue("SELECT id FROM CharactersFaces WHERE id = '" .. ply:SteamID() .. "' AND name = '" .. ply.SelectedCharacterName .. "' ") == nil then
        -- print("[DF] Inserting!")
        sql.Query("INSERT INTO CharactersFaces ('id', 'name', 'face_male','face_female','color_hair','color_beard') VALUES ('" .. ply:SteamID() .. "','" .. ply.SelectedCharacterName .. "','1','1','1','1')")
        ply.character_face = {["face_male"] = 1,["face_female"] = 1,["color_hair"] = 1,["color_beard"] = 1}
    else
        ply.character_face = sql.QueryRow("SELECT * FROM CharactersFaces WHERE id = '" .. ply:SteamID() .. "' AND name = '" .. ply.SelectedCharacterName .. "' ")
        ply.character_face["id"] = nil
        ply.character_face["name"] = nil
        for v, k in pairs(ply.character_face) do
            ply.character_face[v] = tonumber(k)
        end
    end
	ply.character_face = ply.character_face or {["face_male"] = 1,["face_female"] = 1,["color_hair"] = 1,["color_beard"] = 1}
end

--player.GetBySteamID( string steamID )
local function RemovePlayers()
    for v, k in pairs(table.GetKeys(ListOfFacesPly)) do
		if player.GetBySteamID(k) == nil then
            ListOfFacesPly[k] = nil
        end
    end
end

local function SaveFaces(ply)
    sql.Query("UPDATE CharactersFaces SET face_male = '" .. ply.character_face["face_male"] .. "', face_female = '" .. ply.character_face["face_female"] .. "', color_hair = '" .. ply.character_face["color_hair"] .. "',color_beard= '" .. ply.character_face["color_beard"] .. "' WHERE id = '" .. ply:SteamID() .. "' AND name = '" .. ply.SelectedCharacterName .. "'")
end

local function SetFace(ply)
    timer.Simple(0.3, function()
        if ply.character_face == nil then return end
        if ply:Team() == 0 then return end
        local info = ListOfJobs[RPExtraTeams[ply:Team()].facegroup]
        if info == nil then return end
        local way = ''
        --print("[FS] 2")
        --print(info['subf'])
        if info['male'] == true  then
            ply:SetSubMaterial(info['subf'], ListOfFaces.Way .. ListOfFaces.M[ply.character_face["face_male"]])
        elseif info['female'] == true then
           ply:SetSubMaterial(info['subf'], ListOfFaces.Way .. ListOfFaces.F[ply.character_face["face_female"]])
        end

        if info['hair'] == true then
            for v, k in pairs(info['subh']) do
                ply:SetSubMaterial(k, ListOfFaces.Way .. ListOfHairs[ply.character_face["color_hair"]][v])
            end
        end

        if info['beard'] == true  then
            for v, k in pairs(info['subb']) do
                ply:SetSubMaterial(k, ListOfFaces.Way .. ListOfBeards[ply.character_face["color_beard"]][v])
            end
        end
        --print("[FS] 3")
    end)
end

hook.Add("PlayerJoinTeam", "SetFace_", SetFace)
hook.Add("OnPlayerChangedTeam", "SetFace2_", SetFace)
hook.Add("PlayerSpawn", "SetFace3_", SetFace)

hook.Add("PlayerSetModel", "Cleaning",function(ply)
    local count = ply:GetNumBodyGroups()

    for i = 0, count - 1 do
        ply:SetBodygroup(i, 0)
    end
end)

--[[ function FaceLoaderF(ply, tbl)
    if tbl[1] ~= -1 then
        ListOfFacesPly[ply:SteamID()] = tbl
		ListOfFacesPlyBase[ply:SteamID()] = tbl
    end
    SetFace(ply)
end ]]

function FaceUpdater(ply, tbl, do_save)
    local changed = false

    for v, k in pairs(tbl) do
        if k ~= -1 then
            ply.character_face[v] = k
            changed = true
        end
    end

    SetFace(ply)

    if do_save then
        SaveFaces(ply)
    end
end

local function SetBgs(ply)
    timer.Simple(0.1, function()
        if ply.SelectedCharacterName != nil then
            local bg_str = sql.QueryValue("SELECT bodygroups FROM CharactersBodygroups WHERE id ='" .. ply:SteamID() .. "' AND name ='" .. ply.SelectedCharacterName .. "' AND profession = '" .. ply:Team() .. "'")
            if bg_str != nil then
                if string.find(bg_str, ",") then
                    -- comma-separated format: supports values >= 10
                    local vals = string.Explode(",", bg_str)
                    for i, v in ipairs(vals) do
                        ply:SetBodygroup(i - 1, tonumber(v) or 0)
                    end
                else
                    -- legacy single-char format
                    ply:SetBodyGroups(bg_str)
                end
            end
        end
    end)
end

local function UpdateBgs(ply, cname)
    local name = cname or ply.SelectedCharacterName
    local parts = {}
    for v = 0, ply:GetNumBodyGroups() - 1, 1 do
        parts[#parts + 1] = tostring(ply:GetBodygroup(v))
    end
    local bg_str = table.concat(parts, ",")

    print(RPExtraTeams[ply:Team()].command)

    if RPExtraTeams[ply:Team()].command == sql.QueryValue("SELECT Team FROM Characters WHERE SteamID = '"..ply:SteamID().."' AND Name = '"..name.."'") then
        if sql.QueryValue("SELECT bodygroups FROM CharactersBodygroups WHERE id ='" .. ply:SteamID() .. "' AND name ='" .. name .. "'") != nil then
            
            sql.Query("UPDATE CharactersBodygroups SET profession = '" .. ply:Team() .. "', bodygroups = '" .. bg_str .. "' WHERE id ='" .. ply:SteamID() .. "' AND name ='" .. name .. "'")
        else
            sql.Query("INSERT INTO CharactersBodygroups ('id', 'name','profession','bodygroups') VALUES ('" .. ply:SteamID() .. "', '" .. name .. "', '" .. ply:Team() .. "', '" .. bg_str .. "')")
        end
    end
end

hook.Add("PlayerJoinTeam", "SetBG_", SetBgs)
hook.Add("OnPlayerChangedTeam", "SetBG2_", SetBgs)
hook.Add("PlayerSpawn", "SetBG3_", SetBgs)

net.Receive("ChangeBodygroup", function(len, ply)
    local bodygroup = tonumber(net.ReadString())
    local value = net.ReadInt(32)
    local shoul_save = net.ReadBool(true)

    ply:SetBodygroup(bodygroup, value)

    if shoul_save then
        local cname = net.ReadString()
        UpdateBgs(ply, cname)
    end
end)


local function RetranslateToCl(num, ply)
	local pl = net.ReadEntity()
	local pl2 = net.ReadEntity()
	local do_save = net.ReadBool()

	if not ply:IsSuperAdmin() then return end
    
	pl:ChatPrint("Адміністратор " .. ply:Nick() .. " дозволив вам відредагувати персонажа.")
	for k,c in pairs(player.GetAll()) do
		if c:IsSuperAdmin() then
			if c:SteamID() ~= ply:SteamID() then
				c:ChatPrint("Адміністратор " .. ply:Nick() .. " дозволив " .. pl:Nick() .. " відредагувати персонажа.")
			end
		end
	end
	pl.do_save = do_save
    pl.CanEditChar=true
    net.Start('CreateFaceChangingMenu')
		net.WriteEntity(pl)
    net.Send(pl2)
end

net.Receive("UpdateCharacterVisual", RetranslateToCl)

local function SetMaterials(num,ply)
	//local rpn = net.ReadString()
	local tbl = net.ReadTable()
	local do_save = ply.do_save or false
	if (ply.CanEditChar or false)  then
		if do_save then
			DB.StoreRPName(ply, rpn)
		end
		FaceUpdater(ply,tbl, do_save)

		ply.CanEditChar = false
		ply.do_save = false
	end
end

net.Receive('CreateFaceChangingMenu',SetMaterials)
