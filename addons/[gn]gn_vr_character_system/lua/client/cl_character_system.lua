Characters = Characters or {}
Characters.List = {}

local char_mdls = {}

local rx = ScrW()
local ry = ScrH()

local MyModel
local CharacterModel
local InfoGUI
local FirstAuth

local color_border = Color(255, 255, 255, 255)
local color_main = Color(25, 25, 25, 255)
local color_white = Color(255, 255, 255, 255)
local color_main_part = 20
local color_alpha = 220

local scale = 0.95 -- 16:9
local timeplayer = 0
local volumeEnable = true

if rx / ry < 1.7 and rx / ry > 1.35 then -- 16:10
	scale = 0.92
elseif rx / ry < 1.35 and rx < 1280 then -- 4:3 (small)
	scale = 0.75
elseif rx / ry < 1.5 then -- 4:3
	scale = 0.82
end

surface.CreateFont("CharactersText", {
font	= "Open Sans Bold",
-- size	= 24 * scale * scale,
size	= 22 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersTextSel", {
font	= "Open Sans Bold",
size	= 24 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersTextMini", {
font	= "Open Sans Bold",
size	= 19 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersTextSub", {
font	= "Open Sans Bold",
size	= 14 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersTextMes", {
font	= "Open Sans Bold",
size	= 32 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersTextMaxy", {
font	= "Open Sans Bold",
size	= 44 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersLevelText", {
font	= "Open Sans Bold",
size	= 39 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("CharactersLevelTextMain", {
font	= "Open Sans Bold",
size	= 50 * scale * rx / 1600,
weight  = 100,
extended = true,
})

surface.CreateFont("WelcomeMenuText", {
font	= "Open Sans Bold",
size	= 70 * scale * scale,
weight  = 300,
extended = true,
})

surface.CreateFont("WelcomeMenuTextButton", {
font	= "Open Sans Bold",
size	= 80 * scale * scale,
weight  = 300,
extended = true,
})

local function ApplyBodyGroups(ent, bg_str)
	if not bg_str or bg_str == "" then return end
	if string.find(bg_str, ",", 1, true) then
		local vals = string.Explode(",", bg_str)
		for i, v in ipairs(vals) do
			ent:SetBodygroup(i - 1, tonumber(v) or 0)
		end
	else
		ent:SetBodyGroups(bg_str)
	end
end

local function MakeNotification(message)
	if IsValid(InfoGUI) then
		InfoGUI:Remove()
	end
	
	if !IsValid(CharactersMenu) then return end
	
	if message == nil then return end
	
	surface.SetFont("CharactersTextMes")
	local xw, yw = surface.GetTextSize(message)
	local gw = xw + rx * 0.03
	
	InfoGUI = vgui.Create("DFrame", CharactersMenu)
	InfoGUI:SetTitle("")
	InfoGUI:MakePopup()
	
	InfoGUI:SetSize(gw, ry/18)
	InfoGUI:SetPos(rx / 2 - gw / 2, ry/10.5)
	InfoGUI:ShowCloseButton(false)
	InfoGUI:SetDraggable(false)
	
	InfoGUI.Paint = function(self, w, h)
		draw.RoundedBox(10, 0, 0, w, h, Color(color_main_part, color_main_part, color_main_part, color_alpha + 20))
		draw.SimpleText(message, "CharactersTextMes", w * 0.5, h * 0.5, Color(255, 255, 255, 255), 1, 1)
	end
	
	timer.Create("CharacterGUINotification", 5, 1, function()
		if IsValid(InfoGUI) then
			InfoGUI:Remove()
		end
	end)
end

net.Receive("SendLevel", function()
	LocalPlayer().level = net.ReadInt(10)
end)

net.Receive("MessageCharacter", function()
	local message = net.ReadString()
	
	MakeNotification(message)
end)

net.Receive("MessageCharacterInGame", function()
	local message = net.ReadString()
	
	notification.AddLegacy(message, 0, 5)
end)


function Characters.RotatedBox( x, y, w, h, ang, color )
	draw.NoTexture()
	if color == 1 or color == true then
		surface.SetDrawColor(Color(255, 0, 0, 255))
	else
		surface.SetDrawColor(color or color_white)
	end
	
	surface.DrawTexturedRectRotated( x, y, w, h, ang )
end

function OpenCharactersMenu(a)
	-- local Characters.VRSession = true -- Enable/Disable VR UIs

	rx = ScrW()
	ry = ScrH()
	
	if IsValid(WelcomeMenu) then
		WelcomeMenu:Remove()
	end

	if IsValid(CharactersMenu) then
		CharactersMenu:Remove()
		for i = 1, 3 do
			if timer.Exists("ButtonRED" .. i) then
				timer.Remove("ButtonRED" .. i)
			end
		end
	end

	if IsValid(SettingsMenu) then
		SettingsMenu:Remove()
	end

	-- if timer.Exists("GNCharCheckLogIn") then
		-- timer.Remove("GNCharCheckLogIn")
	-- end

	CharactersMenu = vgui.Create("DFrame")
	CharactersMenu:SetTitle("")
	CharactersMenu:MakePopup()
	CharactersMenu:SetSize(rx, ry)
	CharactersMenu:SetPos(0, 0)
	CharactersMenu:Center()
	CharactersMenu:ShowCloseButton(false)
	CharactersMenu:SetDraggable(false)

	CharactersMenu.Paint = function(self, w, h)
		surface.SetDrawColor(200, 200, 200)
		surface.SetMaterial(Material("materials/characters/background_chars.png"))
		surface.DrawTexturedRect(0, 0, w, h)
	end
	
	if FirstAuth then
		local notcoloredexit = true
		local color_last = 255
		
		local ExitButton = vgui.Create("DButton", CharactersMenu)
		ExitButton:SetPos(rx * 0.8, ry * 0.9)
		ExitButton:SetSize(rx * 0.17, ry * 0.06)
		ExitButton:SetText("")
		ExitButton:SetColor( Color(240, 240, 240) )
		ExitButton.Paint = function(self, w, h)			
			draw.RoundedBox(6, 0, 0, w, h, Color(255, color_last, color_last, 10))
			draw.RoundedBox(6, 2, 2, w-4, h-4, Color(25, 25, 25, 220))
			draw.SimpleText(Characters.Language[Characters.MainLanguage].LeaveServer, "CharactersTextMes", w * 0.5, h * 0.48, Color(255, color_last, color_last, 255), 1, 1)
		end
		
		ExitButton.DoClick = function()
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 42)
			end

      		RunConsoleCommand("disconnect")
		end
		
		ExitButton.OnCursorEntered = function() 
			if color_last == 255 then
				color_last = 0
			end
			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 15)
			end
		end

		ExitButton.OnCursorExited = function() 
			if color_last == 0 then
				color_last = 255
			end
		end
	end
	
	local changePosInfo = true
	
	if #a > 0 and not FirstAuth then
		local colored = false
		
		local closeButton = vgui.Create("DButton", CharactersMenu)
		closeButton:SetPos( rx * 0.95, ry * 0.025 )
		closeButton:SetSize( rx * 0.03, ry * 0.05 )
		closeButton:SetText( "" )
		closeButton:SetColor( Color(240, 240, 240) )
		closeButton.Paint = function(self, w, h)
			Characters.RotatedBox(w/2, h/2, 4, 45, 45, colored)
			Characters.RotatedBox(w/2, h/2, 4, 45, -45, colored)
		end
		
		closeButton.DoClick = function()
			CharactersMenu:Close()
			
			MakeNotification(nil)
			
			if IsValid(ResetCharMenu) then
				ResetCharMenu:Close()
			end
			
			if IsValid(LevelMenu) then
				LevelMenu:Close()
			end
		end
		
		closeButton.OnCursorEntered = function() 
			if not colored then
				colored = true
			end
			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 20, 40)
			end
		end

		closeButton.OnCursorExited = function() 
			if colored then
				colored = false
			end
		end
		
		changePosInfo = false
	end
	
	-- CharactersMenu.OnClose = function()
		-- net.Start("CloseCharacter")
		-- net.SendToServer()
	-- end
	
	local colored = false
	local infoButton = vgui.Create("DButton", CharactersMenu)

	if changePosInfo then
		infoButton:SetPos( rx * 0.935, ry * 0.03 )
	else
		infoButton:SetPos( rx * 0.904, ry * 0.03 )
	end

	infoButton:SetSize( rx * 0.01, ry * 0.04 )
	infoButton:SetText( "" )
	infoButton:SetColor( Color(240, 240, 240) )
	infoButton.Paint = function(self, w, h)
		Characters.RotatedBox(w/2, h/2, 4, h/1.095, 0, colored)
	end

	infoButton.OnCursorEntered = function() 
		if not colored then
			colored = true
		end
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 40)
		end
	end

	infoButton.OnCursorExited = function() 
		if colored then
			colored = false
		end
	end

	infoButton.DoClick = function()
		local InfoMenu = vgui.Create("DFrame", CharactersMenu)
		InfoMenu:SetTitle("")
		InfoMenu:MakePopup()
		InfoMenu:SetSize(rx * 0.175, ry * 0.5)
		InfoMenu:SetPos(rx * 0.797, ry * 0.25)
		InfoMenu:ShowCloseButton(false)
		InfoMenu:SetDraggable(false)
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 42)
		end
		
		InfoMenu.Paint = function(self, w, h)
			draw.RoundedBox(5, 0, 0, w, h, Color(255, 255, 255, 10))
			draw.RoundedBox(5, 2, 2, w - 4, h - 4, Color(color_main_part, color_main_part, color_main_part, 240))
			
			local postextx = w * 0.04
			
			draw.SimpleText(Characters.Language[Characters.MainLanguage].InfoHead, "CharactersText", w/2, h * 0.07, Color(255, 255, 255, 255), 1, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextA, "CharactersTextMini", postextx, h * 0.15, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextB, "CharactersTextMini", postextx, h * 0.2, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextC, "CharactersTextMini", postextx, h * 0.25, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextD, "CharactersTextMini", postextx, h * 0.3, Color(255, 255, 255, 255), 0, 1)
			
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextE, "CharactersTextMini", postextx, h * 0.4, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextF, "CharactersTextMini", postextx, h * 0.45, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextG, "CharactersTextMini", postextx, h * 0.5, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextH, "CharactersTextMini", postextx, h * 0.55, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextI, "CharactersTextMini", postextx, h * 0.6, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextJ, "CharactersTextMini", postextx, h * 0.65, Color(255, 255, 255, 255), 0, 1)
			
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextK, "CharactersTextMini", postextx, h * 0.75, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextL, "CharactersTextMini", postextx, h * 0.8, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextM, "CharactersTextMini", postextx, h * 0.85, Color(255, 255, 255, 255), 0, 1)
			draw.SimpleText(Characters.Language[Characters.MainLanguage].TextN, "CharactersTextMini", postextx, h * 0.9, Color(255, 255, 255, 255), 0, 1)
		end
		
		timer.Simple( 45, function()
			if IsValid(InfoMenu) then
				InfoMenu:Close()
			end
		end)
	end
	
	local volumeButton = vgui.Create("DButton", CharactersMenu)
	local redVolume = false
	
	if changePosInfo then
		volumeButton:SetPos( rx * 0.956, ry * 0.03 )
	else
		volumeButton:SetPos( rx * 0.925, ry * 0.03 )
	end

	volumeButton:SetSize( rx * 0.02, ry * 0.04 )
	volumeButton:SetText( "" )
	volumeButton:SetColor( Color(240, 240, 240) )
	volumeButton.Paint = function(self, w, h)
		if volumeEnable then
			Characters.RotatedBox(w/2.3, h/10, w, 4, 0, redVolume)
			Characters.RotatedBox(w/14, h/2, 4, h/1.15, 0, redVolume)
			Characters.RotatedBox(w/2.3, h/1.1, w, 4, 0, redVolume)
			Characters.RotatedBox(w/1.15, h/2, 4, h/1.15, 0, redVolume)
		else
			Characters.RotatedBox(w/2.1, h/2, w * 1.1, 4, 45, not redVolume)
			Characters.RotatedBox(w/2.3, h/10, w, 4, 0, 1)
			Characters.RotatedBox(w/14, h/2, 4, h/1.15, 0, 1)
			Characters.RotatedBox(w/2.3, h/1.1, w, 4, 0, 1)
			Characters.RotatedBox(w/1.15, h/2, 4, h/1.15, 0, 1)
		end
	end
	
	volumeButton.OnCursorEntered = function() 
		if not redVolume then
			redVolume = true
		end
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 40)
		end
	end
	
	volumeButton.OnCursorExited = function() 
		if redVolume then
			redVolume = false
		end
	end

	volumeButton.DoClick = function()
		if volumeEnable then
			volumeEnable = false
		else
			volumeEnable = true
		end
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 42)
		end
	end

	if Characters.VRSession then
		local vr_is_running = g_VR.active

		if vr_is_running then
			vr_text = Characters.Language[Characters.MainLanguage].StopVRSession
		else
			vr_text = Characters.Language[Characters.MainLanguage].StartVRSession
		end
    
		local color_start_vr = 255
		local StartVRButton = vgui.Create("DButton", CharactersMenu)
		StartVRButton:SetText("")
		StartVRButton:SetPos(rx * 0.024, ry * 0.9)
		StartVRButton:SetSize(rx * 0.17, ry * 0.06)

		StartVRButton.Paint = function(self, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(255, color_start_vr, color_start_vr, 10))
			draw.RoundedBox(6, 2, 2, w-4, h-4, Color(25, 25, 25, 220))
			
			draw.SimpleText(vr_text, "CharactersTextMes", w * 0.5, h * 0.48, Color(255, color_start_vr, color_start_vr, 255), 1, 1)
		end
	
		StartVRButton.OnCursorEntered = function()
			if color_start_vr == 255 then
				color_start_vr = 0
			end

			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
			end
		end

		StartVRButton.OnCursorExited = function()
			if color_start_vr == 0 then
				color_start_vr = 255
			end
		end

		StartVRButton.DoClick = function()
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 30, 10)
			end

			if vr_is_running then
				RunConsoleCommand("vrmod_exit")
			else
				if not a[1] then
					MakeNotification(Characters.Language[Characters.MainLanguage].CreateVRCharacter)
					return
				end
				
				local error = vrmod.GetStartupError()
				
				if error then
					MakeNotification(Characters.Language[Characters.MainLanguage].StartVRError .. ": " .. error)
					return
				end

				timer.Simple(1, function()
					RunConsoleCommand("vrmod_start")
				end)
			end

			if FirstAuth then
				net.Start("SelectCharacter")
				net.WriteUInt(1, 3)
				net.SendToServer()
			end
			
			CharactersMenu:Close()
			
			MakeNotification(nil)
			
			if IsValid(ResetCharMenu) then
				ResetCharMenu:Close()
			end
			
			if IsValid(LevelMenu) then
				LevelMenu:Close()
			end
		end

		local color_settings_vr = 255
		local SettingsVRButton = vgui.Create("DButton", CharactersMenu)
		SettingsVRButton:SetText("")
		SettingsVRButton:SetPos(rx * 0.22, ry * 0.9)
		SettingsVRButton:SetSize(rx * 0.17, ry * 0.06)

		SettingsVRButton.Paint = function(self, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(255, color_settings_vr, color_settings_vr, 10))
			draw.RoundedBox(6, 2, 2, w-4, h-4, Color(25, 25, 25, 220))
			
			draw.SimpleText(Characters.Language[Characters.MainLanguage].SettingsVRSession, "CharactersTextMes", w * 0.5, h * 0.48, Color(255, color_settings_vr, color_settings_vr, 255), 1, 1)
		end

		SettingsVRButton.OnCursorEntered = function()
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
			end

			if color_settings_vr == 255 then
				color_settings_vr = 0
			end
		end

		SettingsVRButton.OnCursorExited = function()
			if color_settings_vr == 0 then
				color_settings_vr = 255
			end
		end

		SettingsVRButton.DoClick = function()
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 30, 10)
			end

			VRUtilOpenMenuCustom()
			
			MakeNotification(nil)
			
			if IsValid(ResetCharMenu) then
				ResetCharMenu:Close()
			end
			
			if IsValid(LevelMenu) then
				LevelMenu:Close()
			end
		end
	end

	for i = 1, 3 do
		-- if not a[i] then
		if not a[i] then
			local notcolored = 255
			local notcolor = 25

			local CharacterSelectFrame = vgui.Create("DFrame", CharactersMenu)
			CharacterSelectFrame:SetText("")
			CharacterSelectFrame:SetSize(rx/7.68 * 2, ry/2) -- 250 507
			CharacterSelectFrame:SetPos(rx/38.4 + rx/6.4 * (i-1), 0)
			CharacterSelectFrame:CenterVertical()
			CharacterSelectFrame:SetDraggable(false)
			CharacterSelectFrame:ShowCloseButton(false)
			CharacterSelectFrame:SetTitle("")
			CharacterSelectFrame.Paint = function(self, w, h)
				draw.RoundedBox(6, 0, 0, w, h, Color(notcolor, notcolor, notcolor, color_alpha))
				if not self.Selected then
					draw.RoundedBox(6, w/4, h/2-ry/253.5, w/2, ry/126.75, Color(255, notcolored, notcolored, 255))
					draw.RoundedBox(6, w/2-rx/480, h/2-w/4, rx/240, w/2, Color(255, notcolored, notcolored, 255))
					
					-- if Characters.Thirdslot == nil or LocalPlayer():GetUserGroup() == nil then return end
				
					-- if not table.HasValue(Characters.Thirdslot, LocalPlayer():GetUserGroup()) and i > 2 then
						-- -- CharacterSelectFrame:SetEnabled(false)
						-- surface.SetDrawColor(255, 255, 255)
						-- surface.SetMaterial(Material("materials/characters/extra.png"))
						-- surface.DrawTexturedRect(0, 0, w, h/2)
					-- end
				else
					draw.RoundedBox(5, rx/8.5,  h*0.09, rx/7.2, h*0.74, Color(75,75,75,10) )
				end
			end

			local CharacterSelectButton = vgui.Create("DButton", CharacterSelectFrame)
			CharacterSelectButton:SetText("")
			CharacterSelectButton:SetSize(rx/7.68 * 2, ry/2)
			CharacterSelectButton:SetPos(0, 0)
			CharacterSelectButton.Paint = function(self, w, h) end
				
			CharacterSelectButton.OnCursorEntered = function() 
				notcolored = 0
				notcolor = 20
				
				if volumeEnable then
					LocalPlayer():EmitSound("buttons/button15.wav", 25, 21)
				end
				
				color_alpha = 240
			end
			
			CharacterSelectButton.OnCursorExited = function() 
				notcolored = 255
				notcolor = 25
				
				color_alpha = 220
			end

			CharacterSelectButton.DoClick = function(sel)
				if not table.HasValue(Characters.Thirdslot, LocalPlayer():GetUserGroup()) and i > 2 then
					return
				end
				
				-- sel:Remove()
				self = CharacterSelectFrame
				self.Selected = true
								
				local CharacterText = vgui.Create("DLabel", self)
				CharacterText:SetPos(rx * 0.065, ry * 0.012)
				CharacterText:SetText(Characters.Language[Characters.MainLanguage].CreateCharacter)
				CharacterText:SetFont("CharactersText")
				CharacterText:SizeToContents()
				CharacterText:SetTextColor(Color(240, 240, 240))
				
				local CharacterNameInfo = vgui.Create("DLabel", self)
				CharacterNameInfo:SetPos(rx * 0.07, ry * 0.477)
				CharacterNameInfo:SetText(Characters.Language[Characters.MainLanguage].NameGener)
				CharacterNameInfo:SetFont("CharactersTextSub")
				CharacterNameInfo:SizeToContents()
				CharacterNameInfo:SetTextColor(Color(240, 240, 240))
				
				CharacterModel = vgui.Create("DModelPanel", self)
				CharacterModel:SetSize(rx/8, ry/3.5)
				CharacterModel:SetModel("")
				CharacterModel:SetFOV(50)
				CharacterModel:SetPos(0, ry/8)
				CharacterModel:SetMouseInputEnabled(false)
				CharacterModel.LayoutEntity = function(self, ent)
					ent:SetAngles(Angle(0, 45, 0))
				end
				
				local faceCh = {1, 1, 1, 1}
				-- local CharMdl = ClientsideModel("models/knight_ig/muschi_ig_consript.mdl")
				
				-- local function InsertIntoList(list_, storage, title, num, val)
					-- for v, k in pairs(storage) do
						-- if type(v)=='number' then
							-- local face = vgui.Create( "DButton", facelist )
							-- face:SetSize( list_:GetWide(), 25 )
							-- face:SetText(title..v)
							-- face.Paint = function(self, w, h)
								-- draw.RoundedBox(6, 0, 0, w, h, color_border)
								-- draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
							-- end
							-- face.DoClick = function()
								-- faceCh[val] = v
								-- if istable(num) then
									-- for i, j in pairs(num) do
										-- CharMdl:SetSubMaterial(j,ListOfFaces.Way..k[i])
									-- end
								-- else
									-- CharMdl:SetSubMaterial(num,ListOfFaces.Way..k)
								-- end
							-- end
							-- list_:AddItem(face)
						-- end
					-- end
				-- end
				
				-- local MdlAssets = {
					-- [1] = {
						-- ["mdl"] = "models/knight_ig/muschi_ig_consript.mdl",
						-- ["bg"] = "0011001233000000",
						-- ["sm"] = "male_ig",
					-- }, 
					-- [2] = {
						-- ["mdl"] = "models/knight_ig/muschi_ig_squat.mdl",
						-- ["bg"] = "0021001003000000",
						-- ["sm"] = "squat_ig",
					-- },
					-- [3] = {
						-- ["mdl"] = "models/knight_ig/muschi_ig_guard_female.mdl",
						-- ["bg"] = "000000102330000000000",
						-- ["sm"] = "female_ig1",
					-- },
				-- }
				
				-- CharMdl:SetBodyGroups("01110013230000000")
				-- CharMdl:SetSubMaterial(5,ListOfFaces.Way..ListOfFaces.M[1])
				
				-- local CharacterFace = vgui.Create("DModelPanel", self)
				-- CharacterFace:SetSize(rx/7.5, ry/7)
				-- CharacterFace:SetPos(rx/8.25, ry/21.125)
				-- CharacterFace:SetEntity(CharMdl)
				-- CharacterFace:SetFOV(15)
				-- CharacterFace:SetLookAt(CharacterFace:GetLookAt() + Vector(0,0,26))
				-- CharacterFace:SetMouseInputEnabled(false)
				-- CharacterFace.LayoutEntity = function(self, ent)
					-- ent:SetAngles(Angle(0, 45, 0))
				-- end

				function CharacterModel:LayoutEntity( ent )
					ent:SetAngles( Angle( 0, RealTime()*20,	0 ) )
				end

				local TextEntry = vgui.Create("DTextEntry", self)
				TextEntry:SetPos(rx/76.8, ry/21.125)
				TextEntry:SetSize(rx/10.8, ry/50.7)
				TextEntry.OnEnter = function(self)
					chat.AddText(self:GetValue())
				end
				
				-- http.Fetch("https://uinames.com/api/?region=ukraine&gender=male", function(body, len, headers, code)
				http.Fetch("https://randomuser.me/api/?nat=ua&gender=male", function(body, len, headers, code)
					if code ~= 200 and code ~= 201 then
						CharacterNameInfo:SetText(Characters.Language[Characters.MainLanguage].NameGenerError)
						CharacterNameInfo:SetPos(rx * 0.006, ry * 0.477)
						CharacterNameInfo:SizeToContents()
						TextEntry:SetText(LocalPlayer():Nick())
						return
					end

					randomtable = util.JSONToTable(body)

					-- PrintTable(randomtable)

					if randomtable ~= nil then
						if randomtable.results and randomtable.results[1] and randomtable.results[1].name and randomtable.results[1].name.first ~= nil and randomtable.results[1].name.last ~= nil then
							TextEntry:SetText(Characters.StandardNamePrefix .. randomtable.results[1].name.first .. " " .. randomtable.results[1].name.last)
						else
							TextEntry:SetText(LocalPlayer():Nick())
						end
					else
						TextEntry:SetText(LocalPlayer():Nick())
					end
				end)
				
				local TextEntryDesc = vgui.Create("DTextEntry", self)
				TextEntryDesc:SetPos(rx/76.8, ry/8)
				TextEntryDesc:SetSize(rx/10.8, ry/50.7)
				TextEntryDesc:SetText(Characters.Language[Characters.MainLanguage].CharDesc)
				TextEntryDesc.OnEnter = function(self)
					chat.AddText(self:GetValue())
				end
				
				local jobnumber = 1
				
				local SelectTeam
				local CharacterCreateButton
				local SelectJob = vgui.Create("DComboBox", self)
				
				local SelectCat = vgui.Create("DComboBox", self)
				
				SelectCat:SetPos(rx/76.8, ry/13.52)
				SelectCat:SetSize(rx/10.8, ry/50.7)
				SelectCat:SetValue(Characters.Jobs[1].Name)
				SelectCat.OnSelect = function(_, _, value)
					SelectJob:Clear()
					jobnumber = -1
				
					for k,v in pairs(Characters.Jobs) do
						if v.Name == value then
							for kk, vv in pairs(v.Team) do
								SelectJob:AddChoice(team.GetName(vv))
							end
						end
					end
					
				end
				
				for k,v in pairs(Characters.Jobs) do
					if v.Name == Characters.Jobs[1].Name then
						for kk, vv in pairs(v.Team) do
							SelectJob:AddChoice(team.GetName(vv))
						end
					end
				end
				
				for k,v in pairs(Characters.Jobs) do
					SelectCat:AddChoice(v.Name)
				end
				
				if istable(RPExtraTeams[1].model) then
					MyModel = RPExtraTeams[1].model[1]
					CharacterModel:SetModel(MyModel)
				else
					MyModel = RPExtraTeams[1].model
					CharacterModel:SetModel(MyModel)
				end
				
				-- local hairlist = vgui.Create("DPanelList", self)
				-- hairlist:SetSize(rx*0.12, ry*0.1)
				-- hairlist:SetSpacing(0)
				-- hairlist:SetPos(rx*0.125, ry*0.32)
				-- hairlist:EnableVerticalScrollbar(true)
				-- -- hairlist:Hide()
				
				-- local facelist = vgui.Create("DPanelList", self)
				-- facelist:SetSize(rx*0.12, ry*0.1)
				-- -- facelist:SetSize(rx*0.12, ry*0.08)
				-- facelist:SetSpacing( 0 )
				-- facelist:SetPos( rx*0.125, ry*0.215)
				-- facelist:EnableVerticalScrollbar(true)
				-- -- '(facelist, ListOfFaces.M, Characters.Language[Characters.MainLanguage].FaceNum, 6, 1)
				
				SelectJob:SetPos(rx/76.8, ry/10)
				SelectJob:SetSize(rx/10.8, ry/50.7)
				SelectJob:SetValue(team.GetName(Characters.Jobs[1].Team[1])) 
				SelectJob.OnSelect = function(_, _, value)
					for k,v in pairs(RPExtraTeams) do	
						if v.name == value then
							jobnumber = k
	
							if istable(v.model) then
								MyModel = v.model[1]
							else
								MyModel = v.model
							end
							CharacterModel:SetModel(MyModel)
							-- facelist:Clear()
							-- hairlist:Clear()
							-- if v.facegroup ~= nil then
								-- CharMdl = ClientsideModel(MyModel)
								-- if v.facegroup ~= "none" then
									-- if ListOfJobs[v.facegroup]["male"] == true then
										-- InsertIntoList(facelist, ListOfFaces.M, Characters.Language[Characters.MainLanguage].FaceNum,ListOfJobs[MdlAssets[1]["sm"]]["subf"],1)
										-- if ListOfJobs[v.facegroup]["beard"] == true then 
											-- CharMdl = ClientsideModel(MdlAssets[2]["mdl"])
											-- CharMdl:SetBodyGroups(MdlAssets[2]["bg"])
											-- InsertIntoList(hairlist, ListOfBeards, Characters.Language[Characters.MainLanguage].ColorNum ,ListOfJobs[MdlAssets[2]["sm"]]["subb"],4)
										-- else
											-- CharMdl = ClientsideModel(MdlAssets[1]["mdl"])
											-- CharMdl:SetBodyGroups(MdlAssets[1]["bg"])
										-- end
									-- else
										-- InsertIntoList(facelist, ListOfFaces.F, Characters.Language[Characters.MainLanguage].FaceNum,ListOfJobs[MdlAssets[3]["sm"]]["subf"],2)
										-- CharMdl = ClientsideModel(MdlAssets[3]["mdl"])
										-- CharMdl:SetBodyGroups(MdlAssets[3]["bg"])
									-- end
									-- if ListOfJobs[v.facegroup]["hair"] == true then 
										-- InsertIntoList(hairlist, ListOfHairs, Characters.Language[Characters.MainLanguage].ColorNum,ListOfJobs[MdlAssets[3]["sm"]]["subh"],3)
									-- end
								-- end 
							-- end
							-- CharacterFace:SetEntity(CharMdl)
						end
					end
				end
				
				local notcoloredselect = true
				
				CharacterCreateButton = vgui.Create("DButton", self)
				CharacterCreateButton:SetText("")
				CharacterCreateButton:SetSize(rx/9 * 2.1, ry/20.28)
				CharacterCreateButton:SetPos(rx/76.8, ry/2.385882)
				CharacterCreateButton.Paint = function(self, w, h)
					if notcoloredselect then
						draw.RoundedBox(6, 0, 0, w, h, color_border)
						draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
						draw.SimpleText(Characters.Language[Characters.MainLanguage].CreateChar, "CharactersText", w * 0.5, h * 0.5, Color(255, 255, 255, 255), 1, 1)
					else
						draw.RoundedBox(6, 0, 0, w, h, Color(255, 0, 0, 255))
						draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
						draw.SimpleText(Characters.Language[Characters.MainLanguage].CreateChar, "CharactersText", w * 0.5, h * 0.5, Color(255, 0, 0, 255), 1, 1)
					end
				end
				
				CharacterCreateButton.OnCursorEntered = function() 
					if notcoloredselect then
						notcoloredselect = false
					end
					
					if volumeEnable then
						LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
					end
				end
				
				CharacterCreateButton.OnCursorExited = function() 
					if not notcoloredselect then
						notcoloredselect = true
					end  
				end
				
				-- CharacterCreateButton:SetEnabled(true)
								
				CharacterCreateButton.DoClick = function(self) 
					local Name = TextEntry:GetValue()
					local Description = TextEntryDesc:GetValue() 
       		
					if SelectCat:GetSelected() ~= nil then
						Job = select(1, SelectCat:GetSelected())
					else
						Job = Characters.Jobs[1].Name
					end
					-- print(select(1, SelectCat:GetSelected()))
					
					if jobnumber == -1 then
						MakeNotification(Characters.Language[Characters.MainLanguage].SelectJobFromList .. Characters.Jobs[1].Name .. " - "  .. team.GetName(Characters.Jobs[1].Team[1]))
						return
					end
				
					-- local Job = select(1, SelectCat:GetSelected())
          
          			local jobinfo = {Name = Name, Job = Job, Description = Description}
          
					net.Start("CreateCharacter")
						net.WriteTable(jobinfo)
						net.WriteInt(jobnumber, 10)
						net.WriteTable(faceCh)
					net.SendToServer()

					-- timer.Simple(0.4, function() 
						-- net.Start("SelectCharacter") 
							-- net.WriteUInt(i, 3)
						-- net.SendToServer()
					-- end)
					
					-- CharacterCreateButton:SetEnabled(false)
					
					if IsValid(ResetCharMenu) then
						ResetCharMenu:Close()
						-- CharacterCreateButton:SetEnabled(false)
					end
				end
			end
			
			break
		end

		local red = true
		local skillbutton = color_main_part
		
		local CharacterSkillButton = vgui.Create("DButton", CharactersMenu)
		CharacterSkillButton:SetText("")
		CharacterSkillButton:SetSize(rx/7.68, ry/20)
		CharacterSkillButton:SetPos(rx/38.4 + rx/6.4 * (i-1), ry / 5.28)
		CharacterSkillButton.Paint = function(self, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(skillbutton, skillbutton, skillbutton, color_alpha))
			
			if not red then
				draw.SimpleText(Characters.Language[Characters.MainLanguage].CharUpgrade, "CharactersText", w/2 + 1, h/2 + 1, Color(255, 0, 0, color_alpha), 1, 1)
			else
				draw.SimpleText(Characters.Language[Characters.MainLanguage].CharUpgrade, "CharactersText", w/2 + 1, h/2 + 1, Color(255, 255, 255, color_alpha), 1, 1)
			end
		end
		
		CharacterSkillButton.OnCursorEntered = function()	
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
			end
			
			skillbutton = color_main_part * 1.8
			color_alpha = 240
		end
		
		CharacterSkillButton.OnCursorExited = function()
			skillbutton = color_main_part
			color_alpha = 220
		end
		
		CharacterSkillButton.DoClick = function(self)
			net.Start("GetCharacterLevelsToSV")
				net.WriteString(a[i].Name)
				net.WriteString(a[i].Model)
			net.SendToServer()
		end
		
		local bodycolor = color_main_part
		
		local CharacterBodyButton = vgui.Create("DButton", CharactersMenu)
		CharacterBodyButton:SetText("")
		CharacterBodyButton:SetSize(rx/7.68, ry/20)
		CharacterBodyButton:SetPos(rx/38.4 + rx/6.4 * (i-1), ry / 1.31)
		CharacterBodyButton.Paint = function(self, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(bodycolor, bodycolor, bodycolor, color_alpha))
			
			if not red then
				draw.SimpleText(Characters.Language[Characters.MainLanguage].CharBodygroups, "CharactersText", w/2 + 1, h/2 + 1, Color(255, 0, 0, color_alpha), 1, 1)
			else
				draw.SimpleText(Characters.Language[Characters.MainLanguage].CharBodygroups, "CharactersText", w/2 + 1, h/2 + 1, Color(255, 255, 255, color_alpha), 1, 1)
			end
		end
		
		CharacterBodyButton.OnCursorEntered = function() 			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
			end
			
			-- bodytext = "TODO"
			bodycolor = color_main_part * 1.8
			color_alpha = 240
		end
		
		CharacterBodyButton.OnCursorExited = function()
			bodycolor = color_main_part
			color_alpha = 220
		end
		
		CharacterBodyButton.DoClick = function(self)
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 30, 10)
			end
			net.Start("GetCharacterVisualToSV")
				net.WriteString(a[i].Name)
				net.WriteFloat(i)
			net.SendToServer()
		end	
		
		local notcoloredselectchar = true
		local dynnextpos = ry/42.25
		local dyncolor = color_main_part
		
		local CharacterSelectButton = vgui.Create("DButton", CharactersMenu)
		CharacterSelectButton:SetText("")
		CharacterSelectButton:SetSize(rx/7.68, ry/2.028)
		CharacterSelectButton:SetPos(rx/38.4 + rx/6.4 * (i-1), 0)
		CharacterSelectButton:CenterVertical()
		CharacterSelectButton.Paint = function(self, w, h)
			draw.RoundedBox(6, 0, 0, w, h, Color(dyncolor, dyncolor, dyncolor, color_alpha))
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Character .. " " .. i, "CharactersText", w/2, ry/44, Color(255, 255, 255, color_alpha), 1, 1)
			
			local fonttextname = "CharactersText"
			
			if #a[i].Name > 24 then
				fonttextname = "CharactersTextMini"
			end
			
			if notcoloredselectchar then
				draw.SimpleText(a[i].Name, fonttextname, w/2, ry/22, Color(255, 255, 255, color_alpha), 1, 1)
			else
				draw.SimpleText(a[i].Name, fonttextname, w/2, ry/22, Color(255, 0, 0, color_alpha), 1, 1)
			end
			
			if #a[i].Job < 40 then
				draw.SimpleText(a[i].Job, "CharactersText", w/2, ry/14.2, Color(255, 255, 255, color_alpha), 1, 1)
			else
				draw.SimpleText(a[i].Job, "CharactersTextMini", w/2, ry/14.2, Color(255, 255, 255, color_alpha), 1, 1)
			end
			
			if #team.GetName(a[i].Team) < 37 then
				draw.SimpleText(team.GetName(a[i].Team), "CharactersText", w/2, ry/10.5, Color(255, 255, 255, color_alpha), 1, 1)
			else
				draw.SimpleText(team.GetName(a[i].Team), "CharactersTextMini", w/2, ry/10.5, Color(255, 255, 255, color_alpha), 1, 1)
			end
			
			if a[i].Wanted then
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Wanted, "CharactersText", w/2, ry/8.4, Color(255, 50, 0, color_alpha), 1, 1)
			end
			
			local nextpos = h-ry/8.45
			local addtextstats
			
			-- if Characters.Level[i][1] > 0 then
				-- addtextstats = " (+" .. Characters.Level[i][1] * Characters.Skillperpoint[1] .. "%)"
			-- else
				-- addtextstats = ""
			-- end
				
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Health .. ": " .. a[i].Health, "CharactersText", w/2, nextpos, Color(255, 255, 255, color_alpha), 1, 1)
			
			nextpos = nextpos + dynnextpos
			
			-- if Characters.Level[i][4] > 0 then
				-- addtextstats = " (+" .. Characters.Level[i][4] * Characters.Skillperpoint[1] .. "%)"
			-- else
				-- addtextstats = ""
			-- end
				
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Armor .. ": " .. a[i].Armor, "CharactersText", w/2, nextpos, Color(255, 255, 255, color_alpha), 1, 1)
			
			nextpos = nextpos + dynnextpos
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Death .. ": " .. a[i].Deaths, "CharactersText", w/2, nextpos, Color(255, 255, 255, color_alpha), 1, 1)
			
			nextpos = nextpos + dynnextpos
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Money .. ": " .. a[i].Money, "CharactersText", w/2, nextpos, Color(255, 255, 255, color_alpha), 1, 1)
		end
		
		local CharacterDesc = vgui.Create("DFrame", CharactersMenu)
		CharacterDesc:SetText("")
		CharacterDesc:SetSize(rx, ry/24)
		CharacterDesc:SetPos(0, ry/10)
		CharacterDesc:SetDraggable(false)
		CharacterDesc:ShowCloseButton(false)
		CharacterDesc:SetTitle("")
		
		CharacterDesc.Paint = function(self, w, h)
		end
		
		CharacterSelectButton.OnCursorEntered = function() 
			if notcoloredselectchar then
				notcoloredselectchar = false
			end
			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 25)
			end
			
			CharacterDesc.Paint = function(self, w, h)
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Descr .. ": " .. a[i].Description, "CharactersTextMaxy", w/2 + 1, h/2 + 1, Color(0, 0, 0, 255), 1, 1)
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Descr .. ": " .. a[i].Description, "CharactersTextMaxy", w/2, h/2, Color(255, 255, 255, 255), 1, 1)
			end
			
			dyncolor = color_main_part * 0.8
			color_alpha = 240
		end
		
		CharacterSelectButton.OnCursorExited = function() 
			if not notcoloredselectchar then
				notcoloredselectchar = true
				
				CharacterDesc.Paint = function(self, w, h)
				end
			end
			
			dyncolor = color_main_part
			color_alpha = 220
		end
		
		-- CharacterSelectButton:SetEnabled(true)

		CharacterSelectButton.DoClick = function(self)
			net.Start("SelectCharacter")
				net.WriteUInt(i, 3)
			net.SendToServer()
			
			-- CharacterSelectButton:SetEnabled(false)
			
			if IsValid(ResetCharMenu) then
				ResetCharMenu:Close()
			end
		end
		
		local notcolored = true
		
		CharacterRemoveButton = vgui.Create("DButton", CharactersMenu)
		CharacterRemoveButton:SetSize(28, 28)
		CharacterRemoveButton:SetPos(rx/7.5 + rx/6.4 * (i-1), ry/3.85)
		CharacterRemoveButton:SetText("")
		CharacterRemoveButton.Paint = function(self, w, h)
			if color_alpha < 240 then return end
			-- draw.RoundedBox(6, 0, 0, w, h, Color(220, 0, 0))
			if notcolored then
				Characters.RotatedBox(w/2, h/2, 4, 24, 45)
				Characters.RotatedBox(w/2, h/2, 4, 24, -45)
			else
				Characters.RotatedBox(w/2, h/2, 4, 24, 45, 1)
				Characters.RotatedBox(w/2, h/2, 4, 24, -45, 1)
			end
		end
		
		CharacterRemoveButton.DoClick = function(self)
			-- OpenResetCharMenu()
			local confirmDialog = vgui.Create("DFrame")
			confirmDialog:SetSize(rx * 0.3, ry * 0.2)
			confirmDialog:Center()
			confirmDialog:SetTitle("")
			confirmDialog:SetDraggable(false)
			confirmDialog:ShowCloseButton(false)
			confirmDialog:MakePopup()
			confirmDialog.Paint = function(self, w, h)
				draw.RoundedBox(6, 0, 0, w, h, Color(10, 10, 10, 253))
			end

			local titleLabel = vgui.Create("DLabel", confirmDialog)
			titleLabel:SetText(Characters.Language[Characters.MainLanguage].DeleteChar)
			titleLabel:SetFont("CharactersText")
			titleLabel:SetTextColor(Color(255, 255, 255))
			titleLabel:SizeToContents()
			titleLabel:SetPos(confirmDialog:GetWide() / 2 - titleLabel:GetWide() / 2, ry * 0.02)

			local messageLabel = vgui.Create("DLabel", confirmDialog)
			messageLabel:SetText(a[i].Name)
			messageLabel:SetFont("CharactersText")
			messageLabel:SetTextColor(Color(255, 255, 255))
			messageLabel:SizeToContents()
			messageLabel:SetPos(confirmDialog:GetWide() / 2 - messageLabel:GetWide() / 2, ry * 0.06)

			local yesButton = vgui.Create("DButton", confirmDialog)
			yesButton:SetText("")
			yesButton:SetSize(rx * 0.1, ry * 0.05)
			yesButton:SetPos(rx * 0.04, ry * 0.12)

			local yesHovered = false

			yesButton.Paint = function(self, w, h)
				local bgColor = yesHovered and Color(180, 0, 0, 255) or Color(120, 0, 0, 255)
				draw.RoundedBox(6, 0, 0, w, h, bgColor)
				draw.SimpleText(Characters.Language[Characters.MainLanguage].DeleteCharYes, "CharactersText", w/2, h/2, Color(255, 255, 255), 1, 1)
			end

			yesButton.OnCursorEntered = function() yesHovered = true end
			yesButton.OnCursorExited = function() yesHovered = false end
			yesButton.DoClick = function()
				net.Start("DeleteCharacter")
					net.WriteEntity(LocalPlayer())
					net.WriteString(a[i].Name)
				net.SendToServer()
				confirmDialog:Close()
			end

			local noButton = vgui.Create("DButton", confirmDialog)
			noButton:SetText("")
			noButton:SetSize(rx * 0.1, ry * 0.05)
			noButton:SetPos(rx * 0.16, ry * 0.12)

			local noHovered = false

			noButton.Paint = function(self, w, h)
				local bgColor = noHovered and Color(100, 100, 100, 255) or Color(60, 60, 60, 255)
				draw.RoundedBox(6, 0, 0, w, h, bgColor)
				draw.SimpleText(Characters.Language[Characters.MainLanguage].DeleteCharNo, "CharactersText", w/2, h/2, Color(255, 255, 255), 1, 1)
			end
			
			noButton.OnCursorEntered = function() noHovered = true end
			noButton.OnCursorExited = function() noHovered = false end
			noButton.DoClick = function()
				confirmDialog:Close()
			end
		end
		
		CharacterRemoveButton.OnCursorEntered = function() 
			if notcolored then
				notcolored = false
			end
			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 15)
			end
			
			color_alpha = 240
		end
		
		CharacterRemoveButton.OnCursorExited = function() 
			if not notcolored then
				notcolored = true
			end
			
			color_alpha = 220
		end
		
		CharacterModel = vgui.Create("DModelPanel", CharacterSelectButton)
		CharacterModel:SetSize(rx/7.5, ry/3.8)
		CharacterModel:SetModel(a[i].Model)
		MyModel = a[i].Model
		CharacterModel:SetPos(0, ry/10)
		CharacterModel:SetMouseInputEnabled(false)
		ApplyBodyGroups(CharacterModel.Entity, a[i].BodyGroups)
		-- CharacterModel.LayoutEntity = function(self, ent)
			-- ent:SetAngles(Angle(0, 45, 0))
		-- end
		char_mdls[i] = CharacterModel
		CharacterModel:SetCamPos( Vector( 0, 62, 45 ) )

		function CharacterModel:LayoutEntity( ent )
			ent:SetAngles(Angle(0, RealTime() * 20, 0))
		end
		
		local notcoloredbutton = true
		
		local CharacterChangeFrame = vgui.Create("DButton", CharactersMenu)
		CharacterChangeFrame:SetText("")
		CharacterChangeFrame:SetSize(rx/13, ry/35)
		CharacterChangeFrame:SetPos(rx/19 + rx/6.4 * (i-1), ry/1.41)
		
		local countred = 0
		
		timer.Create("ButtonRED" .. i, 2, 0, function()
			countred = countred + 1
			
			if not red then
				red = true
			end
			
			if i == 1 and countred == 1 then
				red = false
			elseif i == 2 and countred == 2 then
				red = false
			elseif i == 3 and countred == 3 then
				red = false
			end

			
			if countred == 3 then
				countred = 0
			end
		end)
		
		CharacterChangeFrame.Paint = function(self, w, h)
			if not notcoloredbutton then
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Edit, "CharactersTextSel", w/2, h/2, Color(255, 0, 0, color_alpha), 1, 1)
			elseif not red then
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Edit, "CharactersText", w/2, h/2, Color(255, 0, 0, color_alpha), 1, 1)
			else
				draw.SimpleText(Characters.Language[Characters.MainLanguage].Edit, "CharactersText", w/2, h/2, Color(255, 255, 255, color_alpha), 1, 1)
			end
		end
		
		CharacterChangeFrame.OnCursorEntered = function() 
			if notcoloredbutton then
				notcoloredbutton = false
			end
			
			if volumeEnable then
				LocalPlayer():EmitSound("buttons/button15.wav", 25, 22)
			end
			
			color_alpha = 240
		end
		
		CharacterChangeFrame.OnCursorExited = function() 
			if not notcoloredbutton then
				notcoloredbutton = true
			end
			
			color_alpha = 220
		end
		
		CharacterChangeFrame.DoClick = function(sel)
			if IsValid(self) then return end
			self = CharacterSelectButton
			-- CharacterSelectButton:Hide()
			CharacterChangeFrame:Hide()
			-- CharacterRemoveButton:Hide()
			CharacterModel:Hide()
			CharacterSelectButton:SetDisabled(true)
			
			local notcoloredbutton = true
			
			local CharacterChangeFrames = vgui.Create("DButton", self)
			CharacterChangeFrames:SetText("")
			CharacterChangeFrames:SetSize(rx/9, ry/35)
			CharacterChangeFrames:SetPos(rx/100, ry/2.19)
			CharacterChangeFrames.Paint = function(self, w, h)
				if notcoloredbutton then
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Cancel, "CharactersText", w/2, h/2, Color(255, 255, 255, 255), 1, 1)
				else
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Cancel, "CharactersTextSel", w/2, h/2, Color(255, 0, 0, 255), 1, 1)
				end
			end
			
			CharacterChangeFrames.OnCursorEntered = function() 
				if notcoloredbutton then
					notcoloredbutton = false
				end
				
				if volumeEnable then
					LocalPlayer():EmitSound("buttons/button15.wav", 25, 22)
				end
				
				color_alpha = 240
			end
			
			CharacterChangeFrames.OnCursorExited = function() 
				if not notcoloredbutton then
					notcoloredbutton = true
				end
				
				color_alpha = 220
			end
			
			local CharacterTexts = vgui.Create("DLabel", self)
			CharacterTexts:SetPos(rx * 0.027, ry * 0.12)
			CharacterTexts:SetText(Characters.Language[Characters.MainLanguage].CharName)
			CharacterTexts:SetFont("CharactersText")
			CharacterTexts:SizeToContents()
			CharacterTexts:SetTextColor(Color(240, 240, 240))

			local TextEntrys = vgui.Create("DTextEntry", self)
			TextEntrys:SetPos(rx/76.8, ry/6.5)
			TextEntrys:SetSize(rx/9.6, ry/50.7)
			TextEntrys:SetText(a[i].Name)
			TextEntrys.OnEnter = function(self)
				chat.AddText(self:GetValue())
			end
			
			local CharacterJobs = vgui.Create("DLabel", self)
			CharacterJobs:SetPos( rx * 0.008, ry * 0.19)
			CharacterJobs:SetText(Characters.Language[Characters.MainLanguage].CharJob)
			CharacterJobs:SetFont("CharactersText")
			CharacterJobs:SizeToContents()
			CharacterJobs:SetTextColor(Color(240, 240, 240))
			
			local jobnumber = a[i].Team
			
			local SelectTeam
			-- local SelectedTeam
			local CharacterCreateButton
			local SelectJob = vgui.Create("DComboBox", self)
			
			local SelectCat = vgui.Create("DComboBox", self)
			SelectCat:SetPos(rx/76.8, ry/4.5)
			SelectCat:SetSize(rx/9.6, ry/50.7)
			SelectCat:SetValue(a[i].Job)
			SelectCat.OnSelect = function(_, _, value)
				
				SelectJob:Clear()
				jobnumber = -1
				
				for k,v in pairs(Characters.Jobs) do
					if v.Name == value then
						for kk, vv in pairs(v.Team) do
							SelectJob:AddChoice(team.GetName(vv))
						end
					end
				end
			end
			
			for k,v in pairs(Characters.Jobs) do
				if v.Name == a[i].Job then
					for kk, vv in pairs(v.Team) do
						SelectJob:AddChoice(team.GetName(vv))
					end
				end
			end
			
			for k,v in pairs(Characters.Jobs) do
				SelectCat:AddChoice(v.Name)
			end
			
			SelectJob:SetPos(rx/76.8, ry/4)
			SelectJob:SetSize(rx/9.6, ry/50.7)
			SelectJob:SetValue(team.GetName(a[i].Team)) 
			SelectJob.OnSelect = function(_, _, value)
				for k,v in pairs(RPExtraTeams) do	
					if v.name == value then
						jobnumber = k
					end
				
				end
			end
			
			local notcoloredselect = true

			CharacterCreateButton = vgui.Create("DButton", self)
			CharacterCreateButton:SetText("")
			CharacterCreateButton:SetSize(rx/9.6, ry/20.28)
			CharacterCreateButton:SetPos(rx/76.8, ry/3.37)
			CharacterCreateButton.Paint = function(self, w, h)
				if notcoloredselect then
					draw.RoundedBox(6, 0, 0, w, h, color_border)
					draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Apply, "CharactersText", w/2, h/2, Color(255, 255, 255, 255), 1, 1)
				else
					draw.RoundedBox(6, 0, 0, w, h, Color(255, 0, 0, 255))
					draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Apply, "CharactersText", w/2, h/2, Color(255, 0, 0, 255), 1, 1)
				end
			end
			
			CharacterCreateButton.OnCursorEntered = function() 
				if notcoloredselect then
					notcoloredselect = false
				end
				
				color_alpha = 240
			end
			
			CharacterCreateButton.OnCursorExited = function() 
				if not notcoloredselect then
					notcoloredselect = true
				end
				
				color_alpha = 220
			end
							
			CharacterCreateButton.DoClick = function(self)
				local Name = TextEntrys:GetValue()
				local Job = a[i].Job
				
				if SelectCat:GetSelected() ~= nil then
					Job = select(1, SelectCat:GetSelected())
				end
				
				if jobnumber == -1 then
					MakeNotification(Characters.Language[Characters.MainLanguage].SelectJobFromList .. " " .. Characters.Jobs[1].Name .. " - "  .. team.GetName(Characters.Jobs[1].Team[1]))
					return
				end
				
				net.Start("ChangeCharacter")
					net.WriteUInt(i, 3)
					net.WriteString(Name)
					net.WriteString(Job)
					net.WriteInt(jobnumber, 10)
				net.SendToServer()
				
				if IsValid(ResetCharMenu) then
					ResetCharMenu:Close()
				end
				
				self = nil
			end
			
			CharacterChangeFrames.DoClick = function()
				CharacterSelectButton:SetDisabled(false)
				CharacterChangeFrame:Show()
				-- CharacterRemoveButton:Show()
				CharacterModel:Show()
				
				CharacterTexts:Remove()
				TextEntrys:Remove()
				
				CharacterJobs:Remove()
				SelectJob:Remove()
				SelectCat:Remove()

				CharacterCreateButton:Remove()
				CharacterChangeFrames:Remove()
				
				-- CharacterSelectButton:SetEnabled(true)
				
				self = nil
			end
			
			-- CharacterCreateButton:SetEnabled(true) 
			-- CharacterSelectButton:SetEnabled(false) 
		end
	end
