# Architecture

```
            Internet
               |  port 80
        +------v-------+
        |     ALB      |   subnets publics, 2 zones
        +--+--------+--+
           |        |      port 80, seulement depuis le SG de l'ALB
      +----v--+  +--v----+
      | EC2 a |  | EC2 b |   ASG, 2 instances minimum
      +---+---+  +---+---+
          |          |
          +----+-----+
               | HTTPS (443)
        Parameter Store
        /novasphere/<env>/app_secret
```

On a deux environnements, dev (10.10.0.0/16) et prod (10.20.0.0/16). Ils utilisent le même
module au même tag et chacun a son propre state dans le bucket S3.

## Les choix qu'on a faits

Deux dossiers envs/dev et envs/prod plutôt que des workspaces. Les workspaces sont
interdits par le cahier des charges, et avec deux dossiers on voit tout de suite ce qui
change entre les environnements.

Des subnets publics et pas de NAT Gateway. Une NAT coûte à l'heure, donc on a préféré des
instances avec une IP publique. Pour compenser, leur Security Group n'accepte que
l'ALB et il n'y a aucun port SSH.

Un script de démarrage tout simple (Apache) plutôt qu'une image Packer ou Ansible. Il est
court, on peut le relire en entier, et ça suffit pour servir une page.

Le secret est écrit avec value_wo et une variable éphémère. Comme ça Terraform l'envoie à AWS
sans le garder dans le state ni dans le plan.

Un secret par environnement (APP_SECRET dans les environnements GitHub) plutôt qu'un seul
secret pour le dépôt. Prod ne lit pas le secret de dev, et prod est derrière une approbation.

Pas d'OIDC dans le lab, il est refusé. La CI utilise donc les clés de session du référent AWS.
On a écrit l'OIDC dans un fichier .exemple pour montrer comment ça se ferait sur un compte normal.

Le plan de prod sur les pull requests utilise un secret bidon. value_wo n'apparaît pas dans
le plan, et si on utilisait le vrai secret il faudrait l'environnement prod, qui attend
une approbation et bloquerait la pull request.

## Extension : tests de module

On a choisi terraform test sur notre module (fichier tests/main.tftest.hcl). Les tests
tournent dans la CI du module avec un provider simulé, donc sans identifiants AWS. Ils vérifient
que l'IMDSv2 est exigé, que les instances n'écoutent que sur le port 80, que le health check est
ELB, qu'il y a au moins 2 instances, et que les valeurs invalides (environment = "staging",
min_size = 1) sont refusées. Ça ne crée rien de plus dans le lab.
