--!strict
-- Calculs des mesures (Config/Metrics). Module pur, sans require ; testé par tests/run-tests.luau.

type Facts = {
	Caught: number,
	Animals: number, -- animaux qu'il a, posés ou dans le sac
	DummyLevel: number,
	Blades: number,
	TutorialStep: number,
}
type Steps = { [string]: number }
type Bucket = { Below: number, Name: string }

local MetricsMath = {}

-- Jamais joué : seule une sauvegarde intacte entre dans l'entonnoir d'accueil
function MetricsMath.isNew(facts: Facts, steps: Steps): boolean
	return facts.TutorialStep == steps.Hunt
		and facts.Caught == 0
		and facts.Animals == 0
		and facts.DummyLevel == 0
		and facts.Blades <= 1
end

-- Numéro de l'étape d'accueil prouvée par la sauvegarde
function MetricsMath.onboardingStep(
	tutorialStep: number,
	caught: number,
	steps: Steps,
	cfg: { Onboarding: { string }, ByTutorial: { [string]: string }, FreeCatchAt: number }
): number
	for name, value in steps do
		if value == tutorialStep then
			local reached = table.find(cfg.Onboarding, cfg.ByTutorial[name]) or 1
			if tutorialStep == steps.Done and caught >= cfg.FreeCatchAt then
				return #cfg.Onboarding
			end
			return reached
		end
	end
	return 1
end

-- Nombre de repères de temps déjà passés
function MetricsMath.marksPassed(elapsed: number, marks: { { At: number } }): number
	local count = 0
	for _, mark in marks do
		if elapsed >= mark.At then
			count += 1
		end
	end
	return count
end

function MetricsMath.bucket(value: number, buckets: { Bucket }): string
	for _, bucket in buckets do
		if value < bucket.Below then
			return bucket.Name
		end
	end
	return buckets[#buckets].Name
end

return MetricsMath
