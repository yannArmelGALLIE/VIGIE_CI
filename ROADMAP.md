# VIGIE CI — état des lieux et feuille de route

État arrêté au **5 décembre 2026**. Gel du dépôt : **6 décembre 2026 à 07h30**.

Ce document sert à confronter ce qui existe au cahier des charges ADUTI 2026
(sujet 1, exigences P-O1 à P-O8). Il ne décrit que des faits vérifiables dans
le dépôt : ce qui n'est pas écrit ici n'existe pas.

---

## 1. Ce qui tourne aujourd'hui

Application mobile Flutter (`frontend/`), parcours citoyen, dix écrans, et
espace professionnel ASC connecté en mode démonstration.
48 fichiers Dart, 10 fichiers de test, **34 tests au vert**, analyseur sans
avertissement. Testée sur simulateur iPhone 17 (iOS 27.2) et dans Chrome.

| Écran | Route | Ce qu'il fait |
|---|---|---|
| Ouverture | `/` | Logotype, illustration, bouton « Commencer » |
| Choix de la localité | `/citizen/locality` | Liste du service, recherche, district affiché, aucune géolocalisation |
| Accueil | `/citizen/home` | Carte animée du pays, statistiques de démonstration, 4 raccourcis, appel à signaler, carrousel de prévention |
| Signalement, étape 1 | `/citizen/report` | Signes (tuiles du référentiel + description libre), date d'apparition, localité sur carte réelle, âges (choix multiple), sexe, nombre de personnes du foyer |
| Signalement, étape 2 | `/citizen/report/severity` | Questions de gravité du serveur, Oui/Non, envoi, « Réessayer » en cas d'échec |
| Vigilance | `/citizen/report/vigilance` | Bandeau « Signalement envoyé », cœur animé à la cadence du niveau, moniteur d'indice, niveau, mention de prudence, 3 actions, conduites à tenir |
| Carte citoyenne | `/citizen/map` | Fond OpenStreetMap, niveaux par localité, légende, recherche, fiche de localité |
| Prévention | `/citizen/prevention` | Messages publiés de la zone, badge « alerte », défilement infini, mode hors connexion |
| Règles d'orientation | `/citizen/rules` | Les trois niveaux, quand et quoi faire, version des règles |
| Paramètres | `/citizen/settings` | Zone, langue, confidentialité, accès aux règles |

Transverse : police Figtree embarquée, aucune identité officielle (ni logo ni
nom de ministère), cadre téléphone dans les fenêtres larges, clavier qui se
referme, animations désactivables, libellés pour lecteurs d'écran.

**Mode simulation actif par défaut** : localités, syndromes, questions de
gravité, messages et calcul du niveau sont servis en local
(`core/demo/demo_repositories.dart`). Aucune requête ne part.

---

## 2. Couverture du cahier des charges

| Code | Ce que l'exigence demande | État | Ce qui manque |
|---|---|---|---|
| **P-O1** | Citoyen sans token et ASC connecté soumettent ; signalements visibles au superviseur | 🟠 interface ASC prête | Le citoyen soumet (côté mobile) et l'interface ASC transmet avec un jeton professionnel. Aucun backend réel ni vue superviseur n'est intégré |
| **P-O2** | Trois niveaux, règles affichées, prudence médicale, orientation haute conforme | 🟠 interface prête | Les niveaux, règles et conduites viennent du serveur : rien n'est calculé côté app. Les règles réelles restent à valider et à écrire côté backend |
| **P-O3** | Tableau de bord, courbe 30 jours, filtres | 🔴 absent | Tout : API et écran superviseur |
| **P-O4** | Moteur de détection de foyer, seuils, bornes | 🔴 absent | Tout : backend |
| **P-O5** | Validation, rejet, clôture, historique des alertes | 🔴 absent | Tout : backend et interface superviseur |
| **P-O6** | Message publié dans la localité ciblée, priorité, brouillons invisibles | 🟠 lecture prête | Le citoyen lit les messages publiés. La publication et le ciblage sont côté superviseur |
| **P-O7** | RBAC, mots de passe hachés | 🔴 hors périmètre mobile | Service Auth |
| **P-O8** | ≥ 300 signalements fictifs, 45 jours, ≥ 8 localités, foyer détecté, seed relançable | 🔴 absent | Jeu de données et script de seed |

