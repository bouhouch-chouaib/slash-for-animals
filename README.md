# Slash For Animals

Jeu Roblox de capture d'animaux. Design et règles : [`CLAUDE.md`](CLAUDE.md) et [`docs/`](docs/).

## Démarrer

1. Installer [Aftman](https://github.com/LPGhatguy/aftman), puis dans ce dossier :
   ```
   aftman install
   wally install
   ```
2. Dans VS Code, installer les extensions recommandées (Rojo, Luau LSP, StyLua, Selene).
3. Lancer `rojo serve`, ouvrir la place dans Studio et se connecter avec le plugin Rojo.
4. Dans Studio : *Game Settings > Security > Enable Studio Access to API Services*, sinon les données ne sont pas sauvegardées pendant les tests.

## Vérifier

```
stylua src tests
selene src tests
lune run tests/run-tests
```

`tests/run-tests` fait 100 000 tirages de mutation et de taille pour une chance L = 1, 8 et 150 et compare chaque fréquence au calcul exact. Le même test tourne dans Studio au lancement d'un playtest tant que l'attribut `RunInStudio` du dossier `ServerScriptService.Tests` est coché.
