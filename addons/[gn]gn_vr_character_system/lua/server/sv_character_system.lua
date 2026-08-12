util.AddNetworkString("OpenCharactersMenuToSV")
util.AddNetworkString("GetCharactersToSV")
util.AddNetworkString("MessageCharacter")
util.AddNetworkString("MessageCharacterInGame")
util.AddNetworkString("GetCharacters")

util.AddNetworkString("GetCharacterLevelsToSV")
util.AddNetworkString("GetCharacterVisual")
util.AddNetworkString("GetCharacterVisualToSV")
util.AddNetworkString("GetCharacterLevels")
util.AddNetworkString("SetCharacterLevelsToSV")

util.AddNetworkString("OpenCharactersMenu")
util.AddNetworkString("CloseCharacterMenu")
util.AddNetworkString("OpenWelcomeMenu")
util.AddNetworkString("OpenResetCharMenu")
util.AddNetworkString("CreateCharacter")
util.AddNetworkString("ChangeCharacter")
util.AddNetworkString("SelectCharacter")
util.AddNetworkString("DeleteCharacter")

util.AddNetworkString("SendLevel")

math.randomseed((os.time() + math.floor(SysTime() * 1000)) % 1000000000) 

local cmd_team = {}

timer.Simple(1, function()
	for v, k in pairs(RPExtraTeams) do
		cmd_team[k["command"]] = v
	end
end)

local function TeamToCMD(id)
	return RPExtraTeams[id]["command"]
end

local function TeamFromCMD(cmd)
	return cmd_team[cmd]
end

local function SendLevel(ply, level)
	net.Start("SendLevel")
		net.WriteInt(level, 10)
	net.Send(ply)
end
local function NotifyCharacter(ply, text)
	net.Start("MessageCharacterInGame")
		net.WriteString(text)
	net.Send(ply)
end

Characters = Characters or {}

local function SQLEscape(str)
	if str == nil then return "NULL" end
	return sql.SQLStr(str)
end

function Characters.Query(str)
	local result = sql.Query(str)
	if (sql.LastError() ~= nil) and (sql.LastError() ~= "") then
		MsgC(Color(255, 0, 0), "--------------ERROR-----------------\n")
		print("[Characters SQLite]: Error! The query \"" .. (str ~= nil and str or "") .. "\" failed: " .. (sql.LastError() ~= nil and sql.LastError() or ""))
		return
	end
	return result
end

function CharacterSave(ply)
	-- if ply.AdditionalHealth == nil then
		-- ply.AdditionalHealth = 0
		-- ply.AdditionalArmor = 0
	-- end

	-- local hp = ply:Health() - ply.AdditionalHealth
	local hp = ply:Health()
	-- local armor = ply:Armor() - ply.AdditionalArmor
	local armor = ply:Armor()
	
	if ply:IsBot() then
		return
	end
	
	if hp < 1 then
		return
	end
	
	if armor < 0 then 
		armor = 0
	end
	
	-- print(hp)
	-- print(armor)
	-- print(ply:getDarkRPVar("money"))
	-- print(tostring(ply:isWanted() and true or false))
	-- print(ply:getDarkRPVar("wantedReason") or "None")
	-- print(ply:getDarkRPVar("wantedBy") or "None")
	-- print(ply:SteamID())
	-- print(ply.SelectedCharacterName)

	if ply.SelectedCharacter > 0 then
		sql.Query("UPDATE Characters SET Health = " .. tonumber(hp) .. ", Armor = " .. tonumber(armor) ..", Money = " .. tonumber(ply:getDarkRPVar("money")) .. ", Wanted = " .. SQLEscape(tostring((ply:isWanted() and true or false))) .. ", WantedReason = " .. SQLEscape(ply:getDarkRPVar("wantedReason") or "None") .. ", WantedBy = " .. SQLEscape(ply:getDarkRPVar("wantedBy") or "None") .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(ply.SelectedCharacterName))
	end
end
 
function OpenCharactersMenu(_, ply)
	--if  ply.FirstAuth == false then return end
  
	if ply.SelectedCharacterName then
		CharacterSave(ply)
	end

	local plytable = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()))
	local bodygroups = sql.Query("SELECT * FROM CharactersBodygroups WHERE id = " .. SQLEscape(ply:SteamID()))
	local charslevel = {}
	
	if not plytable then plytable = {} end
	
	for k,v in pairs(plytable) do
		if istable(v) then
			v.Health 	= util.StringToType(v.Health, "int")
			v.Armor 	= util.StringToType(v.Armor, "int")
			v.Money 	= util.StringToType(v.Money, "int")
			v.Team 		= TeamFromCMD (v.Team)
			v.Deaths 	= util.StringToType(v.Deaths, "int")
			v.Wanted 	= util.StringToType(v.Wanted, "bool")

			charslevel[k] = GetLevelData(ply, v.Name)

			if bodygroups ~= nil and bodygroups[k] ~= nil then
				v.BodyGroups = bodygroups[k].bodygroups
			else
				v.BodyGroups = ""
			end
		end
	end
  
	net.Start("OpenCharactersMenu")
		net.WriteTable(plytable)
		net.WriteTable(charslevel)
		net.WriteBool(ply.FirstAuth)
	net.Send(ply)
end