Bonus (à n'ouvrir qu'après les obligations) : carte agrégée 🟠 (écran mobile
prêt, route à valider), export CSV 🔴, assistant 🔴 (l'onglet existe mais ne
fait rien).

**Lecture d'ensemble : le parcours citoyen est prêt ; les deux tiers du
cahier des charges dépendent d'un backend qui n'est pas dans ce dépôt.**

---

## 3. Le scénario imposé n'est pas démontrable en l'état

Le jury demande, en moins de trois minutes :
citoyen signale → reçoit sa vigilance → **superviseur voit le signalement** →
**examine la justification du foyer** → **valide et publie** → citoyen voit le
message prioritaire.

Aujourd'hui, les étapes 1, 2 et 6 fonctionnent — mais sur des données
simulées, donc sans lien entre elles : le message « prioritaire » que lit le
citoyen n'est pas celui qu'un superviseur aurait publié. Les étapes 3, 4 et 5
n'existent nulle part.

---

## 4. Risques, par ordre de gravité

1. **Aucun backend dans le dépôt.** Ni service Auth, ni service Surveillance,
   ni base. L'application n'a jamais parlé à un vrai serveur. C'est le risque
   numéro un pour le gel.
2. **« Tester hors Internet »** est explicitement demandé. Les deux écrans de
   carte utilisent les tuiles OpenStreetMap : sans réseau, elles resteront
   grises pendant la démonstration. À décider ce soir : embarquer un fond
   d'image, ou n'afficher la carte que si le réseau répond.
3. **`JOURNAL_IA.md` est exigé au gel et n'existe pas.** Heure, outil, tâche,
   résumé du prompt, résultat retenu ou corrigé.
4. **Rien n'est encore commité.** Le dépôt n'a aucun commit : une fausse
   manœuvre efface le travail (c'est déjà arrivé une fois aujourd'hui, un
   fichier a dû être reconstruit).
5. **Le mode simulation est actif par défaut.** Il faut décider en connaissance
   de cause de démontrer dessus ou de passer au backend
   (`--dart-define=VIGIE_DEMO=false`).
6. **Cinq points du contrat d'API restent à trancher** (voir « Risques et
   décisions ouvertes » du README) : indice de vigilance, description libre,
   syndrome « autre », tranches d'âge multiples, route publique de la carte,
   numéro des secours.

---

## 5. Feuille de route jusqu'au gel (6 décembre, 07h30)

### P0 — sans quoi le rendu est incomplet

| # | Action | Qui | Durée |
|---|---|---|---|
| 1 | `git init`, premier commit, puis commit à chaque étape | mobile | 10 min |
| 2 | Créer `JOURNAL_IA.md` et le remplir rétroactivement | équipe | 30 min |
| 3 | Lever les deux services (Auth 8001, Surveillance 8002), même minimaux | backend | — |
| 4 | Brancher l'app : `--dart-define=VIGIE_DEMO=false`, vérifier localités, syndromes, règles, envoi, messages | mobile + backend | 45 min |
| 5 | Décider du comportement des cartes sans réseau et l'appliquer | mobile | 30 min |
| 6 | Répéter le scénario imposé en moins de 3 minutes, chronomètre en main | équipe | 30 min |
| 7 | README à jour, ZIP, fiche de synthèse | équipe | 30 min |

### P1 — si le temps le permet

- Seed de démonstration P-O8 (≥ 300 signalements, 45 jours, ≥ 8 localités).
- Vue superviseur minimale : liste des signalements et validation d'une alerte.
- Numéro des secours validé, passé par `--dart-define=VIGIE_EMERGENCY_NUMBER`.

### P2 — confort, à ne faire que si tout le reste est fini

- Pictogrammes des quatre raccourcis de l'accueil (il en manque deux).
- Onglet « Assistant » : aujourd'hui sans effet, à masquer ou à brancher.
- Frontières administratives sur la carte (`assets/geo/ci_boundaries.geojson`).

---

## 6. Après le hackathon

Espace ASC et superviseur, export hebdomadaire, assistant limité aux contenus
validés, hébergement des tuiles cartographiques, et validation des règles
d'orientation par une autorité sanitaire — aucune règle médicale n'est écrite
dans l'application aujourad'hui, et aucune ne doit l'être sans cette validation.
