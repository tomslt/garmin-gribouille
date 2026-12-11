# Vérifications — état au 11 décembre 2026

## 0. Compilation officielle : réussie

| | |
|---|---|
| SDK | Connect IQ **9.3.1** (installé avec le SDK Manager), profil officiel **Forerunner 265** (`fr265`) |
| Compilateur | `monkeybrains.jar` du SDK (= `monkeyc`), Java 11, vérificateur de types au niveau par défaut |
| Commande | `monkeyc -d fr265 -f monkey.jungle -o bin/Gribouille.prg -y developer_key.der -w` |
| Résultat | **BUILD SUCCESSFUL**, 0 erreur, `bin/Gribouille.prg` = 139 996 octets |
| Avertissements corrigés | « No supported languages » (langue `fre` ajoutée au manifeste), icône de lancement 70 × 70 au lieu de 60 × 60 (refaite) |
| Avertissements restants | 43 × « Cannot determine if container access is using container type » : le vérificateur de types ne connaît pas le contenu des tableaux non typés (`items[i]`, `strokes[k]`…). Sans effet à l'exécution. |

Correctif nécessaire pour compiler : `monkey.jungle` précise maintenant `base.sourcePath = source` et
`base.resourcePath = resources` (sinon le compilateur ramasse aussi les fichiers `.mc` d'exemple d'un
SDK copié dans le dossier du projet).

Avant cette compilation, le projet avait déjà été vérifié de quatre façons indépendantes, détaillées
ci-dessous ; elles restent utiles car elles mesurent des choses que le compilateur ne voit pas
(rendu, Always-On, nombre d'opérations).

## 1. Ce qui a été vérifié sans le SDK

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

## 2. Limites de ces vérifications

L'interpréteur n'est pas la machine virtuelle Garmin. Le vérificateur de types du compilateur est
désormais passé (voir § 0), mais l'interpréteur ne remplace pas :
- le **rendu réel** de l'anti-aliasing Garmin (épaisseurs et cercles à ±1 px près),
- la **mesure exacte** de la mémoire (limite cadran : 128 Ko) et du watchdog,
- le comportement réel des **capteurs, de la météo et du menu Personnaliser**.

## 3. À vérifier dans le simulateur Garmin (profil Forerunner 265)

1. [x] Compilation sans erreur avec le SDK 9.3.1 (§ 0).
2. [ ] Lancement : le cadran s'affiche, pas d'erreur dans la console
       (sur Mac : double-clic sur `Lancer dans le simulateur.command`).
3. [ ] Plusieurs heures (réglage de l'heure du simulateur) : 1:05, 10:42, 12:00, 23:59, 0:00 ; format 12 h / 24 h.
4. [ ] Changement de minute : nouveau dessin sans clignotement.
5. [ ] Mode basse consommation (*Settings › Sleep Mode*, et *Display Mode* pour l'Always-On) :
       heure réduite qui alterne haut / bas, aucun avertissement anti-marquage (burn-in),
       carte de chaleur propre (*File › View Screen Heat Map*).
6. [ ] Sortie de veille : nouvelle composition.
7. [ ] Données simulées (activité, FC, météo) puis absentes : valeurs puis `--`.
8. [ ] Réglages : *File › Edit Persistent Storage* (propriétés) et le menu Personnaliser (*Settings › Trigger App Settings*).
9. [ ] Mémoire (*File › View Memory*) : pic bien en dessous de 128 Ko.
10. [ ] Profileur / watchdog : aucune erreur « Code Executed Too Long ».

## 4. À vérifier sur la Forerunner 265

1. [ ] Installation par `GARMIN/APPS` et activation du cadran.
2. [ ] Lisibilité en plein soleil et de nuit.
3. [ ] Lever du poignet : nouveau dessin à chaque fois.
4. [ ] Mode « Toujours activé » de l'écran (réglages d'affichage de la montre) : l'écran reste allumé.
5. [ ] Pas, calories, FC, météo cohérents avec les écrans Garmin.
6. [ ] Menu *Personnaliser* : chaque option s'applique au retour sur le cadran.
7. [ ] Autonomie sur 24-48 h comparée à un cadran Garmin d'origine.
