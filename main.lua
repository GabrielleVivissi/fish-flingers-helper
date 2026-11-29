local readRuneScape = require('readRuneScape')
local pluginui = nil

print('Fish Flingers Solver loading!')

--[[
FISHCOMP_RESULT_FISH
1: Herring
2: Cod
3: Bass
4: Trout
5: Pike
6: Salmon
]]
Fishes = {}
Fishes[1] = 'Herring'
Fishes[2] = 'Cod'
Fishes[3] = 'Bass'
Fishes[4] = 'Trout'
Fishes[5] = 'Pike'
Fishes[6] = 'Salmon'

--[[
FISHCOMP_CLIENT_HOOK / FISHCOMP_RESULT_HOOK
1: Standard
2: Slim
3: Large
4: Bone
5: Wooden
6: Double
]]
Hooks = {}
Hooks[1] = 'Standard'
Hooks[2] = 'Slim'
Hooks[3] = 'Large'
Hooks[4] = 'Bone'
Hooks[5] = 'Wooden'
Hooks[6] = 'Double'

--[[
FISHCOMP_CLIENT_BAIT / FISHCOMP_RESULT_BAIT
1: Worm
2: Maggot
3: Cricket
4: Locust
5: Cray
6: Shrimp
7: Green Moth
8: Grey Moth
]]
Baits = {}
Baits[1] = 'Worm'
Baits[2] = 'Maggot'
Baits[3] = 'Cricket'
Baits[4] = 'Locust'
Baits[5] = 'Cray'
Baits[6] = 'Shrimp'
Baits[7] = 'Green Moth'
Baits[8] = 'Grey Moth'

--[[
FISHCOMP_RESULT_HABITAT = Habitat
1: Lake
2: River
3: Beach
4: Dock
]]
Habitats = {}
Habitats[1] = 'Lake'
Habitats[2] = 'River'
Habitats[3] = 'Beach'
Habitats[4] = 'Dock'

--[[
Weight buttons are tracked by 0 or their value
eg.
FISHCOMP_CLIENT_WEIGHT_1 = 1 means that the weight 1 button is blocked
FISHCOMP_CLIENT_WEIGHT_2 = 2 means that the weight 2 button is blocked
FISHCOMP_CLIENT_WEIGHT_3 = 3 means that the weight 3 button is blocked

But you can also just see the combined value in results:
FISHCOMP_RESULT_DISTANCE = 5 if button 2 and 3 are pressed

There are unused VarClients for weight 4 and weight 5.
]]

--[[
Tracks the time until the start of a new round. Rounds up the minutes.
var.VarPlayer.DNDTRACKER_FISH_FLINGERS -> 20 at start of round, 10 end of round, 
]]

local results = {}

local fishHabitats = {}
fishHabitats['Herring'] = nil
fishHabitats['Bass'] = nil
fishHabitats['Cod'] = nil
fishHabitats['Pike'] = nil
fishHabitats['Salmon'] = nil
fishHabitats['Trout'] = nil

local fishBaits = {}
fishBaits['Herring'] = nil
fishBaits['Bass'] = nil
fishBaits['Cod'] = nil
fishBaits['Pike'] = nil
fishBaits['Salmon'] = nil
fishBaits['Trout'] = nil

local fishHooks = {}
fishHooks['Herring'] = nil
fishHooks['Bass'] = nil
fishHooks['Cod'] = nil
fishHooks['Pike'] = nil
fishHooks['Salmon'] = nil
fishHooks['Trout'] = nil

local fishDistances = {}
fishDistances['Herring'] = nil
fishDistances['Bass'] = nil
fishDistances['Cod'] = nil
fishDistances['Pike'] = nil
fishDistances['Salmon'] = nil
fishDistances['Trout'] = nil

local currentHabitat = nil