end

local donepoints = {}
local headertexts = Characters.Language[Characters.MainLanguage].UpgradeHead

local namepoint = {
	Characters.Language[Characters.MainLanguage].UpgradeA,
	Characters.Language[Characters.MainLanguage].UpgradeB,
	Characters.Language[Characters.MainLanguage].UpgradeC,
	
	Characters.Language[Characters.MainLanguage].UpgradeD,
	Characters.Language[Characters.MainLanguage].UpgradeE,
	Characters.Language[Characters.MainLanguage].UpgradeF,
	
	Characters.Language[Characters.MainLanguage].UpgradeG,
	Characters.Language[Characters.MainLanguage].UpgradeH,
	Characters.Language[Characters.MainLanguage].UpgradeI
}

local namepointinfo = {
	Characters.Language[Characters.MainLanguage].UpgDescA,
	Characters.Language[Characters.MainLanguage].UpgDescB,
	Characters.Language[Characters.MainLanguage].UpgDescA,
	
	Characters.Language[Characters.MainLanguage].UpgDescD,
	Characters.Language[Characters.MainLanguage].UpgDescE,
	Characters.Language[Characters.MainLanguage].UpgDescF,
	
	Characters.Language[Characters.MainLanguage].UpgDescG,
	Characters.Language[Characters.MainLanguage].UpgDescH,
	Characters.Language[Characters.MainLanguage].UpgDescI
}

