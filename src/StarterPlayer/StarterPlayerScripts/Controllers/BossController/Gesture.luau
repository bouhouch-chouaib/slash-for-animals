--!strict
-- La pose du titan pendant le combat (doc 14 §5), pour le vrai modèle comme pour le provisoire : les gestes de Config/BossScene
-- à l'heure annoncée par le serveur. Ceux de tout le corps sont fondus l'un dans l'autre quand ils se suivent de près ; la main
-- et l'épée abattues sur un joueur s'y ajoutent. Rien n'est gardé en mémoire : tous les joueurs voient la même pose au même
-- instant.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boss = require(ReplicatedStorage.Config.Boss)
local BossScene = require(ReplicatedStorage.Config.BossScene)
local BossMath = require(ReplicatedStorage.Shared.BossMath)
local BossPose = require(ReplicatedStorage.Shared.BossPose)

-- Un geste ou un coup, à ses heures. `At` et `Axis` : la zone visée par la main ou l'épée, depuis le centre de l'arène
export type Clip = { Name: string, Start: number, Until: number, At: Vector3?, Axis: Vector3?, Way: number? }

local BLEND_IN, BLEND_OUT = 0.2, 0.4 -- d'un geste à l'autre

local Gesture = {}

local function smooth(x: number): number
	local share = math.clamp(x, 0, 1)
	return share * share * (3 - 2 * share)
end

-- Ce que cette attaque lui fait faire
function Gesture.clipsOf(attack: BossMath.Attack): { Clip }
	local start = attack.StartAt - BossMath.warn(attack.Kind, Boss)
	if attack.Kind == "Claw" or attack.Kind == "Sword" then
		return {
			{
				Name = attack.Kind,
				Start = start,
				Until = start + (BossScene.Strikes :: any)[attack.Kind].Seconds,
				At = Vector3.new(attack.X - Boss.Arena.X, 0, attack.Z - Boss.Arena.Z),
				Axis = Vector3.new(attack.Axis.X, 0, attack.Axis.Z),
			},
		}
	end
	local clips: { Clip } = {
		{
			Name = attack.Kind,
			Start = start,
			Until = start + (BossScene.Clips :: any)[attack.Kind].Seconds,
			Way = attack.Way,
		},
	}
	if attack.Kind == "Shock" then
		local from = attack.StartAt + Boss.Overheat.After
		table.insert(clips, { Name = "Overheat", Start = from, Until = from + BossScene.Clips.Overheat.Seconds })
	end
	return clips
end

-- La pose à cette heure. `clips` : les gestes en cours, du plus ancien au plus récent
function Gesture.pose(clips: { Clip }, now: number): BossPose.Pose
	local pose = BossPose.idle(now)
	local strikes: { BossPose.Strike } = {}
	for _, clip in clips do
		local since, left = now - clip.Start, clip.Until - now
		if since <= 0 or left <= 0 then
			continue
		elseif clip.At then
			table.insert(strikes, { Name = clip.Name, Elapsed = since, At = clip.At, Axis = clip.Axis })
		else
			local share = smooth(math.min(since / BLEND_IN, left / BLEND_OUT))
			pose = BossPose.mix(pose, BossPose.clip(clip.Name, since, now, clip.Way), share)
		end
	end
	return BossPose.strikes(pose, strikes)
end

return Gesture
