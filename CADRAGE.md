Équipe : NovaSphere

Membres : Assil Fehim (référent Git), Assil Fehim (référent AWS), Yassine Belazzoug, Jibril Benhamma, Yanis Betta

Suppléant du référent AWS : Yassine Belazzoug

Contexte : NovaSphere est une petite entreprise fictive qui présente ses services sur un site web.
Elle veut pouvoir tester ses changements sur un environnement de développement avant de les
mettre en production, sans risque pour le site que voient les clients. Les deux environnements
doivent être identiques, déployés automatiquement et reproductibles à partir du code. Le site
utilise une clé applicative qui ne doit jamais apparaître en clair, et il doit rester disponible
si une zone de disponibilité tombe.

Ce que servent les instances : une page web qui indique l'environnement, l'identifiant de
l'instance et si le secret est chargé ("secret chargé : oui").

Extension choisie : les tests de module (terraform test), exécutés dans la CI du module. Elle
n'a besoin d'aucune NAT Gateway et ne crée rien de plus dans le lab.

Ce qu'on écarte : HTTPS (pas de domaine dans le lab), RDS et NAT (facturés à l'heure),
Packer et Ansible (le script de démarrage suffit).

Référent AWS : Assil Fehim, son Learner Lab porte toute l'infrastructure.
