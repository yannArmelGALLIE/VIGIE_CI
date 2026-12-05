# Branche `feat/auth-asc-admin-sup` — VIGIE CI

Cette branche regroupe les composants liés à l'authentification, à la gestion des droits, à la saisie terrain par les Agents de Santé Communautaire (ASC) ainsi qu'aux interfaces web d'administration et de supervision.

## 1. Périmètre de la branche

* **Service Backend — Authentification & Gestion des droits (`P-O7`, `NF-Sécurité`)**
  * Connexion et gestion des sessions/jetons pour les rôles `ASC`, `Superviseur` et `Administrateur`.
  * Stockage sécurisé des mots de passe sous forme hachée.
  * Vérification stricte des permissions côté serveur (un `ASC` ne peut ni valider une alerte ni publier un message de prévention).
  * Gestion des référentiels : comptes utilisateurs, localités et syndromes.
* **Application Mobile — Espace ASC (`P-O1`, `P-O7`)**
  * Authentification de l'Agent de Santé Communautaire.
  * Formulaire de saisie des signalements recueillis sur le terrain (syndrome, date d'apparition, localité, tranche d'âge, sexe, nombre de personnes concernées dans le foyer).
  * Consultation des signalements de sa zone d'intervention.
* **Interface Web — Espace Superviseur de District (`P-O3`, `P-O4`, `P-O5`, `P-O6`)**
  * Tableau de bord analytique (volume par localité, courbe quotidienne sur 30 jours, filtres par syndrome, période et localité).
  * Consultation et paramétrage de la règle de détection d'alerte (multiplicateur, fenêtre, seuil minimum).
  * Traitement des alertes (validation, rejet, clôture avec commentaire et historique) et publication des messages de prévention ciblés.
* **Interface Web — Espace Administrateur (`P-O7`)**
  * Création et gestion des comptes et rôles (`ASC`, `Superviseur`, `Administrateur`).
  * Administration des localités et de la liste des syndromes.

## 2. Règles d'intégration et sécurité

* **Secrets exclus du dépôt :** toutes les clés d'API, secrets de signature et accès base de données doivent rester dans le fichier `.env` ignoré par `.gitignore`.
* **Contrat d'interface :** ce module s'intègre avec le service *Signalements, Alertes & Graphes* et l'interface *Citoyen* via la base de données commune et les endpoints locaux documentés à la racine.
* **Fusion avant le gel :** cette branche doit être fusionnée (`merge`) sur la branche principale avant **dimanche 06 décembre 2026 à 07h30**.