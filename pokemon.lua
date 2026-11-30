-- pokemon.lua
-- Version 2 "Milla"
require 'pkmn_g1_data'
require 'pkmn_g1_addr'

-- gui.use_surface("client")
memory.usememorydomain("System Bus")

game_offset = 0
detected_game = "Red"

-- TODO: make all canvases at once and auto-update
drawSpace = gui.createcanvas(32*6,32*5)
drawSpace.Clear(0xFF000000)
controls = forms.newform(160,144, "Pokemon Support Controls")

function cleanLog()
	console.clear()
end

function discernGame()
	-- TODO:  Archipelago randomized games have different table offsets!
	-- need to split table heads into a new listing; some are moved for 
	-- AP and some are not.
	-- Check for AP first, then check game header for version.
	gameflag = memory.read_u8(0x13c)
	if gameflag == 0x59 then
		console.log("Pokemon Yellow detected, using Yellow addresses.")
		game_offset = 1
		detected_game = "Yellow"
	else
		console.log("Pokemon Yellow not detected, using Red/Blue addresses.")
	end
end

discernGame()

function contains(list,target)
	for _,value in ipairs(list) do
		if (value == target) then
			return true
		end
	end
	return false
end

function getPokemonDexState(pokemon)
	-- Copilot was used to help debug this function.
	-- No code from Copilot is in this function.
	-- TODO:  Dehardcode addresses
	dexNumber = pokemon.dex - 1
	block = math.floor(dexNumber / 8)
	pos = dexNumber % 8
	owned = 0xD2F7 + block
	seen = 0xD30A + block

	isOwned = bit.check(memory.read_u8(owned),pos)
	isSeen = bit.check(memory.read_u8(seen),pos)
	
	if (isOwned) then
		return 2
	elseif (isSeen) then
		return 1
	else
		return 0
	end
end

function drawArray(array)
	outline = 0x00000000
	fill = 0x00000000
	width = 32
	height = 32
	row = 0
	column = 0
	s = "Box_Sprites/%03d.png"
	d = 0
	drawSpace.Clear(0xff000000)
	if array[1].dex then 
		for k, v in pairs(array) do
			d = v.dex
			if column > 5 then
				column = 0
				row = row + 1
			end
			if (getPokemonDexState(v) == 2) then
				outline = 0x00000000
				fill =    0x00000000
			elseif (getPokemonDexState(v) == 1) then
				outline = 0xff00ff00
				fill =    0x3f003f00 
			elseif (getPokemonDexState(v) == 0) then
				outline = 0xffffff00
				fill =    0x3f3f3f00
				d = 0
			else
				outline = 0x00000000
				fill =    0x00000000
			end
			t = string.format(s,d)
			drawSpace.DrawBox(width*column,height*row,width*(column+1),height*(row+1),outline,fill)
			drawSpace.DrawImage(t,width*column,height*row)
			column = column + 1
		end
	else
		console.log(debug.traceback())
		error("Error in drawArray - target array does not define dex numbers")
	end
	drawSpace.Refresh()
end

function generateArray(address, skip)
	-- note:  this should only be used if address is a counter, not a value to be read.
	skip = skip or 1
	array = { }
	i = memory.read_u8(address)
	for j=1,i,skip do
		array[j] = getPokemonByIndex(memory.read_u8(address + j))
	end
	return array
end

function updateParty()
	-- TODO:  dehardcode addresses
	partyAddress = 0xD163
	partyArray = generateArray(partyAddress)
	--[[ TODO: fix yellow stuff
	if (detected_game == "Yellow") then
		pikachu_happy = memory.read_u8(pikachu)
	end
	]]
	drawArray(partyArray)
	drawSpace.SetTitle("Party Mode")
end

function updateMapEncounterTable()
	--TODO:  dehardcode addresses
	-- copilot assisted in debugging this function.
	-- no code from copilot exists inside this function at this time.
	mapEncounterTableAddress = 0xD877
	mapArray = { }
	for j=0,18,2 do
		o = getPokemonByIndex(memory.read_u8(mapEncounterTableAddress + j))
		if (not (contains(mapArray,o))) then
			table.insert(mapArray,o)
		end
	end

	if not (next(mapArray) == nil) then
		drawArray(mapArray)
		drawSpace.SetTitle("Encounter Table")
	else
		console.log("No valid encounters.")
	end
end
--[[
function updateBox()
	-- TODO:  dehardcode addresses
	box_total = 0xDA80
	boxArray = generateArray(box_total)
	box_total = memory.read_u8(box_total)
	message = "There are ".. box_total .." pokemon in the active box."
	console.log(message)
	if box_total > 17 then
		gui.addmessage(message)
	end
	drawArray(boxArray)
	drawSpace.SetTitle("Box Mode")
end
]]
manualPartyUpdate = forms.button(controls, "Party", updateParty, 5, 5)
-- manualBoxUpdate = forms.button(controls, "Box", updateBox, 5, 40)
manualEncounterUpdate = forms.button(controls, "Encounters", updateMapEncounterTable, 5, 75)
manualLogClear = forms.button(controls, "Clear Log", cleanLog, 5, 110)
console.log("Controls dialog has been assigned handle "..controls)
