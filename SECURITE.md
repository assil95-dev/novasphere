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
"secret chargé : oui". La prod lit le chemin /novasphere/prod/, elle ne peut pas lire celui de dev.

## La politique IAM qu'on voudrait pour l'instance

Dans le lab on est obligé d'utiliser LabInstanceProfile, qui donne beaucoup trop de droits.
L'instance n'a besoin que de lire son secret et de le déchiffrer :

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "ssm:GetParameter",
      "Resource": "arn:aws:ssm:us-east-1:<COMPTE>:parameter/novasphere/<env>/*"
    },
    {
      "Effect": "Allow",
      "Action": "kms:Decrypt",
      "Resource": "arn:aws:kms:us-east-1:<COMPTE>:key/<CLE-aws/ssm>"
    }
  ]
}
```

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

A REMPLACER par les vrais résultats : lancer `checkov -d envs --download-external-modules true`
(ou lire le job "scan checkov" d'une pull request) et recopier ce qu'il trouve. Ce qui suit est
ce qu'on s'attend à voir, avec ce qu'on compte répondre.

- CKV_AWS_79 (IMDSv1) : corrigé avec http_tokens = "required".
- CKV_AWS_8 (disque non chiffré) : corrigé avec encrypted = true.
- CKV_AWS_131 (en-têtes invalides sur l'ALB) : corrigé avec drop_invalid_header_fields.
- CKV_AWS_260 (port 80 ouvert à 0.0.0.0/0) : on garde, l'ALB est le point d'entrée public et
  seul le port 80 est ouvert.
- CKV_AWS_2 et CKV_AWS_103 (pas de HTTPS sur l'ALB) : on garde, il n'y a pas de domaine dans le
  lab et HTTPS n'est pas notre extension.
- CKV_AWS_91 (pas de logs d'accès de l'ALB) : on garde, il faudrait un bucket S3 en plus.
- CKV_AWS_150 (pas de protection contre la suppression de l'ALB) : on garde, on détruit tout
  après chaque session.
- CKV_AWS_337 (le paramètre n'utilise pas une clé KMS à nous) : on garde la clé aws/ssm par défaut.
- CKV_AWS_126 (monitoring détaillé) : on garde, ça coûte de l'argent pour rien ici.
- CKV2_AWS_28 (pas de WAF sur l'ALB) : on garde, hors sujet pour ce projet et ça coûte.
