# Vérifications — état au 11 décembre 2026

## 0. Compilation officielle : réussie

| | |
|---|---|
| SDK | Connect IQ **9.3.1** (installé avec le SDK Manager), profil officiel **Forerunner 265** (`fr265`) |
| Compilateur | `monkeybrains.jar` du SDK (= `monkeyc`), Java 11, vérificateur de types au niveau par défaut |
| Commande | `monkeyc -d fr265 -f monkey.jungle -o bin/Gribouille.prg -y developer_key.der -w` |
| Résultat | **BUILD SUCCESSFUL**, 0 erreur, version debug = 139 996 octets |
| Version pour la montre | même commande avec `-r` (sans informations de débogage) : **BUILD SUCCESSFUL**, `bin/Gribouille.prg` = 32 316 octets (32 748 octets depuis l'ajout de l'unité de température, § 1 bis) |
| Avertissements corrigés | « No supported languages » (langue `fre` ajoutée au manifeste), icône de lancement 70 × 70 au lieu de 60 × 60 (refaite) |
| Avertissements restants | 43 × « Cannot determine if container access is using container type » : le vérificateur de types ne connaît pas le contenu des tableaux non typés (`items[i]`, `strokes[k]`…). Sans effet à l'exécution. |

Correctif nécessaire pour compiler : `monkey.jungle` précise maintenant `base.sourcePath = source` et
`base.resourcePath = resources` (sinon le compilateur ramasse aussi les fichiers `.mc` d'exemple d'un
SDK copié dans le dossier du projet).

## 1. Tests dans le simulateur officiel Connect IQ : réussis

Simulateur du SDK 9.3.1, profil **Forerunner 265 (API 5.2.0)**, le 11 décembre 2026. Cadran chargé avec
`monkeydo` (via `Lancer dans le simulateur.command`), en version debug puis en version release.

![Captures du simulateur](images/simulateur.png)

| Test | Comment | Résultat |
|---|---|---|
| Lancement | `monkeydo bin/Gribouille.prg fr265` | cadran affiché, aucune erreur dans la console |
| Mémoire | *File › View Memory* | **30,5 Ko / 123,8 Ko**, pic **36,6 Ko** (release ; 38,3 Ko en debug), code 14,8 Ko, aucune allocation de ressource par `onUpdate` |
| Watchdog | toute la session (≈ 1 600 appels à `onUpdate`, dont 1 440 recompositions pendant la simulation 24 h) | aucune erreur « Code Executed Too Long » |
| Profileur | *File › View Profiler* | composition de l'heure ≈ 1,7 ms en moyenne, dessin ≈ 16 ms (temps du simulateur sur Mac : indicatif, la montre est plus lente) |
| Changement de minute | horloge réelle | nouveau dessin à chaque minute (2:46, 2:47, 2:48…) |
| Always-On | *Settings › Display Mode › Always-On* | heure seule, réduite, traits fins atténués ; position basse aux minutes impaires, haute aux minutes paires ; nouveau dessin chaque minute |
| Anti-marquage | *File › View Screen Heat Map* › simulation 24 h | « **no screen burn-in detected** », luminance de crête **1,00 %** (limite Garmin : 10 %) |
| Lever de poignet | retour en *High Power* | nouvelle composition complète |
| Menu Personnaliser | *Settings › Trigger App Settings*, boutons simulés | titre « Gribouille », libellés français ; *Pas* masqué, *Couleurs* → Chaud, *Irrégularité* → Gribouillis, appliqués dès le retour sur le cadran |
| 12 h / 24 h | *Settings › Time Display* | 2:46 puis 14:53 ; les 4 chiffres tiennent dans le cercle |
| Heure imposée | *Simulation › Time Simulation* | 10:42 (comme la capture de CIAO CIAO), puis 10:43, 10:44… |
| Unités | *Settings › Units Display* | 61° en impérial, 16° en métrique |
| Météo | *Settings › Set Weather* | partiellement nuageux 16 °C : soleil + nuage ; neige −4,6 °C : icône neige et « −5° » ; données indisponibles : « ? » et « --° ». Changement visible à la minute suivante (météo relue une fois par minute) |
| Fréquence cardiaque | capteur simulé | 80 |
| Pas, calories | valeurs du simulateur | 0, la valeur que renvoie le simulateur. Valeurs non nulles **non testées ici** : le tableau *Set Activity Monitor Info* n'a pas pu être modifié à distance (elles l'ont été dans le mini-simulateur, § 2 d) |
| Version release | `monkeyc … -r` | BUILD SUCCESSFUL, 32 316 octets, même comportement |

