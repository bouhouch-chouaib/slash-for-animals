# Slash For Animals

Jeu Roblox de capture d'animaux. Design et règles : [`CLAUDE.md`](CLAUDE.md) et [`docs/`](docs/).

## Démarrer

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier :
   ```
   aftman install
   wally install
   ```
2. Dans VS Code, installer les extensions recommandées (Luau LSP, StyLua, Selene).
3. Le code est recopié dans Studio sans Rojo, par `tools/studio_push.py` et `tools/push-to-studio.lua` (procédure dans [`CLAUDE.md`](CLAUDE.md), « Envoi du code vers Studio »).
4. Dans Studio : *Game Settings > Security > Enable Studio Access to API Services*, sinon les données ne sont pas sauvegardées pendant les tests.

## Vérifier

```
stylua src tests
selene src tests
lune run tests/run-tests
```

`tests/run-tests` fait 100 000 tirages de mutation et de taille pour une chance L = 1, 8 et 150 et compare chaque fréquence au calcul exact. Le même test tourne dans Studio au lancement d'un playtest si on coche l'attribut `RunInStudio` du dossier `ServerScriptService.Tests` (dans `default.project.json`, décoché par défaut).