hook.Add("DarkRPFinishedLoading", "NewWanted", function()
	DarkRP.registerDarkRPVar("wantedBy", net.WriteString, net.ReadString)
	local plyMeta = FindMetaTable("Player")

	function plyMeta:wanted(actor, reason, timewanted)
	    local suppressMsg = hook.Call("playerWanted", DarkRP.hooks, self, actor, reason)

	    self:setDarkRPVar("wanted", true)
	    self:setDarkRPVar("wantedReason", reason)
	    self:setDarkRPVar("wantedBy", type(actor) == "string" and actor or IsValid(actor) and actor:Nick() or DarkRP.getPhrase("disconnected_player"))

	    -- timer.Create(self:SteamID64() .. " wantedtimer", timewanted or GAMEMODE.Config.wantedtime, 1, function()
	        -- if not IsValid(self) then return end
	        -- self:unWanted()
	    -- end)

	    if suppressMsg then return end

	    -- local actorNick = type(actor) == "string" and actor or IsValid(actor) and actor:Nick() or DarkRP.getPhrase("disconnected_player")
	    local actorNick = type(actor) == "string" and actor or IsValid(actor) and actor:Nick() or Characters.Language[Characters.MainLanguage].WantedBySystem
	    local centerMessage = Characters.Language[Characters.MainLanguage].WantedAdv .. " " .. self:Nick() .. "\n" .. Characters.Language[Characters.MainLanguage].WantedReason .. ": " .. reason .. "\n" .. Characters.Language[Characters.MainLanguage].WantedBy .. ": " .. actorNick
	    -- local printMessage = DarkRP.getPhrase("wanted_by_police_print", actorNick, self:Nick(), reason)

	    for _, ply in ipairs(player.GetAll()) do
	        ply:PrintMessage(HUD_PRINTCENTER, centerMessage)
	        ply:PrintMessage(HUD_PRINTCONSOLE, centerMessage)
	    end

	    DarkRP.log(string.Replace(centerMessage, "\n", " "), Color(0, 150, 255))
	end

	function plyMeta:unWanted(actor)
	    local suppressMsg = hook.Call("playerUnWanted", GAMEMODE, self, actor)
	    self:setDarkRPVar("wanted", nil)
	    self:setDarkRPVar("wantedReason", nil)
	    self:setDarkRPVar("wantedBy", nil)

	    -- timer.Remove(self:SteamID64() .. " wantedtimer")

	    -- if suppressMsg then return end

	    -- local expiredMessage = IsValid(actor) and DarkRP.getPhrase("wanted_revoked", self:Nick(), actor:Nick() or "") or
	        -- DarkRP.getPhrase("wanted_expired", self:Nick())

	    -- DarkRP.log(string.Replace(expiredMessage, "\n", " "), Color(0, 150, 255))

	    -- for _, ply in ipairs(player.GetAll()) do
	        -- ply:PrintMessage(HUD_PRINTCENTER, expiredMessage)
	        -- ply:PrintMessage(HUD_PRINTCONSOLE, expiredMessage)
	    -- end
	end
end)

local function CheckName(ply, name, jobnumber, namecheckdb)
	if namecheckdb then
		local tblall = sql.Query("SELECT * FROM Characters")
		local countchar = 1
		local SteamID = ply:SteamID()
		
		if tblall then
			for k,v in pairs(tblall) do 
				if v.SteamID == SteamID then
					if v.Name == name then
						net.Start("MessageCharacter")
							net.WriteString(Characters.Language[Characters.MainLanguage].NameIsUsedBy .. " " .. countchar)
						net.Send(ply)
						
						return false
					end
					
					countchar = countchar + 1
				end
			
				if v.Name == name then
					net.Start("MessageCharacter")
						net.WriteString(Characters.Language[Characters.MainLanguage].NameIsUsed)
					net.Send(ply)
					
					return false
				end
				
			end
		end
	end
	
	if #name < Characters.NameLengthMin then 
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].NameMinLen .. " - " .. Characters.NameLengthMin)
		net.Send(ply)
		return false
	end
	
	local firstsymb = string.sub(name, 1, 1 )
	local lastsymb = string.sub(name, #name, #name )
	
	if lastsymb == " " or lastsymb == " " or firstsymb == " " or firstsymb == " " then 
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].RemoveSpace)
		net.Send(ply)
		return false
	end

	if #name > 36 then 
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].NameMaxLen .. " - " .. Characters.NameLengthMax)
		net.Send(ply)
		return false
	end

	for k,v in pairs(string.ToTable(name)) do
		if table.HasValue({",", ".", "'", '"', ";", ":", "`", "~",}, v) then
			net.Start("MessageCharacter")
				net.WriteString(Characters.Language[Characters.MainLanguage].ProhibChars)
			net.Send(ply)
			return false
		end
	end
	
	if not table.HasValue(string.ToTable(name), " ") then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].UseRPName)
		net.Send(ply)
		return false
	end
	
	return true
end

local function CheckJob(ply, job)
	if ply == nil  then 
		return false
	elseif job == nil then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].ServerERR)
		net.Send(ply)
		
		return false
	end

	-- if game.IsDedicated() and not API_Whitelistjob_nordahl(ply, job, nil) then
	if game.IsDedicated() and not RealName.CheckAccess(ply, job) then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].JobDeny .. ": " .. Characters.Jobs[1].Name .. " - "  .. team.GetName(Characters.Jobs[1].Team[1]))
		net.Send(ply)
		
		return false
	end
	
	return true
end

net.Receive("OpenCharactersMenuToSV", function(_, ply)
	OpenCharactersMenu(_, ply)
end)


