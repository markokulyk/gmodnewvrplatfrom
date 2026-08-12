if SERVER then util.AddNetworkString("VRButtonPresserMessage") end
if CLIENT then
    local cl_interactive_buttons = CreateClientConVar("vrmod_interactive_buttons", "1", true, FCVAR_CLIENTCMD_CAN_EXECUTE + FCVAR_ARCHIVE)
    hook.Add("VRMod_Input", "VRModButtonPresser", function(action, state)
        if not cl_interactive_buttons:GetBool() or not g_VR.active then return end
        if state then
            if action == "boolean_left_pickup" then
                net.Start("VRButtonPresserMessage")
                net.WriteBool(true) 
                net.SendToServer()
            elseif action == "boolean_right_pickup" then
                net.Start("VRButtonPresserMessage")
                net.WriteBool(false) 
                net.SendToServer()
            end
        end
    end)
end
if SERVER then
    local validClasses = {
        ["func_button"] = true,
        ["func_rot_button"] = true,
        ["item_healthcharger"] = true,
        ["item_suitcharger"] = true,
        ["item_ammo_crate"] = true,
        ["func_door_rotating"] = true,
        ["gmod_button"] = true,
        ["gmod_wire_button"] = true,
        ["sent_button"] = true
    }
    net.Receive("VRButtonPresserMessage", function(_, ply)
        if not ply:Alive() then return end
        local isLeftHand = net.ReadBool()
        local handPos = isLeftHand and vrmod.GetLeftHandPos(ply) or vrmod.GetRightHandPos(ply)
        if not handPos then return end
        local nearby = ents.FindInSphere(handPos, 5)
        for _, ent in ipairs(nearby) do
            if validClasses[ent:GetClass()] then
                ent:Use(ply)
                break
            end
        end
    end)
end
