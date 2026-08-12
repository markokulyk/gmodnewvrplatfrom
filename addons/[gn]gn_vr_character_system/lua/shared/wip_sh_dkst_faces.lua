//Лица
ListOfFaces={}
ListOfFaces.M = {"h_01_ma__carduin_d01","h_35_mb__skellige_warrior_d01","h_31_mb__novigrad_citizen_fat_d01","h_30_mb__novigrad_citizen_fat_d01","h_26_ma__novigrad_citizen_d01","h_24__mb__skellige_warrior_d01","h_23_ma__novigrad_citizen_d02","h_22_mb__dudu_guard_d01","h_22_ma__novigrad_citizen_klicek_d01","h_21_ma__skellige_villager_d01","h_19_ma__skellige_d01","h_18_ma__skellige_villager_d01","h_16_ma__novigrad_citizen_d01","h_16_ma__bob_d01","h_13_mb__sven_d01","h_13_mb__skellige_warrior_d01","h_03_ms__bandit_d01","h_03_ma__elf_d01","h_02_ma__elf_d01","h_01_mb__vesemir_d01","h_01_mb__menge_d01","h_01_ma_sammael","h_01_ma_calgar","h_01_ma_belial","h_01_ma__ravovid","h_01_ma__ofir_prince_d01","h_01_ma__nml_villager_soda_d01","h_01_ma__mousesack_d01","h_01_ma__mirror_man_d01","h_01_ma__junior_d01","h_01_ma__geels_d01","h_01_ma__ewald_borsody_d01","h_01_ma__eskel_d01","h_01_ma__elf_d01","h_01_ma__gaetan_d01","h_01_ma__hakland_mage_d01", "h_01_ma__joachim_von_grats_d01", "h_01_ma__letho_d01", "h_01_ma__olgierd_d01", "h_01_ma_guillaume_d01", "h_01_mb__damien_de_la_tour_d01", "h_01_mb__skelige_crach_d01", "h_01_ms__dijkstra_d01", "h_01_ms__hallgrim_d01", "h_10_ma_ofir_enchanter__dlc_d01", "h_10_mb__skellige_druid_d01", "h_23_ma__novigrad_citizen_d01", "h_34_ma__citizen_young_d01", "h_38_ma__novigrad_citizen_d01", } 
ListOfFaces.F = {"h_01_wa__keira_d01", "h_02_wa__bobb_d01", "h_01_wa_sob_black", "h_36_wa__elf_d01",  "h_41_wa__elf_d01", "h_41_waelf_d01", "h_36_waelf_d01_test", "h_36_waelf_d01", "h_08_wanovigrad_citizen_d01", "h_01_walady_bran_d01", "h_01_wakeira_d01", "h_01_ma__saskia_d01",} 
ListOfHairs={{"hair_medium_03_d03_black_a","hair_medium_03_d03_black"}, {"hair_medium_03_d02_red_a",  "hair_medium_03_d02_red"}, {"hair_medium_03_d01_inq_a", "hair_medium_03_d01_inq"},{"hair_medium_03_d01_xin_a","hair_medium_03_d01_xin"}, {"hair_medium_03_d02_brown_a","hair_medium_03_d02_brown"},}
ListOfBeards={ {"beard_d_4", "beard_d_4_a"}, {"beard_d_3", "beard_d_3_a"}, {"beard_d_2", "beard_d_2_a"}, {"beard_d_1", "beard_d_1_a"}, }
ListOfFaces.Way="models/muschi/head/"

ListOfJobs={
    ["male_ig"]={
        ["subf"]=6, 
        ["male"]=true, 
        ["hair"]=false, 
    },
	["male_ig_sgt"]={ -- и ветеран - сержант 
        ["subf"]=5, 
        ["male"]=true, 
        ["hair"]=false, 
    },
	["male_ig_of"]={
        ["subf"]=4, 
        ["male"]=true, 
        ["hair"]=false, 
    },
    ["female_ig1"]={
        ["subf"]=7,
        ["male"]=false,
        ["hair"]=true,
        ["subh"]= {14,15},
    },
    ["female_ig2"]={
        ["subf"]=7,
        ["male"]=false,
        ["hair"]=true,
        ["subh"]= {20,21},
    },
    ["egida_t"]={
        ["subf"]=11, 
        ["male"]=true, 
        ["hair"]=false, 
    },
    ["egida_m"]={
        ["subf"]=15, 
        ["male"]=true, 
        ["hair"]=false, 
    },
    ["egida_s"]={
        ["subf"]=10, 
        ["male"]=true, 
        ["hair"]=false, 
    },
    ["ig_rng"]={
        ["subf"]=6, 
        ["male"]=true, 
        ["hair"]=false, 
    },
	["ig_rng_f"]={
        ["subf"]=6,
        ["male"]=false,
        ["hair"]=true,
        ["subh"]= {12,13},
    },
    ["kap_ig"]={
        ["subf"]=6, 
        ["male"]=true, 
        ["hair"]=false, 
    },
    ["comissar_ig"]={
        ["subf"]=7,
        ["male"]=true,
        ["hair"]=false,
    },
    ["squat_ig"]={
        ["subf"]=6,
        ["male"]=true,
        ["hair"]=false,
        ["beard"]=true,
        ["subb"]= {7,8},
    },
    ["male_ast_tac"]={
        ["subf"]=5,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_ast_dev"]={
        ["subf"]=4,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_ast_vet"]={
        ["subf"]=11,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_ast_apc"]={
        ["subf"]=9,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_ast_tex"]={
        ["subf"]=11,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_ast_sgt"]={
        ["subf"]=7,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_mech"]={
        ["subf"]=8,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_mech1"]={
        ["subf"]=7,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_mech2"]={
        ["subf"]=6,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_mech3"]={
        ["subf"]=5,
        ["male"]=true,
        ["hair"]=false,
    },
    ["male_inq"]={
        ["subf"]=11,
        ["male"]=true,
        ["hair"]=false,
    },
	-- ["male_inq_ag_med_m"] = {
        -- ["subf"]=5,
        -- ["male"]=true,
        -- ["hair"]=false,
	-- },
	-- ["male_inq_ag_med_f"] = {
        -- ["subf"]=5,
        -- ["male"]=false,
        -- ["hair"]=true,
        -- ["subh"]= {14,15},
	-- },
	["male_inq_ag_mil_m"] = {
	    ["subf"]=24,
        ["male"]=true,
        ["hair"]=false,
	},
	["male_inq_ag_mil_f"] = {
        ["subf"]=26,
        ["male"]=false,
        ["hair"]=true,
        ["subh"]= {21,23},
	},
	["male_inq_ag_mech"] = {
        ["subf"]=19,
        ["male"]=true,
        ["hair"]=false,	
	},
    ["none"]={
        ["subf"]=1111,
        ["male"]=false,
        ["hair"]=false,
    },
}