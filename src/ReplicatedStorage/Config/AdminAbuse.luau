--!strict
-- « Admin abuse » (doc 02 §14) : ce que le créateur peut offrir à tout le serveur, ou à tous les serveurs, avec les
-- commandes de chat d'AdminService. Les limites évitent qu'une faute de frappe casse la progression des joueurs.

local AdminAbuse = {}

AdminAbuse.Topic = "AdminAbuse" -- canal MessagingService entre les serveurs (/global)

-- /all cash <minutes> : ce que la base de CHACUN gagne en tant de minutes, jamais une somme fixe. Min : pour ceux qui
-- n'ont encore presque rien
AdminAbuse.Cash = { Default = 10, Max = 60, Min = 100 }
-- /all berry <baie> [nombre]
AdminAbuse.Berry = { Default = 1, Max = 5 }
-- /all boost [minutes] : x2 Range
AdminAbuse.Boost = { Default = 10, Max = 30 }

-- /luck [multiplicateur] [minutes] : chances de ces issues de Config/Rolls multipliées, comme une baie. Sans effet sur
-- un Lucky Slash : ses chances sont affichées à l'achat, elles restent celles-là
AdminAbuse.Luck = {
	Mult = { Default = 5, Min = 2, Max = 10 },
	Minutes = { Default = 10, Max = 30 },
	Targets = { "Gold", "Ruby", "Rainbow", "Diamond", "Massive", "Gigantic", "Colossal" },
}

-- /say <texte> : filtré par Roblox. Every : une annonce par minute au plus (règle de Roblox pour les textes affichés)
AdminAbuse.Say = { MaxChars = 120, Every = 60 }

-- /rain [nombre] : un animal mystère et un rare de la météo, encore et encore. Every : entre deux vagues (s)
AdminAbuse.Rain = { Default = 6, Max = 20, Every = 25 }

-- Son de chaque bannière (Config/SoundCues) ; ses couleurs sont dans Theme.Admin
AdminAbuse.Sounds = {
	Cash = "chest_reward",
	Berry = "chest_reward",
	Boost = "chest_reward",
	Luck = "catch_lucky",
	Rain = "weather_guest_rare",
	Say = "weather_guest",
} :: { [string]: string }

return AdminAbuse
