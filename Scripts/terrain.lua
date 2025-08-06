dofile( "$SURVIVAL_DATA/Scripts/terrain/terrain_util.lua" )
dofile( "$SURVIVAL_DATA/Scripts/terrain/terrain_util2.lua" )

local scale = 0.005
local uuid_nil = sm.uuid.getNil()

function writeTile( tileId, xPos, yPos, size, rotation )
	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local cellX = x + xPos
			local cellY = y + yPos
			if not g_cellData.uid[cellY][cellX]:isNil() then
				return
			end
		end
	end

	for y = 0, size - 1 do
		for x = 0, size - 1 do
			local cellX = x + xPos
			local cellY = y + yPos
			g_cellData.uid[cellY][cellX] = tileId
			g_cellData.rotation[cellY][cellX] = rotation

			if rotation == 1 then
				g_cellData.xOffset[cellY][cellX] = y
				g_cellData.yOffset[cellY][cellX] = ( size - 1 ) - x
			elseif rotation == 2 then
				g_cellData.xOffset[cellY][cellX] = ( size - 1 ) - x
				g_cellData.yOffset[cellY][cellX] = ( size - 1 ) - y
			elseif rotation == 3 then
				g_cellData.xOffset[cellY][cellX] = ( size - 1 ) - y
				g_cellData.yOffset[cellY][cellX] = x
			else
				g_cellData.xOffset[cellY][cellX] = x
				g_cellData.yOffset[cellY][cellX] = y
			end
		end
	end
end

local function GetTerrainHeightAt(x, y)
	return math.pow(10, sm.noise.floatNoise2d(x * scale, y * scale, g_cellData.seed)) * 10
end


function Init()
	print( "Init terrain" )
end

function Create( xMin, xMax, yMin, yMax, seed, data )
	g_uuidToPath = {
		["bd9b7d46-b57e-42cb-a470-3e2371921b5d"] = "$SURVIVAL_DATA/Terrain/Tiles/poi/SleepCapsuleBurial_128_01.tile"
	}

	g_cellData = {
		bounds = { xMin = xMin, xMax = xMax, yMin = yMin, yMax = yMax },
		seed = seed,
		uid = {},
		xOffset = {},
		yOffset = {},
		rotation = {}
	}

	for cellY = yMin, yMax do
		g_cellData.uid[cellY] = {}
		g_cellData.xOffset[cellY] = {}
		g_cellData.yOffset[cellY] = {}
		g_cellData.rotation[cellY] = {}

		for cellX = xMin, xMax do
			g_cellData.uid[cellY][cellX] = uuid_nil
			g_cellData.xOffset[cellY][cellX] = 0
			g_cellData.yOffset[cellY][cellX] = 0
			g_cellData.rotation[cellY][cellX] = 0
		end
	end

	local uuid = sm.uuid.new("bd9b7d46-b57e-42cb-a470-3e2371921b5d")
	local path = g_uuidToPath[tostring(uuid)]
	local size = sm.terrainTile.getSize( path )
	for cellY = yMin, yMax do
		for cellX = xMin, xMax do
			if cellY + size < yMax and cellX + size < xMax and math.random() < 0.1 then
				writeTile(uuid, cellX, cellY, size, 1)
			end
		end
	end

	sm.terrainData.save( { g_uuidToPath, g_cellData } )
end

function Load()
	if sm.terrainData.exists() then
		local data = sm.terrainData.load()
		g_uuidToPath = data[1]
		g_cellData = data[2]
		return true
	end
	return false
end

function GetTilePath( uid )
	local path
	if not uid:isNil() then
		path = g_uuidToPath[tostring(uid)]
	end

	return path or "$SURVIVAL_DATA/Terrain/Tiles/ERROR.tile"
end

function GetCellTileUidAndOffset( cellX, cellY )
	if InsideCellBounds( cellX, cellY ) then
		return	g_cellData.uid[cellY][cellX],
				g_cellData.xOffset[cellY][cellX],
				g_cellData.yOffset[cellY][cellX]
	end
	return sm.uuid.getNil(), 0, 0
end

function GetTileLoadParamsFromWorldPos( x, y, lod )
	local cellX, cellY = GetCell( x, y )
	local uid, tileCellOffsetX, tileCellOffsetY = GetCellTileUidAndOffset( cellX, cellY )
	local rx, ry = InverseRotateLocal( cellX, cellY, x - cellX * CELL_SIZE, y - cellY * CELL_SIZE )
	if lod then
		return  uid, tileCellOffsetX, tileCellOffsetY, lod, rx, ry
	else
		return  uid, tileCellOffsetX, tileCellOffsetY, rx, ry
	end
end

function GetTileLoadParamsFromCellPos( cellX, cellY, lod )
	local uid, tileCellOffsetX, tileCellOffsetY = GetCellTileUidAndOffset( cellX, cellY )
	if lod then
		return  uid, tileCellOffsetX, tileCellOffsetY, lod
	else
		return  uid, tileCellOffsetX, tileCellOffsetY
	end
end

function GetHeightAt( x, y, lod )
	local cellX, cellY = GetCell( x, y )
	local noise = GetTerrainHeightAt(x, y)
	local height = sm.terrainTile.getHeightAt( GetTileLoadParamsFromWorldPos( x, y, lod ) )
	if g_cellData.uid[cellY][cellX]:isNil() then
		return noise
	end

	return height