net.Receive("CreateCharacter", function(_, ply)
	local tbl = net.ReadTable()
	local jobnumber = net.ReadInt(10)
	local face_tbl = net.ReadTable()

	if not tbl or not tbl.Name or not tbl.Job or not tbl.Description then
		NotifyCharacter(ply, Characters.Language[Characters.MainLanguage].ServerERR)
		return
	end

	-- Validate face_tbl structure and bounds
	if not face_tbl or #face_tbl ~= 4 then
		NotifyCharacter(ply, Characters.Language[Characters.MainLanguage].ServerERR)
		return
	end

	for i = 1, 4 do
		local val = tonumber(face_tbl[i])
		if not val or val < 1 or val > 50 then
			NotifyCharacter(ply, Characters.Language[Characters.MainLanguage].ServerERR)
			return
		end
		face_tbl[i] = math.floor(val)
	end

	if CheckName(ply, tbl.Name, jobnumber, true) == false then return end

	local tbl2 = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()))


	if tbl2 then
		if not table.HasValue(Characters.Thirdslot, ply:GetUserGroup()) and #tbl2 > 1 then
			net.Start("MessageCharacter")
				net.WriteString(Characters.Language[Characters.MainLanguage].SlotDeny)
			net.Send(ply)
			return
		end
		
		if #tbl2 > 3 then
			net.Start("MessageCharacter")
				net.WriteString(Characters.Language[Characters.MainLanguage].SlotMax)
			net.Send(ply)
			return
		end
		
		for k,v in pairs(tbl2) do
			if v.Name == tbl.Name then
					net.Start("MessageCharacter")
						net.WriteString(Characters.Language[Characters.MainLanguage].NameIsUsed)
					net.Send(ply)
				return
			end
		end
	end
	
	if CheckJob(ply, jobnumber) == false then
		jobnumber = TEAM_ig_reservist or 1
	end
	
	if tbl.Description == Characters.Language[Characters.MainLanguage].CharDesc then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].DescUnique)
		net.Send(ply)
		return
	end
	
	if #tbl.Description < 16 then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].DescMinLen .. " - " .. Characters.DescLengthMin)
		net.Send(ply)
		return
	end
	
	if #tbl.Description > 36 then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].DescMaxLen .. " - " .. Characters.DescLengthMax)
		net.Send(ply)
		return
	end
	
	if jobnumber == nil or jobnumber < 0 or jobnumber > #RPExtraTeams then
		jobnumber = TEAM_ig_reservist or 1
	end

	local Name = tbl.Name
	local Job = tbl.Job
	local Team = RPExtraTeams[jobnumber]["command"]
	local Model = ""
	
	if istable(RPExtraTeams[jobnumber].model) then
		Model = RPExtraTeams[jobnumber].model[1]
	else
		Model = RPExtraTeams[jobnumber].model	
	end
	if not Name or not Model or not Job then 
		return 
	end
	local name = string.ToTable(ply:Nick())
	local name_ = ""
	for v, k in pairs(name) do
		if k ~= "'" then
			name_ = name_ .. k
		end
	end

	print("Created character for ".. ply:Nick() .. " ["..ply:SteamID().."] " .. "with name " .. tbl.Name .. " and job id " .. tostring(jobnumber) .. ", job: "..Job..", team cmd: " .. Team)

	sql.Query("INSERT INTO Characters ('SteamID', 'PlayerName', 'Name', 'Job', 'Team', 'Model', 'Health', 'Armor', 'Money', 'Description', 'Deaths', 'Wanted', 'WantedReason', 'WantedBy', 'Inventory', 'InventoryActive', 'InventoryAmmo') VALUES (" .. SQLEscape(ply:SteamID()) .. "," .. SQLEscape(name_) .. "," .. SQLEscape(Name) .. "," .. SQLEscape(Job) .. "," .. SQLEscape(Team) .. "," .. SQLEscape(Model) .. ", 100, 0, 500," .. SQLEscape(tbl.Description) .. ", 0, 'false', 'None', 'None', '', '', '')")

	sql.Query("INSERT INTO CharactersLevel ('SteamID', 'Name', 'Levels', 'Points', 'BonusPoints', 'PhysicalConditioning', 'MovementEfficiency', 'BalanceStability', 'LoadHandling', 'SuppressionResistance', 'FatigueResistance', 'FocusReaction', 'WeaponHandling', 'SituationalAwareness') VALUES (" .. SQLEscape(ply:SteamID()) .. "," .. SQLEscape(Name) .. ", 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)")

	sql.Query("INSERT INTO CharactersFaces ('id', 'name', 'face_male','face_female','color_hair','color_beard') VALUES (" .. SQLEscape(ply:SteamID()) .. "," .. SQLEscape(Name) .. "," .. tonumber(face_tbl[1]) .. "," .. tonumber(face_tbl[2]) .. "," .. tonumber(face_tbl[3]) .. "," .. tonumber(face_tbl[4]) .. ")")
	ply.character_face = {["face_male"] = face_tbl[1],["face_female"] = face_tbl[2],["color_hair"] = face_tbl[3],["color_beard"] = face_tbl[4]}
	
	OpenCharactersMenu(_, ply)
end)

net.Receive("SelectCharacter", function(_, ply)
	local a = net.ReadUInt(3)
	local delaytime = 60
	
	if a < 1 or a > 3 then
		NotifyCharacter(ply, "CHEATS DETECTED")
		return
	end
	
	if ply.SelectedCharacterName then
		CharacterSave(ply)
	end

	local b = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()))

	if not b then
		return
	end

	local c = b[a]
	if not c then return end
	c.Team = TeamFromCMD(c.Team)
	if CheckJob(ply, util.StringToType(c.Team, "int")) == false  then
		return
	end

	ply.SelectedCharacter = a
	ply.SelectedCharacterTime = CurTime()
	ply.SelectedCharacterName = c.Name

	local bodygroups = sql.Query("SELECT * FROM CharactersBodygroups WHERE id = " .. SQLEscape(ply:SteamID()))
	if bodygroups and bodygroups[a] then
		ply.CharBodyGroups = bodygroups[a].bodygroups
	else
		ply.CharBodyGroups = ""
	end

	-- if (c.Inventory ~= nil and c.InventoryActive ~= nil and c.InventoryAmmo ~= nil) then
	-- 	local inv = util.JSONToTable(c.Inventory)
	-- 	local inv_active = util.JSONToTable(c.InventoryActive)
	-- 	local inv_bandolier = util.JSONToTable(c.InventoryAmmo)
	-- 	if (inv == nil or inv[INV_WEAPON] == nil) then
	-- 		ply.inv = {}
	-- 		ply.inv[INV_WEAPON] = {}
	-- 		ply.inv[INV_ENTITY] = {}
	-- 		ply.inv[INV_FOOD] = {}
	-- 		ply.inv[INV_INGREDIENT] = {}
	-- 		ply:UpdateInventory()
	-- 	else
	-- 		ply.inv = inv
	-- 		ply:UpdateInventory()
	-- 	end
		
	-- 	if inv_active == nil then
	-- 		ply.inv_active = {}
	-- 	else
	-- 		ply.inv_active = inv_active
	-- 	end
	-- 	ply.inv_active_weight = ply:InvGetActiveWeight()
	-- 	if inv_bandolier == nil then
	-- 		ply.inv_bandolier = {}
	-- 	else
	-- 		ply.inv_bandolier = inv_bandolier
	-- 	end
	-- 	ply:UpdateInventoryAdd()
	-- end

	ply:changeTeam(util.StringToType(c.Team, "int"), true, true)
	

	DarkRP.storeRPName(ply, c.Name)
	GetLevel(ply, c.Name)

	ply.FirstAuth = false

	ply.OriginalHealth = ply:Health()
	ply.OriginalArmor = ply:Armor()

	ply.OriginalRunSpeed = ply:GetRunSpeed()
	ply.OriginalWalkSpeed = ply:GetWalkSpeed()
	ply.OriginalDuckSpeed = ply:GetDuckSpeed()
	ply.OriginalJumpPower = ply:GetJumpPower()

	local healthBonus = ply.donepoints[1] * Characters.Skillperpoint[1] * 0.01
	ply.CharHealth = c.Health * (1 + healthBonus)
	ply.CharArmor = c.Armor

	print(c.Model)
	ply:SetModel(c.Model)
	ply:setDarkRPVar("money", c.Money)

	if ply:getDarkRPVar("wanted") then
		ply:unWanted()
	end

	if tobool(c.Wanted) then
		ply:wanted(c.WantedBy, c.WantedReason)
	end

	net.Start("MessageCharacterInGame")
		net.WriteString(Characters.Language[Characters.MainLanguage].WelcomeChar .. " " .. ply:Nick())
	net.Send(ply)

	-- print("Character name: " .. c.Name .. " for ".. ply:Nick() .. " ["..ply:SteamID().."]" .. ", job: "..c.Job..", team id: "..tostring(c.Team))

	net.Start("CloseCharacterMenu")
	net.Send(ply)
	-- DkstFacesAddPlayer(ply)

	if Characters.ForceKill then
		timer.Simple(0.1, function()
			if IsValid(ply) then ply:Spawn() end
		end)
	end
