# Gribouille — l'heure dessinée au feutre (Garmin Forerunner 265)

Cadran **Connect IQ** (Monkey C) pour la **Garmin Forerunner 265** (écran rond AMOLED 416 × 416, API 5.2).
L'heure est écrite comme par un enfant de quatre ans avec des feutres : chaque chiffre est **tracé à la volée
par un moteur procédural** et **redessiné à chaque minute et à chaque lever de poignet**. Aucune police n'est utilisée.

![Gribouille dans le simulateur Garmin](docs/images/simulateur.png)

*Captures du simulateur officiel Connect IQ, profil Forerunner 265.*

> Projet personnel inspiré du cadran « CIAO CIAO » de Valerio Sommella. Le code, les squelettes de chiffres
> et les icônes sont entièrement originaux : aucun élément de l'application d'origine n'est repris.

---

## Fonctionnalités

| | |
|---|---|
| **Heure** | 4 chiffres (ou 3) dessinés au feutre, une couleur par chiffre, séparateur en deux points de couleurs différentes. Format 12 h / 24 h. |
| **Moteur de dessin** | Bibliothèque de chiffres 0–9 avec variantes (1 avec ou sans drapeau, 4 ouvert ou en L, 8 en bonhomme de neige ou d'un seul trait…), tracés polygonaux irréguliers, tremblement de la main, taille / inclinaison / décalage tirés au sort, épaisseur variable d'un trait à l'autre. |
| **Infos** | En haut : pas + température (icône météo selon les conditions, lune la nuit). En bas : calories + fréquence cardiaque. Icônes dessinées à la main. |
| **Données honnêtes** | Une donnée indisponible affiche `--` (et `?` à la place de l'icône météo). Rien n'est jamais simulé. |
| **Always-On** | Conforme aux règles AMOLED de Garmin (luminance < 10 %, aucun pixel allumé plus de 3 min). |
| **Réglages** | 11 options modifiables **sur la montre**, même installé à la main. |
| **Autonomie** | Aucune animation, aucun timer. Les tracés ne sont recalculés qu'aux changements (minute, poignet, valeur affichée). |

## Réglages (sur la montre : maintenir UP › Cadran › Gribouille › Personnaliser)

| Option | Choix |
|---|---|
| Pas, Météo, Calories, Fréquence cardiaque | afficher / masquer |
| Couleurs | Feutres (vert, jaune, cyan, violet, corail, orange) · Chaud · Froid · Bleu · Blanc |
| Irrégularité | Sage · Normal · Gribouillis |
| Taille de l'heure | Petite · Moyenne · Grande |
| Format de l'heure | Comme la montre · 12 h · 24 h |
| Unité de température | Comme la montre · Celsius (°C) · Fahrenheit (°F) |
| Nouveau dessin au poignet | oui / non |
| Nouveau dessin chaque minute | oui / non |

![Réglages](docs/images/reglages.png)

![Unité de température dans le menu de la montre (simulateur Garmin)](docs/images/reglages-temperature.png)

---

## Compiler et installer

### 1. Outils (une seule fois, sur Mac ou PC)

1. **Java** (JDK 17 ou plus récent, par exemple Temurin) : le compilateur Monkey C en a besoin.
2. **Connect IQ SDK Manager** : <https://developer.garmin.com/connect-iq/sdk/>. Connecte-toi avec ton compte Garmin,
   télécharge le **dernier SDK**, puis dans l'onglet *Devices* la **Forerunner 265**.
3. **Visual Studio Code** + extension **Monkey C** (éditeur Garmin), puis `Monkey C: Verify Installation`.
4. **Clé développeur** : `Monkey C: Generate a Developer Key` dans VS Code (ou, en ligne de commande) :
   ```bash
   openssl genrsa -out developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt
   ```
   Garde ce fichier hors du dépôt (il est ignoré par `.gitignore`).

### 2. Compiler le fichier `.prg`

- **VS Code** : ouvrir le dossier du projet › `Monkey C: Build for Device` › `fr265`.
- **Terminal** (le dossier `bin` du SDK dans le PATH) :
  ```bash
  monkeyc -d fr265 -f monkey.jungle -o bin/Gribouille.prg -y /chemin/vers/developer_key.der -r
  ```
  `-r` produit la version pour la montre, sans informations de débogage (32 Ko au lieu de 140 Ko).

### 3. Tester dans le simulateur

- **Mac, sans rien taper** : une fois `bin/Gribouille.prg` compilé, double-clic sur
  **`Lancer dans le simulateur.command`**. Il retrouve le SDK actif, ouvre le simulateur s'il est fermé,
  charge le cadran et le **recharge tout seul à chaque nouvelle compilation** tant que sa fenêtre reste
  ouverte (sortie copiée dans `_sdk/lanceur.log`). Il lui faut Java : celui du Mac, ou un Java portable
  (Temurin) décompressé dans `_sdk/jre`. Si macOS bloque le script, clic droit › Ouvrir.
- **VS Code** : `Run › Run Without Debugging`, choisir la Forerunner 265.
- **Terminal** : lancer `connectiq` (le simulateur), puis `monkeydo bin/Gribouille.prg fr265`.

La liste des points à contrôler est dans [docs/TESTS.md](docs/TESTS.md).

### 4. Installer sur la montre

La Forerunner 265 se connecte en **MTP** (elle n'apparaît pas comme une clé USB).

- **Mac** : installe [OpenMTP](https://openmtp.ganeshrvel.com/), **quitte complètement Garmin Express**
  (y compris l'icône de la barre de menus), branche la montre.
- **Windows** : l'Explorateur affiche directement la montre.

Copie `Gribouille.prg` dans **`GARMIN/APPS`**, débranche, puis sur la montre :
**maintenir UP › Cadran › Gribouille › START › Appliquer**. Le fichier disparaît du dossier après
installation : c'est normal.

Pour le désinstaller : Garmin Express (les cadrans installés à la main ne se suppriment pas depuis
l'application téléphone).

---

## Architecture

```
manifest.xml                 cible fr265, type watchface
monkey.jungle
resources/
  strings/strings.xml        textes (français)
  settings/properties.xml    valeurs par défaut des réglages
  settings/settings.xml      réglages côté téléphone / simulateur
  drawables/                 icône
source/
  GribouilleApp.mc           point d'entrée, menu de réglages, onSettingsChanged
  GribouilleView.mc          cycle de vie (haute / basse conso, poignet), cache, dessin
  Composer.mc                mise en page : tailles, contraintes de l'écran rond, couleurs, Always-On
  Glyphs.mc                  squelettes des chiffres 0-9, « : », « ° », « - »
  Icons.mc                   icônes dessinées + table météo (conditions Garmin 0-53)
  Sketch.mc                  construction des traits : tremblement, arcs irréguliers
  Ink.mc                     lissage (Chaikin) et dessin drawLine + fillCircle anti-aliasé
  Rng.mc                     générateur pseudo-aléatoire déterministe
  Palette.mc                 couleurs
  Prefs.mc                   lecture / écriture des réglages
  DataSource.mc              pas, calories, FC, météo (null si indisponible)
  SettingsMenu.mc            menu Menu2 « Personnaliser »
tools/preview/               moteur de référence Python (aperçus, vérification Always-On)
tools/verify/                vérifications sans SDK (syntaxe, analyse statique, exécution du code Monkey C)
```

**Principe** : une *graine* (nombre aléatoire) décide de tout le dessin. Elle change à chaque minute et à chaque lever
de poignet. Chaque case (position + caractère) a sa propre graine dérivée : si seule la fréquence cardiaque passe de
62 à 63, seul le « 3 » est redessiné.

**Ajouter une option** : une propriété dans `properties.xml`, une entrée dans `settings.xml`, une variable + une ligne
dans `Prefs.load()`, une ligne dans `SettingsMenu`.

## Choix techniques et limites

- **Always-On** : l'heure seule, réduite et en traits fins, alterne chaque minute entre une position haute et une
  position basse qui ne se chevauchent jamais. C'est ce qui garantit la règle « aucun pixel allumé plus de 3 minutes »
  (vérifié sur 60 minutes simulées : 1 minute maximum, luminance ≤ 2 % ; puis par la simulation 24 h du
  simulateur Garmin : aucun marquage détecté, luminance de crête 1 %).
- **Réglages depuis le téléphone** : Garmin ne les propose que pour les cadrans installés depuis le Connect IQ Store.
  Installé à la main, Gribouille se règle donc sur la montre (menu *Personnaliser*), ce qui est prévu pour.
- **Météo** : relue une fois par minute, fournie par le téléphone (Garmin Connect). Sans données : `?` et `--°`.
- **Calories** : total du jour tel que l'affiche Garmin (métabolisme de base compris).
- **Fréquence cardiaque** : valeur du capteur, sinon dernier échantillon valide.
- **Mémoire et calcul** : dans le simulateur officiel, 30,5 Ko utilisés (pic 36,6 Ko) sur les 123,8 Ko
  disponibles, et aucune alerte du watchdog, y compris pendant une simulation de 24 h en Always-On.

## Vérifications

**État** : le projet compile sans erreur avec le SDK Connect IQ 9.3.1 et fonctionne dans le simulateur
officiel (profil Forerunner 265) : affichage, Always-On sans risque de marquage, menu de réglages, météo,
unités, 12 h / 24 h, mémoire et watchdog. Reste à le valider sur la vraie montre.
Détails dans [docs/TESTS.md](docs/TESTS.md).