local allpoints = 1
local usedpoints = 0
local leftpoints = 0
local level = 1
local maxlevel = 100

local infoadd = 0
local animationadd = 0
local animationaddtext = ""

local function LevelButtonDuplicate(frame, x, y, text, number, amount)
	local sizebutton = rx * 0.021
	
	local button = vgui.Create("DButton", frame)
	button:SetPos(x, y)
	button:SetSize(sizebutton, sizebutton)
	button:SetText("")
	button.Lerp = 0
	
	button.Paint = function(s, w, h)
		if(s:IsHovered()) then 
			s.Lerp = Lerp(0.05, s.Lerp, 25)
		else
			s.Lerp = Lerp(0.05, s.Lerp, 0)
		end
		
		draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, s.Lerp))
		draw.SimpleText(text, "CharactersLevelText", w / 2, h / 2, Color(240, 240, 240), 1, 1)
	end
	
	button.OnCursorEntered = function() 
		local sign = ""
		
		if amount > 0 then
			sign = Characters.Language[Characters.MainLanguage].Plus
		else
			sign = Characters.Language[Characters.MainLanguage].Minus
		end
		
		headertexts = headertexts .. " - [" ..  namepoint[number] .. " " .. sign .. " " .. Characters.Skillperpoint[number] .. "]"
		
		infoadd = number * amount
	end
	
	button.OnCursorExited = function() 
		headertexts = Characters.Language[Characters.MainLanguage].UpgradeHead
		
		infoadd = 0
	end 
	
	button.DoClick = function()
		local mustbe = donepoints[number] + amount 
		local leftbe = leftpoints - amount 
		
		if mustbe <= 12 and mustbe >= 0 and leftbe >= 0 then
			donepoints[number] = mustbe
			leftpoints = leftbe
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 40)
			animationaddtext = namepoint[number]
			animationadd = Characters.Skillperpoint[number] * amount
		else
			LocalPlayer():EmitSound("buttons/button15.wav", 30, 10)
		end
	end
	
	return button
