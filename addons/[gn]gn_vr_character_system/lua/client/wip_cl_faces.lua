concommand.Add("GetSubSelf", function (ply)
    PrintTable(ply:GetMaterials())
end)

local color_border = Color(255,255,255,255)
local color_main = Color(25,25,25,255)

local window
local function DrawFacechanginMenu(ply)
    if window ~= nil then window:Remove() end
    window = vgui.Create('DFrame')
    window:SetSize( 700, 700 )
    window:SetTitle('Налаштування параметрів')
    window:SetMinWidth( window:GetWide() )
    window:SetMinHeight( window:GetTall() )
    window:Center()
    window:MakePopup()
    window.Paint  = function(self, w, h) 
--[[  draw.RoundedBox(6, 0, 0, w, h, color_border)
	  draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
        drawSLRect(0,0,w,h)
    end

    local bodygroups = ply:GetBodyGroups()
 
    local pm = vgui.Create("DModelPanel", window)
    pm:SetSize(290, window:GetTall()-70)
    pm:SetPos(10,60)
    pm:SetModel(ply:GetModel())
    pm:SetFOV(30)
    pm:SetAnimated(true)
    pm.Angles = Angle(0,45,0)
    
    for i=1 , table.Count(ply:GetMaterials()), 1 do
        pm.Entity:SetSubMaterial(i, ply:GetSubMaterial(i)) 
    end
    function pm:DragMousePress()
        self.PressX, self.PressY = gui.MousePos()
        self.Pressed = true
    end

    function pm:DragMouseRelease() self.Pressed = false end

    function pm:LayoutEntity( ent )
        if ( self.bAnimated ) then self:RunAnimation() end

        if ( self.Pressed ) then
            local mx = gui.MousePos()
            self.Angles = self.Angles - Angle( 0, ( ( self.PressX or mx ) - mx ) / 2, 0 )

            self.PressX, self.PressY = gui.MousePos()
        end

        ent:SetAngles( self.Angles )
    end

    local buttonClr = Color(80, 80, 80, 215)
    local textClr = Color(255, 255, 255)
    local Title0 = vgui.Create('DLabel', window)
    Title0:SetPos(10, 30)
    Title0:SetSize(280,30 )
    Title0:SetFont("CloseCaption_Bold")
    Title0:SetTextColor(textClr)
    Title0:SetText('Зовнішній вигляд')
    Title0:SetContentAlignment(5)
    Title0.Paint  = function(self, w, h) 
--[[  draw.RoundedBox(6, 0, 0, w, h, color_border)
	  draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                    drawSLRect(0,0,w,h)
    end

    local Title1 = vgui.Create('DLabel', window)
    Title1:SetPos(300, 30)
    Title1:SetSize(390,30 )
    Title1:SetFont("CloseCaption_Bold")
    Title1:SetTextColor(textClr)
    Title1:SetText('    Налаштування зовнішності')
    Title1.Paint  = function(self, w, h) 
                    drawSLRect(0,0,w,h)
    end
    
    local faceCh = {["face_male"] = -1,["face_female"] = -1,["color_hair"] = -1,["color_beard"] = -1}
    local ply = ply
    local info = ListOfJobs[RPExtraTeams[ply:Team()].facegroup]
    local h_tbl = {}
    local f_tbl = {}
    local num_h
    local num_f = info['subf']

    if info['male'] then
        f_tbl = ListOfFaces.M
    else
        f_tbl = ListOfFaces.F
    end
   
    local facelist = vgui.Create( "DPanelList", window )
	facelist:SetSize( 196, 230 )
	facelist:SetSpacing( 0 )
	facelist:SetPos(  300, 65 )
	facelist:EnableVerticalScrollbar( true )
    
    for v, k in pairs(f_tbl) do
        if type(v)=='number' then
            local face = vgui.Create( "DButton", facelist )
            face:SetSize( facelist:GetWide(), 30 )
            face:SetText("Лице №"..v)
            face.Paint = function(self, w, h)
--[[            draw.RoundedBox(6, 0, 0, w, h, color_border)
			    draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                            drawSLRect(0,0,w,h)
            end
            face.DoClick = function()
            if info['male'] then
                faceCh["face_male"]=v
            else
                faceCh["face_female"]=v
            end
                pm.Entity:SetSubMaterial(num_f,ListOfFaces.Way..k)
            end
            facelist:AddItem(face)
        end
    end

    //PrintTable(ply:GetMaterials())
    local hairsList = vgui.Create( "DPanelList", window )
	hairsList:SetSize( 196, 230 )
	hairsList:SetSpacing( 0 )
	hairsList:SetPos(  501, 65 )
	hairsList:EnableVerticalScrollbar( true )
    if info['hair'] or info['beard'] then
    local check = {}
    local n = "color_hair"
    if info['hair'] then
        check = info['subh']
        f_tbl = ListOfHairs
    else
        n = "color_beard"
        check = info['subb']
        f_tbl = ListOfBeards
    end
        for v, k in pairs(f_tbl) do
            if type(v)=='number' then
                local hairs = vgui.Create( "DButton", hairsList )
                hairs:SetSize( hairsList:GetWide(), 30 )
                hairs:SetText("Колір волосся №"..v)
                hairs.Paint = function(self, w, h)
--[[                draw.RoundedBox(6, 0, 0, w, h, color_border)
			        draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                                drawSLRect(0,0,w,h)
                end
                hairs.DoClick = function()
                    faceCh[n]=v
                    for i, j in pairs(check) do 
				        pm.Entity:SetSubMaterial(j,ListOfFaces.Way..k[i])
			        end
                end
                hairsList:AddItem(hairs)
            end 
        end
    end

    local SaveButton = vgui.Create( "DButton", window )
    SaveButton:SetPos(300, 300)
    SaveButton:SetSize(390,30 )
    SaveButton:SetText('Зберегти налаштування')
    SaveButton.Paint  = function(self, w, h) 
--[[    draw.RoundedBox(6, 0, 0, w, h, color_border)
		draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                    drawSLRect(0,0,w,h)
    end
    SaveButton.DoClick=function()
        net.Start('CreateFaceChangingMenu')
            net.WriteTable(faceCh)
        net.SendToServer()
        window:Remove()
    end

    local Title3 = vgui.Create('DLabel', window)
    Title3:SetPos(300,345)
    Title3:SetSize(390,30 )
    Title3:SetFont("CloseCaption_Bold")
    Title3:SetTextColor(textClr)
    Title3:SetText('    Налаштування обмундирування')
    Title3.Paint  = function(self, w, h) 
--[[     draw.RoundedBox(6, 0, 0, w, h, color_border)
		draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                    drawSLRect(0,0,w,h)
    end
    local ScrollList = vgui.Create("DScrollPanel", window)
    ScrollList:SetPos(300,380)
    ScrollList:SetSize(window:GetWide()-300,window:GetTall()-385)
    ScrollList.Paint  = function(self, w, h) 
--[[    draw.RoundedBox(6, 0, 0, w, h, color_border)
		draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
                    drawSLRect(0,0,w,h)
    end
    local bgCurrentY = 10
    local bgBtnW, bgBtnH, bgBtnGap = 35, 35, 5
    local bgLabelH = 25
    local bgLeftPad = 10
    local bgScrollW = ScrollList:GetWide()
    local bgBtnsPerRow = math.max(1, math.floor((bgScrollW - bgLeftPad - 15) / (bgBtnW + bgBtnGap)))

    for k, v in pairs(bodygroups) do
        pm.Entity:SetBodygroup(k, ply:GetBodygroup(k))
        if (bodygroups[k].id > 0) and (bodygroups[k].num > 0) then
            local bodygroupName = ScrollList:Add("DLabel")
            bodygroupName:SetFont("CloseCaption_Bold")
            bodygroupName:SetPos(bgLeftPad, bgCurrentY)
            bodygroupName:SetSize(bgScrollW - bgLeftPad - 15, bgLabelH)
            bodygroupName:SetText(" - " .. bodygroups[k].name)
            bodygroupName:SetTextColor(textClr)
            bgCurrentY = bgCurrentY + bgLabelH + bgBtnGap

            local sortedJ = {}
            for j in pairs(bodygroups[k].submodels) do
                table.insert(sortedJ, j)
            end
            table.sort(sortedJ)

            local btnIdx = 0
            for _, j in ipairs(sortedJ) do
                local l = bodygroups[k].submodels[j]
                local col = btnIdx % bgBtnsPerRow
                local row = math.floor(btnIdx / bgBtnsPerRow)
                local bodygroupButton = ScrollList:Add("DButton")
                bodygroupButton:SetFont("ChatFont")
                bodygroupButton:SetText(tostring(j))
                bodygroupButton:SetTextColor(textClr)
                bodygroupButton:SetPos(bgLeftPad + col * (bgBtnW + bgBtnGap), bgCurrentY + row * (bgBtnH + bgBtnGap))
                bodygroupButton:SetSize(bgBtnW, bgBtnH)
                bodygroupButton.Paint = function(self, w, h)
                    drawSLRect(0,0,w,h)
                end
                bodygroupButton.DoClick = function()
                    local k = k - 1

                    net.Start("ChangeBodygroup")
                        net.WriteString(tostring(k))
                        net.WriteInt(j, 32)
                    net.SendToServer()

                    pm.Entity:SetBodygroup(k, j)
                end
                btnIdx = btnIdx + 1
            end
            local numRows = math.max(1, math.ceil(btnIdx / bgBtnsPerRow))
            bgCurrentY = bgCurrentY + numRows * (bgBtnH + bgBtnGap) + bgBtnGap * 2
        end
    end
end

net.Receive('CreateFaceChangingMenu', function()
    DrawFacechanginMenu(net.ReadEntity())
end)


local color_border = Color(255,255,255,255)
local color_main = Color(25,25,25,255)

list.Set( "DesktopWindows", "BodyGroupChanger", {
	title = "Налаштування обмундирування",
	icon = "icon16/user_suit.png",
    width		= 900,
	height		= 700,
    onewindow	= true,
	init = function(icon, window)
        window:SetSize( math.min( ScrW() - 16, window:GetWide() ), math.min( ScrH() - 16, window:GetTall() ) )
		window:SetSizable( true )
		window:SetMinWidth( window:GetWide() )
		window:SetMinHeight( window:GetTall() )
		window:Center()
        window.Paint = function(self, w, h) 
            drawSLRect(0,0,w,h)
        end
        local bodygroups = LocalPlayer():GetBodyGroups()

        local pm = vgui.Create("DModelPanel", window)
        pm:SetSize(290, window:GetTall()-30)
        pm:SetPos(10,30)
        pm:SetModel(LocalPlayer():GetModel())
        pm:SetFOV(30)
        pm:SetAnimated(true)
		pm.Angles = Angle(0,45,0)
       
        for i=1 , table.Count(LocalPlayer():GetMaterials()), 1 do
            pm.Entity:SetSubMaterial(i, LocalPlayer():GetSubMaterial(i)) 
        end
		function pm:DragMousePress()
			self.PressX, self.PressY = gui.MousePos()
			self.Pressed = true
		end

		function pm:DragMouseRelease() self.Pressed = false end

		function pm:LayoutEntity( ent )
			if ( self.bAnimated ) then self:RunAnimation() end

			if ( self.Pressed ) then
				local mx = gui.MousePos()
				self.Angles = self.Angles - Angle( 0, ( ( self.PressX or mx ) - mx ) / 2, 0 )

				self.PressX, self.PressY = gui.MousePos()
			end

			ent:SetAngles( self.Angles )
		end
        local buttonClr = Color(80, 80, 80, 215)
        local textClr = Color(255, 255, 255)

        local Title2 = vgui.Create('DLabel', window)
        Title2:SetPos(300,30)
        Title2:SetSize(390,30 )
        Title2:SetFont("CloseCaption_Bold")
        Title2:SetTextColor(textClr)
        Title2:SetText('    Налаштування обмундирування')
        Title2.Paint = function(self,w,h)
            drawSLRect(0,0,w,h) 
        end

        local ScrollList = vgui.Create("DScrollPanel", window)
        ScrollList:SetPos(300,65)
        ScrollList:SetSize(window:GetWide()-300,window:GetTall()-80 )
        ScrollList.Paint = function(self, w, h) 
--[[ 		draw.RoundedBox(6, 0, 0, w, h, color_border)
			draw.RoundedBox(6, 2, 2, w-4, h-4, color_main) ]]
            drawSLRect(0,0,w,h)
        end

        local bgCurrentY = 10
        local bgBtnW, bgBtnH, bgBtnGap = 35, 35, 5
        local bgLabelH = 25
        local bgLeftPad = 10
        local bgScrollW = ScrollList:GetWide()
        local bgBtnsPerRow = math.max(1, math.floor((bgScrollW - bgLeftPad - 15) / (bgBtnW + bgBtnGap)))

        for k, v in pairs(bodygroups) do
            pm.Entity:SetBodygroup(k, LocalPlayer():GetBodygroup(k))
            if (bodygroups[k].id > 0) and (bodygroups[k].num > 0) then
                local bodygroupName = ScrollList:Add("DLabel")
                bodygroupName:SetFont("CloseCaption_Bold")
                bodygroupName:SetPos(bgLeftPad, bgCurrentY)
                bodygroupName:SetSize(bgScrollW - bgLeftPad - 15, bgLabelH)
                bodygroupName:SetText(" - " .. bodygroups[k].name)
                bodygroupName:SetTextColor(textClr)
                bgCurrentY = bgCurrentY + bgLabelH + bgBtnGap

                local sortedJ = {}
                for j in pairs(bodygroups[k].submodels) do
                    table.insert(sortedJ, j)
                end
                table.sort(sortedJ)

                local btnIdx = 0
                for _, j in ipairs(sortedJ) do
                    local l = bodygroups[k].submodels[j]
                    local col = btnIdx % bgBtnsPerRow
                    local row = math.floor(btnIdx / bgBtnsPerRow)
                    local bodygroupButton = ScrollList:Add("DButton")
                    bodygroupButton:SetFont("ChatFont")
                    bodygroupButton:SetText(tostring(j))
                    bodygroupButton:SetTextColor(textClr)
                    bodygroupButton:SetPos(bgLeftPad + col * (bgBtnW + bgBtnGap), bgCurrentY + row * (bgBtnH + bgBtnGap))
                    bodygroupButton:SetSize(bgBtnW, bgBtnH)
                    bodygroupButton.Paint = function(self, w, h)
                        drawSLRect(0,0,w,h)
                    end
                    bodygroupButton.DoClick = function()
                        local k = k - 1

                        net.Start("ChangeBodygroup")
                            net.WriteString(tostring(k))
                            net.WriteInt(j, 32)
                            net.WriteBool(false)
                        net.SendToServer()

                        pm.Entity:SetBodygroup(k, j)
                    end
                    btnIdx = btnIdx + 1
                end
                local numRows = math.max(1, math.ceil(btnIdx / bgBtnsPerRow))
                bgCurrentY = bgCurrentY + numRows * (bgBtnH + bgBtnGap) + bgBtnGap * 2
            end
        end
    end
} )
