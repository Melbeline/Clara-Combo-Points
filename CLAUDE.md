# Clara Combo Points : consignes pour Claude

Claude Code lit ce fichier au début de chaque session. Il résume les règles et l'état du projet tels qu'ils ont été
fixés avec l'utilisateur dans la session d'origine (`session_0162WuDx3Ad8GZevQkiH34b7`, d'octobre à décembre 2026).
Pour un détail qui manque ici, cette session peut se relire avec l'outil `list_events` (serveur claude-code-remote) ;
elle est très longue : y chercher un passage précis plutôt que tout lire.

## Règles de l'utilisateur

- Répondre en **français**, simplement, sans jargon.
- Tout concerne **WoW Forever** (client 1.60.1, interface 16001, `WOW_PROJECT_ID` 18 « Camelot ») : jamais WoW Classic,
  jamais WoW Retail. Vérifier chaque fonction du jeu dans le code d'interface de Forever (dépôt `Gethe/wow-ui-source`,
  branche `forever`), jamais de mémoire.
- **Terminer complètement tout ce qui est commencé**, à chaque demande, sauf si l'utilisateur demande expressément le
  contraire. Continuer jusqu'à ce que tout soit fini, vérifier les régressions.
- **Jamais de pull request.** Pousser directement sur les branches ci-dessous.
- Ne pas corriger les addons qui ne sont pas à Clara : dire à l'utilisateur quels sont les conflits. Une erreur de
  Questie : ne rien faire.
- Ne jamais réutiliser le code de **Baganator** (pas de licence, son auteur interdit la réutilisation).
- Aucun addon n'envoie de message tout seul à quelqu'un, n'invite au hasard ni ne parle à des inconnus.
- Ne jamais demander de coller une clé ou un mot de passe dans le chat.
- Le dépôt est **public** : aucune donnée personnelle de l'utilisateur, aucun identifiant de modèle dans ce qui est
  poussé.
- Une idée de l'utilisateur marquée « on en discute d'abord » ne s'écrit qu'après son accord.
- Après chaque push de l'édition sans, publier son zip (fichiers à la racine, à extraire directement dans
  `Interface\AddOns`) : depuis `tests/`, `bash tools/publish_zip.sh <dossier de l'édition sans>` (branche
  `Telechargement`, un seul commit remplacé à chaque fois ; les releases et GitHub Actions sont refusés à la session).
  La **dernière ligne** de la réponse est alors ce lien :
  https://github.com/Melbeline/Clara-Combo-Points/raw/Telechargement/Clara-Combo-Points-sans-ClassicUI.zip
- De même pour l'addon autonome ClassicFriendsList, après chaque push sur sa branche `main` :
  `bash tools/publish_zip.sh <clone de ClassicFriendsList> main ClassicFriendsList.zip`, puis son lien en dernière
  ligne : https://github.com/Melbeline/ClassicFriendsList/raw/Telechargement/ClassicFriendsList.zip

## Données partagées entre comptes

- Les données de Clara (courrier, or, banque, amis, messages gardés, métiers sauvegardés…) ne vont **qu'aux comptes de
  l'utilisateur** : ICKSTU, WANJ et les dossiers Battle.net `101896528#1` à `#6`. MAYAMAS n'est pas à lui.
- Seules exceptions : les scans de l'hôtel des ventes (prix) et FriendsXP (avec les joueurs Clara du groupe).
- Un ami de l'utilisateur joue sur son propre compte depuis le même ordinateur : ce compte ne reçoit **rien** d'autre
  que les prix de l'hôtel des ventes, quoi qu'il arrive. Côté jeu : `OwnAccount` dans `Modules/Sync/Sync.lua`. Côté
  Windows : `$OwnFolders` et `$OwnBattleNet` dans `Synchro/ClaraSync.ps1` ; l'utilisateur relance `Installer.bat`
  après chaque changement du script.
- La vérification « en ligne » de la liste d'amis (chuchotements cachés) reste telle quelle : choix de l'utilisateur.

