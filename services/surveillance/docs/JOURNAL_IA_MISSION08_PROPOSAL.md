# Entrée proposée pour JOURNAL_IA.md — Mission 08

Date : 5 décembre 2026 (heure de finalisation à renseigner par l’équipe).
Outil : Codex ; recherche documentaire sur sources institutionnelles OMS et ivoiriennes.
Tâche : finalisation technique P-O2 et préparation d’un référentiel à valider humainement.

Prompt résumé : inspecter le code courant après Missions 06–07, conserver Auth/frontend/démo, vérifier les sources, proposer questions/règles par syndrome et population, renforcer le moteur JSON, étudier orientation_version, tester sans toucher aux bases existantes.

Retenu : validation renforcée des configurations et conflits de priorité ; conditions publiées générées depuis les règles exécutables ; dossier de sources/questions/matrice/limites ; candidat pending_validation séparé ; proposition de colonne nullable sans backfill, hors migrations actives. Préservation du kit demo_only et des formats REST. Aucun moteur clinique complet inventé.

Validation logicielle exécutée : 307 tests existants réussis ; 81 tests ciblés orientation/démo réussis ; suite finale 367 tests réussis, 0 échec, 0 ignoré, deux avertissements de dépréciation de dépendances. PostgreSQL 18 isolé, rôle applicatif non superutilisateur et fixtures Identity exclusivement temporaires. Aucun SQLite. Les tests JWT signent des jetons fictifs avec des clés temporaires ; aucun contournement de validation RS256.

Revue humaine requise : pertinence clinique des questions, populations et vocabulaire, règles faibles/modérées, inconnues, limites des tranches d’âge, consignes et recette web/mobile. Le cahier officiel intégral n’était pas disponible ; clause P-O2 fournie utilisée, conformité finale à confirmer. Références inaccessibles en intégralité signalées, sans prétendre les avoir intégralement lues.

Résultat : P-O2 techniquement préparé et démontrable en mode fictif, mais non validé cliniquement. Aucune configuration clinique activée, aucune base existante modifiée, aucun secret/clé modifié, aucun commit/push. La traçabilité proposée n’est pas encore stockée en exploitation.
