# Captures a mettre dans le PDF de rendu

Depot Git public a indiquer dans le PDF : `https://github.com/<pseudo-ou-organisation>/reviewpulse-api`

Captures demandees par le sujet :

1. `git log --oneline` montrant l'historique des commits.
2. Pipeline Jenkins avec les 9 stages verts.
3. Dashboard SonarQube avec Quality Gate vert.
4. Rapport Trivy dans les logs Jenkins.
5. `terraform output` avec l'URL du staging.
6. `http://localhost:9090/targets` avec l'application en statut `UP`.
7. Dashboard Grafana avec au minimum 2 panels.

Conseil : prendre les captures sur Mac avec `Cmd + Shift + 4`, puis les ranger dans un dossier `rendu_assets/` avant de generer le PDF final.
