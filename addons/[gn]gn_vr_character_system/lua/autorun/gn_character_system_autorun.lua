function IncludeDir(directory, incltype)
	directory = directory .. "/"
 
	local files, directories = file.Find(directory .. "*", "LUA")

	for _, v in ipairs(files) do
		if string.EndsWith(v, ".lua") then
			if incltype == "server_shared" then
				include(directory .. v)
				AddCSLuaFile(directory .. v)
				MsgC(Color(255, 255, 255), ("[GN] Character System: Including by server and sending to client \"" .. directory ..  v .. "\"\n")) 
			elseif incltype == "server_only" then
				include(directory .. v)
				MsgC(Color(255, 255, 255), ("[GN] Character System: Including by server \"" .. directory ..  v .. "\"\n")) 
			elseif incltype == "client_shared" then
				AddCSLuaFile(directory .. v)
				MsgC(Color(255, 255, 255), ("[GN] Character System: Sending to client \"" .. directory ..  v .. "\"\n")) 
			elseif incltype == "client_only" then
				include(directory .. v)
				MsgC(Color(255, 255, 255), ("[GN] Character System: Including by client \"" .. directory ..  v .. "\"\n")) 
			end
		end
	end

	for _, v in ipairs(directories) do
		IncludeDir(directory .. v)
	end
end

if SERVER then
	IncludeDir("shared", "server_shared")
	IncludeDir("server", "server_only")
	IncludeDir("language", "server_shared") 
	IncludeDir("client", "client_shared")
end
 
if CLIENT then 
	IncludeDir("shared", "client_only")
	IncludeDir("language", "client_only")
	IncludeDir("client", "client_only")
end 
 
MsgC(Color(0, 255, 0), ("[GN] Character System: Loaded successfully\n"))