Résultats bruts : [mémoire](images/simulateur-memoire.png) · [anti-marquage](images/simulateur-burn-in.png).

## 1 bis. Mise à jour du 12 décembre 2026 : réglage « Unité de température »

Nouveau choix dans *Personnaliser* : Comme la montre · Celsius (°C) · Fahrenheit (°F). La météo est relue
dès qu'un réglage change, sans attendre la minute suivante.

![Unité de température](images/reglages-temperature.png)

| Test | Résultat |
|---|---|
| Mini-simulateur (`npm run simulation`) | menu à 11 options ; le choix passe de Comme la montre à Celsius (°C) puis Fahrenheit (°F) ; montre en métrique et °F forcé : −4,6 °C donne 24° ; montre en impérial et « comme la montre » : 20 °C donne 68° ; montre en impérial et °C forcé : 20°, dans la même minute |
| Compilation SDK 9.3.1 (`-r`) | BUILD SUCCESSFUL, 32 748 octets, mêmes 43 avertissements de type |
| Simulateur officiel (FR265) | libellés « Celsius (°C) » et « Fahrenheit (°F) » bien affichés ; simulateur en métrique et °F forcé : 61° ; simulateur en impérial et °C forcé : 16° ; changement visible dès le retour sur le cadran ; mémoire 32,0 Ko |
| Montre | nouvelle version copiée dans GARMIN › Apps avec OpenMTP |

## 2. Ce qui avait été vérifié avant le SDK

Ces vérifications restent utiles : elles mesurent des choses que le simulateur ne montre pas
directement (parité exacte du rendu, durée d'allumage de chaque pixel, nombre d'opérations).

### a. Syntaxe — les 12 fichiers `.mc`
Analyseur Monkey C open source (`@markw65/prettier-plugin-monkeyc`) : **12/12 fichiers valides**.
Commande : `cd tools/verify && npm install && npm run syntaxe`.