end

if IsValid(LevelMenu) then 
	LevelMenu:Remove()
end 


local function BodyGroupMenuCall(Name, Team, Model, BGS, face_tbl, chr_num)
	if IsValid(BodyGroupMenu) then 
		BodyGroupMenu:Remove()
	end

	BodyGroupMenu = vgui.Create("DFrame", CharactersMenu)
    BodyGroupMenu:SetSize(rx * 0.955, ry * 0.79)
	BodyGroupMenu:SetPos(0, 0)
    BodyGroupMenu:SetTitle("")
	BodyGroupMenu:SetDraggable(false)
    BodyGroupMenu:ShowCloseButton(false)
	BodyGroupMenu:MakePopup()
	BodyGroupMenu:Center()
	
	fw, fh = BodyGroupMenu:GetSize()
  
	BodyGroupMenu.headerHeight = fh * 0.05
	headertext = Characters.Language[Characters.MainLanguage].BodyHead
	
	BodyGroupMenu.Paint = function(self, w, h) 
		-- draw.RoundedBox(6, 0, 0, w, h, color_border)
		draw.RoundedBox(6, 0, 0, w, h, color_main)
		draw.RoundedBox(6, 0, 0, w, h*0.05, Color(30, 22, 22))
		
		draw.SimpleText(headertext, "CharactersTextMes", w * 0.01, h * 0.001, color_white)
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].BodyEdit, "CharactersLevelText", w * 0.65, h * 0.1, textClr, 1, 1)
		draw.RoundedBox(5, w * 0.29, h * 0.08, w * 0.004, h * 0.87, Color(255, 255, 255, 55))
	end
	
	local closebgb = false
	
	local text_closebutton = "[" .. Characters.Language[Characters.MainLanguage].BodySave .. "]"
	surface.SetFont( "CharactersTextMes" )
	local width_closebutton, height_width_closebutton = surface.GetTextSize(text_closebutton)
	
	local closebgbutton = vgui.Create("DButton", BodyGroupMenu)
    closebgbutton:SetPos(fw * 0.985 - width_closebutton, 0)
    closebgbutton:SetSize(width_closebutton + 10, BodyGroupMenu.headerHeight)
    closebgbutton:SetText("")
    closebgbutton.Lerp = 0
	
	closebgbutton.Paint = function(s, w, h)
		if closebgc then
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 0, 0), 1, 1)
		else
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 255, 255), 1, 1)
		end
    end
	
	closebgbutton.OnCursorEntered = function()	
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 40)
		end
		
		closebgb = true
	end
	
	closebgbutton.OnCursorExited = function()
		closebgb = false
	end
	
	local PanelModel = vgui.Create("DModelPanel", BodyGroupMenu)
	local tallbody = BodyGroupMenu:GetTall()
	
	PanelModel:SetSize(fw * 0.25, tallbody)
	PanelModel:SetModel(Model)
	PanelModel:SetPos(fw * 0.02, -40)
	PanelModel:SetFOV(55)
	PanelModel:SetAnimated(true)
	PanelModel:SetMouseInputEnabled(true)
	PanelModel.Angles = Angle(0, 110, 0)
	PanelModel:SetCamPos(Vector(0, 80, 60))


	closebgbutton.DoClick = function()
		if char_mdls[chr_num] == nil then
			BodyGroupMenu:Close()
			return
		end

		for q = 0, PanelModel.Entity:GetNumBodyGroups() do
			char_mdls[chr_num].Entity:SetBodygroup(q, PanelModel.Entity:GetBodygroup(q))
		end
		BodyGroupMenu:Close()
		if volumeEnable then 
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 50)
		end
    end
	
	local info = ListOfJobs[RPExtraTeams[Team].facegroup]
	
	if info ~= nil then
		if info.male == true  then
			PanelModel.Entity:SetSubMaterial(info.subf, ListOfFaces.Way .. ListOfFaces.M[face_tbl.face_male])
		elseif info.female == true then
			PanelModel.Entity:SetSubMaterial(info.subf, ListOfFaces.Way .. ListOfFaces.F[face_tbl.face_female])
		end

		if info.hair == true then
			for v, k in pairs(info.subh) do
				PanelModel.Entity:SetSubMaterial(k, ListOfFaces.Way .. ListOfHairs[face_tbl.color_hair][v])
			end
		end

		if info.beard == true  then
			for v, k in pairs(info.subb) do
				PanelModel.Entity:SetSubMaterial(k, ListOfFaces.Way .. ListOfBeards[face_tbl.color_beard][v])
			end
		end
	end

	function PanelModel:DragMousePress()
		self.PressX, self.PressY = gui.MousePos()
		self.Pressed = true
	end

	function PanelModel:DragMouseRelease() 
		self.Pressed = false 
	end

	function PanelModel:LayoutEntity( ent )
		if(self.bAnimated) then 
			self:RunAnimation() 
		end

		if(self.Pressed) then
			local mx = gui.MousePos()
			self.Angles = self.Angles - Angle(0, ((self.PressX or mx) - mx)/2, 0)

			self.PressX, self.PressY = gui.MousePos()
		end
		
		ent:SetPos( Vector(0, 40, 3))
		ent:SetAngles( self.Angles )
	end 
	
	local buttonClr = Color(80, 80, 80, 215)
	local textClr = Color(255, 255, 255)

	local ScrollList = vgui.Create("DScrollPanel", BodyGroupMenu)
	ScrollList:SetPos(fw * 0.34, fh * 0.15)
	ScrollList:SetSize(fw * 0.65,fh * 0.75)
	ScrollList.Paint = function(self, w, h) 
		-- draw.RoundedBox(6, 0, 0, w, h, color_border)
		-- draw.RoundedBox(6, 2, 2, w-4, h-4, color_main)
	end
	
	ApplyBodyGroups(PanelModel.Entity, BGS)
	-- CharacterModel.Entity:SetBodyGroups(BGS)
	
	local bodygroups = PanelModel.Entity:GetBodyGroups()

	if #bodygroups <= 1 then
		local bodygroupName = ScrollList:Add("DLabel")
		bodygroupName:SetPos(4, 4)
		bodygroupName:SetFont("CharactersTextMes")
		bodygroupName:SetSize(fw * 0.3, fh * 0.04)
		bodygroupName:SetText(Characters.Language[Characters.MainLanguage].BodyEmpty)
		bodygroupName:SetTextColor(textClr)
	end

	local label_h = ry * 0.04
	local btn_size = ry * 0.03
	local btn_gap = ry * 0.01
	local row_gap = 0
	local y_offset = ry * 0.02

	for k, v in pairs(bodygroups) do
		PanelModel.Entity:SetBodygroup(k, PanelModel.Entity:GetBodygroup(k))

		if (bodygroups[k].id > 0) and (bodygroups[k].num > 0) then
			local bodygroupName = ScrollList:Add("DLabel")
			bodygroupName:SetPos(4, y_offset)
			bodygroupName:SetSize(fw * 0.6, label_h)
			bodygroupName:SetFont("CharactersTextMes")
			bodygroupName:SetText(Characters.Language[Characters.MainLanguage].BodyPart .. ": " .. bodygroups[k].name)
			bodygroupName:SetTextColor(textClr)

			local btn_x = 4
			for j, l in pairs(bodygroups[k].submodels) do
				local bodygroupButton = ScrollList:Add("DButton")
				bodygroupButton:SetFont("CharactersTextSel")
				bodygroupButton:SetText(tostring(j + 1))
				bodygroupButton:SetTextColor(textClr)
				bodygroupButton:SetPos(btn_x, y_offset + label_h + row_gap)
				bodygroupButton:SetSize(btn_size, btn_size)
				btn_x = btn_x + btn_size + btn_gap

				local onbuttona = false

				bodygroupButton.Paint = function(self, w, h)
					if onbuttona then
						draw.RoundedBox(6, 0, 0, w, h, Color(255, 0, 0))
						draw.RoundedBox(6, 2, 2, w-4, h-4, Color(0, 0, 0))
					else
						draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255))
						draw.RoundedBox(6, 2, 2, w-4, h-4, Color(0, 0, 0))
					end
				end

				bodygroupButton.OnCursorEntered = function()
					if volumeEnable then
						LocalPlayer():EmitSound("buttons/button14.wav", 15, 120)
					end

					headertext = headertext .. ": " .. Characters.Language[Characters.MainLanguage].BodyPartFull .. " " .. bodygroups[k].name .. " - " .. j + 1

					onbuttona = true
				end

				bodygroupButton.OnCursorExited = function()
					onbuttona = false

					headertext = Characters.Language[Characters.MainLanguage].BodyHead
				end

				bodygroupButton.DoClick = function()
					local kk = k - 1

					net.Start("ChangeBodygroup")
						net.WriteString(tostring(kk))
						net.WriteInt(j, 32)
						net.WriteBool(true)
						net.WriteString(Name)
					net.SendToServer()

					if volumeEnable then
						LocalPlayer():EmitSound("buttons/button14.wav", 25, 50)
					end

					PanelModel.Entity:SetBodygroup(kk, j)
				end
			end

			y_offset = y_offset + label_h * 1.2 + btn_size + row_gap
		end
	end
