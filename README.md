# AMEDYST — Tâche joystick MEG

Application MATLAB/Psychtoolbox pour une tâche de pointage au joystick : baseline, adaptation avec rotation du curseur et comparaison des courbes de réponse.

## Prérequis

- MATLAB et Psychtoolbox.
- StimTemplate pour le planning et l'enregistrement des événements.
- Un joystick USB HID compatible avec `joymex2` sous Windows ou Linux, ou un Current Designs en série PJS/651 avec `serialport` (MATLAB R2019b ou plus récent). Une souris permet le débogage.
- Python 3 pour les vérifications statiques, facultatif.

## Installation

Dans MATLAB, se placer dans le dossier du projet, puis exécuter :

```matlab
setup_AMEDYST
setup_StimTemplate
```

`setup_AMEDYST` charge les chemins de la session. `setup_StimTemplate` utilise la copie locale lorsqu'elle existe et la télécharge sinon. Les instructions hors ligne sont dans le [guide d'installation](docs/installation.md).

## Utilisation

```matlab
AMEDYST_main
```

Par défaut, le menu sélectionne **Joystick → Série PJS / 651**, **COM4**, **57600 bauds** et les triggers sur **Port parallèle**.

1. Renseigner l'identifiant du participant, l'écran et le mode d'exécution. En Acquisition, le lancement attend un trigger TTL clavier ou série PJS.
2. Choisir **Joystick**, puis **USB HID JOY** ou **Série PJS / 651**. En série, sélectionner le port déjà connecté, conserver 57600 bauds et cliquer sur **Tester**. Dans **Calibration**, mesurer d'abord le centre avec la manette au repos (**Espace**), parcourir ensuite toute la course et valider avec **Échap**. Sélectionner le profil de réponse ; **Comparer les courbes du joystick** permet de visualiser et d'appliquer un profil linéaire ou exponentiel.
3. Sélectionner le contrebalancement et la sortie des triggers : désactivés, port parallèle, COM/Arduino ou les deux. La tâche ne comporte plus de récompense en points.
4. Cliquer sur **Lancer la session complete** : 16 essais de familiarisation, puis 8 blocs de 48 essais. Le planning reprend `UP_TO_Date` : pauses longues de 150 s, ordres C/D actualisés et cibles agrandies. FastDebug conserve 20 essais par bloc et des pauses longues de 15 s.

Le menu ne comporte plus les deux lancements de phase, les montants de récompense, les règles de score ni le signe manuel de rotation. Les chemins sont chargés automatiquement au lancement. Les données sont sauvegardées dans `data/<SubjectID>/`, en Acquisition comme en Debug. La touche **Échap** permet d'interrompre la tâche.

Le fichier `_behavior.csv` contient une ligne par tentative : conditions, temps de réaction et de mouvement, erreurs signées et absolues, statut et temps de retour/stabilisation. Le `.csv` sans suffixe reste la trajectoire continue. Le dictionnaire des mesures est dans le [protocole](docs/protocole.md).

## Organisation

```text
AMEDYST_main.m          Point d'entrée
setup_AMEDYST.m         Configuration des chemins MATLAB
setup_StimTemplate.m    Installation de StimTemplate
src/                   Interface, paramètres, tâches et classes graphiques
analysis/              Exports, résultats et préparation des données SPM
tools/                 Calibration du joystick
assets/images/         Images de l'expérience
docs/                  Documentation détaillée
tests/                 Tests MATLAB et vérifications Python
vendor/                Dépendances externes et binaires joymex2
data/                  Données locales des participants
```

## Tests

```matlab
setup_AMEDYST
addpath('tests')
test_project_paths
test_protocol
test_behavior
test_triggers
test_task_behavior
test_main_behavior
test_joystick
test_joystick_recenter
test_joystick_curves
test_joystick_curve_tool
test_pjs_decoder
test_joystick_serial_gui
```

Les tests de fenêtres nécessitent un affichage MATLAB. Les tests de ports virtuels et les vérifications Python sont décrits dans [tests/README.md](tests/README.md).

## Documentation