end

function GetColorAt( x, y, lod )
	return sm.terrainTile.getColorAt( GetTileLoadParamsFromWorldPos( x, y, lod ) )
end

function GetMaterialAt( x, y, lod )
	return sm.terrainTile.getMaterialAt( GetTileLoadParamsFromWorldPos( x, y, lod ) )
end

function GetClutterIdxAt( x, y )
	local cellX, cellY = getCell( x * 0.5, y * 0.5 )
	if insideCellBounds( cellX, cellY ) == true then
		local uid, tileCellOffsetX, tileCellOffsetY = GetCellTileUidAndOffset( cellX, cellY )

		local rx, ry = InverseRotateLocal( cellX, cellY, x - cellX * CELL_SIZE * 2, y - cellY * CELL_SIZE * 2, CELL_SIZE * 2 - 1 )

		return sm.terrainTile.getClutterIdxAt( uid, tileCellOffsetX, tileCellOffsetY, rx, ry )
	else
		return -1
	end
end

function GetAssetsForCell( cellX, cellY, lod )
	local assets = sm.terrainTile.getAssetsForCell( GetTileLoadParamsFromCellPos( cellX, cellY, lod ) )
	for _, asset in ipairs( assets ) do
		local rx, ry = RotateLocal( cellX, cellY, asset.pos.x, asset.pos.y )
		asset.pos = sm.vec3.new( rx, ry, asset.pos.z )
		asset.rot = GetRotationQuat( cellX, cellY ) * asset.rot
	end
	return assets
end

function GetNodesForCell( cellX, cellY )
	local nodes = sm.terrainTile.getNodesForCell( GetTileLoadParamsFromCellPos( cellX, cellY ) )
	for _, node in ipairs( nodes ) do
		local rx, ry = RotateLocal( cellX, cellY, node.pos.x, node.pos.y )
		node.pos = sm.vec3.new( rx, ry, node.pos.z )
		node.rot = GetRotationQuat( cellX, cellY ) * node.rot
	end
	return nodes
end

function GetCreationsForCell( cellX, cellY )
	local uid, tileCellOffsetX, tileCellOffsetY = GetCellTileUidAndOffset( cellX, cellY )
	local cellCreations = {}
	if not uid:isNil() then
		for i, creation in ipairs( sm.terrainTile.getCreationsForCell( uid, tileCellOffsetX, tileCellOffsetY ) ) do
			local rx, ry = RotateLocal( cellX, cellY, creation.pos.x, creation.pos.y )

			creation.pos = sm.vec3.new( rx, ry, creation.pos.z )
			creation.rot = GetRotationQuat( cellX, cellY ) * creation.rot

			cellCreations[#cellCreations+1] = creation
		end
	end

	if cellX == 0 and cellY == 0 then
		-- local data = sm.json.open("$CONTENT_DATA/Objects/blueprint.json")
		-- for k, v in pairs(data.bodies) do
		-- 	v.type = 0
		-- end
		-- sm.json.save(data, "$CONTENT_DATA/Objects/blueprint.json")

		cellCreations[#cellCreations+1] = {
			pathOrJson = "$CONTENT_DATA/Objects/blueprint.json",
			pos = sm.vec3.new( 32, 32, 32 ),
			rot = sm.quat.identity(),
			tags = {},
			bodyTransforms = false,
			convertableToDynamic = true,
			mergeCreation = false,
			restricted = false
		}
	end

	return cellCreations
end

function GetHarvestablesForCell( cellX, cellY, lod )
	local harvestables = sm.terrainTile.getHarvestablesForCell( GetTileLoadParamsFromCellPos( cellX, cellY, lod ) )
	for _, harvestable in ipairs( harvestables ) do
		local rx, ry = RotateLocal( cellX, cellY, harvestable.pos.x, harvestable.pos.y )
		harvestable.pos = sm.vec3.new( rx, ry, harvestable.pos.z )
		harvestable.rot = GetRotationQuat( cellX, cellY ) * harvestable.rot
	end
	return harvestables
end

function GetKinematicsForCell( cellX, cellY, lod )
	local kinematics = sm.terrainTile.getKinematicsForCell( GetTileLoadParamsFromCellPos( cellX, cellY, lod ) )
	for _, kinematic in ipairs( kinematics ) do
		local rx, ry = RotateLocal( cellX, cellY, kinematic.pos.x, kinematic.pos.y )
		kinematic.pos = sm.vec3.new( rx, ry, kinematic.pos.z )
		kinematic.rot = GetRotationQuat( cellX, cellY ) * kinematic.rot
	end
	return kinematics
end

function GetDecalsForCell( cellX, cellY, lod )
	local decals = sm.terrainTile.getDecalsForCell( GetTileLoadParamsFromCellPos( cellX, cellY, lod ) )
	for _, decal in ipairs( decals ) do
		local rx, ry = RotateLocal( cellX, cellY, decal.pos.x, decal.pos.y )
		decal.pos = sm.vec3.new( rx, ry, decal.pos.z )
		decal.rot = GetRotationQuat( cellX, cellY ) * decal.rot
	end
	return decals
end