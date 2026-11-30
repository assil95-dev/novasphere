# NovaSphere

Projet fil rouge du module Terraform. On déploie un petit site web sur AWS en deux
environnements, dev et prod, avec une chaîne GitHub Actions et sans secret en clair.
Le module de la partie web est dans un autre dépôt (terraform-aws-novasphere-web)
et il est appelé avec un tag.

## Ce qu'il faut avant de commencer

- Terraform 1.14 ou plus, AWS CLI 2, Git, GitHub CLI (gh)
- un compte GitHub
- le Learner Lab du référent AWS, démarré, en us-east-1
- les deux dépôts en public et tous les membres ajoutés en collaborateurs avec le droit d'écriture

## Déployer depuis zéro

1. Dans envs/dev/main.tf et envs/prod/main.tf, remplacer `assil95-dev` par le compte GitHub qui
   héberge le module. Publier le module avec le tag v1.0.0 (`git tag v1.0.0 && git push --tags`).
2. Dans le lab, ouvrir AWS Details puis AWS CLI, et copier le bloc dans `~/.aws/credentials`.
   Vérifier avec `aws sts get-caller-identity`.
3. Créer le bucket du state avec `./scripts/bootstrap-backend.sh`. Il modifie les deux
   backend.tf, il faut commiter le résultat.
4. Se connecter avec `gh auth login`, puis lancer `./scripts/ci-secrets.sh assil95-dev/novasphere` pour
   envoyer les identifiants du lab dans les secrets du dépôt (à refaire à chaque Start Lab,
   ils durent 4 heures). Ensuite `./scripts/init-app-secrets.sh assil95-dev/novasphere` crée les
   secrets applicatifs de dev et de prod.
5. Sur GitHub, protéger la branche main (pull request obligatoire, une approbation,
   approbations annulées par un nouveau push, pas de force-push, règle valable aussi pour
   l'admin) et mettre les autres membres comme relecteurs de l'environnement prod.
6. Créer une branche et ouvrir une pull request. La CI poste les plans de dev et de prod en
   commentaire. Quand un autre membre a approuvé, on merge : dev est déployé, puis prod
   attend l'approbation avant de se déployer.

## Vérifier que ça marche

Dans envs/dev (ou envs/prod), `terraform output alb_dns_name` donne l'adresse. Avec
`curl http://<adresse>/` on doit voir le nom de l'environnement, l'identifiant de l'instance
et "secret chargé : oui". En relançant plusieurs fois on voit les deux instances en alternance.

Un `terraform plan` dans chaque environnement doit répondre "No changes".

Pour tester la détection de dérive : onglet Actions, terraform-apply, Run workflow.

## En local (pour le référent, en cas de diagnostic)

```bash
cd envs/dev
cp terraform.tfvars.example terraform.tfvars
export TF_VAR_app_secret="..."
terraform init
terraform plan
```

Le terraform.tfvars n'est jamais commité, et le secret ne s'écrit dans aucun fichier.

## Le plan vide

L'AMI est choisie avec most_recent. Si Amazon en publie une nouvelle, le plan n'est plus
vide. Avant de geler le dépôt, on met le nom exact de l'AMI utilisée dans `ami_name_pattern`
(on le trouve dans la console EC2).

## Tout détruire à la fin d'une session

```bash
cd envs/prod && TF_VAR_app_secret=x terraform destroy
cd ../dev && TF_VAR_app_secret=x terraform destroy
```

Le bucket du state reste, il ne faut pas le supprimer. L'ALB et les instances sont facturés
à l'heure, donc on les détruit à chaque fois.
