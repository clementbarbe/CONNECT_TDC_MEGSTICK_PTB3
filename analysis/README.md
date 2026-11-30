# Analyse et exports

Ces fonctions historiques restent accessibles après `setup_AMEDYST`. Le nouveau lanceur MEG utilise `ADAPT.ExportBehavior` et `ADAPT.BehaviorSummary` pour ses exports et statistiques :

- `SPMnod.m` : préparation des noms, onsets et durées pour SPM.
- `trajectory_to_CSV.m` : export des trajectoires enregistrées.
- `printResults.m` : affichage des résultats de la tâche SEQ historique.

`legacy/extract_angledev.m` est un script d'analyse historique avec des chemins et des participants codés en dur. Il doit être adapté avant utilisation et son dossier n'est pas ajouté automatiquement au chemin MATLAB.

Les statistiques historiques restent dans `src/+ADAPT/+Stats/`. Les nouvelles analyses doivent utiliser `S.TaskData.Trials` ou `_behavior.csv`, et leur résumé se trouve dans `S.Stats.BehaviorByBlock`. Les en-têtes et les métriques de retour du schéma 2 sont décrits dans [le protocole](../docs/protocole.md).
