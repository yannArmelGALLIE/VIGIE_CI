# VIGIE CI

**Plateforme communautaire de détection précoce des cas suspects et de sensibilisation sur les pandémies en Côte d'Ivoire.**

Projet développé par l'équipe **AURIA Nexus** dans le cadre du **Hackathon IA — ADUTI Digital Day 2026** (INP-HB, Yamoussoukro), sur le thème proposé par **DATA354** (*Sujet 1 : Détection des cas et sensibilisation sur les pandémies — Nom de code : Sentinelle Santé*).

---

## 1. Contexte, problématique et objectifs

Lors des épisodes épidémiques (COVID-19, dengue, choléra, maladie à virus Ebola), la rapidité de détection des premiers cas détermine l'efficacité de la riposte sanitaire. Sur le terrain, la remontée d'informations souffre souvent de retards (consultations tardives, consolidation lente sur papier ou par messages informels), tandis que les rumeurs freinent l'adoption des gestes de prévention.

**VIGIE CI** apporte une réponse structurée autour de trois piliers :
1. **Signaler (`P-O1`, `P-O2`) :** Recueillir rapidement et anonymement les signalements de cas suspects auprès des citoyens et des agents de santé communautaire (ASC), avec une orientation immédiate selon la gravité.
2. **Détecter (`P-O3`, `P-O4`, `P-O5`) :** Agréger les signalements par localité et par période pour repérer automatiquement tout regroupement anormal de cas selon une règle explicite et paramétrable.
3. **Sensibiliser (`P-O6`) :** Diffuser des messages de prévention validés par les autorités sanitaires locales, en priorité vers les citoyens des zones placées en alerte.

---

## 2. Architecture fonctionnelle et rôles utilisateurs

La plateforme repose sur une séparation claire entre les interfaces utilisateurs (mobile-first pour le terrain, interfaces web analytiques et d'administration) et les services backend (gestion des comptes/droits d'une part, traitement des signalements, calcul d'alertes et génération des graphiques d'autre part), connectés à une base de données centrale.

| Rôle | Accès | Périmètre fonctionnel |
| :--- | :--- | :--- |
| **Citoyen** | Sans compte (accès libre mobile) | Signale un cas suspect (pour lui-même ou un proche), reçoit un niveau de vigilance et une conduite à tenir, consulte les messages de prévention ciblés de sa localité. |
| **Agent de santé communautaire (ASC)** | Authentifié (`P-O7`) | Saisit les signalements recueillis lors de ses tournées sur le terrain et consulte les signalements de sa zone. Ne peut ni valider d'alerte ni publier de message officiel. |
| **Superviseur de district sanitaire** | Authentifié (`P-O7`) | Analyse le tableau de bord, examine les alertes automatiques, les valide/rejette/clôture avec commentaire, règle les seuils d'alerte et publie les messages de prévention ciblés. |
| **Administrateur** | Authentifié (`P-O7`) | Gère les comptes utilisateurs et leurs rôles, administre le référentiel des localités et configure la liste des syndromes suivis. |

---

## 3. Spécifications fonctionnelles détaillées (Exigences obligatoires)

### 3.1. Signalement et orientation médicale (`P-O1`, `P-O2`)
* **Formulaire mobile simplifié (`P-O1`) :** Réalisable en moins d'une minute sur téléphone, accessible sans création de compte pour le citoyen (ou avec compte pour un ASC), recueillant :
  * Le syndrome observé (au minimum : *fièvre avec éruption*, *fièvre et toux*, *diarrhée aiguë*, *fièvre seule*) ;
  * La date d'apparition des symptômes ;
  * La localité ;
  * La tranche d'âge et le sexe ;
  * Le nombre de personnes présentant les mêmes signes dans le foyer.
* **Orientation et niveau de vigilance (`P-O2`) :** Des questions complémentaires simples sur les signes de gravité permettent de classer le signalement en niveau de vigilance **Faible**, **Modéré** ou **Élevé**.
  * Chaque niveau affiche une conduite à tenir claire et la mention obligatoire : *« Cet outil ne pose pas de diagnostic »*.
  * Le niveau **Élevé** invite explicitement à se rendre sans attendre au centre de santé le plus proche ou à contacter les secours.
  * Les règles exactes de classement sont écrites et consultables directement dans l'application.

