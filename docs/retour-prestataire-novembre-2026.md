# Retour appli mobile novembre 2026

## Commentaire général

Syslat mobile est reconnu comme étant une bonne appli de terrain. Il faut s'en inspirer. Pourquoi pas redemander une démo de ses points forts à Quentin ?

## Modifications à faire

L'application mobile gère maintenant la configuration des tables et champs par projet, mais il reste quelques modifications à faire :

## Identifiants

L'appli mobile doit pouvoir appliquer, en plus de la configuration des champs et des types, la configuration des identifiants. Chaque type a son propre format d'identifiant (voir la doc API et les settings de l'appli web), et cette configuration doit pouvoir être appliquée sur le mobile.

Éventuellement, proposer sur l'appli mobile d'éditer les nombres minimum et maximum affectés à chaque type d'entité, pour se les partager par utilisateur. Par exemple, pour l'utilisateur A, les US créées vont de 1 à 500 et pour le B de 500 à 1000 (paramètre dans l'appli mobile, par type). Ou alors une distribution paire/impaire, ou tous les N numéros, pour que les personnes travaillant à proximité aient une continuité dans la numérotation. Sinon si pas trop lourd on paramètre ça côté serveur et appli web.

Précisions :

- La configuration d'identifiant est déjà renvoyée par l'API dans chaque type (`identifierConfig` : `identifierFormat`, `minCode`, `maxCode`). Le mobile ne la lit pas encore.
- Le format mélange du texte fixe et des jetons (par exemple `ID_UA`, `ID_PARENT`, `NUM_PARENT`, `NUM_USPATIAL`) et un compteur. Le compteur est calculé par partition (par exemple par UE parente) : une plage « de 1 à 500 » n'a donc de sens que pour un format à compteur simple.
- Hors ligne, le mobile ne peut proposer qu'une suggestion : seul le serveur connaît l'état du compteur. Le serveur reste l'autorité : unicité vérifiée dans le projet, et un doublon renvoie un 409 qu'il faut gérer à la synchronisation (proposer un autre identifiant, ou laisser le serveur en générer un).
- Recommandation : paramétrer le partage des numéros **côté serveur**, par utilisateur et par type, plutôt qu'en réglage local du mobile. Un réglage local se désynchronise entre deux appareils d'un même utilisateur, et le serveur ne le connaît pas. Une allocation de type `{début, pas}` (début = rang de l'utilisateur, pas = nombre d'utilisateurs) couvre à la fois les plages, le paire/impair et le « tous les N ». Le serveur doit alors accepter des numéros non consécutifs.
- À conserver : l'identifiant saisi à la main doit être envoyé dans le champ racine `identifier` de la requête (création et modification), et non dans `answers`, où il est ignoré.

## Optimisation de la synchronisation

Les endpoints pour récupérer les vocabulaires et champs ont été modifiés, mais le chargement du vocabulaire est long. Il faudrait pouvoir optimiser, soit côté mobile, soit en créant un nouvel endpoint qui récupère toute la config d'un coup, si cela n'a pas trop d'impact sur le serveur.

Aussi, est-ce qu'on garde une synchronisation par instance, par organisation ou par projet ? Une synchronisation par projet (« synchroniser le projet ») peut suffire peut-être ?

Précisions :

- Aujourd'hui le nombre d'appels est de l'ordre de projets × types × champs : un appel pour chaque liste de valeurs de chaque champ de chaque type.
- Proposition : une synchronisation **par projet**, plus un petit lot par organisation (lieux, annuaire, types de projet). Rien à prévoir « par instance », en dehors de la connexion.
- Pour un nouvel endpoint : une réponse par projet contenant catalogues de types et listes de valeurs, avec `ETag` (réponse 304 si rien n'a changé) ou un paramètre `updatedSince` pour ne renvoyer que ce qui a changé.
- À faire avant et après : mesurer le nombre d'appels et la durée de la première synchronisation sur un projet réel.

## Switch formulaire complet / formulaire terrain

Dans l'appli web, il sera possible de spécifier pour un champ s'il fait partie ou non du formulaire terrain. Ce sera certainement une propriété en plus sur la config des champs renvoyée par l'API. Il faudra pouvoir basculer entre le formulaire complet et le formulaire terrain, qui ignore les champs non marqués « terrain ». Ou, s'il n'y a pas de bascule, l'application mobile n'affiche que les champs de terrain.

Précisions :

- Quand la propriété est absente, le champ fait partie du formulaire terrain.
- Un champ masqué en mode terrain ne doit jamais être effacé : une modification faite sans ce champ doit le laisser inchangé côté serveur (à confirmer côté API).
- Prévoir l'interaction avec les règles conditionnelles de champs : un champ terrain peut dépendre d'un champ non terrain.

## Mesures

Les sections des formulaires côté web ont un bouton « ajouter une mesure », qui permet d'ajouter à une entité une mesure en plus des champs proposés. À implémenter sur l'appli mobile pour enregistrer des mesures.

Précisions :

- Aujourd'hui le mobile ne gère que les champs de mesure déjà présents dans le formulaire.
- Il faut préciser comment une mesure supplémentaire est enregistrée par l'API : un nouveau champ dans `answers`, ou un endpoint dédié.
- Il faut aussi la liste des unités disponibles par type de mesure, et le comportement hors ligne : création de la mesure avec un identifiant temporaire, envoi à la synchro, gestion d'un conflit.

## Contenant

Ajout de la table « contenant » dans l'appli mobile. Cette table doit pouvoir être accessible depuis l'appli.

Précisions :

- Les endpoints existent côté serveur (`/containers`, `/projects/{id}/containers`, et `container-types` avec la config d'identifiant). Il faut préciser les écrans attendus : liste, fiche, création et modification.
- Il faut préciser le lien avec les mobiliers : le champ « contenant » d'un mobilier est aujourd'hui en lecture seule sur le mobile. Il doit pouvoir être renseigné, et un contenant doit pouvoir afficher les mobiliers qu'il contient.
- Il faut préciser le comportement hors ligne : création d'un contenant, puis rattachement d'un mobilier à ce contenant avant la synchro.

## Chip « connecté / hors ligne »

Le chip dans le header prend beaucoup de place. À remplacer par une simple icône ?

Précisions :

- L'icône doit changer d'aspect selon l'état (connecté, hors ligne, synchronisation en cours, erreur).
- Un appui sur l'icône doit donner l'état détaillé et accéder à la file d'attente, avec un badge indiquant le nombre d'actions en attente d'envoi.

## Définition et « unités liées »

La définition apparaît sous le champ, ce qui prend de la place sur l'écran. Pas nécessaire de l'afficher.

En bas de la fiche, la section « unités liées » n'est pas nécessaire, car des champs de la fiche gèrent déjà ça (fait partie de, contient, antérieur, etc.).

Précisions :

- Ne supprimer la section « unités liées » qu'une fois les champs de relation éditables sur le mobile (voir « Champs encore en lecture seule »). Aujourd'hui ils sont en lecture seule : les retirer ferait perdre la possibilité de modifier ces liens.

## Champs de relation

Ces champs de relation prennent énormément de place, car il y a le champ de recherche, puis la liste à cocher en dessous. Ne pourrait-on pas les faire apparaître dans un drawer qui s'ouvre depuis le bas quand on clique sur le champ ?

Précisions :

- Dans le drawer : recherche, sélection multiple, et rappel des éléments déjà choisis sous forme de pastilles que l'on peut retirer.
- Prévoir un chargement par pages avec recherche (sur un gros projet, la liste peut dépasser plusieurs milliers d'UE), y compris hors ligne à partir des données synchronisées.
- Le champ lui-même n'affiche que les éléments choisis, sur une ou deux lignes.

## Droits

L'API renvoie `_permissions` et `canCreate`, mais le mobile ne les lit pas. Résultat : boutons visibles, puis 403.

Précisions :

- Masquer ou désactiver, selon `_permissions`, les actions de modification, de suppression et de création, sur chaque fiche et chaque liste (et selon `canCreate` pour la création dans un projet).
- Hors ligne, conserver les derniers droits connus, et gérer proprement un 403 reçu à la synchronisation (message clair, action marquée en erreur plutôt que perdue).

## Champs encore en lecture seule

UE liée (antérieur, postérieur, synchrone, document).

Précisions :

- Ces champs doivent devenir éditables (ajout et retrait de liens), y compris hors ligne, avec le même drawer que les autres champs de relation.
- C'est un préalable à la suppression de la section « unités liées ».
