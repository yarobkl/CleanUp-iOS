# CleanUp iOS : état réel de validation (21 novembre 2026)

La maquette de référence est `Reference/CleanUp-maquette-validee.jpeg`. L'application utilise une photothèque PhotoKit réelle et ne doit pas simuler des chiffres en production. Les valeurs `482 / 375 / 107` sont des données de la maquette, **pas** le résultat de tests sur un appareil.

| Étape | État contrôlé |
| --- | --- |
| Source SwiftUI et projet Xcode | Présents, inspectés |
| Analyse syntaxique Swift sur Linux | Réussie (`scripts/verify-local.sh`) |
| Test indépendant du moteur de tri | Réussi (swipe logique, annulation, dédoublonnage, reset) |
| Structure de Xcode `project.pbxproj` | Plutil OK |
| Manifest de confidentialité | XML/Plist OK |
| Schéma pour tests unitaires et UI | Présent, 2 cibles de tests |
| Workflow de compilation GitHub Actions sur macOS | Créé, non exécuté |
| Compilation de l'application iOS | Non exécutée |
| XCTest, XCUITest et photos réelles | Non exécutés |
| Captures du simulateur comparées à la maquette | Non exécutées |
| Signature / archivage / upload TestFlight | Non exécutés |

## Pourquoi le pipeline ne s'est pas lancé

À la date de création, aucun dépôt GitHub `CleanUp` n'était présent parmi les dépôts accessibles sur le compte `yarobkl`. L'outil GitHub connecté sait créer branches et fichiers dans un dépôt existant, mais ne fournit pas de commande pour **créer** un nouveau dépôt. Le projet est donc livré en archive autonome. Ne pas déposer son contenu dans un dépôt consacré à une autre application.

## Étapes de livraison cloud

1. Sur https://github.com/new, créer le dépôt privé **CleanUp-iOS** (sans README initial si l'archive est utilisée en racine).
2. Déposer le contenu du dossier **CleanUp-iOS-v2/** à la racine du nouveau dépôt. Une fois le workflow `.github/workflows/ios-ci.yml` détecté, le premier `push` sur `main` déclenche la compilation, les tests et la capture d'écran du simulateur. Ne pas confondre le résultat vert de ce workflow avec une validation visuelle complète.
3. Récupérer l'artefact `cleanup-ios-build-and-ui-evidence` sur la page `Actions` du dépôt. Il contient les journaux, un `xcresult` avec captures XCUITest et une capture de l'écran d'accueil sur simulateur.
4. Comparer les 10 vues de l'app à la planche approuvée à **402 × 874 pt**, et corriger les écarts. `VISUAL_QA.md` récapitule la grille de contrôle. Pour l'instant, 3 écrans possèdent un test de capture automatique sans permission. Les autres nécessitent des captures d'écran PhotoKit de test sur simulateur.
5. Enregistrer l'App ID proposé `fr.yaroconsulting.cleanup` s'il est disponible, puis l'application correspondante dans App Store Connect. Ce bundle ID **n'est pas encore confirmé**. Il peut être modifié avant la signature si nécessaire.
6. Configurer **Xcode Cloud** sur ce dépôt avec la cible `CleanUp` et un workflow de distribution **TestFlight interne**, afin d'utiliser les certificats gérés par Apple sans transférer de clé dans la conversation. Une action Apple Developer/App Store Connect peut être requise pour associer le compte. Sélectionner les testeurs internes après traitement du build.

**Interdit :** affirmer un TestFlight envoyé ou une conformité visuelle à 100 % en l'absence de logs d'un véritable runner macOS et de captures comparées.