### b. Analyse statique
Script `tools/verify/static_check.mjs` sur l'arbre syntaxique : symboles non déclarés, nombre
d'arguments de chaque appel entre nos modules et classes, variables redéclarées dans une même
fonction (le compilateur peut le refuser), liste des API Toybox employées. **Aucun problème.**
Chaque API utilisée a été vérifiée dans la documentation officielle (niveau d'API ≤ 5.2) :
`Dc.setAntiAlias` (3.2), `drawLine`, `fillCircle`, `setPenWidth`, `Weather.getCurrentConditions` (3.2),
`Weather.getSunrise/getSunset` (3.3), `AppBase.getSettingsView` (3.2), `Application.Properties`,
`ActivityMonitor.getInfo / getHeartRateHistory`, `Activity.getActivityInfo`, `Menu2`, `ToggleMenuItem`,
`MenuItem`. Les API récentes sont protégées par des tests `has`.

### c. Exécution réelle du code Monkey C (parité avec le moteur de référence)
`tools/verify/mcinterp.mjs` est un mini-interpréteur du sous-ensemble Monkey C utilisé, avec la
sémantique de la montre : entiers 32 bits (division entière, débordement), flottants 32 bits.
Le vrai code de `source/` y est exécuté et comparé au moteur Python de `tools/preview` :

| Cas | Résultat |
|---|---|
| 54 compositions (heures variées × 3 irrégularités × 3 tailles × 2 palettes × normal/Always-On, lignes d'infos avec données absentes, températures négatives…) | **54/54 identiques au pixel près**, 0 erreur d'exécution |

Commande : `npm run parite`.

### d. Cycle de vie complet (mini-simulateur)
`tools/verify/simulate.mjs` exécute `GribouilleApp`, `GribouilleView` et le menu de réglages avec des
API Garmin simulées, et enregistre chaque appel de dessin. Images : `docs/images/simulation.png`.

| Scénario | Opérations évaluées* | Résultat |
|---|---:|---|
| 1er affichage (haute conso) | 95 300 | composition complète |
| Seconde suivante, rien ne change | 14 600 | aucun recalcul, simple redessin |
| FC 62 → 63 | 45 100 | seule la ligne du bas est recalculée, seul le « 3 » change de forme |
| Entrée en Always-On | 17 600 | heure réduite, position haute |
| Minute suivante en Always-On | 17 900 | position basse, nouveau dessin |
| Lever du poignet | 96 800 | nouvelle composition complète |
| Nouvelle minute en haute conso | 93 700 | nouveau dessin, pas mis à jour |
| Données indisponibles | 56 300 | `--` partout (météo relue à la minute suivante) |
| Neige, −4,6 °C | 84 600 | arrondi à −5, icône neige |
| Menu Personnaliser | — | 10 options, libellés français, choix cycliques, interrupteurs, retour |
| Après réglages (Froid, Gribouillis, 12 h, pas masqués) | 70 400 | appliqués au retour sur le cadran |
| Nuit, unité °F | 92 800 | 20 °C → 68°, icône lune |
| Blanc, taille Grande, ligne du bas masquée | 56 600 | heure recentrée et agrandie |
| Aucune info, Sage, 24 h | 23 800 | « 0:00 » plein écran |

\* Nœuds de l'arbre syntaxique évalués, ordre de grandeur des instructions de la machine virtuelle
Garmin. Limite (« watchdog ») de la FR265 : **240 000** par appel. Marge ≈ ×2,5 sur le pire cas.

### e. Règles Always-On AMOLED
`tools/preview/aod_check.py` simule 60 minutes d'Always-On pour 12 configurations
(3 irrégularités × 3 tailles, palette Blanc, avec et sans nouveau dessin par minute).

| Critère Garmin | Limite | Pire cas mesuré |
|---|---|---|
| Luminance totale | < 10 % | **1,9 %** |
| Pixels allumés | < 10 % | **3,1 %** |
| Durée maximale d'allumage d'un pixel | ≤ 3 min | **1 min** |

### f. Rendu
Aperçus 416 × 416 de toutes les configurations (`docs/images/`), comparés à la capture d'origine.

## 3. Ce que le simulateur ne garantit pas

Le simulateur exécute le vrai `.prg` avec les limites de la FR265 (mémoire, watchdog, règles AMOLED),
mais il tourne sur le processeur du Mac et avec des données simulées. Restent propres à la montre :
- la **vitesse réelle** de dessin et la **consommation de batterie**,
- l'aspect sur le **vrai écran AMOLED** (luminosité, lisibilité en plein soleil),
- les **vraies données** : pas et calories non nuls, FC du capteur, météo transmise par le téléphone.

## 4. À vérifier sur la Forerunner 265

1. [ ] Installation par `GARMIN/APPS` et activation du cadran.
2. [ ] Lisibilité en plein soleil et de nuit.
3. [ ] Lever du poignet : nouveau dessin à chaque fois.
4. [ ] Mode « Toujours activé » de l'écran (réglages d'affichage de la montre) : l'écran reste allumé.
5. [ ] Pas, calories, FC, météo cohérents avec les écrans Garmin.
6. [ ] Menu *Personnaliser* : chaque option s'applique au retour sur le cadran.
7. [ ] Autonomie sur 24-48 h comparée à un cadran Garmin d'origine.
