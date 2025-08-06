dofile( "$SURVIVAL_DATA/Scripts/game/worlds/Overworld.lua")

---@class World : WorldClass
World = class(Overworld)
World.terrainScript = "$CONTENT_DATA/Scripts/terrain.lua"