end)


net.Receive("ChangeCharacter", function(_, ply)
	local a = net.ReadUInt(3)
	local Name = net.ReadString()
	local Job = net.ReadString()
	local Jobnumber = net.ReadInt(10)
	
	local SteamID = ply:SteamID()
	local namecheckdb = true

	local b = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(SteamID))
	local c = b[a]
	if not c then return end

	for k, v in pairs(b) do
		if k == a and v.Name == Name then
			namecheckdb = false
		end
	end

	if CheckName(ply, Name, Jobnumber, namecheckdb) == false then return end

	if Jobnumber == nil or Jobnumber < 0 or Jobnumber > #RPExtraTeams then
		return
	end

	local Team = TeamToCMD(Jobnumber)
	local Model = ""

	if istable(RPExtraTeams[Jobnumber].model) then
		Model = RPExtraTeams[Jobnumber].model[1]
	else
		Model = RPExtraTeams[Jobnumber].model
	end

	if not Name or not Model or not Job or not Team then
		return
	end

	sql.Query("UPDATE Characters SET Name = " .. SQLEscape(Name) .. ", Job = " .. SQLEscape(Job) .. ", Team = " .. SQLEscape(Team) .. ", Model = " .. SQLEscape(Model) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(c.Name))
	sql.Query("UPDATE CharactersLevel SET Name = " .. SQLEscape(Name) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(c.Name))
	sql.Query("UPDATE CharactersBodygroups SET name = " .. SQLEscape(Name) .. " WHERE id = " .. SQLEscape(ply:SteamID()) .. " AND name = " .. SQLEscape(c.Name))
	sql.Query("UPDATE CharactersFaces SET name = " .. SQLEscape(Name) .. " WHERE id = " .. SQLEscape(ply:SteamID()) .. " AND name = " .. SQLEscape(c.Name))
	
	OpenCharactersMenu(_, ply)
end)

-- net.Receive("CloseCharacter", function(_, ply)
	-- ply:DrawShadow(true)
	-- ply:SetMaterial("")
	-- ply:SetRenderMode(RENDERMODE_NORMAL)
	-- ply:Fire("alpha", 255, 0)
	-- ply:SetCollisionGroup(COLLISION_GROUP_NONE)
	-- if IsValid(ply:GetActiveWeapon()) then
		-- ply:GetActiveWeapon():SetRenderMode(RENDERMODE_NORMAL)
		-- ply:GetActiveWeapon():Fire("alpha", 255, 0)
		-- ply:GetActiveWeapon():SetMaterial("")
		-- ply:DrawWorldModel(true)
	-- end
-- end)

