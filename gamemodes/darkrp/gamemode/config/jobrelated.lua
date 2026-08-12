local GAMEMODE = GAMEMODE or GM

-- Відділ підготовчих курсів

TEAM_CADET = DarkRP.createJob("Слухач підготовчих курсів", {
    color = Color(245, 39, 28),
    model = "models/player/zelpa/male_09_extended.mdl",
    description = [[]],
    -- weapons = {"salute"},
    weapons = {},
    command = "private",
    max = 0,
    salary = 5,
    admin = 0,
    vote = false,
    category = "Відділ підготовчих курсів",
    PlayerLoadout = function(ply) ply:SetHealth(100) ply:SetMaxHealth(100) ply:SetArmor(40) end,
})

TEAM_PEHF = DarkRP.createJob("Інструктор підготовчих курсів", {
    color = Color(245, 39, 28),
    model = "models/player/zelpa/male_08_extended.mdl",
    description = [[]],
    weapons = {},
    command = "instructor",
    max = 0,
    salary = 10,
    admin = 0,
    vote = false,
    category = "Відділ підготовчих курсів",
    PlayerLoadout = function(ply) ply:SetHealth(120) ply:SetMaxHealth(120) ply:SetArmor(80) end,
})

-- Технічно-господарський відділ

TEAM_OFFS = DarkRP.createJob("Завідувач технічного відділу", {
    color = Color(100, 175, 240),
    model = "models/player/zelpa/male_07_extended.mdl",
    description = [[]],
    weapons = {"zeus_smokegranade",  "fas2_ifak", "rw_sw_dc17", "rw_sw_dc15s", "weapon_extinguisher", "alydus_fusioncutter", "alydus_fortificationbuildertablet", "weapon_physcannon", "swep_diseasemod_kit", "weapon_defibrilator", "bkeycard"},
    command = "175off",
    max = 0,
    salary = 75,
    admin = 0,
    vote = false,
    category = "Технічно-господарський відділ",
    PlayerLoadout = function(ply) ply:SetHealth(180) ply:SetMaxHealth(180) ply:SetArmor(180) end,
})

-- Навчально-науковий відділ

TEAM_RAZVD = DarkRP.createJob("Студент-практикант", {
    color = Color(200, 205, 170),
    model = "models/player/zelpa/male_06_extended.mdl",
    description = [[]],
    weapons = {"rw_sw_dc15se", "zeus_smokegranade", "rw_sw_dc17c", "realistic_hook", "bkeycard"},
    command = "577razv",
    max = 0,
    salary = 20,
    admin = 0,
    vote = false,
    category = "Навчально-науковий відділ",
    PlayerLoadout = function(ply) ply:SetHealth(200) ply:SetMaxHealth(200) ply:SetArmor(140) end,
})

TEAM_SERGD = DarkRP.createJob("Викладач", {
    color = Color(200, 205, 170),
    model = "models/player/zelpa/male_05_extended.mdl",
    description = [[]],
    weapons = {"rw_sw_dc15x", "zeus_smokegranade", "w_sw_dual_dc17ext", "realistic_hook", "bkeycard"},
    command = "577serg",
    max = 0,
    salary = 50,
    admin = 0,
    vote = false,
    category = "Навчально-науковий відділ",
    PlayerLoadout = function(ply) ply:SetHealth(220) ply:SetMaxHealth(220) ply:SetArmor(190) end,
})

TEAM_SNYD = DarkRP.createJob("Науковий співробітник", {
    color = Color(200, 205, 170),
    model = "models/player/zelpa/male_04_extended.mdl",
    description = [[]],
    weapons = {"rw_sw_dc15x", "rw_sw_westarm5", "zeus_smokegranade", "w_sw_dual_dc17ext", "realistic_hook", "bkeycard"},
    command = "577sny",
    max = 0,
    salary = 25,
    admin = 0,
    vote = false,
    category = "Навчально-науковий відділ",
    PlayerLoadout = function(ply) ply:SetHealth(220) ply:SetMaxHealth(220) ply:SetArmor(190) end,
})

-- Адміністрація

TEAM_COMAND = DarkRP.createJob("Заступник директора", {
    color = Color(40, 200, 220),
    model = "models/player/wdm_rick_player.mdl",
    description = [[]],
    weapons = {"weapon_lightsaber", "bkeycard"},
    command = "289eng",
    max = 0,
    salary = 100,
    admin = 0,
    vote = false,
    category = "Адміністрація",
    PlayerLoadout = function(ply) ply:SetHealth(300) ply:SetMaxHealth(300) ply:SetArmor(200) end,
})

TEAM_COMAND = DarkRP.createJob("Директор комплексу", {
    color = Color(40, 200, 220),
    model = "models/player/light_revan.mdl",
    description = [[]],
    weapons = {"weapon_lightsaber", "bkeycard"},
    command = "289sap",
    max = 0,
    salary = 100,
    admin = 0,
    vote = false,
    category = "Адміністрація",
    PlayerLoadout = function(ply) ply:SetHealth(300) ply:SetMaxHealth(300) ply:SetArmor(200) end,
})

-- Додаткові ролі

TEAM_DROIDSUP = DarkRP.createJob("Студент", {
    color = Color(50, 50, 50),
    model = "models/player/wdm_aaron_player.mdl",
    description = [[]],
    weapons = {"weapon_fists"},
    command = "civ",
    max = 0,
    salary = 100,
    admin = 0,
    vote = false,
    category = "Додаткові ролі",
    PlayerLoadout = function(ply) ply:SetHealth(80) ply:SetMaxHealth(80) ply:SetArmor(0) end,
})

TEAM_DROIDCOM = DarkRP.createJob("Порушник", {
    color = Color(50, 50, 50),
    model = "models/player/wdm_shane_player.mdl",
    description = [[]],
    weapons = {"rw_sw_bowcaster", "rw_sw_cr2c", "rw_sw_tusken_cycler", "rw_sw_dual_d"},
    command = "120serg",
    max = 0,
    salary = 75,
    admin = 0,
    vote = false,
    category = "Додаткові ролі",
    PlayerLoadout = function(ply) ply:SetHealth(90) ply:SetMaxHealth(90) ply:SetArmor(0) end,
})

DarkRP.createGroupChat(function(listener, ply) return not ply or ply:Team() == listener:Team() end)

GAMEMODE.DefaultTeam = TEAM_CADET

DarkRP.createCategory{
    name = "Відділ підготовчих курсів",
    categorises = "jobs",
    startExpanded = true,
    color = Color(245, 39, 28, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 101,
}

DarkRP.createCategory{
    name = "Технічно-господарський відділ",
    categorises = "jobs",
    startExpanded = true,
    color = Color(100, 175, 240, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 102,
}

DarkRP.createCategory{
    name = "Служба охорони",
    categorises = "jobs",
    startExpanded = true,
    color = Color(240, 240, 0, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 103,
}

DarkRP.createCategory{
    name = "Навчально-науковий відділ",
    categorises = "jobs",
    startExpanded = true,
    color = Color(200, 205, 170, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 104,
}

DarkRP.createCategory{
    name = "Адміністрація",
    categorises = "jobs",
    startExpanded = true,
    color = Color(40, 200, 220, 255),
    canSee = fp{fn.Id, true},
    sortOrder = 106,
}

DarkRP.createCategory{
    name = "Додаткові ролі",
    categorises = "jobs",
    startExpanded = true,
    color = Color(50, 50, 50),
    canSee = fp{fn.Id, true},
    sortOrder = 107,
}
