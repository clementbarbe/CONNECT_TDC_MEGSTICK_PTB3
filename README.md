# AMEDYST — Tâche joystick MEG

Tâche de pointage et d’adaptation visuomotrice sous MATLAB et Psychtoolbox.

## Lancer une session

Depuis la racine du projet, exécuter dans MATLAB

```matlab
setup_AMEDYST
setup_StimTemplate
AMEDYST_main
```

1. Renseigner le participant, l’écran et le contrebalancement.
2. Choisir et calibrer le joystick. Le réglage série par défaut est **PJS / 651**, **COM4**, **57600 bauds**. Le mode USB HID utilise `joymex2`.
3. Choisir la sortie des triggers, puis lancer la session. En mode **Acquisition**, la tâche attend un trigger TTL. **Échap** permet d’interrompre la session.

## Triggers MEG

Le port parallèle est sélectionné par défaut et nécessite `OpenParPort` et `WriteParPort` sur le chemin MATLAB. Les fins de bloc (`6`) et d’essai (`11`) utilisent des impulsions d’au moins **10 ms**, séparées des codes voisins par au moins **10 ms** à zéro.

## Données

Les résultats sont enregistrés dans `data/<SubjectID>/`.

- `.mat` contient la sauvegarde de la session.
- `_behavior.csv` contient les mesures par essai et le `.csv` sans suffixe contient les trajectoires.
- `_triggers.tsv` journalise les envois et `_trigger_codes.tsv` donne la correspondance des codes.
