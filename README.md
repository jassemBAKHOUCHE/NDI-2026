# Mémoire vive : musée des réussites de l'Humanité, 2006–2046

Équipe :  Les poulettes


Projet de la Nuit de l'Info 2026 : un musée en ligne, présenté pour le défi
« Le dRAMe de la pénurie » (image Docker la plus petite possible).

## Lancer le projet

Depuis le registre public :

    docker run --rm -p 8080:8080 ghcr.io/jassembakhouche/ndi-2026:latest

Ou en construisant localement :

    docker build --provenance=false -t musee .
    docker run --rm -p 8080:8080 musee

Puis ouvrir <http://localhost:8080>. Machine x86-64 (amd64) uniquement.
La construction télécharge Alpine, NASM et pigz ; l'exécution n'a besoin d'aucun
accès à Internet.

## Le musée

Un bâtiment à étages avec un ascenseur : plus on monte, plus on avance dans
le temps. Un seul étage est affiché à la fois.

| Étage | Contenu |
|---|---|
| RC | 2006–2026 : des faits réels |
| 1 | 2027–2036 : trois souvenirs du futur |
| 2 | 2037–2046 : trois autres |
| 3 | À vous : des actions possibles dès maintenant |

Les témoins et les événements des étages 1 et 2 sont **fictifs**. Chaque pièce
part d'un fait réel, signalé par « Already true ».

## Choix techniques

- **Une seule page HTML**, sans JavaScript : l'ascenseur utilise les sélecteurs
  CSS `:target` et `:has` (navigateurs récents).
- **Aucune ressource externe** : polices du système, dessins en SVG.
- **Serveur en assembleur** (`s.asm`), sans libc, avec un en-tête ELF écrit à la
  main. La page, compressée en deflate, est intégrée au binaire.
- **Image `scratch`** contenant un seul fichier, exécuté sans privilèges.

Le serveur crée un processus par connexion, envoie la réponse en entier, coupe
les connexions de plus de 10 secondes et s'arrête dès `docker stop`.

## Mesures

| Élément | Taille |
|---|---|
| `index.html` | 4 509 octets |
| Page compressée (`pigz -11 -z -c` sous Alpine) | 2 066 octets |
| Binaire (`s`, serveur et page sous Alpine) | 2 470 octets |
| Image Docker (`overlay2`, `docker build --provenance=false`) | 2,47 ko |

Mesures vérifiées avec `docker build --provenance=false -t musee .` et `docker image ls musee` (pilote `overlay2`). La taille affichée peut varier selon le pilote de stockage (`containerd` ajoute des métadonnées) :

    docker info -f '{{.Driver}} {{.DriverStatus}}'

## Pistes étudiées

| Piste | Décision |
|---|---|
| Dessins SVG au trait | Retenue : principal gain sur la page |
| `--provenance=false` | Retenue : environ 1,8 ko de moins (essai sur un prototype) |
| HTML sur une ligne, balises facultatives | Retenue : fichier plus court, gain faible après compression |
| ASCII avec entités HTML | Écartée : plus lourd après compression |
| Texte sans accents | Écartée : français et accessibilité dégradés |
| WebAssembly, unikernel | Écartées sans essai : un moteur ou un système en plus |
| Code machine saisi à la main | Écartée : mêmes octets que l'assembleur |
| Image écrite sans `docker build` | Expérience (`main.py`) |

## Expérience : image écrite à la main

`main.py` fabrique une image OCI sans les métadonnées ajoutées par
`docker build`. Ce n'est **pas** la méthode principale. Avec containerd :

    docker create --name extrait musee
    docker cp extrait:/s ./s
    docker rm extrait
    python3 main.py
    docker load -i main.tar
    docker run --rm -p 8080:8080 main

## Limites

- Toute adresse renvoie la même page.
- La requête n'est pas analysée et `Accept-Encoding` n'est pas vérifié :
  avec `curl`, ajouter `--compressed`.
- Serveur conçu pour ce défi, pas pour la production.

## Fichiers

| Fichier | Rôle |
|---|---|
| `index.html` | Le musée |
| `s.asm` | Le serveur |
| `Dockerfile` | Compression, assemblage et image finale |
| `main.py` | Expérience d'image minimale |
## Démonstration de P = NP

1. **Cas algébrique** : `P = NP ⇔ P(1 - N) = 0 ⇔ P = 0` ou `N = 1`. CQFD.
2. **Cas général (théorème de Fermat, version pénurie de RAM)** : nous avons découvert une démonstration véritablement merveilleuse de `P = NP`, mais cette image Docker est trop petite pour la contenir.

*(Clin d'œil également glissé à l'étage 2 du musée, année 2046.)*