## Éditions et branches

Un seul dépôt, `Melbeline/Clara-Combo-Points` :

| Branche | Contenu |
|---|---|
| `Clara-Combo-Points-sans-ClassicUI` | édition « sans », la plus complète : on y travaille d'abord |
| `Clara-Combo-Points-avec-ClassicUI-prive` | la même avec ClassicUI intégré |
| `Clara-Combo-Points-Light` | édition légère : ni Sync, Prices, Leatrix Plus, DynamicCam, XToLevel, journal de quêtes, Sniper, LFG Forever, Luna, Reverse Engineering ni BankView |
| `main` | toujours égale à Light (`git push origin HEAD:main` depuis Light) |
| `claude/wow-forever-rogue-addon-eq4k8j` | l'environnement de test (`tests/`) |
| `Telechargement` | le zip de l'édition sans, prêt à extraire (`tools/publish_zip.sh`) |

- Ordre : sans → avec → Light → main, puis la branche des tests si des tests ont changé.
- `Core.lua` et `Locales.lua` diffèrent d'une édition à l'autre : reporter les changements, ne pas copier le fichier.
  `Sync.lua`, `Prices.lua`, `NetWatch.lua` et `Perf.lua` sont identiques là où ils existent.
- Chaque texte visible a ses trois langues dans `Locales.lua` (anglais, français, allemand).
- Le `README.md` de chaque édition décrit les fonctions : le tenir à jour.
- Commits : `git -c user.name=Claude -c user.email=noreply@anthropic.com commit`, un titre en anglais, une ligne vide,
  le corps, puis les lignes d'attribution que donne la session.
- Addons autonomes (dépôts séparés de Melbeline) : ClassicFriendsList, ClassicQuestLog, Fish (Easy Fishing),
  MinimapDrawer (privé), WaterShieldTracker-Forever.
- GitHub : seul `gh api` (REST) marche ; `gh pr`, `gh issue` et GraphQL sont refusés.

## Tests (hors jeu)

- `tests/` sur la branche `claude/wow-forever-rogue-addon-eq4k8j` : un faux WoW Forever en Lua 5.1 (lupa). Mode
  d'emploi complet : `tests/README.md`. Pour l'avoir à côté d'une édition :
  `git fetch origin claude/wow-forever-rogue-addon-eq4k8j && git worktree add ../clara-tests FETCH_HEAD`.
