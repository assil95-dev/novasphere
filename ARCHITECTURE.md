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

Chaîne de livraison : pull request -> GitHub Actions (fmt, validate, plan dev et prod en
commentaire, scan checkov) -> relecture et merge sur main -> apply de dev -> approbation ->
apply de prod. Les deux apply partent du fichier de plan et vérifient que la page répond.

## Les choix qu'on a faits

Deux dossiers envs/dev et envs/prod plutôt que des workspaces. Les workspaces sont
interdits par le cahier des charges, et avec deux dossiers on voit tout de suite ce qui
change entre les environnements.

Le module web dans un dépôt à part, appelé par un tag (v1.0.0 puis v1.0.1). Un tag publié
ne bouge jamais, donc dev et prod savent exactement quelle version ils utilisent, et une
modification du module ne touche pas la prod tant qu'on n'a pas changé le tag. On l'a vécu :
le premier apply a échoué sur la description d'un Security Group, on a corrigé le module,
publié v1.0.1 et changé la référence par pull request.

Des subnets publics et pas de NAT Gateway. Une NAT coûte à l'heure, donc on a préféré des
instances avec une IP publique. Pour compenser, leur Security Group n'accepte que
l'ALB et il n'y a aucun port SSH.

Un script de démarrage tout simple (Apache) plutôt qu'une image Packer ou Ansible. Il est
court, on peut le relire en entier, et ça suffit pour servir une page.

L'AMI est choisie par son nom exact (ami_name_pattern). Avec un motif, une nouvelle AMI
Amazon changerait le plan sans qu'on ait touché au code.

Le secret est écrit avec value_wo et une variable éphémère. Comme ça Terraform l'envoie à AWS
sans le garder dans le state ni dans le plan.

Un secret par environnement (APP_SECRET dans les environnements GitHub) plutôt qu'un seul
secret pour le dépôt. Chaque instance ne lit que le chemin de son environnement, et prod est
derrière une approbation. Dans le lab, LabInstanceProfile a plus de droits que nécessaire ;
la politique IAM qu'on voudrait est dans SECURITE.md.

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