end

function LevelDoesMenu(Name, Model)
	if IsValid(LevelMenu) then 
		LevelMenu:Remove()
	end
	
	local downGradient = Material("gui/gradient_down")
	LevelMenu = vgui.Create("DFrame")
    LevelMenu:SetSize(rx * 0.955, ry * 0.79)
	LevelMenu:SetPos(rx * 0.025, ry * 0.1)
    LevelMenu:SetDraggable(false)
    LevelMenu:ShowCloseButton(false)
    LevelMenu:SetTitle("")
	LevelMenu:MakePopup()
	
	fw, fh = LevelMenu:GetSize()
	LevelMenu.headerHeight = fh * 0.05
	
	addLerppos = 0
	
	LevelMenu.Paint = function(s, w, h)
		draw.RoundedBox(15, 0, 1, w, h + 1, Color(25, 25, 25, 253))

        surface.SetDrawColor(0, 0, 0)
        surface.SetMaterial(downGradient)
        surface.DrawTexturedRect(0, s.headerHeight * 0.9, w, s.headerHeight * 0.25)

        draw.RoundedBox(5, 0, 0, w, s.headerHeight, Color(30, 22, 22))
        draw.RoundedBox(0, 0, s.headerHeight * 0.5, w, s.headerHeight * 0.5, Color(30, 22, 22))
		
		draw.RoundedBox(5, fw * 0.36, fh * 0.07, fw * 0.004, fh * 0.87, Color(255, 255, 255, 55))
		
		draw.RoundedBox(5, fw * 0.615, fh * 0.16, fw * 0.004, fh * 0.78, Color(255, 255, 255, 55))
		draw.RoundedBox(5, fw * 0.684, fh * 0.16, fw * 0.004, fh * 0.78, Color(255, 255, 255, 55))
		
		draw.RoundedBox(5, fw * 0.956, fh * 0.07, fw * 0.004, fh * 0.87, Color(255, 255, 255, 55))
		
		draw.SimpleText(headertexts, "CharactersTextMes", LevelMenu.headerHeight * 0.6, LevelMenu.headerHeight * 0.05, color_white)
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].Level .. ": " .. level, "CharactersLevelText", fw * 0.5, fh * 0.15, color_white, 1, 0)
		
		draw.SimpleText("%", "CharactersLevelText", fw * 0.65, fh * 0.15, color_white, 1, 0)
		draw.SimpleText("%", "CharactersLevelText", fw * 0.65, fh * 0.85, color_white, 1, 0)
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].Played .. ": " .. math.floor(timeplayer / 60) .. " " .. Characters.Language[Characters.MainLanguage].PlayedHours .. " " .. math.floor(timeplayer % 60) .. " " .. Characters.Language[Characters.MainLanguage].PlayedMins, "CharactersLevelText", fw * 0.497, fh * 0.85, color_white, 1, 0)
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].PointsAvail .. ": " .. leftpoints, "CharactersLevelText", fw * 0.825, fh * 0.15, color_white, 1, 0)
		
		if animationadd ~= 0 then
			
			if animationadd > 0 then
				draw.SimpleText("+" .. animationadd, "CharactersLevelText", fw * 0.3 + math.sin(RealTime()) * 50, fh * 0.4 - addLerppos, Color(255, 255, 255, 240 - addLerppos), 1, 0)
				draw.SimpleText(animationaddtext, "CharactersTextMes", fw * 0.07 + math.sin(RealTime() * 0.38) * 50, fh * 0.45 - addLerppos, Color(255, 255, 255, 240 - addLerppos * 1.2), 1, 0)
			else
				draw.SimpleText(animationadd, "CharactersLevelText", fw * 0.3 + math.sin(RealTime()) * 50, fh * 0.1 + addLerppos, Color(255, 255, 255, 240 - addLerppos), 1, 0)
				draw.SimpleText(animationaddtext, "CharactersTextMes", fw * 0.07 + math.sin(RealTime() * 0.42) * 50, fh * 0.15 + addLerppos, Color(255, 255, 255, 240 - addLerppos * 1.2), 1, 0)
			end
						
			addLerppos = addLerppos + 2
			
			if addLerppos / fh > 0.4 then
				addLerppos = 0
				
				animationadd = 0
			end
		end
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].PointsAll .. ": " .. allpoints, "CharactersLevelText", fw * 0.825, fh * 0.85, color_white, 1, 0)
	
		local ipointplus = 1
		
		local transparency = 240
		local addx, addy = 1, 1
		
		for iy = 1,11,1 do
			if iy % 4 > 0 then
				if donepoints[ipointplus] == nil or Characters.Skillperpoint[ipointplus] == nil then return end
				draw.SimpleText("+" .. donepoints[ipointplus] * Characters.Skillperpoint[ipointplus], "CharactersLevelText", fw * 0.65, fh * 0.2 + iy * fh * 0.0495, color_white, 1, 0)
				draw.SimpleText(namepoint[ipointplus], "CharactersLevelText", fw * 0.6, fh * 0.2 + iy * fh * 0.0495, color_white, 2, 0)
				ipointplus = ipointplus + 1	
			end
		
		
			for ix = 1, 15, 1 do
				if iy % 4 > 0 and ix %4 > 0 then
					if donepoints[addy] >= addx then
						transparency = 240
					else
						if leftpoints > 0 then
							transparency = 50
						else
							transparency = 20
						end
					end
					
					draw.RoundedBox(8, fw * 0.711 + ix * fw * 0.013, fh * 0.2 + iy * fh * 0.05, fw * 0.012, fh * 0.045, Color(255, 255, 255, transparency))
					
					addx = addx + 1
					
					if ix == 15 then
						addy = addy + 1
					end
				end
			end
			addx = 1
		end
		
		
		if infoadd ~= 0 then
			local texttoinfo = ""
			
			if infoadd < 0 then
				texttoinfo = Characters.Language[Characters.MainLanguage].Increases .. " " .. namepointinfo[infoadd * -1]
			else
				texttoinfo = Characters.Language[Characters.MainLanguage].Reduces .. " " .. namepointinfo[infoadd]
			end
		
			-- surface.SetFont("CharactersLevelText")
			-- local xw, yw = surface.GetTextSize(texttoinfo)
			
			draw.SimpleText(texttoinfo, "CharactersLevelText", fw * 0.665, fh * 0.1, color_white, 1, 1)
		else
			draw.SimpleText(Characters.Language[Characters.MainLanguage].Character .. ": " .. Name, "CharactersLevelTextMain", fw * 0.665, fh * 0.1, color_white, 1, 1)
		end
	end
	
	local LevelModel = vgui.Create("DModelPanel", LevelMenu)
	LevelModel:SetSize(fw * 0.38, fh * 0.85)
	LevelModel:SetModel(Model)
	LevelModel:SetPos(0, fh * 0.09)
	LevelModel:SetMouseInputEnabled(false)
	
	for ic=1,3,1 do
		-- PrintTable(Characters.List)
		if Characters.List[ic] and Characters.List[ic].Name == Name then
			ApplyBodyGroups(LevelModel.Entity, Characters.List[ic].BodyGroups)
			break
		end
	end
	-- CharacterModel.LayoutEntity = function(self, ent)
		-- ent:SetAngles(Angle(0, 45, 0))
	-- end
	
	LevelModel:SetCamPos( Vector( 0, 65, 47 ) )

	function LevelModel:LayoutEntity( ent )
		-- ent:SetAngles(Angle(0, RealTime() * 20, 0))
		ent:SetAngles(Angle(0, 110, 0))
		ent:SetPos( Vector(0, 40, -15))
	end
	
	local closelevelb = false
	
	local text_closebutton = "[" .. Characters.Language[Characters.MainLanguage].LevelSave .. "]"
	surface.SetFont( "CharactersTextMes" )
	local width_closebutton, height_width_closebutton = surface.GetTextSize(text_closebutton)
	
	local closelevelbutton = vgui.Create("DButton", LevelMenu)
    closelevelbutton:SetPos(fw * 0.985 - width_closebutton, 0)
    closelevelbutton:SetSize(width_closebutton + 10, LevelMenu.headerHeight)
    closelevelbutton:SetText("")
    closelevelbutton.Lerp = 0
	
    closelevelbutton.Paint = function(s, w, h)
		if closelevelb then
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 0, 0), 1, 1)
		else
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 255, 255), 1, 1)
		end
    end
	
	closelevelbutton.OnCursorEntered = function()	
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 40)
		end
		
		closelevelb = true
	end
	
	closelevelbutton.OnCursorExited = function()
		closelevelb = false
	end
	
	closelevelbutton.DoClick = function()
		animationadd = 0
	
		net.Start("SetCharacterLevelsToSV")
			net.WriteTable(donepoints)
			net.WriteString(Name)
		net.SendToServer()
	
        LevelMenu:Close() 
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 50)
		end
		
		timer.Simple(0.5, function()
			MakeNotification()
		end)
    end
	
	local health_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.25, "-", 1, -1)
	local speed_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.3, "-", 2, -1)
	local jump_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.35, "-", 3, -1)
	local health_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.25, "+", 1, 1)
	local speed_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.3, "+", 2, 1)
	local jump_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.35, "+", 3, 1)
	
	local armor_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.45, "-", 4, -1)
	local evasion_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.5, "-", 5, -1)
	local resist_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.55, "-", 6, -1)
	local armor_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.45, "+", 4, 1)
	local evasion_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.5, "+", 5, 1)
	local resist_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.55, "+", 6, 1)
	
	local damage_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.65, "-", 7, -1)
	local firerate_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.7, "-", 8, -1)
	local critical_minus = LevelButtonDuplicate(LevelMenu, fw * 0.7, fh * 0.75, "-", 9, -1)
	local damage_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.65, "+", 7, 1)
	local firerate_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.7, "+", 8, 1)
	local critical_plus = LevelButtonDuplicate(LevelMenu, fw * 0.92, fh * 0.75, "+", 9, 1)
end

function OpenResetCharMenu()
	if IsValid(ResetCharMenu) then
		ResetCharMenu:Remove()
	end

	ResetCharMenu = vgui.Create("DFrame")
	ResetCharMenu:SetTitle("")
	ResetCharMenu:MakePopup()
	ResetCharMenu:SetSize(300, 120)
	ResetCharMenu:SetPos(0, 0)
	ResetCharMenu:Center()
	ResetCharMenu:ShowCloseButton(false)
	ResetCharMenu:SetDraggable(true)
	ResetCharMenu.Paint = function(self, w, h)
		draw.RoundedBox(4, 0, 0, w, h, Color(255, 255, 255, 10))
		draw.RoundedBox(4, 3, 3, w - 6, h - 6, Color(0, 0, 0, 235))
		-- draw.RoundedBoxEx(4, 0, 0, w, h, Color(0, 0, 0, 200), true, true, true, true)
		-- draw.RoundedBoxEx( number cornerRadius, number x, number y, number width, number height, table color, boolean roundTopLeft = false, boolean roundTopRight = false, boolean roundBottomLeft = false, boolean roundBottomRight = false )
	end

	local SelectPlayer = vgui.Create("DComboBox", ResetCharMenu)
	SelectPlayer:SetPos(16, 24)
	SelectPlayer:SetSize(135, 24)
	SelectPlayer:SetValue(Characters.Language[Characters.MainLanguage].SelectPly)
	SelectPlayer.OnSelect = function(self, _, _, data)
		net.Start("GetCharactersToSV")
			net.WriteEntity(data)
		net.SendToServer()
	end
	if table.HasValue(Characters.Admins, LocalPlayer():GetUserGroup()) then
		for k,v in pairs(player.GetAll()) do
			SelectPlayer:AddChoice(v:Name(), v)
		end
	else
		SelectPlayer:AddChoice(LocalPlayer():Name(), LocalPlayer())
		SelectPlayer:ChooseOption( LocalPlayer():Name(), 1 )
	end
	
	local notcolored = true

	local closeButtonM = vgui.Create("DButton", ResetCharMenu)
	closeButtonM:SetPos( 260, -1 )
	closeButtonM:SetSize( 40, 40 )
	closeButtonM:SetText( "" )
	closeButtonM:SetColor( Color(240, 240, 240) )
	closeButtonM.Paint = function(self, w, h)
		if notcolored then
			Characters.RotatedBox(w/2, h/2, 3, 15, 45)
			Characters.RotatedBox(w/2, h/2, 3, 15, -45)
		else
			Characters.RotatedBox(w/2, h/2, 3, 15, 45, 1)
			Characters.RotatedBox(w/2, h/2, 3, 15, -45, 1)
		end
	end
	closeButtonM.DoClick = function()
		ResetCharMenu:Close()
	end
	
	closeButtonM.OnCursorEntered = function() 
		if notcolored then
			notcolored = false
		end
	end

	closeButtonM.OnCursorExited = function() 
		if not notcolored then
			notcolored = true
		end
	end
end

