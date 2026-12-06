# Frontières administratives

Déposer ici un fichier GeoJSON nommé `ci_boundaries.geojson`
(`FeatureCollection` de `Polygon` ou `MultiPolygon`, coordonnées
`[longitude, latitude]` en WGS 84).

La carte citoyenne le charge automatiquement au démarrage de l'écran. S'il est
absent, aucune frontière n'est dessinée et seul le fond OpenStreetMap reste
visible : aucune limite n'est inventée côté application.

Après avoir ajouté le fichier, relancer `flutter run` (les ressources sont
embarquées à la compilation).
