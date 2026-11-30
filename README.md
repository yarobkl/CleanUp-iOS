# CleanUp Photos · iOS natif

Application SwiftUI en français pour ranger la photothèque sur iPhone, sans compte,
sans publicité et sans service distant. La direction visuelle reste lavande, avec la
typographie système. Le flux Photos/Vidéos ne contient ni accès à l’app Fichiers ni paiement.

## Trois parcours sur le même accueil

- **Captures d’écran** : tri des plus anciennes aux plus récentes. Lecture du texte à
  l’aide de Vision sur l’appareil, avec renfort facultatif d’Apple Intelligence. Un
  document détecté est protégé ; en cas de doute, l’aperçu et un choix explicite sont exigés.
- **Photos similaires** : suggestions prudentes, limitées aux 600 photos admissibles
  les plus récentes. L’appariement cherche des visuels proches pris à moins de 20 secondes,
  avec un format cohérent. Les captures, Live Photos et rafales sont exclues de ce parcours.
  Une référence par paire reste dans Photos, même si l’autre photo est sélectionnée.
  Il ne s’agit pas de doublons certains. La comparaison et la revue sont obligatoires.
- **Vidéos volumineuses** : taille d’un fichier local mesurable retourné par PhotoKit,
  tri décroissant à partir de 100 Mo. Lecture sur l’appareil à la demande. Les montages ou
  vidéos dont aucune taille locale n’est lisible restent en dehors du compte, tout comme
  les originaux disponibles uniquement sur iCloud ; aucun téléchargement lancé par CleanUp.

L’accueil indique les comptages une fois l’indexation locale terminée. La carte choisie
s’agrandit vers le premier élément, avec une transition instantanée si iOS réduit les
animations. Balayages et boutons de tri, annulation et aperçu sont accessibles.

## Suppression et confidentialité

Glisser à gauche sélectionne seulement un élément admissible. Rien ne se supprime lors
du balayage ni de la comparaison. L’utilisateur lit le récapitulatif, confirme, puis Photos
gère la demande système. Les favoris sont protégés ; les actifs et références sont revérifiés
avant tout changement. Les tailles des photos sont estimées, le nombre d’octets des vidéos
désigne le fichier mesuré et non l’espace effectivement libéré. Rien n’est envoyé hors de l’iPhone.

## Vérification

- `bash scripts/verify-local.sh` : analyse syntaxique Swift et tests de logique pure.
- Le schéma partagé `CleanUp` dans `CleanUp.xcodeproj` se compile sur iOS 17 et ultérieur.
  Le workflow macOS exécute XCTest/XCUITest sur iPhone Simulator et produit les preuves.
- Le test d’interface contrôle la taille de l’écran, les trois cartes, l’autorisation
  et les réglages. Le test du traitement Photos/Vidéos sur données de test et le ressenti
  de la transition sont à vérifier sur iPhone ; aucun album de production n’est requis.
- Cette révision ne publie rien sur TestFlight ou sur l’App Store.
