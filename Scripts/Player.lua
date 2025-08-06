---@class Player : PlayerClass
Player = class()

function Player:server_onCreate()
	print("Player.server_onCreate")
end

function Player:server_onReload()
	sm.event.sendToGame("sv_remakeWorld")
end



function Player:client_onInteract()
	return true
end

function Player:client_onReload()
	self.network:sendToServer("server_onReload")
	return true
end