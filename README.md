# CleanUp iOS — SwiftUI natif

**Version de travail : 3.0, 21 novembre 2026.** Projet reconstruit depuis la maquette CleanUp validée, en français. Aucun web wrapper, compte, API maison ou base de données distante.

## Référence visuelle

Image source : `Reference/CleanUp-maquette-validee.jpeg`. Définition cible 402 × 874 pt, iPhone 17 Pro. Palette : accent #5264EB, supprimer #C93D9F, conserver #218B5B, typographie système SF Pro. Les 10 écrans illustrés (numérotation 1 à 9 avec deux versions de 8) sont couverts : Accueil, Autorisation, Analyse, Tri swipe, Aperçu, Récapitulatif, Confirmation de suppression, Succès, Résultat final, Réglages.

**La parité visuelle à 100 % n'est pas encore certifiée.** Elle exige un build iOS et des captures Xcode Simulator comparées à la référence au même format. Voir `VISUAL_QA.md`.

## Fonctionnement

- Permission PhotoKit « lecture et écriture » ; les demandes d'accès sont déclenchées par l'utilisateur.
- Lecture des captures via l'album intelligent `smartAlbumScreenshots`, avec fallback `photoScreenshot` pour l'accès limité.
- Aucune synchronisation CleanUp : aucune donnée personnelle envoyée à un serveur tiers. Si les photos sont uniquement sur iCloud, Apple Photos peut télécharger la miniature.
- Tri gauche = supprimer, droite = conserver ; boutons alternatifs, retour arrière et progression réelle.
- Miniatures PhotoKit ; aperçu plein écran, partage via feuille iOS native.
- Récapitulatif, confirmation explicite puis suppression avec `PHPhotoLibrary.performChanges` et demande système iOS.
- Les fichiers supprimés vont dans « Supprimées récemment » de Photos. Ils peuvent être restaurés pendant 30 jours ; l'espace n'est pas immédiatement récupéré.
- Taille affichée : **estimation** calculée à partir des dimensions des captures, jamais mesure exacte des fichiers.
- Paramètres : thème clair/sombre/système, retours haptiques, vibration de confirmation, aperçu et accès aux photos.

## Ouvrir/compiler

1. Ouvrir `CleanUp.xcodeproj` dans Xcode compatible iOS 17+.
2. Sélectionner le schéma partagé `CleanUp` et un simulateur iPhone 17 Pro.
3. Configurer une équipe Apple (`Signing & Capabilities`) si une installation sur iPhone ou une distribution est souhaitée. L'identifiant `fr.yaroconsulting.cleanup` est **proposé et non enregistré**.
4. Construire, puis exécuter `CleanUpTests`.

Le workflow `.github/workflows/ios-ci.yml` est fourni pour lancer une compilation, les XCTest et XCUITest, et capturer des écrans réels de simulateur sur GitHub Actions macOS hébergé, une fois le dépôt créé. Voir `VALIDATION_ET_TESTFLIGHT.md`. Aucun compte Apple ni certificat n'est inclus.

## État de validation à la livraison

- Tests de logique Swift standalone : réussis sur Linux (choix, undo, dédoublonnage, reset).
- Analyse syntaxique Swift : réussie pour les fichiers source et pour les tests UI.
- Deux cibles de tests Xcode sont présentes : XCTest et XCUITest. Leur exécution iOS reste à faire.
- Corrections v3 : lecture PhotoKit hors du thread UI, meilleure détection en accès limité, invalidation des miniatures obsolètes et palette de couleurs exacte.
- Validation syntaxe du fichier `project.pbxproj` : réussie.
- Compilation iOS/Xcode et validation PhotoKit sur iPhone : **non exécutées** dans cet environnement Linux.
- Captures simulateur comparées à la maquette : **non réalisées**.
- Signature Apple/TestFlight/App Store : **non envoyées**.