function AddSelectChar(a, b)

	if not IsValid(ResetCharMenu) then return end

	local CharacterRemoteRemoveButton
	local SelectCharacter = vgui.Create("DComboBox", ResetCharMenu)
	SelectCharacter:SetPos(16, 72)
	SelectCharacter:SetSize(135, 24)
	SelectCharacter:SetValue(Characters.Language[Characters.MainLanguage].SelectPly)
	SelectCharacter.OnSelect = function(self, _, value)
		self.SelectCharacter = value
		if not IsValid(CharacterRemoteRemoveButton) then
			local notcolored = true
		
			CharacterRemoteRemoveButton = vgui.Create("DButton", ResetCharMenu)
			CharacterRemoteRemoveButton:SetText("")
			CharacterRemoteRemoveButton:SetSize(120, 36)
			CharacterRemoteRemoveButton:SetPos(165, 0)
			CharacterRemoteRemoveButton:CenterVertical()
			CharacterRemoteRemoveButton.Paint = function(self, w, h)
				if notcolored then
					draw.RoundedBox(5, 0, 0, w, h, color_border)
					draw.RoundedBox(5, 2, 2, w-4, h-4, color_main)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Remove, "CharactersText", w/2, h/2, color_border, 1, 1)
				else
					draw.RoundedBox(5, 0, 0, w, h, Color(255, 0, 0, 255))
					draw.RoundedBox(5, 2, 2, w-4, h-4, color_main)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].Remove, "CharactersText", w/2, h/2, Color(255, 0, 0, 255), 1, 1)
				end
			end
			
			CharacterRemoteRemoveButton.OnCursorEntered = function() 
				if notcolored then
					notcolored = false
				end
			end
			
			CharacterRemoteRemoveButton.OnCursorExited = function() 
				if not notcolored then
					notcolored = true
				end
			end
			
			CharacterRemoteRemoveButton.DoClick = function(self)
				-- Create custom confirmation dialog
				local confirmDialog = vgui.Create("DFrame")
				confirmDialog:SetSize(rx * 0.3, ry * 0.2)
				confirmDialog:Center()
				confirmDialog:SetTitle("")
				confirmDialog:SetDraggable(false)
				confirmDialog:ShowCloseButton(false)
				confirmDialog:MakePopup()
				confirmDialog.Paint = function(self, w, h)
					draw.RoundedBox(6, 0, 0, w, h, Color(10, 10, 10, 253))
				end

				local titleLabel = vgui.Create("DLabel", confirmDialog)
				titleLabel:SetText(Characters.Language[Characters.MainLanguage].DeleteChar)
				titleLabel:SetFont("CharactersText")
				titleLabel:SetTextColor(Color(255, 255, 255))
				titleLabel:SizeToContents()
				titleLabel:SetPos(confirmDialog:GetWide() / 2 - titleLabel:GetWide() / 2, ry * 0.02)

				local messageLabel = vgui.Create("DLabel", confirmDialog)
				messageLabel:SetText(SelectCharacter.SelectCharacter)
				messageLabel:SetFont("CharactersText")
				messageLabel:SetTextColor(Color(255, 255, 255))
				messageLabel:SizeToContents()
				messageLabel:SetPos(confirmDialog:GetWide() / 2 - messageLabel:GetWide() / 2, ry * 0.06)

				local yesButton = vgui.Create("DButton", confirmDialog)
				yesButton:SetText("")
				yesButton:SetSize(rx * 0.1, ry * 0.05)
				yesButton:SetPos(rx * 0.05, ry * 0.12)
				local yesHovered = false
				yesButton.Paint = function(self, w, h)
					local bgColor = yesHovered and Color(180, 0, 0, 255) or Color(120, 0, 0, 255)
					draw.RoundedBox(6, 0, 0, w, h, bgColor)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].DeleteCharYes, "CharactersText", w/2, h/2, Color(255, 255, 255), 1, 1)
				end
				yesButton.OnCursorEntered = function() yesHovered = true end
				yesButton.OnCursorExited = function() yesHovered = false end
				yesButton.DoClick = function()
					net.Start("DeleteCharacter")
						net.WriteEntity(b)
						net.WriteString(SelectCharacter.SelectCharacter)
					net.SendToServer()
					ResetCharMenu:Close()
					confirmDialog:Close()
				end

				local noButton = vgui.Create("DButton", confirmDialog)
				noButton:SetText("")
				noButton:SetSize(rx * 0.1, ry * 0.05)
				noButton:SetPos(rx * 0.15, ry * 0.12)
				local noHovered = false
				noButton.Paint = function(self, w, h)
					local bgColor = noHovered and Color(100, 100, 100, 255) or Color(60, 60, 60, 255)
					draw.RoundedBox(6, 0, 0, w, h, bgColor)
					draw.SimpleText(Characters.Language[Characters.MainLanguage].DeleteCharNo, "CharactersText", w/2, h/2, Color(255, 255, 255), 1, 1)
				end
				noButton.OnCursorEntered = function() noHovered = true end
				noButton.OnCursorExited = function() noHovered = false end
				noButton.DoClick = function()
					ResetCharMenu:Close()
					confirmDialog:Close()
				end
			end
		end
	end
	for k,v in pairs(a) do
		SelectCharacter:AddChoice(v.Name)
	end

end

net.Receive("GetCharacters", function()
	AddSelectChar(net.ReadTable(), net.ReadEntity())
end)
 
function OpenWelcomeMenu()
	rx = ScrW()
	ry = ScrH()

	if IsValid(WelcomeMenu) then
		WelcomeMenu:Remove()
	end
	
	-- local header_one_pos = 0 - ry * 0.1
	local header_one_pos = ry * 0.21
	-- local header_two_pos = 0 - ry * 0.1
	local header_two_pos = ry * 0.28
	local button_one_pos = 0
	
	local active_header = true
	local active_one_button = false
	local animation_speed = 0.004
	local text_shows = 0.7
	local text_counts = (1 - text_shows) / animation_speed
	local color_text_counts = 0

	WelcomeMenu = vgui.Create("DFrame")
	WelcomeMenu:SetTitle("")
	WelcomeMenu:MakePopup()
	WelcomeMenu:SetSize(rx, ry)
	WelcomeMenu:SetPos(0, 0)
	WelcomeMenu:Center()
	WelcomeMenu:ShowCloseButton(false)
	WelcomeMenu:SetDraggable(false)
	WelcomeMenu.Paint = function(self, w, h)
		surface.SetDrawColor(255, 255, 255)
		surface.SetMaterial(Material("materials/characters/background_main.png"))
		surface.DrawTexturedRect(0, 0, w, h)
		
		draw.RoundedBox(5, w * 0.19,     h * 0.25     - (button_one_pos * h * 0.09), w * 0.62,      button_one_pos * h * 0.18,      Color(255, 255, 255, 5))
		draw.RoundedBox(5, w * 0.19 + 5, h * 0.25 + 5 - (button_one_pos * h * 0.09), w * 0.62 - 10, button_one_pos * h * 0.18 - 10, Color(25, 25, 25, 240))
		 
		if active_header then
			-- if header_one_pos < h * 0.27 then
				-- header_one_pos = header_one_pos + 1 
			-- elseif header_two_pos <= h * 0.34 then
				-- header_two_pos = header_two_pos + 1 
			-- elseif button_one_pos <= 1 then
			if button_one_pos < 1 then
				if button_one_pos > text_shows then
					color_text_counts = color_text_counts + 255 / text_counts
				end
			
				button_one_pos = button_one_pos + animation_speed
				active_one_button = true
			else
				if IsValid(ExitButtons) then
					ExitButtons:SetDisabled(false)
				end
				
				if IsValid(WelcomeMenuButton) then
					WelcomeMenuButton:SetDisabled(false)
				end
				
				active_header = false
			end
		-- else
		end
		
		draw.SimpleText(Characters.Language[Characters.MainLanguage].HeaderOne, "WelcomeMenuText", w * 0.5 + 2, header_one_pos + 2, Color(0, 0, 0, color_text_counts), 1, 1)
		draw.SimpleText(Characters.Language[Characters.MainLanguage].HeaderOne, "WelcomeMenuText", w * 0.5, header_one_pos, Color(255, 255, 255, color_text_counts), 1, 1)
		draw.SimpleText(Characters.Language[Characters.MainLanguage].HeaderTwo, "WelcomeMenuText", w * 0.5 + 2, header_two_pos + 2, Color(0, 0, 0, color_text_counts), 1, 1)
		draw.SimpleText(Characters.Language[Characters.MainLanguage].HeaderTwo, "WelcomeMenuText", w * 0.5, header_two_pos, Color(255, 255, 255, color_text_counts), 1, 1)
	end
 
	local notcolored = true
	local welcomebcolor = Color(255, 255, 255, 10)

	WelcomeMenuButton = vgui.Create("DButton", WelcomeMenu)
	WelcomeMenuButton:SetText("")
	WelcomeMenuButton:SetSize(rx * 0.15, ry * 0.1)
	WelcomeMenuButton:SetPos(0, 0) 
	
	--WelcomeMenuButton:SetDisabled(true)
	WelcomeMenuButton.Paint = function(self, w, h)
		if active_one_button then 
			if active_header then
				WelcomeMenuButton:SetPos(rx * 0.43, ry * 0.815 - (button_one_pos * ry * 0.055))
			end
			draw.RoundedBox(6, 0, 0, w, button_one_pos * h, welcomebcolor)
			draw.RoundedBox(6, 4, 4, w - 8, button_one_pos * h - 8, Color(25, 25, 25, 240))
			
			if notcolored then 
				draw.SimpleText(Characters.Language[Characters.MainLanguage].EnterServer, "WelcomeMenuTextButton", w * 0.5, button_one_pos * h * 0.48, Color(255, 255, 255, color_text_counts), 1, 1)
			else
				draw.RoundedBox(6, 0, 0, w, button_one_pos * h, Color(150, 40, 40, 10))
				draw.RoundedBox(6, 4, 4, w - 8, button_one_pos * h - 8, Color(25, 25, 25, 240))
				
				draw.SimpleText(Characters.Language[Characters.MainLanguage].EnterServer, "WelcomeMenuTextButton", w * 0.5, button_one_pos * h * 0.48, Color(180, 40, 40, color_text_counts), 1, 1)
			end
		end
	end
	
	WelcomeMenuButton.OnCursorEntered = function() 
		if notcolored then
			notcolored = false
			welcomebcolor = Color(180, 40, 40, 255)
		end
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 20)
		end
	end
	
	WelcomeMenuButton.OnCursorExited = function()
		if not notcolored then 
			notcolored = true
			welcomebcolor = Color(255, 255, 255, 10)
		end
	end
	
	WelcomeMenuButton.DoClick = function()
		-- if IsValid(WelcomeMenu) then
			-- WelcomeMenu:Close()
		-- end
		
		-- if IsValid(ExitButtons) then 
			-- ExitButtons:Remove()
		-- end
		-- print("Button_downd")
		net.Start("OpenCharactersMenuToSV")
		net.SendToServer()
	end

	local notcoloredexit = true
	
	ExitButtons = vgui.Create("DButton", WelcomeMenu)
	ExitButtons:SetPos(rx * 0.8, ry * 0.9)
	ExitButtons:SetSize(rx * 0.17, ry * 0.06)
	ExitButtons:SetText("")
	ExitButtons:SetDisabled(true)
	ExitButtons:SetColor(Color(240, 240, 240))
	ExitButtons.Paint = function(self, w, h)
		if active_header == false then
			if notcoloredexit then
				draw.RoundedBox(6, 0, 0, w, h, Color(255, 255, 255, 10))
				draw.RoundedBox(6, 4, 4, w - 8, h - 8, Color(25, 25, 25, 220))
				draw.SimpleText(Characters.Language[Characters.MainLanguage].LeaveServer, "CharactersTextMes", w * 0.5, h * 0.48, color_border, 1, 1)
			else
				draw.RoundedBox(6, 0, 0, w, h, Color(255, 0, 0, 10)) 
				draw.RoundedBox(6, 4, 4, w - 8, h - 8, Color(25, 25, 25, 220))
				draw.SimpleText(Characters.Language[Characters.MainLanguage].LeaveServer, "CharactersTextMes", w * 0.5, h * 0.48, Color(255, 0, 0, 255), 1, 1)
			end
		end
	end
	
	ExitButtons.DoClick = function()
		RunConsoleCommand("disconnect")
	end
	
	ExitButtons.OnCursorEntered = function() 
		if notcoloredexit then
			notcoloredexit = false
		end
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button15.wav", 25, 15)
		end
	end

	ExitButtons.OnCursorExited = function() 
		if not notcoloredexit then
			notcoloredexit = true
		end
	end
end

