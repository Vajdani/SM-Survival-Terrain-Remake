dofile "$SURVIVAL_DATA/Scripts/game/SurvivalGame.lua"

---@class SurvivalGame : GameClass
---@field sv table
---@field cl table
---@field warehouses table

---@class Game : SurvivalGame
Game = class(SurvivalGame)
Game.enableLimitedInventory = false
Game.enableRestrictions = false
Game.enableFuelConsumption = false
Game.enableAmmoConsumption = false
Game.enableUpgrade = false

SURVIVAL_DEV_SPAWN_POINT = sm.vec3.new(32, 32, 10)
START_AREA_SPAWN_POINT = sm.vec3.new(32, 32, 10)

function Game:server_onCreate()
	print( "Game.server_onCreate" )
	self.sv = {}
	self.sv.saved = self.storage:load()
	print( "Saved:", self.sv.saved )
	if self.sv.saved == nil then
		self.sv.saved = {}
		self.sv.saved.data = self.data
		printf( "Seed: %.0f", self.sv.saved.data.seed )
		self.sv.saved.overworld = sm.world.createWorld( "$CONTENT_DATA/Scripts/World.lua", "World", { dev = self.sv.saved.data.dev }, self.sv.saved.data.seed )
		self.storage:save( self.sv.saved )
	end
	self.data = nil

	print( self.sv.saved.data )
	if self.sv.saved.data and self.sv.saved.data.dev then
		g_godMode = true
		g_survivalDev = true
		sm.log.info( "Starting Game in DEV mode" )
	end

	self:loadCraftingRecipes()
	g_enableCollisionTumble = true

	g_eventManager = EventManager()
	g_eventManager:sv_onCreate()

	g_elevatorManager = ElevatorManager()
	g_elevatorManager:sv_onCreate()






	g_respawnManager = RespawnManager()
	g_respawnManager:sv_onCreate( self.sv.saved.overworld )

	g_beaconManager = BeaconManager()
	g_beaconManager:sv_onCreate()

	g_unitManager = UnitManager()
	g_unitManager:sv_onCreate( self.sv.saved.overworld )

	self.sv.questEntityManager = sm.scriptableObject.createScriptableObject( sm.uuid.new( "c6988ecb-0fc1-4d45-afde-dc583b8b75ee" ) )

	self.sv.questManager = sm.storage.load( STORAGE_CHANNEL_QUESTMANAGER )
	if not self.sv.questManager then
		self.sv.questManager = sm.scriptableObject.createScriptableObject( sm.uuid.new( "83b0cc7e-b164-47b8-a83c-0d33ba5f72ec" ) )
		sm.storage.save( STORAGE_CHANNEL_QUESTMANAGER, self.sv.questManager )
	end





	-- Game script managed global warehouse table
	self.sv.warehouses = sm.storage.load( STORAGE_CHANNEL_WAREHOUSES )
	if self.sv.warehouses then
		print( "Loaded warehouses:" )
		print( self.sv.warehouses )
	else
		self.sv.warehouses = {}
		sm.storage.save( STORAGE_CHANNEL_WAREHOUSES, self.sv.warehouses )
	end












	self.sv.time = sm.storage.load( STORAGE_CHANNEL_TIME )
	if self.sv.time then
		print( "Loaded timeData:" )
		print( self.sv.time )
	else
		self.sv.time = {}
		self.sv.time.timeOfDay = 6 / 24 -- 06:00
		self.sv.time.timeProgress = true
		sm.storage.save( STORAGE_CHANNEL_TIME, self.sv.time )
	end
	self.network:setClientData( { dev = g_survivalDev }, 1 )
	self:sv_updateClientData()

	self.sv.syncTimer = Timer()
	self.sv.syncTimer:start( 0 )
end


function Game:sv_remakeWorld()
    sm.log.error("start")
    self.sv.saved.overworld:destroy()

	self.sv.saved.overworld = sm.world.createWorld( "$CONTENT_DATA/Scripts/World.lua", "World" )
	self.storage:save( self.sv.saved )

	if not sm.exists( self.sv.saved.overworld ) then
	    sm.world.loadWorld( self.sv.saved.overworld )
	end

    g_respawnManager.sv.overworld = self.sv.saved.overworld
	g_unitManager.overworld = self.sv.saved.overworld

    for k, player in pairs(sm.player.getAllPlayers()) do
        self.sv.saved.overworld:loadCell( 0, 0, player, "sv_createNewPlayer" )
    end
end