### 3.2. Surveillance épidémiologique et détection d'alerte (`P-O3`, `P-O4`, `P-O5`)
* **Tableau de bord du superviseur (`P-O3`) :** Permet d'identifier en moins d'une minute la localité la plus touchée pour un syndrome donné grâce à :
  * Le décompte des signalements par localité ;
  * Une courbe d'évolution quotidienne sur les 30 derniers jours ;
  * Des filtres dynamiques par syndrome, par période et par localité.
* **Détection automatique d'alerte (`P-O4`) :** Une localité passe automatiquement en alerte dès que le nombre de signalements d'un même syndrome sur les **7 derniers jours** (de $J-7$ à $J-1$) atteint au moins le **double ($2\times$)** de la moyenne hebdomadaire des **4 semaines précédentes** (de $J-35$ à $J-8$), avec un **minimum de 5 signalements**.
  * Le multiplicateur, la fenêtre d'observation et le seuil minimum sont modifiables en direct par le superviseur.
  * Chaque alerte affiche de façon transparente les valeurs qui l'ont déclenchée : nombre de cas récents, moyenne hebdomadaire de référence et seuil appliqué.
* **Traitement et traçabilité des alertes (`P-O5`) :** Le superviseur peut **valider** l'alerte, la **rejeter** (fausse alerte) ou la **clôturer** en ajoutant un commentaire justificatif. L'historique complet des alertes et de leurs changements d'état reste consultable.

### 3.3. Sensibilisation ciblée (`P-O6`)
* **Publication de messages de prévention :** Le superviseur rédige et publie des messages comprenant un titre, un texte explicatif, le syndrome concerné et les localités visées.
* **Mise en avant prioritaire :** Lorsqu'une alerte est validée pour une localité, les messages associés remontent automatiquement en tête du fil d'actualité des citoyens ayant sélectionné cette localité, accompagnés d'un repère visuel explicite : **`Alerte dans votre zone`**.

