# Fiche de cadrage

(à compléter par l'équipe et à faire valider par l'intervenant en séance 8)

Équipe : <nom de l'équipe>

Membres : <Membre 1, référent Git>, <Membre 2, référent AWS>, <Membre 3>, <Membre 4>

Suppléant du référent AWS : <nom>

Contexte : NovaSphere. <décrire en cinq lignes l'activité et le besoin>

Ce que servent les instances : une page web qui indique l'environnement, l'identifiant de
l'instance et si le secret est chargé ("secret chargé : oui").

Extension choisie : les tests de module (terraform test), exécutés dans la CI du module. Elle
n'a besoin d'aucune NAT Gateway et ne crée rien de plus dans le lab.

Ce qu'on écarte : HTTPS (pas de domaine dans le lab), RDS et NAT (facturés à l'heure),
Packer et Ansible (le script de démarrage suffit).

Référent AWS : <nom>, son Learner Lab porte toute l'infrastructure.