function VRUtilOpenMenuCustom()
    if IsValid(SettingsMenu) then 
        SettingsMenu:Remove()
    end

	local convars = vrmod.GetConvars()
	local downGradient = Material("gui/gradient_down")
    
    SettingsMenu = vgui.Create("DFrame")
    SettingsMenu:SetSize(rx * 0.95, ry * 0.79)
    SettingsMenu:SetPos(rx * 0.025, ry * 0.1)
    SettingsMenu:SetDraggable(false)
    SettingsMenu:ShowCloseButton(false)
    SettingsMenu:SetTitle("")
    SettingsMenu:MakePopup()
    
    local fw, fh = SettingsMenu:GetSize()
    SettingsMenu.headerHeight = fh * 0.05

	local closesettings = false
	local text_closebutton = "[" .. Characters.Language[Characters.MainLanguage].SettingsVRSave .. "]"
	surface.SetFont( "CharactersTextMes" )
	local width_closebutton, height_width_closebutton = surface.GetTextSize(text_closebutton)

	local closeSettingsButton = vgui.Create("DButton", SettingsMenu)
    closeSettingsButton:SetPos(fw * 0.985 - width_closebutton, 0)
    closeSettingsButton:SetSize(width_closebutton + 10, SettingsMenu.headerHeight)
    closeSettingsButton:SetText("")
    closeSettingsButton.Lerp = 0
	
    closeSettingsButton.Paint = function(s, w, h)
		if closesettings then
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 0, 0), 1, 1)
		else
			draw.SimpleText(text_closebutton, "CharactersTextMes", w / 2, h / 2, Color(255, 255, 255), 1, 1)
		end
    end
	
	closeSettingsButton.OnCursorEntered = function()	
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 40)
		end
		
		closesettings = true
	end
	
	closeSettingsButton.OnCursorExited = function()
		closesettings = false
	end
	
	closeSettingsButton.DoClick = function()
        SettingsMenu:Close() 
		
		if volumeEnable then
			LocalPlayer():EmitSound("buttons/button14.wav", 25, 50)
		end
		
		timer.Simple(0.5, function()
			MakeNotification()
		end)
    end

    local currentTab = 1
    local tabNames = Characters.Language[Characters.MainLanguage].SettingsVRSessionList

    if ConVarExists("arcticvr_virtualstock") then
		if not table.HasValue(tabNames, "Інструменти") then
        	table.insert(tabNames, "Інструменти")
		end
    end
    
    local error = vrmod.GetStartupError()
    local hasError = error and error ~= "ВР сесію вже запущено" and error ~= "Already running"
    
    SettingsMenu.Paint = function(s, w, h)
        draw.RoundedBox(15, 0, 1, w, h + 1, Color(25, 25, 25, 253))
        
        surface.SetDrawColor(0, 0, 0)
        surface.SetMaterial(downGradient)
        surface.DrawTexturedRect(0, s.headerHeight * 0.9, w, s.headerHeight * 0.25)
        
        draw.RoundedBox(5, 0, 0, w, s.headerHeight, Color(30, 22, 22))
        draw.RoundedBox(0, 0, s.headerHeight * 0.5, w, s.headerHeight * 0.5, Color(30, 22, 22))
        
        draw.RoundedBox(5, fw * 0.18, fh * 0.08, fw * 0.004, fh * 0.88, Color(255, 255, 255, 55))
        draw.RoundedBox(5, fw * 0.947, fh * 0.08, fw * 0.004, fh * 0.88, Color(255, 255, 255, 55))
        
        draw.SimpleText(Characters.Language[Characters.MainLanguage].SettingsVRSessionHead, "CharactersTextMes", s.headerHeight * 0.6, s.headerHeight * 0.05, color_white)
    end
    
    -- if hasError then
    --     local errorLabel = vgui.Create("DLabel", SettingsMenu)
    --     errorLabel:SetText(error)
    --     errorLabel:SetWrap(true)
    --     errorLabel:SetFont("CharactersTextMes")
    --     errorLabel:SetColor(color_white)
    --     errorLabel:SetSize(fw * 0.6, fh * 0.3)
    --     errorLabel:SetPos(fw * 0.45, fh * 0.35)
    --     errorLabel:SetContentAlignment(5)
    --     return SettingsMenu
    -- end
    
    local tabButtons = {}
    for i, tabName in ipairs(tabNames) do
        local tabBtn = vgui.Create("DButton", SettingsMenu)
        tabBtn:SetSize(fw * 0.16, fh * 0.08)
        tabBtn:SetPos(fw * 0.01, fh * 0.08 + (i - 1) * fh * 0.09)
        tabBtn:SetText("")
        
        tabBtn.Paint = function(self, w, h)
            local bgColor = currentTab == i and Color(60, 60, 60, 200) or Color(40, 40, 40, 150)
            draw.RoundedBox(5, 0, 0, w, h, bgColor)
            
            local textColor = currentTab == i and Color(255, 200, 100) or color_white
            draw.SimpleText(tabName, "CharactersLevelText", w / 2, h / 2, textColor, 1, 1)
        end
        
        tabBtn.DoClick = function()
            currentTab = i
            if volumeEnable then
                LocalPlayer():EmitSound("buttons/button14.wav", 25, 50)
            end
        end
        
        tabButtons[i] = tabBtn
    end
    
    local scrollPanel = vgui.Create("DScrollPanel", SettingsMenu)
    scrollPanel:SetSize(fw * 0.75, fh * 0.88)
    scrollPanel:SetPos(fw * 0.19, fh * 0.08)
    
    scrollPanel.Paint = function(self, w, h)
        draw.RoundedBox(5, 0, 0, w, h, Color(15, 15, 15, 100))
    end
    
    local sbar = scrollPanel:GetVBar()
    sbar:SetWide(8)
    sbar.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 150))
    end
    sbar.btnGrip.Paint = function(self, w, h)
        draw.RoundedBox(4, 0, 0, w, h, Color(100, 100, 100, 200))
    end
    
    local function CreateSectionHeader(parent, text, yPos)
        local header = vgui.Create("DPanel", parent)
        header:SetSize(fw * 0.7, fh * 0.07)
        header:SetPos(fw * 0.02, yPos)
        
        header.Paint = function(self, w, h)
            draw.RoundedBox(3, 0, 0, w, h, Color(50, 40, 40, 200))
            draw.SimpleText(text, "CharactersLevelText", 10, h / 2, Color(255, 200, 100), 0, 1)
        end
        
        return header
    end
    
    local function CreateCheckbox(parent, label, convar, xPos, yPos)
        local checkbox = vgui.Create("DCheckBoxLabel", parent)
        checkbox:SetPos(xPos, yPos)
        checkbox:SetText(label)
        -- checkbox:SetFont("CharactersTextMes")
        checkbox:SetConVar(convar)
        checkbox:SizeToContents()
        return checkbox
    end
    
    local function CreateSlider(parent, label, convar, min, max, decimals, xPos, yPos)
        local slider = vgui.Create("DNumSlider", parent)
        slider:SetPos(xPos, yPos)
        slider:SetSize(fw * 0.65, fh * 0.04)
        slider:SetText(label)
        slider:SetMin(min)
        slider:SetMax(max)
        slider:SetDecimals(decimals)
        slider:SetConVar(convar)
        -- slider:SetFont("CharactersTextMes")
        return slider
    end
    
	local function CreateThemedButton(parent, text, x, y, w, h, onClick)
		local btn = vgui.Create("DButton", parent)
		btn:SetPos(x, y)
		btn:SetSize(w, h)
		btn:SetText("")
		btn.Hover = 0

		btn.Paint = function(self, pw, ph)
			self.Hover = Lerp(FrameTime() * 10, self.Hover, self:IsHovered() and 1 or 0)

			local bg = Color(
				40 + 10 * self.Hover,
				35 + 10 * self.Hover,
				35 + 10 * self.Hover,
				220
			)

			local outline = Color(255, 200, 100, 180)

			draw.RoundedBox(6, 0, 0, pw, ph, bg)
			draw.RoundedBox(6, 0, ph - 2, pw, 2, outline)

			if self:IsDown() then
				surface.SetDrawColor(0, 0, 0, 120)
				surface.DrawRect(0, 0, pw, ph)
			end

			draw.SimpleText(text, "CharactersLevelText", pw / 2, ph / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end

		btn.DoClick = function()
			if volumeEnable then
				surface.PlaySound("buttons/button14.wav")
			end
			if onClick then onClick() end
		end

		return btn
	end

	local contentPanel = vgui.Create("DPanel", scrollPanel)
	contentPanel:SetWide(scrollPanel:GetWide())
	contentPanel.Paint = nil
    
	local lastTab = -1 -- force first build
	SettingsMenu.Think = function()
		if currentTab ~= lastTab then
			lastTab = currentTab
            contentPanel:Clear()
            
            local yOffset = fh * 0.02
            
            if currentTab == 1 then
                -- Controls Tab
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MOVEMENT_TURNING, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SMOOTH_TURNING, "vrmod_smoothturn", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SMOOTH_TURN_RATE, "vrmod_smoothturnrate", 1, 1000, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_TELEPORTATION, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_TELEPORT_SERVER, "vrmod_allow_teleport", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_TELEPORT_CLIENT, "vrmod_allow_teleport_client", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_TELEPORT_LEFT_HAND, "vrmod_teleport_use_left", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_TELEPORT_MAX_DIST, "vrmod_teleport_maxdist", 0, 1000, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CONTROLLER, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ALT_HEAD_ANGLE, "vrmod_althead", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04

				contentPanel:SetTall(yOffset + fh * 0.02)
                
            elseif currentTab == 2 then
                -- Rendering Tab
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DISPLAY_OPTIONS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                local desktopLabel = vgui.Create("DLabel", contentPanel)
                desktopLabel:SetPos(fw * 0.02, yOffset)
                desktopLabel:SetText(Characters.Language[Characters.MainLanguage].SETTINGS_VR_DESKTOP_VIEW)
                desktopLabel:SetFont("CharactersTextMes")
                desktopLabel:SizeToContents()
                
                local desktopCombo = vgui.Create("DComboBox", contentPanel)
                desktopCombo:SetPos(fw * 0.18, yOffset)
                desktopCombo:SetSize(fw * 0.2, fh * 0.04)
                desktopCombo:AddChoice(Characters.Language[Characters.MainLanguage].SETTINGS_VR_DESKTOP_NONE)
                desktopCombo:AddChoice(Characters.Language[Characters.MainLanguage].SETTINGS_VR_DESKTOP_LEFT_EYE)
                desktopCombo:AddChoice(Characters.Language[Characters.MainLanguage].SETTINGS_VR_DESKTOP_RIGHT_EYE)
                desktopCombo.OnSelect = function(self, index)
                    convars.vrmod_desktopview:SetInt(index)
                end
                desktopCombo.Think = function(self)
                    local v = convars.vrmod_desktopview:GetInt()
                    if self.ConvarVal ~= v then
                        self.ConvarVal = v
                        self:ChooseOptionID(v)
                    end
                end
                yOffset = yOffset + fh * 0.06
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ENGINE_POSTPROCESS, "vrmod_postprocess", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_AUTO_OFFSET, "vrmod_renderoffset", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_3D_SKYBOX, "vrmod_skybox", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_VIEW_SCALE, "vrmod_viewscale", 0.1, 2.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_FOV_SCALE_X, "vrmod_fovscale_x", 0.1, 2.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_FOV_SCALE_Y, "vrmod_fovscale_y", 0.1, 2.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ZNEAR, "vrmod_znear", -3.0, 3.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_EYE_DISTANCE, "vrmod_eyescale", 0.0, 1.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SCALE_FACTOR, "vrmod_scalefactor", 0.1, 2.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_VERTICAL_OFFSET, "vrmod_verticaloffset", -1.0, 1.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HORIZONTAL_OFFSET, "vrmod_horizontaloffset", -1.0, 1.0, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_RESET_DEFAULTS, fw * 0.02, yOffset, fw * 0.25, fh * 0.07,
					function()
						RunConsoleCommand("vrmod_postprocess", "0")
						RunConsoleCommand("vrmod_skybox", "0")
						RunConsoleCommand("vrmod_renderoffset", "1")
						RunConsoleCommand("vrmod_viewscale", "1.0")
						RunConsoleCommand("vrmod_fovscale_x", "1.0")
						RunConsoleCommand("vrmod_fovscale_y", "1.0")
						RunConsoleCommand("vrmod_znear", "1.0")
						RunConsoleCommand("vrmod_eyescale", "0.5")
						RunConsoleCommand("vrmod_scalefactor", "1.0")
						RunConsoleCommand("vrmod_verticaloffset", "0")
						RunConsoleCommand("vrmod_horizontaloffset", "0")
					end
				)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset + fh * 0.02)
                
            elseif currentTab == 3 then
                -- Gameplay Tab
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PICKUP, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DISABLE_PICKUP, "vrmod_pickup_disable_client", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_WALL_COLLISIONS, "vrmod_collisions", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MANUAL_PICKUP, "vrmod_manualpickups", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PICKUP_HALOS, "vrmod_pickup_halos", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_WEIGHT_LIMIT, "vrmod_pickup_limit", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PICKUP_NPCS, "vrmod_pickup_npcs", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PICKUP_WEIGHT, "vrmod_pickup_weight", 1, 10000, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PICKUP_RANGE, "vrmod_pickup_range", 0.0, 10.0, 1, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_WEAPON, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DROP_WEAPON, "vrmod_weapondrop_enable", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_REPLACE_WEAPONS, "vrmod_weapon_swap", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_INTERACTIVE_BUTTONS, "vrmod_interactive_buttons", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_FLASHLIGHT_LEFT, "vrmod_flashlight_attachment", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ADJUST_WEAPONS, fw * 0.02, yOffset, fw * 0.25, fh * 0.07,
					function()
						SettingsMenu:Close()
						RunConsoleCommand("vrmod_weaponconfig")
					end
				)

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_RESET_DEFAULTS, fw * 0.29, yOffset, fw * 0.25, fh * 0.07,
					function()
						RunConsoleCommand("vrmod_pickup_disable_client", "0")
						RunConsoleCommand("vrmod_weapondrop_enable", "1")
						RunConsoleCommand("vrmod_manualpickups", "1")
						RunConsoleCommand("vrmod_interactive_buttons", "1")
						RunConsoleCommand("vrmod_weapon_swap", "1")
						RunConsoleCommand("vrmod_pickup_weight", "150")
						RunConsoleCommand("vrmod_pickup_range", "3.5")
						RunConsoleCommand("vrmod_pickup_limit", "1")
						RunConsoleCommand("vrmod_pickup_npcs", "1")
						RunConsoleCommand("vrmod_pickup_halos", "1")
						RunConsoleCommand("vrmod_collisions", "1")
					end
				)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset + fh * 0.02)

            elseif currentTab == 4 then
                -- HUD/UI Tab
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ENABLE_HUD, "vrmod_hud", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD_MENU_KEY, "vrmod_hud_visible_quickmenukey", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_UI_OUTLINE, "vrmod_ui_outline", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD_CURVE, "vrmod_hudcurve", -100, 100, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD_DISTANCE, "vrmod_huddistance", 1, 100, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD_SCALE, "vrmod_hudscale", 0.01, 0.1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HUD_TRANSPARENCY, "vrmod_hudtestalpha", 0, 255, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_BEAM_LASER_COLORS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                local colorLabel = vgui.Create("DLabel", contentPanel)
                colorLabel:SetPos(fw * 0.02, yOffset)
                colorLabel:SetText(Characters.Language[Characters.MainLanguage].SETTINGS_VR_COLOR_MODE)
                colorLabel:SetFont("CharactersTextMes")
                colorLabel:SizeToContents()
                
                local modeDropdown = vgui.Create("DComboBox", contentPanel)
                modeDropdown:SetPos(fw * 0.15, yOffset)
                modeDropdown:SetSize(fw * 0.2, fh * 0.04)
                modeDropdown:SetValue(Characters.Language[Characters.MainLanguage].SETTINGS_VR_BEAM_COLOR)
                modeDropdown:AddChoice(Characters.Language[Characters.MainLanguage].SETTINGS_VR_BEAM_COLOR)
                modeDropdown:AddChoice(Characters.Language[Characters.MainLanguage].SETTINGS_VR_LASER_COLOR)
                yOffset = yOffset + fh * 0.06
                
                local mixer = vgui.Create("DColorMixer", contentPanel)
                mixer:SetPos(fw * 0.02, yOffset)
                mixer:SetSize(fw * 0.5, fh * 0.3)
                mixer:SetPalette(true)
                mixer:SetAlphaBar(true)
                mixer:SetWangs(true)
                
                local function updateMixerColor()
                    local selection = modeDropdown:GetValue()
                    local convar = selection == Characters.Language[Characters.MainLanguage].SETTINGS_VR_LASER_COLOR and convars.vrmod_laser_color or convars.vrmod_beam_color
                    local str = convar:GetString()
                    local r, g, b, a = string.match(str, "(%d+),(%d+),(%d+),(%d+)")
                    if r and g and b and a then 
                        mixer:SetColor(Color(tonumber(r), tonumber(g), tonumber(b), tonumber(a))) 
                    end
                end
                
                updateMixerColor()
                
                modeDropdown.OnSelect = function(_, _, value) 
                    updateMixerColor() 
                end
                
                mixer.ValueChanged = function(_, col)
                    local selection = modeDropdown:GetValue()
                    if selection == Characters.Language[Characters.MainLanguage].SETTINGS_VR_LASER_COLOR then
                        RunConsoleCommand("vrmod_laser_color", string.format("%d,%d,%d,%d", col.r, col.g, col.b, col.a))
                    else
                        RunConsoleCommand("vrmod_beam_color", string.format("%d,%d,%d,%d", col.r, col.g, col.b, col.a))
                    end
                end
                
                yOffset = yOffset + fh * 0.32

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_RESET_DEFAULTS, fw * 0.02, yOffset, fw * 0.25, fh * 0.07,
					function()
						RunConsoleCommand("vrmod_hud", "1")
						RunConsoleCommand("vrmod_hudcurve", "60")
						RunConsoleCommand("vrmod_huddistance", "60")
						RunConsoleCommand("vrmod_hudscale", "0.05")
						RunConsoleCommand("vrmod_hudtestalpha", "0")
						RunConsoleCommand("vrmod_beam_color", "255,0,0,255")
						RunConsoleCommand("vrmod_laser_color", "255,0,0,255")
					end
				)

				yOffset = yOffset + fh * 0.08
                
				contentPanel:SetTall(yOffset + fh * 0.02)

            elseif currentTab == 5 then
                -- Melee Tab
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MELEE_COMBAT, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ENABLE_MELEE_CLIENT, "cl_vrmod_melee", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ENABLE_MELEE_SERVER, "sv_vrmod_melee", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MELEE_VEL_THRESHOLD, "vrmod_melee_velthreshold", 0.1, 10, 1, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MELEE_DAMAGE, "vrmod_melee_damage", 0, 10, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MELEE_DELAY, "vrmod_melee_delay", 0.01, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MELEE_SPEED_SCALE, "vrmod_melee_speedscale", 0.001, 0.05, 3, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_COLLISION_MODEL, yOffset)
                yOffset = yOffset + fh * 0.09
                
                local modelLabel = vgui.Create("DLabel", contentPanel)
                modelLabel:SetPos(fw * 0.02, yOffset)
                modelLabel:SetText(Characters.Language[Characters.MainLanguage].SETTINGS_VR_MODEL_PATH)
                modelLabel:SetFont("CharactersTextMes")
                modelLabel:SizeToContents()
                yOffset = yOffset + fh * 0.04
                
                local modelEntry = vgui.Create("DTextEntry", contentPanel)
                modelEntry:SetPos(fw * 0.02, yOffset)
                modelEntry:SetSize(fw * 0.5, fh * 0.04)
                modelEntry:SetConVar("vrmod_melee_fist_collisionmodel")
                
                local setModelBtn = vgui.Create("DButton", contentPanel)
                setModelBtn:SetPos(fw * 0.53, yOffset)
                setModelBtn:SetSize(fw * 0.15, fh * 0.04)
                setModelBtn:SetText(Characters.Language[Characters.MainLanguage].SETTINGS_VR_SET_MODEL)
                setModelBtn.DoClick = function()
                    local model = modelEntry:GetValue()
                    local fullPath = model:lower()
                    if not fullPath:StartWith("models/") then fullPath = "models/" .. fullPath end
                    if not fullPath:EndsWith(".mdl") then fullPath = fullPath .. ".mdl" end
                    
                    if file.Exists(fullPath, "GAME") then
                        RunConsoleCommand("vrmod_melee_fist_collisionmodel", fullPath)
                        modelEntry:SetText(fullPath)
                        notification.AddLegacy(Characters.Language[Characters.MainLanguage].SETTINGS_VR_MODEL_SUCCESS, NOTIFY_GENERIC, 2)
                        surface.PlaySound("buttons/button14.wav")
                    else
                        local defaultModel = "models/props_junk/PopCan01a.mdl"
                        RunConsoleCommand("vrmod_melee_fist_collisionmodel", defaultModel)
                        modelEntry:SetText(defaultModel)
                        notification.AddLegacy(Characters.Language[Characters.MainLanguage].SETTINGS_VR_MODEL_ERROR, NOTIFY_ERROR, 3)
                        surface.PlaySound("buttons/button10.wav")
                    end
                end
                
                yOffset = yOffset + fh * 0.06

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_RESET_DEFAULTS, fw * 0.02, yOffset, fw * 0.25, fh * 0.07,
					function()
						RunConsoleCommand("cl_vrmod_melee", "1")
						RunConsoleCommand("sv_vrmod_melee", "1")
						RunConsoleCommand("vrmod_melee_velthreshold", "1.5")
						RunConsoleCommand("vrmod_melee_damage", "3")
						RunConsoleCommand("vrmod_melee_delay", "0.45")
						RunConsoleCommand("vrmod_melee_speedscale", "0.030")
						RunConsoleCommand("vrmod_melee_fist_collisionmodel", "models/props_junk/PopCan01a.mdl")
					end
				)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset + fh * 0.02)

            elseif currentTab == 6 then
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PITCH_CONTROLS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PITCH_SENSITIVITY, "vrmod_sens_pitch", 0, 5, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PITCH_SMOOTH, "vrmod_sens_pitch_smooth", 0, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_YAW_CONTROLS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_YAW_SENSITIVITY, "vrmod_sens_yaw", 0, 5, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_YAW_SMOOTH, "vrmod_sens_yaw_smooth", 0, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ROLL_CONTROLS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ROLL_SENSITIVITY, "vrmod_sens_roll", 0, 5, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ROLL_SMOOTH, "vrmod_sens_roll_smooth", 0, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CAR_STEERING, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CAR_STEER_SENSITIVITY, "vrmod_sens_steer_car", 0, 5, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CAR_STEER_SMOOTH, "vrmod_sens_steer_car_smooth", 0, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CAR_ROT_RANGE, "vrmod_rot_range_car", 0, 1080, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MOTORCYCLE_STEERING, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MOTORCYCLE_STEER_SENSITIVITY, "vrmod_sens_steer_motorcycle", 0, 5, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MOTORCYCLE_STEER_SMOOTH, "vrmod_sens_steer_motorcycle_smooth", 0, 1, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MOTORCYCLE_ROT_RANGE, "vrmod_rot_range_motorcycle", 0, 1080, 0, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_RESET_DEFAULTS, fw * 0.02, yOffset, fw * 0.25, fh * 0.07,
					function()
                    RunConsoleCommand("vrmod_sens_pitch", "1.5")
                    RunConsoleCommand("vrmod_sens_pitch_smooth", "0.1")
                    RunConsoleCommand("vrmod_sens_yaw", "1.25")
                    RunConsoleCommand("vrmod_sens_yaw_smooth", "0.1")
                    RunConsoleCommand("vrmod_sens_roll", "0.15")
                    RunConsoleCommand("vrmod_sens_roll_smooth", "0.1")
                    RunConsoleCommand("vrmod_sens_steer_car", "0.75")
                    RunConsoleCommand("vrmod_sens_steer_car_smooth", "0.154")
                    RunConsoleCommand("vrmod_rot_range_car", "900")
                    RunConsoleCommand("vrmod_sens_steer_motorcycle", "0.30")
                    RunConsoleCommand("vrmod_sens_steer_motorcycle_smooth", "0.15")
                    RunConsoleCommand("vrmod_rot_range_motorcycle", "360")
					end
				)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset)

            elseif currentTab == 7 then
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_LOGGING_LEVELS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                local function CreateLogLevelDropdown(label, convar, xPos, yPos)
                    local lbl = vgui.Create("DLabel", contentPanel)
                    lbl:SetPos(xPos, yPos)
                    lbl:SetText(label)
                    lbl:SetTextColor(color_white)
                    lbl:SetFont("CharactersTextMes")
                    lbl:SizeToContents()
                    
                    local combo = vgui.Create("DComboBox", contentPanel)
                    combo:SetPos(xPos + fw * 0.2, yPos)
                    combo:SetSize(fw * 0.15, fh * 0.04)
                    
                    local levelMap = {OFF = 0, ERROR = 1, WARN = 2, INFO = 3, DEBUG = 4}
                    for name, val in pairs(levelMap) do
                        combo:AddChoice(name, val, val == convar:GetInt())
                    end
                    
                    combo.OnSelect = function(self, index, value, data)
                        RunConsoleCommand(convar:GetName(), data)
                    end
                    
                    return yPos + fh * 0.05
                end
                
                yOffset = CreateLogLevelDropdown(Characters.Language[Characters.MainLanguage].SETTINGS_VR_CONSOLE_LOG_LEVEL, GetConVar("vrmod_log_console"), fw * 0.02, yOffset)
                yOffset = CreateLogLevelDropdown(Characters.Language[Characters.MainLanguage].SETTINGS_VR_FILE_LOG_LEVEL, GetConVar("vrmod_log_file"), fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.02
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DEBUG_OPTIONS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                local function ProperSubName(s)
                    if s == "api" then return "API" end
                    if s == "ui" then return "UI" end
                    return s:sub(1, 1):upper() .. s:sub(2)
                end
                
                if vrmod.debug_cvars then
                    local order = vrmod.subsystemOrder or {"api", "utils", "core", "network", "input", "player", "physics", "pickup", "combat", "ui"}
                    
                    for _, subsystem in ipairs(order) do
                        local cvarName = "vrmod_debug_" .. subsystem
                        local cv = GetConVar(cvarName)
                        if cv then
                            CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DEBUG .. " " .. ProperSubName(subsystem), cvarName, fw * 0.02, yOffset)
                            yOffset = yOffset + fh * 0.04
                        end
                    end
                end
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_VISIBLE_WALL_COLLISION, "vrmod_debug_collisions", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04

                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_REDIRECT_CONSOLE, "vrmod_console_redirect", fw * 0.02, yOffset)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset)

            elseif currentTab == 8 then
				local function GetHMDPos()
					if g_VR and g_VR.tracking and g_VR.tracking.hmd and g_VR.tracking.hmd.pos then
						return g_VR.tracking.hmd.pos
					end

					if g_VR and g_VR.eyePos then
						return g_VR.eyePos
					end

					return LocalPlayer():EyePos()
				end

				local function AutoScale()
					if not g_VR or not g_VR.origin then return end

					local hmdPos = GetHMDPos()
					if not hmdPos then return end

					g_VR.scale = 66.8 / ((hmdPos.z - g_VR.origin.z) / g_VR.scale)
					
					if g_VR.scale < 40 then
						g_VR.scale = 40
					elseif g_VR.scale > 120 then
						g_VR.scale = 120
					end

					RunConsoleCommand("vrmod_scale", g_VR.scale)
				end

				CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HEIGHT_CALIBRATION, yOffset)
				yOffset = yOffset + fh * 0.09

				CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HEIGHT_SCALE, "vrmod_scale", 40, 120, 1, fw * 0.02, yOffset)
				yOffset = yOffset + fh * 0.06

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SCALE_PLUS, fw * 0.02, yOffset, fw * 0.15, fh * 0.06,
					function()
						local scale = GetConVar("vrmod_scale"):GetFloat()

						if scale < 120 then
							RunConsoleCommand("vrmod_scale", scale + 1)
						end
					end
				)

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SCALE_MINUS, fw * 0.19, yOffset, fw * 0.15, fh * 0.06,
					function()
						local scale = GetConVar("vrmod_scale"):GetFloat()

						if scale > 40 then
							RunConsoleCommand("vrmod_scale", scale - 1)
						end
					end
				)

				CreateThemedButton(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_AUTO_SCALE, fw * 0.36, yOffset, fw * 0.25, fh * 0.06, AutoScale)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset)

            elseif currentTab == 9 and ConVarExists("arcticvr_virtualstock") then
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_CONTROLS, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_GRIP_RELOAD_KEY, "arcticvr_grip_withreloadkey", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MAG_BUMP_PRELOAD, "arcticvr_mag_bumpreload", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ALT_FRONTGRIP, "arcticvr_grip_alternative_mode", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DISABLE_RELOAD_KEY, "arcticvr_disable_reloadkey", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DISABLE_GRAB_RELOAD, "arcticvr_disable_grabreload", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SLIDE_MAGNIFICATION, "arcticvr_slide_magnification", 1, 10, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_GRIP_MAGNIFICATION, "arcticvr_grip_magnification", 1, 10, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_VIRTUAL_STOCK, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ENABLE_VIRTUAL_STOCK, "arcticvr_virtualstock", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_GRENADE_PIN, "arcticvr_grenade_pin_enable", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SHOOT_SYSTEM_FIX, "arcticvr_shootsys", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MISC_CLIENT_FIX, "arcticvr_test_cl_misc_fix", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_FRONTGRIP_POWER, "arcticvr_2h_sens", 0, 2, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MAG_POUCHES, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_DEFAULT_POUCH_DIST, "arcticvr_defpouchdist", 0, 200, 2, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HYBRID_POUCH, "arcticvr_hybridpouch", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HYBRID_POUCH_DIST, "arcticvr_hybridpouchdist", 0, 200, 1, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HEAD_POUCH, "arcticvr_headpouch", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_HEAD_POUCH_DIST, "arcticvr_headpouchdist", 0, 200, 1, fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.05
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_INFINITE_POUCH, "arcticvr_infpouch", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSectionHeader(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_SERVER, yOffset)
                yOffset = yOffset + fh * 0.09
                
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ALLOW_RELOAD_KEY_ALL, "arcticvr_allgun_allow_reloadkey", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_ALLOW_RELOAD_KEY_CLIENT, "arcticvr_allgun_allow_reloadkey_client", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_BUMP_RELOAD_ALL, "arcticvr_bumpreload_allgun", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_BUMP_RELOAD_CLIENT, "arcticvr_bumpreload_allgun_client", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_NORMALIZE_AMMO, "arcticvr_defaultammo_normalize", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.04
                CreateCheckbox(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_PHYSICAL_BULLETS, "arcticvr_physical_bullets", fw * 0.02, yOffset)
                yOffset = yOffset + fh * 0.06
                
                CreateSlider(contentPanel, Characters.Language[Characters.MainLanguage].SETTINGS_VR_MAG_PICKUP_DELAY, "arcticvr_net_magtimertime", 0, 1, 2, fw * 0.02, yOffset)

				yOffset = yOffset + fh * 0.08

				contentPanel:SetTall(yOffset)
            end
        end
    end