### 3.4. Gestion des accès et jeu de données (`P-O7`, `P-O8`)
* **Contrôle des comptes et rôles (`P-O7`) :** Authentification sécurisée des ASC, superviseurs et administrateurs avec vérification systématique des permissions côté serveur.
* **Jeu de données de démonstration (`P-O8`) :** Script de génération inclus dans le dépôt produisant au moins **300 signalements fictifs** répartis sur **45 jours** et **8 localités** (ex. communes d'Abidjan, Yamoussoukro, Bouaké, Korhogo), incluant un **foyer épidémique injecté** sur les 7 derniers jours afin de déclencher une alerte avec les paramètres par défaut.

---

## 4. Fonctionnalités complémentaires (Bonus intégrés / prévus)

*Cocher ou conserver uniquement les fonctionnalités effectivement implémentées avant le gel du prototype :*

- [ ] **`P-B1` Multilinguisme local :** Interface ou messages de prévention disponibles à l'écrit ou en audio dans au moins une langue locale (dioula, baoulé, sénoufo, bété...).
- [ ] **`P-B2` Assistant anti-rumeurs :** Chatbot citoyen répondant uniquement à partir des fiches et messages validés par le superviseur, avec citation systématique de la source et refus de répondre hors périmètre.
- [ ] **`P-B3` Mode hors connexion (Offline-first) :** Saisie locale des signalements sans Internet et synchronisation automatique dès le retour de la connexion.
- [ ] **`P-B4` Canal alternatif simulé :** Réception de signalements via une interface simulée SMS, USSD ou messagerie instantanée.
- [ ] **`P-B5` Cartographie interactive :** Carte des localités colorée dynamiquement selon le niveau d'alerte sanitaire.
- [ ] **`P-B6` Export de rapport hebdomadaire :** Génération d'un rapport téléchargeable (PDF ou CSV) à destination du district sanitaire.

---

## 5. Exigences non fonctionnelles et garde-fous (`NF`)

* **Confidentialité (`NF - Confidentialité`) :** Aucun nom, prénom ni numéro de téléphone n'est demandé au citoyen. La localité est le niveau de précision géographique le plus fin enregistré.
* **Prudence médicale (`NF - Prudence médicale`) :** L'application ne pose aucun diagnostic médical et ne recommande aucun médicament. Tous les messages de sensibilisation diffusés sont rédigés ou validés par un superviseur sanitaire.
* **Sécurité (`NF - Sécurité`) :** Mots de passe hachés en base de données, contrôle des droits d'accès vérifié côté serveur, clés d'API et secrets isolés dans un fichier `.env` exclu par `.gitignore`.
* **Accessibilité et résilience (`NF - Accessibilité`) :** Parcours mobile réalisable en moins d'une minute avec un vocabulaire simple et de larges zones tactiles ; scénario de démonstration exécutable localement sans dépendance critique à une connexion Internet externe.

---

## 6. Scénario de démonstration (Finale — < 3 minutes)

1. **Signalement citoyen :** Un citoyen accède à la vue mobile sans compte, soumet un signalement et reçoit immédiatement son niveau de vigilance et la conduite à tenir.
2. **Réception superviseur :** Le superviseur visualise instantanément ce nouveau signalement sur son tableau de bord.
3. **Analyse d'alerte :** Le superviseur consulte l'alerte déclenchée par le foyer injecté et lit sa justification chiffrée (cas récents vs moyenne de référence).
4. **Validation et diffusion :** Le superviseur valide l'alerte et publie un message de prévention ciblé pour la localité touchée.
5. **Réception citoyenne :** Le citoyen de cette localité voit le message apparaître en tête de son fil avec la mention *« Alerte dans votre zone »*.
6. **Ajustement dynamique :** Modification en direct d'un paramètre de détection (`P-O4`, ex. multiplicateur ou seuil minimum) pour observer le recalcul immédiat des alertes.

---

## 7. Choix techniques et architecture *(À compléter)*

* **Frontend Mobile & Web :** `[À compléter — ex. React / Vite / Tailwind CSS]`
* **Backend Service Auth & Comptes :** `[À compléter — ex. Node.js / Express ou Python / FastAPI]`
* **Backend Service Signalements, Alertes & Graphes :** `[À compléter — ex. Python / FastAPI ou Node.js]`
* **Base de données :** `[À compléter — ex. PostgreSQL / SQLite]`
* **Script de génération des données (`P-O8`) :** `[À compléter — ex. scripts/seed_data.py]`

---

## 8. Installation et lancement en local *(À compléter)*

### Prérequis
* `[À compléter — ex. Node.js >= 20, Python >= 3.11, PostgreSQL / SQLite]`

### Procédure de démarrage
```bash
# 1. Cloner le dépôt
git clone <URL_DU_DEPOT_GIT>
cd vigie-ci

# 2. Configurer les variables d'environnement
cp .env.example .env

# 3. Installer les dépendances et lancer les services
# [À compléter avec les commandes exactes de démarrage du backend Auth, du backend Métier et du Frontend]

# 4. Générer le jeu de données de démonstration (≥ 300 signalements sur 45 jours)
# [À compléter avec la commande du script de seed P-O8]
```

---

## 9. Comptes de démonstration *(À compléter)*

| Rôle | Identifiant / Email | Mot de passe | Périmètre |
| :--- | :--- | :--- | :--- |
| **Agent de santé communautaire (ASC)** | `[À compléter]` | `[À compléter]` | Saisie et suivi terrain |
| **Superviseur de district sanitaire** | `[À compléter]` | `[À compléter]` | Tableau de bord, alertes, prévention |
| **Administrateur** | `[À compléter]` | `[À compléter]` | Gestion des comptes, localités et syndromes |

---

## 10. Livrables et conformité Hackathon

* **Journal d'utilisation de l'IA :** Disponible à la racine du dépôt dans [`JOURNAL_IA.md`](./JOURNAL_IA.md).
* **Fiche de synthèse (1 page) :** Présente les choix d'architecture, les exigences `O` et `B` couvertes et les limites connues du prototype.
* **Équipe AURIA Nexus :**
  * **Chef d'équipe :** `[Nom et Prénom]`
  * **Membre 2 :** `[Nom et Prénom]`
  * **Membre 3 :** `[Nom et Prénom]`