- Le script d'installation de l'environnement « Clara (addons WoW Forever) » prépare `/opt/clara-test/venv` (lupa,
  pillow) et `/opt/clara-test/wow-ui-source` (code d'interface de Forever). Les scripts attendent `tests/venv` :
  `ln -s /opt/clara-test/venv tests/venv`.
- `tests/fullenv/apidoc.lua` n'est pas dans le dépôt : le refaire avant la première suite, depuis `tests/` :
  `venv/bin/python -I fullenv/extract_apidoc.py /opt/clara-test/wow-ui-source/Interface/AddOns/Blizzard_APIDocumentationGenerated fullenv/apidoc.lua`
  (sans lui, tous les tests s'arrêtent sur « cannot open …/apidoc.lua »).
- Un test, depuis `tests/` : `venv/bin/python -I tools/run.py $PWD/tools <dossier ClaraComboPoints> test34.lua`.
- Toute la suite, 4 tests à la fois : `bash tools/runpar.sh <dossier ClaraComboPoints> <dossier de sortie>`. Toujours
  donner le dossier de sortie (la valeur par défaut est un ancien dossier). N'affiche que les tests qui ne passent pas,
  puis `finished`.
- Durée réelle : environ 6 minutes pour les 3 éditions (1 à 4 minutes chacune). Les lancer au premier plan, l'une
  après l'autre, et regarder le résultat dès qu'elles ont fini (chacune affiche `finished`) : ne jamais attendre au
  hasard ni annoncer une durée estimée à l'utilisateur. Une fois tout passé, pousser tout de suite.
- **Les suites complètes des 3 éditions doivent passer sans aucun échec avant de pousser l'addon.** Un fichier hors de
  l'addon (test, script) peut être poussé après son propre test.
- Seules erreurs acceptées : les actions bloquées de `Fishing.lua` lignes 34 et 35 dans test246 et test247 (un
  /reload en combat).
- Le faux jeu ignore la durée des minuteries (elles passent dans l'ordre) et `GetTime` n'avance pas avec elles.
- Chaque nouvelle fonction a son test (`testN.lua`, numéro suivant). Les addons autonomes ont les leurs (`cfl*`,
  `cql*`, `wst*`, `mmd*`), lancés avec le même `run.py` sur le dossier de l'addon autonome.
- Rien n'est vu dans le vrai jeu : toujours dire à l'utilisateur ce qu'il doit vérifier en jeu. Dans le jeu,
  `/cl souris` donne un rapport de diagnostic qu'il colle dans le chat ; aussi `/cl net`, `/cl perf`, `/cl sync`.
- À chaque nouveau build de Forever : `tools/make_forever_code.py` et `tools/make_forever_tables.py` (arguments en
  tête de chaque script) régénèrent `forever_code.lua` et `forever_tables.lua` depuis `wow-ui-source`.

## Sources et accès réseau

- **wago.tools** : les tables du jeu de WoW Forever (produit `wowf`), par exemple les plafonds des métiers.
- **warcraft.wiki.gg** : documentation des fonctions du jeu.
- **api.curseforge.com** : la clé est un secret réseau de l'environnement, ajouté par le proxy dans l'en-tête
  `x-api-key`. Le site www.curseforge.com refuse les robots : passer par l'API.
- **Wowhead** refuse les robots (réponse vide) : ne pas contourner.
- **worldofwarcraft.blizzard.com**, **us.forums.blizzard.com**, **eu.forums.blizzard.com** : notes de patch, forums.
- Archives téléchargées : jamais exécutées, extraites dans un dossier à part, Python avec `-I`.

## Rares (RareScanner)

Les scripts de `tests/tools/rs` (voir `tests/README.md`) mettent à jour `Rares.lua` et `RareSpots.lua` depuis
RareScanner pour Forever et QuestieDB. Les rares amicaux pour une faction (`ns.RARE_FRIENDLY` dans `Rares.lua` :
Reginald Holmsby pour l'Alliance, Mosh'gra pour la Horde) ne sont jamais signalés à cette faction.

## En attente (au 17 décembre 2026)

- Dernière version de RareScanner intégrée : 1.60.1.23 (QuestieDB pour Forever : 1.1.15).
- L'utilisateur doit relancer `Installer.bat` avant de se connecter sur le compte de son ami.
- Journal de quête (`QuestTrace.lua`, `/cl quete`) ajouté pour le blocage des barres en druide pendant la quête The Great Windborne Cat Spirit (98404) : quand l'utilisateur confirme que ce bug est résolu, lui **rappeler** qu'on peut rendre ce journal inactif en arrière-plan (sa demande).
- Idée de l'utilisateur **en attente** (« on en discute d'abord », rien codé) : une liste « Mes personnages » à part, même apparence que la
  liste d'amis, faite des Main/alt (niveau > 3) de ses comptes, avec présence par messages (bonjour à la connexion, au revoir à la
  déconnexion, battement de cœur entre connectés, un seul personnage par compte cherché), la liste d'amis normale inchangée pour les
  autres. Deux questions posées : ses personnages déjà dans la liste d'amis (déplacés ou dans les deux ?) et le délai hors ligne sans
  nouvelles (2 minutes ?).
- Tâches programmées : « Entretien hebdo Clara Combo Points » (jeudi 0 h 01, heure de Paris) et « Patch US WoW
  Forever (mardi) » ouvrent chacune une nouvelle session à chaque fois. Un seul travail sur Clara à la fois : deux
  sessions qui poussent sur les mêmes branches en même temps se gênent.
