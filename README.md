# Heirlooms / Équipements Héritage by Strez (CoA)

> **Version Alpha (1.1.1).** L'addon fonctionne, mais il est encore en test : des erreurs ou des prix faux sont possibles. Merci de les signaler à [addons.coa.strez@gmail.com](mailto:addons.coa.strez@gmail.com).

Addon World of Warcraft pour **Conquest of Azeroth**, royaume **Rexxar** (client 3.3.5a, Interface 30300).

Il recense les **objets d'héritage**, montre ceux que vous avez déjà sur le compte, les **livre en un clic**, et indique **où acheter les autres et à quel prix**.

![Fenêtre de l'addon Équipements Héritage en jeu](images/apercu.jpg)

## Fonctionnalités

- 122 objets d'héritage rangés par emplacement. Ceux qui ne sont pas en vente actuellement sont dans un groupe à part et ne comptent pas dans les totaux.
- L'état de chaque objet :
  - **Sur le perso** (vert) : équipé, dans les sacs ou à la banque ;
  - **Sur le compte** (jaune) : dans la collection cosmétique, un clic le livre dans vos sacs ;
  - **Autre perso** (orange) : vu sur un autre personnage mais absent de la collection, à envoyer par courrier ;
  - **un prix** (rouge) : manquant. « coffre » veut dire que l'objet se trouve dans un coffre de Tiraxis.
- **Tout livrer** : livre les objets affichés qui manquent au personnage, après confirmation.
- Filtres par état, par emplacement et par type d'armure.
- Infobulle avec les statistiques de l'objet et ses points de vente : collection cosmétique, Tiraxis, Chromie, Gardien du Temps. Un prix en vert veut dire que vous avez de quoi payer.
- Fenêtre déplaçable et redimensionnable, bouton de minimap.
- Interface en **sept langues** : français, anglais, allemand, espagnol, russe, italien et portugais. Certains noms d'objets restent en anglais.

## Installation

1. Téléchargez **[HeritageCoA.zip](https://github.com/rfstrez-star/Heirlooms-CoA-By-Strez/raw/main/HeritageCoA.zip)**.
2. Décompressez-le dans le dossier `Interface\AddOns\` du jeu.
3. Vérifiez que vous obtenez `Interface\AddOns\HeritageCoA\HeritageCoA.toc`.
4. Lancez le jeu et cochez **Équipements Héritage by Strez** dans la liste des addons.
5. Tapez `/heritage` ou cliquez sur le bouton de la minimap.

> **Important :** le dossier doit s'appeler exactement `HeritageCoA`. N'utilisez pas le bouton **Code → Download ZIP** de GitHub : il donne un dossier en trop et l'addon n'apparaît pas.

## Commandes

| Commande | Effet |
| --- | --- |
| `/heritage` ou `/heirloom` | Afficher ou masquer la fenêtre |
| `/heritage info` | Résumé dans le chat |
| `/heritage scan` | Relire la collection et les sacs |
| `/heritage lang fr` (ou `en`, `de`, `es`, `ru`, `it`, `pt`, `auto`) | Changer la langue |
| `/heritage minimap` | Afficher ou masquer le bouton de la minimap |
| `/heritage debug` | Voir ce que répond le jeu (à joindre à un signalement) |

## Bon à savoir

- Le royaume demande d'avoir atteint le niveau 60 une fois pour acheter et utiliser les héritages.
- Les prix viennent des [données publiques du serveur](https://github.com/Conquest-of-AzerothCore/azerothcore-wotlk-coa) (28/12/2026) et peuvent changer. Ceux de la collection cosmétique sont lus en direct.
- Certaines armes obtenues par jeton peuvent ne pas entrer dans la collection : c'est un problème connu du serveur.
- Chaque personnage doit se connecter une fois pour apparaître dans « Aussi sur ».

## English

> **Alpha version (1.1.1).** Still being tested: please report bugs and wrong prices to [addons.coa.strez@gmail.com](mailto:addons.coa.strez@gmail.com).

**Heirlooms by Strez** lists the Conquest of Azeroth heirlooms (Rexxar realm, client 3.3.5a), shows which ones you own, delivers them in one click, and tells you where to buy the others and for how much.

- **Install:** download **[HeritageCoA.zip](https://github.com/rfstrez-star/Heirlooms-CoA-By-Strez/raw/main/HeritageCoA.zip)** and extract it into `Interface\AddOns`. You must end up with `Interface\AddOns\HeritageCoA\HeritageCoA.toc`.
- **Green:** on this character. **Yellow:** in the account's Vanity collection, click to deliver. **Orange:** on another character only, send it by mail. **Red price:** missing.
- **Hover an item** for its stats and every place that sells it.
- **Languages:** English, French, German, Spanish, Russian, Italian and Portuguese. Type `/heirloom lang en`.
- **Commands:** `/heirloom` toggles the window. Type `/heirloom help` for the full list.

---

## Contact & autres addons / Contact & other addons

- **Contact :** [addons.coa.strez@gmail.com](mailto:addons.coa.strez@gmail.com)
- **Nos addons CoA / Our CoA addons:**
  - [Stones of Retreat CoA](https://github.com/rfstrez-star/Stones-of-Retreat-CoA) : pierres de retraite / Stones of Retreat
  - [CoA Translate by Strez](https://github.com/rfstrez-star/CoA-Traduction-FR-By-Strez) : traduction du jeu (FR, DE, ES, RU, IT, PT) / game translation
  - [Bazaar Token / Jetons du Bazar](https://github.com/rfstrez-star/Jetons-du-Bazar-CoA) : suivi des jetons du Bazar / Bazaar token tracker
  - [Tous les dépôts / All repositories](https://github.com/rfstrez-star?tab=repositories)