net.Receive("GetCharacterVisualToSV", function (_, ply)
	local char_name = net.ReadString()
	local i_ = net.ReadFloat()

	local ownerCheck = sql.QueryValue("SELECT SteamID FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(char_name))

	if not ownerCheck then
		NotifyCharacter(ply, Characters.Language[Characters.MainLanguage].CharacterNotFound)
		return
	end

	local team = TeamFromCMD(sql.QueryValue("SELECT Team FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(char_name)))
	local mdl

	if istable(RPExtraTeams[team].model) then
		mdl = RPExtraTeams[team].model[1]
	else
		mdl = RPExtraTeams[team].model
	end

	local bgs = sql.QueryValue("SELECT bodygroups FROM CharactersBodygroups WHERE id = " .. SQLEscape(ply:SteamID()) .. " AND name = " .. SQLEscape(char_name) .. " AND profession = " .. SQLEscape(tostring(team))) or "0"
	local face_tbl = {}
    if sql.QueryValue("SELECT id FROM CharactersFaces WHERE id = " .. SQLEscape(ply:SteamID()) .. " AND name = " .. SQLEscape(char_name)) == nil then
        face_tbl = {["face_male"] = 1,["face_female"] = 1,["color_hair"] = 1,["color_beard"] = 1}
    else
        face_tbl = sql.QueryRow("SELECT * FROM CharactersFaces WHERE id = " .. SQLEscape(ply:SteamID()) .. " AND name = " .. SQLEscape(char_name))
        face_tbl["id"] = nil
        face_tbl["name"] = nil
        for v, k in pairs(face_tbl) do
            face_tbl[v] = tonumber(k)
        end
    end
	
	net.Start("GetCharacterVisual")
		net.WriteString(char_name)
		net.WriteFloat(team)
		net.WriteString(mdl)
		net.WriteString(bgs)
		net.WriteTable(face_tbl)
		net.WriteFloat(i_)
	net.Send(ply)
end)

function GetLevelData(ply, cname)
	local templeveldata = sql.Query("SELECT * FROM CharactersLevel WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(cname))
	
	if templeveldata == nil then
		return nil
	end
	
	local leveldata = {}
	
	leveldata[1] = util.StringToType(templeveldata[1].PhysicalConditioning, "int")
	leveldata[2] = util.StringToType(templeveldata[1].MovementEfficiency, "int")
	leveldata[3] = util.StringToType(templeveldata[1].BalanceStability, "int")
	leveldata[4] = util.StringToType(templeveldata[1].LoadHandling, "int")
	
	leveldata[5] = util.StringToType(templeveldata[1].SuppressionResistance, "int")
	leveldata[6] = util.StringToType(templeveldata[1].FatigueResistance, "int")
	leveldata[7] = util.StringToType(templeveldata[1].FocusReaction, "int")
	
	leveldata[8] = util.StringToType(templeveldata[1].WeaponHandling, "int")
	leveldata[9] = util.StringToType(templeveldata[1].SituationalAwareness, "int")
	
	leveldata[10] = util.StringToType(templeveldata[1].Levels, "int")
	leveldata[11] = util.StringToType(templeveldata[1].Points, "int")
	leveldata[12] = util.StringToType(templeveldata[1].BonusPoints, "int")
	
	return leveldata
end

function GetLevel(ply, cname)
	local mychar = GetLevelData(ply, cname)
	
	if mychar == nil then return end
	
	ply.donepoints = ply.donepoints or {}
	
	for k = 1, 9, 1 do
		ply.donepoints[k] = mychar[k]
	end
	
	ply.level = mychar[10]
	ply.points = mychar[11]
	ply.bonuspoints = mychar[12]
	ply.temppoints = 0
	
	ply.Stamina = ply.Stamina or Characters.BaseValues.StaminaMax
	
	SendLevel(ply, ply.level)
end

function GetLevelGUI(ply, cname, cmodel)
	local delaytime = 5
	
	if ply.LevelCharacterTime and ply.LevelCharacterTime + delaytime > CurTime() then
		net.Start("MessageCharacter")
			net.WriteString(Characters.Language[Characters.MainLanguage].WaitForLevel .. " " .. math.floor(delaytime - (CurTime() - ply.LevelCharacterTime) + 1) .. " " .. Characters.Language[Characters.MainLanguage].WaitForLevelSec)
		net.Send(ply)
		return
	end
	
	local mychar = GetLevelData(ply, cname)
	local donepoints = {}
	
	if mychar == nil then return end
	
	for k = 1, 9, 1 do
		donepoints[k] = mychar[k]
	end
	
	ply.levelgui = mychar[10]
	ply.pointsgui = mychar[11]
	
	net.Start("GetCharacterLevels")
		net.WriteTable(donepoints)
		net.WriteString(cname)
		net.WriteString(cmodel)
		net.WriteInt(ply.levelgui, 8)
		net.WriteInt(ply.pointsgui, 20)
	net.Send(ply)
end

function AddPointsForAll()
	for v, ply in pairs(player.GetAll()) do
		if ply ~= nil and ply:IsConnected() then
			if ply.points == nil or ply.bonuspoints == nil or ply.SelectedCharacter == 0 then continue end
			ply.points = ply.points + 1

			sql.Query("UPDATE CharactersLevel SET Points = " .. tonumber(ply.points) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(ply:Nick()))
			
			if ((ply.points + ply.bonuspoints) * 0.1) / (ply.level * Characters.LevelTimeMultiply) >= ply.level then
				ply.level = ply.level + 1
				
				net.Start("MessageCharacterInGame")
					net.WriteString(Characters.Language[Characters.MainLanguage].LevelUp )
				net.Send(ply)
				
				sql.Query("UPDATE CharactersLevel SET Levels = " .. tonumber(ply.level) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(ply:Nick()))
				ply:ChatPrint(Characters.Language[Characters.MainLanguage].CharLevel .. ": " .. ply.level .. " - " .. Characters.Language[Characters.MainLanguage].CharPlayed .. ": " .. math.Round(ply.points / 60, 2) .. " " .. Characters.Language[Characters.MainLanguage].CharPlayedHours .. " " .. Characters.Language[Characters.MainLanguage].CharPlayedOr .. " " .. ply.points .. " " .. Characters.Language[Characters.MainLanguage].CharPlayedMins)
				
				SendLevel(ply, ply.level)
			end
		end
	end
end

timer.Create("LevelPointsAdd", 60, 0, AddPointsForAll)

net.Receive("GetCharacterLevelsToSV", function(_, ply)
	local cname = net.ReadString()
	local cmodel = net.ReadString()
	
	GetLevelGUI(ply, cname, cmodel)
end)

net.Receive("SetCharacterLevelsToSV", function(_, ply)
	local newdonepoint = net.ReadTable()
	local cname = net.ReadString()
	local sumcheck = 0
	
	if newdonepoint != nil and istable(newdonepoint) and #newdonepoint == 9 then
		for kk = 1, 9, 1 do
			if newdonepoint[kk] == nil or newdonepoint[kk] > 12 or newdonepoint[kk] < 0 then 
				NotifyCharacter(ply, "USING CHEATS?")
				return
			end
			
			sumcheck = sumcheck + newdonepoint[kk]
		end
		
		if ply.levelgui == nil or sumcheck > ply.levelgui * 2 then
			NotifyCharacter(ply, "USING CHEATS?")
			return
		end
		
		ply.LevelCharacterTime = CurTime()

		sql.Query("UPDATE CharactersLevel SET PhysicalConditioning = " .. tonumber(newdonepoint[1]) .. ", MovementEfficiency = " .. tonumber(newdonepoint[2]) .. ", BalanceStability = " .. tonumber(newdonepoint[3]) .. ", LoadHandling = " .. tonumber(newdonepoint[4]) .. ", SuppressionResistance = " .. tonumber(newdonepoint[5]) .. ", FatigueResistance = " .. tonumber(newdonepoint[6]) .. ", FocusReaction = " .. tonumber(newdonepoint[7]) .. ", WeaponHandling = " .. tonumber(newdonepoint[8]) .. ", SituationalAwareness = " .. tonumber(newdonepoint[9]) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(cname))
		
		local mychar = GetLevelData(ply, cname)
		
		if mychar and ply.donepoints then
			for k = 1, 9, 1 do
				ply.donepoints[k] = mychar[k]
			end
		end
	end
end)

-- Physical conditioning
hook.Add("EntityTakeDamage", "PhysicalConditioningDamage", function(ply, dmginfo)
	if not ply:IsPlayer() or not ply.donepoints then return end
	
	local skill = ply.donepoints[1] or 0
	if skill > 0 then
		local damageReduction = skill * Characters.Skillperpoint[1] * 0.01 -- Max: 12 * 2.5 * 0.01 = 0.30
		dmginfo:ScaleDamage(1 - damageReduction) -- Scale: 1.0 → 0.7
	end
end)

-- Movement efficiency + balance + stability + load handling
hook.Add("PlayerSpawn", "SetRealisticSkillsOnSpawn", function(ply)
	ply.donepoints = ply.donepoints or {}
	ply.Stamina = ply.Stamina or Characters.BaseValues.StaminaMax

	-- Ensure playermodel is set on spawn
	if ply.SelectedCharacterName and Characters then
		local charTable = sql.QueryRow("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(ply.SelectedCharacterName))
		if charTable and charTable.Model then
			ply:SetModel(charTable.Model)
		end
	end

	if ply.donepoints[1] == nil or ply.OriginalHealth == nil then 
		return 
	end
	
	local healthBonus = ply.donepoints[1] * Characters.Skillperpoint[1] * 0.01
	local CharMaxHealth = ply.OriginalHealth * (1 + healthBonus)
	local CharMaxArmor = ply.OriginalArmor
	
	if ply.CharHealth == nil then
		ply.CharHealth = CharMaxHealth
	elseif ply.CharHealth and tonumber(ply.CharHealth) > CharMaxHealth then
		ply.CharHealth = CharMaxHealth
	end
	
	if ply.CharArmor == nil then
		ply.CharArmor = CharMaxArmor
	elseif ply.CharArmor and tonumber(ply.CharArmor) > CharMaxArmor then
		ply.CharArmor = CharMaxArmor
	end
	

	ply:SetHealth(ply.CharHealth)
	ply:SetArmor(ply.CharArmor)
	ply:SetMaxHealth(CharMaxHealth)
	ply:SetMaxArmor(CharMaxArmor)
	
	if ply.CharBodyGroups and ply.CharBodyGroups ~= "" then
		local bodygroups = string.Explode(",", ply.CharBodyGroups)
		for k, v in pairs(bodygroups) do
			local bgdata = string.Explode(":", v)
			if #bgdata == 2 then
				ply:SetBodygroup(tonumber(bgdata[1]), tonumber(bgdata[2]))
			end
		end
	end

	timer.Simple(0.1, function()
		if not IsValid(ply) then return end
		
		local movementSkill = ply.donepoints[2] or 0
		local movementBonus = 1 + (movementSkill * Characters.Skillperpoint[2] * 0.01)
		
		local loadSkill = ply.donepoints[4] or 0
		local loadReduction = loadSkill * Characters.Skillperpoint[4] * 0.01
		local armorPenalty = math.max(0, (ply:Armor() / 100) * 0.1 - loadReduction)
		
		ply:SetRunSpeed((ply.OriginalRunSpeed * movementBonus) * (1 - armorPenalty))
		ply:SetWalkSpeed(((ply.OriginalWalkSpeed or ply.OriginalRunSpeed * 0.5) * movementBonus) * (1 - armorPenalty))
		ply:SetDuckSpeed((ply.OriginalDuckSpeed or 0.5) * movementBonus)
		
		local balanceSkill = ply.donepoints[3] or 0
		local jumpBonus = 1 + (balanceSkill * Characters.Skillperpoint[3] * 0.01)
		ply:SetJumpPower(ply.OriginalJumpPower * jumpBonus)
	end)
end)

-- Balance + stability
hook.Add("OnPlayerHitGround", "BalanceStabilityLanding", function(ply, inWater, floater, speed)
	if not ply:IsPlayer() or not ply.donepoints or inWater then return end
	
	local skill = ply.donepoints[3] or 0
	if skill > 0 and speed > 300 then
		local reduction = skill * Characters.Skillperpoint[3] * 0.01 -- Max: 12 * 2.5 * 0.01 = 0.30
		local punchAmount = math.Clamp((speed - 300) / 100, 0, 5)
		ply:ViewPunch(Angle(-punchAmount * (1 - reduction), 0, 0))
	end
end)

-- Suppression resistance + focus/reaction
hook.Add("EntityFireBullets", "SuppressionResistanceRecoil", function(ent, data)
	if not ent:IsPlayer() or not ent.donepoints then return end
	
	local suppressionSkill = ent.donepoints[5] or 0
	local suppressionReduction = suppressionSkill * Characters.Skillperpoint[5] * 0.01
	
	local focusSkill = ent.donepoints[7] or 0
	local focusReduction = focusSkill * Characters.Skillperpoint[7] * 0.01
	
	local totalReduction = suppressionReduction + focusReduction
	
	ent.RecoilMultiplier = 1 - totalReduction
end)

-- Fatigue resistance + stamina system
timer.Create("StaminaSystem", 0.5, 0, function()
	for _, ply in pairs(player.GetAll()) do
		if not IsValid(ply) or not ply:Alive() or not ply.donepoints then continue end
		
		local fatigueSkill = ply.donepoints[6] or 0
		local drainReduction = fatigueSkill * Characters.Skillperpoint[6] * 0.01
		
		ply.Stamina = ply.Stamina or Characters.BaseValues.StaminaMax
		
		if ply:KeyDown(IN_SPEED) and ply:GetVelocity():Length() > 200 then
			local drain = Characters.BaseValues.StaminaDrainRate * (1 - drainReduction)
			ply.Stamina = math.max(0, ply.Stamina - drain)
		else
			ply.Stamina = math.min(Characters.BaseValues.StaminaMax, ply.Stamina + 0.5)
		end
		
		if ply.Stamina < 20 then
			local staminaPenalty = 0.7 + (ply.Stamina / 20) * 0.3
			ply:SetRunSpeed(ply:GetRunSpeed() * staminaPenalty)
		end
	end
end)

-- Weapon handling
hook.Add("PlayerSwitchWeapon", "WeaponHandlingBonus", function(ply, oldWep, newWep)
	if not IsValid(ply) or not ply.donepoints then return end
	
	local weaponSkill = ply.donepoints[8] or 0
	local recoilReduction = weaponSkill * Characters.Skillperpoint[8] * 0.01
	ply.WeaponRecoilMultiplier = 1 - recoilReduction
end)

-- Situational awareness
hook.Add("PlayerUse", "SituationalAwarenessRange", function(ply, ent)
	if not IsValid(ply) or not ply.donepoints then return end
	
	local awarenessSkill = ply.donepoints[9] or 0
	local rangeBonus = 1 + (awarenessSkill * Characters.Skillperpoint[9] * 0.01)
	ply.InteractRange = Characters.BaseValues.InteractRange * rangeBonus
end)

-- Scale damage
hook.Add("ScalePlayerDamage", "CombatPerformanceScaling", function(ply, hitgroup, dmginfo)
	local attacker = dmginfo:GetAttacker()
	
	-- Award bonus points for NPC kills
	if attacker ~= nil and attacker:IsPlayer() and attacker.temppoints ~= nil and ply ~= nil and ply:IsNPC() then
		attacker.temppoints = attacker.temppoints + 0.1
 
		local timerName = "CharacterBonusPoints_" .. attacker:SteamID64()
		if not timer.Exists(timerName) then
			timer.Create(timerName, 45, 1, function()
				if not IsValid(attacker) then return end
				
				if attacker.temppoints >= 2.5 then 
					attacker.temppoints = math.random(2.5, 2.7)
				end
			
				net.Start("MessageCharacterInGame")
					net.WriteString(Characters.Language[Characters.MainLanguage].BonusPoints .. " " .. math.Round(attacker.temppoints, 1) .. " " .. Characters.Language[Characters.MainLanguage].Points)
				net.Send(attacker)
				
				attacker.bonuspoints = math.floor(attacker.bonuspoints + attacker.temppoints)

				sql.Query("UPDATE CharactersLevel SET BonusPoints = " .. tonumber(attacker.bonuspoints) .. " WHERE SteamID = " .. SQLEscape(attacker:SteamID()) .. " AND Name = " .. SQLEscape(attacker:Nick()))
				attacker.temppoints = 0
			end)
		end
	end
end)

if not sql.TableExists("Characters") then
	sql.Query("CREATE TABLE \"Characters\" ( \"SteamID\" text, \"PlayerName\" text, \"Name\" text, \"Job\" text, \"Team\" int, \"Model\" text, \"Health\" int, \"Armor\" int, \"Money\" int, \"Description\" text, \"Deaths\" int, \"Wanted\" bool, \"WantedReason\" text, \"WantedBy\" text, \"Inventory\" text, \"InventoryActive\" text, \"InventoryAmmo\" text)")
else
	-- Add missing columns if they don't exist
	local testQuery = sql.Query("SELECT InventoryActive FROM Characters LIMIT 1")
	if testQuery == false then
		sql.Query("ALTER TABLE Characters ADD COLUMN InventoryActive text DEFAULT ''")
		sql.Query("ALTER TABLE Characters ADD COLUMN InventoryAmmo text DEFAULT ''")
		print("[Characters] Added missing inventory columns to Characters table")
	end
end

if not sql.TableExists("CharactersLevel") then
	sql.Query("CREATE TABLE \"CharactersLevel\" ( \"SteamID\" text, \"Name\" text, \"Levels\" int, \"Points\" int, \"BonusPoints\" int, \"PhysicalConditioning\" int, \"MovementEfficiency\" int, \"BalanceStability\" int, \"LoadHandling\" int, \"SuppressionResistance\" int, \"FatigueResistance\" int, \"FocusReaction\" int, \"WeaponHandling\" int, \"SituationalAwareness\" int)")
end

if not sql.TableExists("CharactersFaces") then
	sql.Query("CREATE TABLE \"CharactersFaces\" (\"id\" text, \"name\" text, \"face_male\" text, \"face_female\" text, \"color_hair\" text, \"color_beard\" text)")
end

if not sql.TableExists("CharactersBodygroups") then
	sql.Query("CREATE TABLE \"CharactersBodygroups\" (\"id\" text, \"name\" text, \"profession\" text, \"bodygroups\" text)")
end

hook.Add("PlayerAuthed", "DisablePlayerOnConnect", function(ply)
-- hook.Add("PlayerInitialSpawn", "Ineedacharacter", function(ply)
	-- ply:DrawShadow(false)
	-- ply:SetMaterial("models/effects/vol_light001")
	-- ply:SetRenderMode(RENDERMODE_TRANSALPHA)
	-- ply:Fire("alpha", 0, 0)
	-- ply:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	-- -- ply:SetNWBool("CharactersFirstAuth", true)
	-- ply.FirstAuth = true
	-- if IsValid(ply:GetActiveWeapon()) then
		-- ply:GetActiveWeapon():SetRenderMode(RENDERMODE_TRANSALPHA)
		-- ply:GetActiveWeapon():Fire("alpha", 0, 0)
		-- ply:GetActiveWeapon():SetMaterial("models/effects/vol_light001")
		-- ply:DrawWorldModel(false)
	-- end
	
	-- local plychartable = sql.Query("SELECT * FROM Characters WHERE SteamID = '" .. ply:SteamID() .. "'")
	
	-- ply:SetNWBool("CharactersFirstAuth", true)
	ply.FirstAuth = true
	ply.SelectedCharacter = 0
	-- ply:GodEnable()

	-- OpenCharactersMenu(_, ply)
	net.Start("OpenWelcomeMenu")
	net.Send(ply)
end)

hook.Add("PlayerDisconnected", "SavePlayerOnDisconnect", function(ply)
	CharacterSave(ply)
end)

hook.Add("ShutDown", "SaveBeforeShutDown", function()
	for k, v in pairs(player.GetAll()) do
		CharacterSave(v)
	end
end)

hook.Add("canChangeJob", "DisableJobChange", function(ply, job)
	-- if ply:IsAdmin() or ply:GetUserGroup() == "operator" then
		-- return true, nil, job
	-- end
	
	if table.HasValue( Characters.AllowedEveryone, job ) then
		return true
	end

	return false, Characters.Language[Characters.MainLanguage].UseCharMenu
end)

hook.Add("PlayerDeath", "CountPlayerDeaths", function(ply)
	local b = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(ply:SteamID()))
	if not b then return end

	local c = nil
	for k,v in pairs(b) do
		if v.Name == ply:Nick() then
			c = b[k]
		end
	end

	if not c then return end

	c.Deaths = tonumber(c.Deaths) + 1

	sql.Query("UPDATE Characters SET Deaths = " .. tonumber(c.Deaths) .. " WHERE SteamID = " .. SQLEscape(ply:SteamID()) .. " AND Name = " .. SQLEscape(c.Name))
end)

hook.Add("CanChangeRPName", "DisableNameChange", function(ply, job)
	if table.HasValue(Characters.Admins, ply:GetUserGroup()) or table.HasValue(Characters.AllowedEveryone, ply:Team()) then
		return true, nil, job
	end

	return false, Characters.Language[Characters.MainLanguage].UseCharMenu
end)

hook.Add("PlayerSay", "ResetCharacter", function(ply, text)
	if string.StartWith(text, "!resetcharacter") then
		if table.HasValue(Characters.Admins, ply:GetUserGroup()) then
			net.Start("OpenResetCharMenu")
			net.Send(ply)
			return ""
		end
	end
	
	if string.StartWith(text, "!character") then
		OpenCharactersMenu(nil, ply)
		return ""
	end
end)

hook.Add("PlayerButtonDown", "ButtonCharacter", function(ply, button)
	if button == KEY_F1 then
		OpenCharactersMenu(nil, ply)
	end
end)

concommand.Add("welcome",function(ply, cmd, args)
	net.Start("OpenWelcomeMenu")
	net.Send(ply)
end)

concommand.Add("charactermenu",function(ply, cmd, args)
	OpenCharactersMenu(nil, ply)
end)

concommand.Add("myid",function(ply, cmd, args)
	net.Start("MessageCharacterInGame")
		net.WriteString("UniqueID: " .. ply:UniqueID())
	net.Send(ply)
end)

net.Receive("GetCharactersToSV", function(_, ply)
	local a = net.ReadEntity()

	if a ~= ply then
		if not table.HasValue(Characters.Admins, ply:GetUserGroup()) then return end
	end

	if not IsValid(a) or not a:IsPlayer() then return end

	local b = sql.Query("SELECT * FROM Characters WHERE SteamID = " .. SQLEscape(a:SteamID()))

	if not b then
		b = {}
	else
		for k, v in pairs(b) do
			if istable(v) then
				v.Team = TeamFromCMD(v.Team)
			end
		end
	end

	net.Start("GetCharacters")
		net.WriteTable(b)
		net.WriteEntity(a)
	net.Send(ply)
end)

net.Receive("DeleteCharacter", function(_, ply)
	local a = net.ReadEntity()
	local b = net.ReadString()
	
	if not IsValid(a) or not a:IsPlayer() then return end


	-- if a ~= ply and not table.HasValue(Characters.Admins, ply:GetUserGroup()) then
	if a ~= ply and not ply:IsAdmin() then
		NotifyCharacter(ply, Characters.Language[Characters.MainLanguage].NoAccess)
		return
	end 
	
	if ply:IsAdmin() then
		for aa, plys in ipairs(player.GetAll()) do
			if table.HasValue(Characters.Admins, plys:GetUserGroup()) then
				if ply == a then
					plys:ChatPrint(ply:Nick() .. " " .. Characters.Language[Characters.MainLanguage].RemovedOwnChar .. " " .. b)
				else
					plys:ChatPrint(ply:Nick() .. " " .. Characters.Language[Characters.MainLanguage].RemovedChar .. " " .. b .. ", " .. Characters.Language[Characters.MainLanguage].RemovedForPly .. " " .. a:Nick())
				end
			end
		end
	end

	-- ply:DrawShadow(false)
	-- ply:SetMaterial("models/effects/vol_light001")
	-- ply:SetRenderMode(RENDERMODE_TRANSALPHA)
	-- ply:Fire("alpha", 0, 0)
	-- ply:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	-- if IsValid(ply:GetActiveWeapon()) then
		-- ply:GetActiveWeapon():SetRenderMode(RENDERMODE_TRANSALPHA)
		-- ply:GetActiveWeapon():Fire("alpha", 0, 0)
		-- ply:GetActiveWeapon():SetMaterial("models/effects/vol_light001")
		-- ply:DrawWorldModel(false)
	-- end
		
	sql.Query("DELETE FROM Characters WHERE SteamID = " .. SQLEscape(a:SteamID()) .. " AND Name = " .. SQLEscape(b))
	sql.Query("DELETE FROM CharactersLevel WHERE SteamID = " .. SQLEscape(a:SteamID()) .. " AND Name = " .. SQLEscape(b))
	sql.Query("DELETE FROM CharactersBodygroups WHERE id = " .. SQLEscape(a:SteamID()) .. " AND name = " .. SQLEscape(b))
	sql.Query("DELETE FROM CharactersFaces WHERE id = " .. SQLEscape(a:SteamID()) .. " AND name = " .. SQLEscape(b))
	
	ply.SelectedCharacter = 0
	-- ply:SetNWBool("CharactersFirstAuth", true)
	ply.FirstAuth = true
	OpenCharactersMenu(_, ply)
	
	net.Start("MessageCharacter")
		net.WriteString(b .. " - " .. Characters.Language[Characters.MainLanguage].RemovedCharNotif)
	net.Send(ply) 

	print("Deleted character " .. b .. " for ".. a:Nick() .. " ["..a:SteamID().."]")
end)
