# Règles de l'équipe

- On ne commite jamais directement sur main et on ne passe pas par des forks. Une branche par
  sujet et une pull request par branche.
- Chaque pull request est relue et approuvée par quelqu'un d'autre que l'auteur. Un nouveau
  push annule les approbations.
- Chacun commite depuis son poste avec son propre nom, avec des messages clairs.
- Avant de pousser on lance `terraform fmt -recursive` et `terraform validate`.
- Aucun secret dans un fichier, un commit, un message ou une capture d'écran. Si un secret est
  commité par erreur, on prévient l'équipe et on le change.
- L'approbation de l'environnement prod est faite par un autre membre que l'auteur, après avoir
  lu le plan.
- Le référent AWS met à jour les secrets du dépôt à chaque Start Lab avec
  scripts/ci-secrets.sh. Le suppléant sait redéployer depuis son propre lab.
- A la fin de chaque session, on détruit l'ALB et les instances.
- Pour une question dans le canal de l'équipe, on met une question précise avec le message
  d'erreur en entier.
- Avant chaque session : Start Lab, puis scripts/ci-secrets.sh. Après chaque session : terraform destroy en prod puis en dev.