local function playerIsAtFishFlingersLobby()
    if World.IsRegion() then return false end
    local playerCoord = Player.GetEntity().coordGrid
    if playerCoord.level == 0 and playerCoord.mapSquareX == 40 and playerCoord.mapSquareZ == 55 then
        return true
    end
    return false
end


local function playerIsAtFishFlingers()
    if not World.IsRegion() then return false end
    local sourceTile = World.GetRegionSourceForCoordGrid(Player.GetEntity().coordGrid)
    return sourceTile ~= nil and sourceTile.level == 0
            and sourceTile.mapSquareX == 40 and sourceTile.mapSquareZ == 55 -- 0, 40, 55 is the fishflingers instance's map tile
end


local function resetFishTable(table)
    for fish, _ in pairs(table) do
        table[fish] = nil
    end
end


local function resetRound()
    resetFishTable(fishHabitats)
    resetFishTable(fishHooks)
    resetFishTable(fishBaits)
    resetFishTable(fishDistances)
    results = {}
end


local function watchForFishFlingersRoundEnd()
    if var.VarPlayer.DNDTRACKER_FISH_FLINGERS.value == 10 then
        resetRound()
        if pluginui ~= nil then
            pluginui.syncResults(fishHabitats, fishHooks, fishBaits, fishDistances)
        end
        log('Reset round')
    end
end


local function watchForFishFlingersLocation()
    -- The user is only moved after the event so check for a few moments after the event
    local check3Ticks = 1  -- 2 ticks just over a second (counting 0)
    Event.ServerLogic.Subscribe('watchForFishFlingersLocationOnTimeout', function ()
        if playerIsAtFishFlingers() or playerIsAtFishFlingersLobby() then
            log('At fish flingers!')
            Event.ServerLogic.Unsubscribe('watchForFishFlingersLocationOnTimeout')

            if pluginui == nil then
                pluginui = require('pluginui')
            else
                pluginui.Show()
            end
            return
        elseif pluginui ~= nil then
            pluginui.Hide()
            log('Not at Fish Flingers')
        end
        if check3Ticks > 0 then
            check3Ticks = check3Ticks - 1
        else
            Event.ServerLogic.Unsubscribe('watchForFishFlingersLocationOnTimeout')
        end
    end)
end


local function watchForFishFlingers(varTransmitEvent)
    if varTransmitEvent.var.configName == 'FISHCOMP_RESULT_RATING' then
        currentHabitat = readRuneScape.handleFishCaught(results, fishBaits, fishHooks, fishDistances)
        pluginui.syncResults(fishHabitats, fishHooks, fishBaits, fishDistances)
    end

    -- TODO: get current possibiles
    -- TODO: update current possibles

    if varTransmitEvent.var.configName == 'TOPLEVEL_V2_ACTIVE_MODAL_ID' and ui.Interfaces:GetInterface(id.Interface.FISHCOMP_STATBLOCK) ~= nil then
        readRuneScape.readStatBlock(fishHabitats)

        pluginui.syncResults(fishHabitats, fishHooks, fishBaits, fishDistances)
    end

    log('Value change for ' ..
        (varTransmitEvent.var.configName or 'nil') ..
        ': ' .. (varTransmitEvent.oldValue or 'nil') .. ' -> ' .. (varTransmitEvent.newValue or 'nil'))
end

Event.ServerLogic.Subscribe('watchForFishFlingersRoundEnd', watchForFishFlingersRoundEnd)
Event.RegionCreated.Subscribe('watchForFishFlingersLocation', watchForFishFlingersLocation)
Event.WorldCreated.Subscribe('watchForFishFlingersLocation', watchForFishFlingersLocation)
Event.WorldUpdated.Subscribe('watchForFishFlingersLocation', watchForFishFlingersLocation)
Event.VarTransmit.Subscribe('watchForFishFlingers', watchForFishFlingers)

-- Validate the users location once on plugin start
watchForFishFlingersLocation()


function PluginShutdown()
    if pluginui ~= nil then
        pluginui.Remove()
    end
end