- [Installation et dépannage](docs/installation.md)
- [Déroulement de l'expérience](docs/protocole.md)
- [Calibration, recentrage et courbes du joystick](docs/joystick.md)
- [Branchement et configuration du joystick série PJS](docs/serial_pjs.md)

La fréquence de 140 Hz et les dimensions physiques des stimuli doivent être vérifiées sur le poste expérimental ; le code utilise les rafraîchissements de l'écran et des tailles relatives à la fenêtre.


## Triggers EEG / MEG

Le menu **Sortie des triggers EEG / MEG** propose **Désactivés**, **Port parallèle**, **COM / Arduino** et **Parallèle + Arduino**. Le port parallèle utilise les fonctions du poste `OpenParPort()` puis `WriteParPort(code)`. Elles doivent être sur le chemin MATLAB du poste d’acquisition : le lancement vérifie leur présence avant l’ouverture de la fenêtre. `CloseParPort()` est appelé à la fermeture s’il est disponible ; les lignes sont systématiquement remises à zéro. Le choix du transport ne lance aucun test ni aucune impulsion avant le run.

La table dédiée au joystick, **version 1**, est définie dans `Common.PrepareEventCodes`. Les anciennes collisions de codes et les anciens marqueurs de récompense ne sont plus utilisés. Zéro est réservé au repos, et les codes d’événement sont des entiers sur 8 bits.

| Code | Événement | Signification |
|---|---|---|
| 1 | SessionStart | Début après le trigger d’entrée |
| 2 | SessionEnd | Fin normale |
| 3 | SessionAbort | Interruption par Échap |
| 4 | SessionError | Erreur d’acquisition |
| 5 | BlockStart | Début du bloc, y compris familiarisation 0 |
| 6 | BlockEnd | Fin ou interruption du bloc |
| 10 | TrialStart | Début de l’essai, début de l’intervalle précédant le mouvement |
| 11 | TrialEnd | Fin de l’essai après retour et maintien |
| 12 | TrialAbort | Essai interrompu |
| 13 | TrialError | Erreur pendant l’essai |
| 20 | CenterHoldStart | Début du maintien central |
| 21 | CenterHoldValidated | Maintien central validé |
| 22 | CursorOn | Apparition effective du curseur |
| 23 | CursorOff | Disparition effective du curseur |
| 24 | TargetOn | Apparition de la cible périphérique |
| 25 | TargetOff | Disparition de la cible périphérique |
| 26 | CenterOn | Apparition de la cible centrale |
| 27 | CenterOff | Disparition de la cible centrale |
| 30 | MovementStart | Sortie de la zone centrale |
| 31 | TargetEntry | Entrée géométrique dans la cible |
| 32 | RingCrossing | Franchissement du grand cercle |
| 33 | MovementEnd | Fin du mouvement, y compris dépassement de durée |
| 34 | Hit | Cible atteinte avec durée valide |
| 35 | Miss | Cible manquée avec durée valide |
| 36 | TooFast | Mouvement trop rapide |
| 37 | TooSlow | Mouvement trop lent |
| 38 | NoResponse | Aucun départ dans la fenêtre de réponse |
| 40 | EndpointOn | Apparition du point final jaune |
| 41 | EndpointOff | Disparition du point final |
| 42 | SpeedFeedbackOn | Apparition de « Trop rapide » ou « Trop lent » |
| 43 | SpeedFeedbackOff | Disparition de ce message |
| 50 | ReturnStart | Début de la phase de retour / présentation du résultat |
| 51 | ReturnMovementStart | Départ détecté du retour |
| 52 | ReturnArrival | Entrée dans la zone de départ, ou présence initiale dans cette zone |
| 53 | Recentered | Stabilité validée et nouveau zéro appliqué |
| 54 | ReturnZoneExit | Sortie de la zone pendant le retour, avant validation |
| 60 | ShortBreakStart | Début de pause courte, croix blanche |
| 61 | LongBreakStart | Début de pause longue, croix bleue |
| 62 | BreakEnd | Fin ou interruption de pause |

Un marqueur d’apparition/disparition est envoyé une fois par changement réel, pas à chaque image redessinée. Le curseur déjà visible au centre n’émet pas un deuxième `CursorOn` lors de l’apparition de la cible. Dans les conditions sans trajectoire, `CursorOff` correspond à son masquage effectif. Un `RingCrossing` n’est émis que si ce franchissement a eu lieu : la règle actuelle peut terminer le mouvement dès l’entrée dans une cible, avant le cercle. Une entrée dans la cible trop rapide garde son marqueur géométrique et reçoit séparément `TooFast`, sans `Hit`. Les entrées/sorties successives pendant le retour sont toutes marquées ; le champ comportemental `ReturnArrivalS` correspond à la dernière entrée aboutissant au maintien stable.

Les événements visuels sont envoyés **après le flip qui les affiche**. Les franchissements sont détectés sur les positions échantillonnées ; leur instant comportemental peut être interpolé entre deux images, tandis que le trigger est envoyé à la détection. Le maintien central commence sur sa première image affichée. La croix de fixation préliminaire, déjà visible en attente du trigger d’entrée, n’est pas présentée comme une nouvelle apparition au début de chaque essai.

Chaque impulsion reste haute au moins **3 ms**, puis revient à zéro. Un intervalle bas minimal de **1 ms** sépare les impulsions. Ces valeurs sont dans `Common.PrepareEventCodes` et doivent être validées avec l’acquisition EEG. Les événements partageant une image ont le même instant logique, mais leurs impulsions sont **séquencées** : elles ne sont pas physiquement simultanées et peuvent allonger une itération d’affichage. En mode double sortie, les deux écritures sont commandées successivement, avant l’attente de durée d’impulsion ; elles ne garantissent pas une simultanéité électrique exacte.

Deux fichiers supplémentaires accompagnent les données :

- **`_trigger_codes.tsv`** : table de codes effectivement utilisée, avec sa version.
- **`_triggers.tsv`** : une ligne par événement et par sortie, avec code, bloc, essai, rotation, direction de cible, visibilité, temps de l’événement (`EventTimeS`), entrée dans l’émetteur (`DetectedTimeS`), appels/retours d’écriture et de remise à zéro, délais mesurés et statut. Les temps sont relatifs au trigger d’entrée. `Sent` signifie que les appels logiciels ont réussi, pas que l’EEG a confirmé la réception. En mode désactivé, le journal reste présent avec `Sent=false`, statut `disabled` et horaires d’écriture à NaN.

Le journal logiciel `_events.tsv` est trié par instant d’événement pour calculer des durées cohérentes. Le journal des triggers conserve l’ordre d’émission, y compris les tentatives ayant échoué. Les paramètres et le journal sont aussi sauvegardés dans le MAT principal. Les codes décrivent les types d’événements ; les conditions expérimentales sont dans leurs colonnes dédiées, sans modifier l’octet selon l’angle.

Les tests utilisent uniquement des ports simulés : `test_triggers`, `test_task_behavior('Parallel')` et `test_main_behavior('Parallel')`. Ils vérifient les impulsions, les remises à zéro, les erreurs, les événements visuels et les exports. La largeur électrique des impulsions, les latences écran/EEG et la réception de tous les codes restent à vérifier sur le poste réel, par exemple avec une photodiode et l’enregistrement EEG.
