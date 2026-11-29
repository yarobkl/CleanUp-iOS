# CleanUp — contrôle de fidélité à la maquette validée

Référence officielle : `Reference/CleanUp-maquette-validee.jpeg` (21/11/2026). Écran de référence : iPhone 17 Pro, 402 × 874 pt, style clair. Respecter les safe areas réelles, sans simuler la Dynamic Island.

| Écran maquette | Vue SwiftUI | Interaction attendue | Validation visuelle en simulateur |
|---|---|---|---|
| 1 Accueil | `HomeScreen` | Statistiques réelles, réglages, commencer le tri | À mesurer |
| 2 Autorisation Photos | `PermissionScreen` | Permission PhotoKit, plus tard | À mesurer |
| 3 Analyse | `AnalysisScreen` | Progression pendant indexation | À mesurer |
| 4 Tri par swipe | `SortScreen` | Gauche supprimer, droite conserver, annuler | À mesurer |
| 5 Aperçu détaillé | `PreviewScreen` | Image intégrale, deux actions, partage | À mesurer |
| 6 Récapitulatif | `SummaryScreen` | Totaux, continuer, revenir | À mesurer |
| 7 Confirmation | `DeleteConfirmationSheet` | Annuler, revoir, supprimer par PhotoKit | À mesurer |
| 8 Succès | `FinishedScreen` | Statistiques et prochaine étape | À mesurer |
| 8 Résultat final | `ResultsScreen` | Résultat détaillé, terminer | À mesurer |
| 9 Réglages | `SettingsScreen` | Apparence, haptiques, aperçu, confidentialité | À mesurer |

## Conditions d'acceptation « 100 % »

1. Faire une capture d'écran iPhone 17 Pro de chacune des dix vues dans les mêmes états (ne pas utiliser les statistiques fictives 482/375/107 sauf si l'appareil a vraiment ces nombres).
2. Comparer chaque vue à la capture approuvée en plaçant les deux sur une toile de 402 × 874 pt : marges, alignements, surfaces, typographie, couleurs, rayons, tailles, ombres et boutons.
3. Corriger tous les écarts visibles puis répéter en clair et en sombre.
4. Tester iPhone plus compact, taille de police agrandie, VoiceOver, réduire les animations, permission complète/limitée/refusée, iCloud non disponible, bibliothèque vide, suppression annulée, undo et 100+ captures.
5. Vérifier que l'utilisateur reçoit toujours l'alerte de suppression iOS et que les images conservées ne sont jamais effacées.
6. Vérifier les logs réels GitHub Actions et la signature sur un compte Apple autorisé avant TestFlight.

**Ne jamais déclarer « 100 % conforme » tant que les captures de simulateur et les tests PhotoKit ne sont pas passés.**
