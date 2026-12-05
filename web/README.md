# VIGIE CI — Espace web (superviseur et administrateur)

React + TypeScript + Vite, servi sur **http://localhost:3000**.

```bash
npm install
npm run dev      # développement
npm run build    # vérification des types + build de production
```

| Rôle | Écrans | Service appelé |
|---|---|---|
| Administrateur | Comptes, districts, localités, syndromes | Auth (8001) |
| Superviseur | Tableau de bord, alertes, signalements, prévention, règle d’alerte | Surveillance (8002) + référentiels Auth |

Les adresses des services se règlent dans `.env.local` (voir `.env.example`). Si le service
Surveillance n’est pas démarré, les écrans superviseur l’indiquent clairement au lieu d’échouer.

Graphiques en SVG et polices système : aucune ressource externe, la démonstration fonctionne hors Internet.
