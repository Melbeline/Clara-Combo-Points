# Tests de Clara (hors jeu)

Copie de sauvegarde de l'environnement de test de l'addon : un faux WoW Forever en Lua 5.1, qui
charge le code de l'addon et vérifie ce qu'il fait, sans le jeu. Rien ici n'est chargé par le jeu.

## Installation

```
python3 -m venv venv
venv/bin/pip install lupa pillow
```

Les mesures de texte utilisent la police Liberation Sans (`/usr/share/fonts/truetype/liberation/`).

## Lancer

- Toute la suite, sur le dossier `ClaraComboPoints` d'une branche :
  `bash tools/runall2.sh /chemin/vers/ClaraComboPoints` (n'affiche que les tests qui échouent, puis `finished`).
- Un seul test : `venv/bin/python -I tools/run.py $PWD/tools /chemin/vers/ClaraComboPoints test34.lua`.
- Les harnais d'un module (mock plus permissif, un module à la fois) :
  `venv/bin/python -I ui_lea_run.py tools/<module>_harness.lua /chemin/vers/ClaraComboPoints`
  (Leatrix Plus : `tools/lea_harness_clara.lua` sur le dossier `Modules/LeatrixPlus`).
  ClassicUI (branche avec) : `run_cui.sh <dossier de la branche>`, mémoire limitée.

## Règle : WoW Forever, jamais une autre version

Tout ce que le faux jeu simule est **WoW Forever** (client 1.60.1, `GetBuildInfo` → `"1.60.1"`, interface 16001),
jamais WoW Classic ni WoW Retail. Ses chiffres viennent de l'interface de Forever (`Blizzard_APIDocumentationGenerated`,
`Blizzard_ProjectConstants`…) :

- le projet : `WOW_PROJECT_ID = WOW_PROJECT_CAMELOT = 18` (`Camelot\ProjectConstants.lua`, chargé pour le type de jeu
  camelot), jamais 1 (Retail) ni 2 (Classic) ;
- les sacs et la banque (`Enum.BagIndex`) : -1 est le **trousseau de clés**, 0 à 4 les sacs, 5 le sac de composants,
  **6 à 14 les onglets de la banque du personnage**, 15 à 23 ceux de la banque du compte ; `Enum.BankType`
  (Character 0, Account 2) ; `C_Bank.FetchPurchasedBankTabData` pour les onglets achetés. Pas de `BANK_CONTAINER`
  ni de `NUM_BANKBAGSLOTS`, qui n'existent pas sur Forever ;
- les composants d'artisanat : `Enum.CraftingReagentType` (Modifying 0, Basic 1, Finishing 2, Automatic 3) et le
  formulaire de recette qui garde `self.reagentSlots[type]`.

Un test qui simule un autre client ne le fait que pour vérifier que Clara **refuse** de s'y lancer (les harnais
`notForever`, test34). Un module absent d'une édition (sans, avec, Light) fait dire au test « (no … in this version) »
et 0 échec ; il n'est jamais compté comme une erreur connue.

## Les références de la suite

`tools/runcmp.sh <dossier ClaraComboPoints> <fichier de référence>` lance toute la suite et n'affiche que ce qui
diffère de la référence (`NOW` : maintenant, `WAS` : avant). Les références des trois éditions sont **vides** :
aucun test n'échoue. Toute ligne `NOW` est donc un vrai problème, jamais une erreur « connue » qu'on laisse passer.

`tools/runerr.sh <dossier ClaraComboPoints>` relance chaque test et nomme ceux dont la sortie contient une erreur
(`ERR`, `ERROR`, une erreur Lua, une pile d'appels), même quand le test ne compte aucun échec : une erreur avalée par
le gestionnaire d'erreurs du faux jeu est un problème aussi.

## Contenu

- `tools/wowmock.lua` : le faux jeu (cadres, événements, options, menus, combat).
  Les événements arrivent aux cadres dans l'ordre où chacun s'est inscrit à un premier événement, le même à chaque
  lancement (jamais l'ordre interne d'une table Lua, qui change d'un lancement à l'autre). Les appels différés
  (`C_Timer.After`) attendent dans `MOCK.timers` : un test qui attend l'effet d'un événement les fait tous passer,
  pas seulement le premier (un autre module peut en avoir mis un avant).
- `tools/test*.lua` : les scénarios, un par fonction de l'addon.
- `tools/*_harness.lua` : les harnais des modules intégrés.
- `tools/render.*`, `tools/prof_*`, `tools/bench*` : rendus d'images et mesures de performance.
- `apply_locale_delta.py`, `unused_keys.py` : outils de report des traductions entre branches.
- `usage_stats.py` : compte des tokens d'une session Claude Code à partir de son historique.

Ces tests ne remplacent pas le jeu : ils prouvent que le code se charge et réagit comme prévu à ce
qui est simulé, pas le rendu à l'écran ni le comportement face aux vraies données du jeu.

## Zip à télécharger (`tools/publish_zip.sh`)

Après chaque push de l'édition sans : `bash tools/publish_zip.sh <dossier de l'édition sans>` construit le zip de la
branche `Clara-Combo-Points-sans-ClassicUI` telle qu'elle est sur GitHub (ses fichiers à la racine, le dossier
`ClaraComboPoints` compris : on l'extrait directement dans `Interface\AddOns`) et le pousse seul sur la branche
`Telechargement` (un seul commit, remplacé à chaque fois). Lien fixe :
https://github.com/Melbeline/Clara-Combo-Points/raw/Telechargement/Clara-Combo-Points-sans-ClassicUI.zip

Pour l'addon autonome ClassicFriendsList : `bash tools/publish_zip.sh <clone de ClassicFriendsList> main
ClassicFriendsList.zip`, lien fixe https://github.com/Melbeline/ClassicFriendsList/raw/Telechargement/ClassicFriendsList.zip

## Rares de RareScanner (`tools/rs`)

Pour mettre à jour la liste des rares de Clara depuis une nouvelle version de RareScanner pour WoW Forever (archive
extraite dans un dossier à part, jamais exécutée) :
- `venv/bin/python -I tools/rs/dump_safe.py <RareScanner/Tables/NpcInfoTables.lua> npcs.json` : ses PNJ (numéros, noms,
  coordonnées), lus dans un Lua sans accès au système ;
- `venv/bin/python -I tools/rs/questiedb_npcs.py <QuestieDB .toc> qdb_npcs.json` : les PNJ de QuestieDB pour Forever (rang,
  niveaux, zones, noms français et allemands), lus dans ses métadonnées ;
- `venv/bin/python -I tools/rs/add_rares.py <Rares.lua> qdb_npcs.json nouveaux.json` : ajoute à `Rares.lua` ceux qui
  n'y sont pas, avec leurs noms français et allemands de QuestieDB ;
- `venv/bin/python -I tools/rs/spots.py <NpcInfoTables.lua> <Rares.lua> RareSpots.lua <version>` : refait `RareSpots.lua`
  (la version de RareScanner va dans son en-tête). Un rare que RareScanner a retiré mais que QuestieDB dit encore rare
  (Magister Hawkhelm, Lady Sesspira, Master Feardred depuis 1.60.1.21) garde ses lignes : les remettre à la main.