end

net.Receive("GetCharacterVisual", function ()
	local cname = net.ReadString()
	local cteam = net.ReadFloat()
	local cmodel = net.ReadString()
	local bgs = net.ReadString()
	local face_tbl = net.ReadTable()
	local i = net.ReadFloat()
	BodyGroupMenuCall(cname, cteam, cmodel, bgs, face_tbl, i)
end)

net.Receive("GetCharacterLevels", function(_, ply)
	donepoints = net.ReadTable()
	local cname = net.ReadString()
	local cmodel = net.ReadString()
	level = net.ReadInt(8)
	timeplayer = net.ReadInt(20)
	
	allpoints = level * 2
	usedpoints = 0
	
	for k, v in pairs(donepoints) do
		usedpoints = usedpoints + v
	end
	
	leftpoints = allpoints - usedpoints
	
	LevelDoesMenu(cname, cmodel)
end)


net.Receive("OpenCharactersMenu", function(_, ply)
	Characters.List = net.ReadTable()
	Characters.Level = net.ReadTable()
	FirstAuth = net.ReadBool()
  
	OpenCharactersMenu(Characters.List)
end)

concommand.Add("welcome",function( ply, cmd, args )
	OpenWelcomeMenu()
end)

concommand.Add("reset_welcome",function( ply, cmd, args )
	if IsValid(InfoMenu) then
		InfoMenu:Close()
	end
	
	if IsValid(ResetCharMenu) then
		ResetCharMenu:Close()
	end

	if IsValid(BodyGroupMenu) then
		BodyGroupMenu:Close()
	end
	
	if IsValid(LevelMenu) then
		LevelMenu:Close()
	end

	if IsValid(SettingsMenu) then
		SettingsMenu:Close()
	end

	if IsValid(CharactersMenu) then
		CharactersMenu:Close()
	end

	OpenWelcomeMenu()
end)

hook.Add("DarkRPFinishedLoading", "GN_CharsWanted", function()
	DarkRP.registerDarkRPVar("wantedBy", net.WriteString, net.ReadString)
end)

hook.Add("OnPlayerWarranted", "GN_CharsWantedNotify", function(warrantedBy, warrantedPlayer, reason)
	if LocalPlayer() == warrantedPlayer then
		chat.AddText(Color(255, 0, 0), Characters.Language[Characters.MainLanguage].WARRANTED_BY .. warrantedBy:Nick() .. Characters.Language[Characters.MainLanguage].WARRANT_REASON .. reason)
	end
end)

hook.Add("OnPlayerUnWarranted", "GN_CharsUnWantedNotify", function(unwarrantedBy, unwarrantedPlayer)
	if LocalPlayer() == unwarrantedPlayer then
		chat.AddText(Color(0, 255, 0), Characters.Language[Characters.MainLanguage].UNWARRANTED_BY .. unwarrantedBy:Nick())
	end
end)

net.Receive("CloseCharacterMenu", function()
	if IsValid(CharactersMenu) then
		CharactersMenu:Remove()
	end
	if IsValid(SettingsMenu) then
		SettingsMenu:Remove()
	end
end)

net.Receive("OpenWelcomeMenu", function()
	OpenWelcomeMenu()
end)

net.Receive("OpenResetCharMenu", function()
	OpenResetCharMenu()
end)
