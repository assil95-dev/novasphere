# Sécurité

## Les secrets

Il y a deux sortes de secrets dans le projet.

Le secret de l'application, un par environnement. Sa source est le secret d'environnement
GitHub APP_SECRET (dev et prod). Il est écrit dans Parameter Store en SecureString, à
/novasphere/dev/app_secret et /novasphere/prod/app_secret. Il n'est dans aucun fichier du code,
ni dans le state (value_wo), ni dans le script de démarrage, ni dans l'historique Git, ni dans
les logs de la CI.

Les identifiants de session AWS du lab (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY et
AWS_SESSION_TOKEN). Ils sont dans les secrets du dépôt, le référent AWS les met à jour à
chaque Start Lab, et ils expirent au bout de 4 heures.

Le script de démarrage reçoit seulement le nom du projet et de l'environnement, qui ne sont pas
des secrets. Il lit le secret avec le profil IAM de l'instance. La page affiche juste
"secret chargé : oui". Une instance de prod ne lit que /novasphere/prod/app_secret, et une
instance de dev que /novasphere/dev/app_secret. Dans le lab, LabInstanceProfile donne plus de
droits que nécessaire et permettrait techniquement de lire l'autre chemin. Avec la politique
ci-dessous, une politique par environnement, la prod ne pourrait plus lire le secret de dev.

## La politique IAM qu'on voudrait pour l'instance

Dans le lab on est obligé d'utiliser LabInstanceProfile, qui donne beaucoup trop de droits.
L'instance n'a besoin que de lire son secret et de le déchiffrer. On ferait une politique par
environnement, en remplaçant <env> par dev ou par prod :

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "ssm:GetParameter",
      "Resource": "arn:aws:ssm:us-east-1:681085973243:parameter/novasphere/<env>/*"
    },
    {
      "Effect": "Allow",
      "Action": "kms:Decrypt",
      "Resource": "arn:aws:kms:us-east-1:681085973243:key/*",
      "Condition": {
        "StringEquals": {
          "kms:ViaService": "ssm.us-east-1.amazonaws.com"
        }
      }
    }
  ]
}
```

La condition kms:ViaService limite le déchiffrement aux appels qui passent par SSM : l'instance
ne peut pas utiliser la clé pour autre chose.

Il faudrait y ajouter AmazonSSMManagedInstanceCore pour pouvoir utiliser Session Manager
au lieu du SSH.

## OIDC et ce qu'on fait dans le lab

Dans le lab, la CI se connecte à AWS avec des clés de session qu'on stocke dans GitHub. Celui
qui peut modifier un workflow peut donc les lire, c'est pour ça qu'on protège main et qu'on
n'invite que l'équipe. Avec OIDC (voir envs/dev/ci_oidc_compte_classique.tf.exemple), GitHub
envoie un jeton signé de courte durée et AWS le vérifie (bon dépôt, bonne branche) avant de
donner des identifiants temporaires. Il n'y a aucun secret AWS à stocker.

## Ce qui est en place

IMDSv2 obligatoire, aucun port SSH ouvert, instances joignables seulement depuis le SG de l'ALB,
sorties limitées aux ports 80 et 443, disques chiffrés, drop_invalid_header_fields sur l'ALB,
bucket du state chiffré, versionné et sans accès public, et des permissions minimales dans les
workflows.

## Scan checkov

Le scan tourne à chaque pull request (job "scan checkov" du workflow terraform-pr, checkov 3.4.11,
en mode soft-fail). Résultat sur envs/ avec les modules téléchargés : 126 contrôles réussis,
19 échoués, 0 ignoré. Les 19 échecs viennent de 11 contrôles, repris un par un ci-dessous.

Ce qui passe et qui compte pour nous : aucun secret dans le user data (CKV_AWS_46), aucune clé
dans le provider (CKV_AWS_41), pas de port 22 ouvert (CKV_AWS_24), IMDSv1 désactivé grâce à
http_tokens = "required" et hop limit à 1 (CKV_AWS_79, CKV_AWS_341), en-têtes invalides rejetés
par l'ALB grâce à drop_invalid_header_fields (CKV_AWS_131), paramètre SSM chiffré (CKV2_AWS_34),
module appelé par un tag versionné (CKV_TF_2).

### Accepté : choix lié au lab ou au sujet

- CKV_AWS_260 sur alb_http (port 80 ouvert à 0.0.0.0/0) : c'est le point d'entrée public du site,
  l'ALB doit être joignable depuis Internet. C'est la seule règle ouverte au monde, les instances
  ne sont pas exposées.
- CKV_AWS_2, CKV_AWS_103, CKV2_AWS_20, CKV_AWS_378 (pas de HTTPS, pas de TLS, pas de redirection,
  target group en HTTP) : pas de nom de domaine ni de certificat ACM dans le Learner Lab, et on n'a
  pas pris l'extension HTTPS. Le trafic ALB vers instances reste dans le VPC. En vrai on mettrait
  un listener 443 avec un certificat ACM et une redirection du 80 vers le 443.
- CKV_AWS_150 (pas de protection contre la suppression de l'ALB) : on détruit tout à la fin de
  chaque session pour le budget du lab, la protection bloquerait terraform destroy. A activer en
  vraie prod.
- CKV_AWS_91 (pas de logs d'accès de l'ALB) : il faudrait un bucket S3 dédié avec sa policy, et le
  lab interdit la ressource aws_s3_bucket. A activer en vraie prod.
- CKV2_AWS_28 (pas de WAF devant l'ALB) : payant et hors périmètre du projet.
- CKV_AWS_130 (les subnets publics donnent une IP publique) : sans NAT Gateway, les instances ont
  besoin d'une IP publique pour joindre l'API SSM (lire le secret) et les dépôts dnf. Le SG des
  instances n'accepte que le trafic venant du SG de l'ALB, donc rien n'entre directement.
- CKV_AWS_337 (paramètre SSM sans clé KMS gérée par nous) : le SecureString est chiffré avec la clé
  gérée par AWS (alias/aws/ssm). Une clé KMS à nous permettrait de contrôler la rotation et la
  policy de la clé, mais elle est payante et pas nécessaire ici.
- CKV_TF_1 (sources de module sans hash de commit, 4 fois) : le sujet impose d'appeler le module
  par un tag (ref=vX.Y.Z). Chez nous un tag publié n'est jamais déplacé, on en crée un nouveau à
  chaque changement (v1.0.0 puis v1.0.1). Le module VPC est épinglé par version.
- CKV_AWS_394 (data source des zones de disponibilité, 2 fois) : on ne garde que les deux premières
  zones de la liste, donc le résultat ne change pas si AWS en ajoute une. Amélioration possible :
  écrire les deux zones en dur.

### Faux positifs

- CKV_AWS_260 sur web_from_alb : la règle n'utilise pas 0.0.0.0/0, elle référence le SG de l'ALB
  (referenced_security_group_id). Checkov la signale quand même.
- CKV2_AWS_12 (SG par défaut du VPC) : le module VPC gère le SG par défaut
  (aws_default_security_group, visible dans le plan) sans aucune règle, donc il bloque tout.
  Checkov regarde aws_vpc seul et ne fait pas le lien.
