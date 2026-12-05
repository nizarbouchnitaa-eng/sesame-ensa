# Sésame — Gestionnaire de mots de passe et détecteur de fuites

Projet de fin de semestre en C# et WPF pour Windows. Sésame réunit un coffre chiffré local, un générateur de mots de passe et une consultation à la demande de Pwned Passwords. L’interface est en français. Un stockage de fichiers local remplace l’administration d’une base de données ou d’un serveur.

**Version 1.1** · Windows x64 · Interface WPF en français · Backend C#

![Aperçu de conception de l’écran de création du coffre](docs/Apercu_Sesame.png)

*Aperçu de conception. Le portail cuivré et l’emblème sont les illustrations embarquées dans l’application.*

Pour démarrer sans Visual Studio, suivre un bouton jusque dans le backend, fabriquer l’exécutable et inviter les membres de l’équipe, ouvrir le [guide illustré par le code du projet](docs/Comprendre-et-partager.md).

## Démarrage sous Windows 11 x64

**Pour utiliser l’application**, extraire entièrement l’archive de la version Windows, ouvrir le dossier obtenu et lancer **Sesame.exe**. Le runtime .NET est inclus. Au premier démarrage, choisir une phrase de passe maître d’au moins 15 caractères et la confirmer. Pour une démonstration, saisir exclusivement des comptes fictifs. Aucun compte prédéfini n’est livré.

**Pour construire sans Visual Studio**, installe le SDK .NET 10 puis lance **Publier-Windows.cmd** dans le dossier de la solution. Retrouve **publication/Sesame.exe**. Le workflow GitHub fourni peut aussi construire cette version sur une machine Windows.

**Pour modifier le projet dans Visual Studio**, extraire les sources et ouvrir **Sesame.sln** dans Visual Studio Community 2026, avec le SDK .NET 10 et la charge de travail « Développement Desktop .NET ». Dans l’Explorateur de solutions, clic droit sur **Sesame.Desktop**, puis **Définir comme projet de démarrage**. Appuyer sur **F5**.

Depuis PowerShell dans le dossier contenant Sesame.sln, les mêmes étapes se font avec les commandes suivantes.

```powershell
dotnet restore Sesame.sln
dotnet build Sesame.sln -c Release --no-restore
dotnet run --project Desktop/Sesame.Desktop.csproj -c Release --no-build
```

## Parcours d’utilisation

1. Dans **Mon coffre**, cliquer sur **Nouvelle fiche**. Saisir un service, un identifiant et un mot de passe, puis cliquer sur **Enregistrer**. L’adresse du site et les notes sont facultatives.
2. Pour retrouver une fiche, rechercher une partie du service ou de l’identifiant. Sélectionner le résultat dans la liste pour le modifier. Les modifications doivent être enregistrées avant le verrouillage automatique.
3. Dans **Générateur**, choisir une longueur de 12 à 128 caractères et les familles autorisées, puis cliquer sur **Générer un mot de passe**. **Utiliser dans la fiche** insère le résultat dans l’éditeur. L’enregistrement reste une action explicite.
4. Dans une fiche, la robustesse estimée et la réutilisation s’affichent pendant la saisie. **Vérifier les fuites** lance la seule consultation réseau métier. Cliquer sur **Enregistrer** pour conserver le résultat daté. La modification du secret efface le résultat précédent.
5. **Diagnostic** présente les fiches enregistrées dont le mot de passe est faible, réutilisé ou signalé dans une fuite. Une vérification dite indisponible peut être relancée.
6. **Paramètres** permet de régler le délai d’inactivité de 1 à 60 minutes et d’enregistrer une copie déjà chiffrée. **Verrouiller** ferme la session. Pour consulter une copie, choisir **Ouvrir un fichier coffre…** et fournir son mot de passe maître. Les modifications ultérieures sont écrites dans le fichier ainsi ouvert.

Le coffre initial se trouve dans `%LOCALAPPDATA%\SesameENSA\personnel.sesame`. Le fichier voisin avec l’extension supplémentaire `.lock` sert à empêcher deux écritures concurrentes. Windows libère le verrou à la fermeture du processus. Seul le fichier .sesame est nécessaire pour transférer une sauvegarde. L’oubli du mot de passe maître entraîne la perte d’accès au contenu.

## Structure du code

| Composant | Responsabilité | Fichier à ouvrir |
|---|---|---|
| Coffre | Dérivation de clé, chiffrement authentifié, lecture, écritures atomiques, copie chiffrée et verrou d’accès | Core/Vault.cs |
| Générateur et diagnostic | Tirages cryptographiques, validation des catégories et estimation de robustesse | Core/Passwords.cs |
| Client de fuites | Calcul local du préfixe, requête HTTPS, comparaison locale, erreurs et annulation | Core/BreachChecker.cs |
| Écrans WPF | Écran de création et de déverrouillage, éditeur de fiche, générateur, diagnostic et paramètres | Desktop/MainWindow.xaml |
| Comportement de l’interface | Déclenchement des commandes, validation, session, annulation lors du verrouillage et intégration Windows | Desktop/MainWindow.xaml.cs |
| Présentation | Palette, styles de typographie, boutons, champs et focus clavier | Desktop/App.xaml |
| Vérifications reproductibles | Scénarios du coffre et du client HTTP, requêtes simulées, option de test réseau réel | Tests/Program.cs |

**Part du C#**. L’équipe peut présenter 100 % de la logique applicative développée en C#. Les projets Core, les gestionnaires d’événements Desktop et les tests ont des sources C#. Le XAML décrit les écrans. La plateforme .NET, les services Windows et l’API HIBP sont des dépendances externes. La solution utilise les événements WPF pour relier les écrans au cœur indépendant de l’interface.

## Pourquoi le coffre se déverrouille uniquement avec la phrase maître

À la création, le programme génère un sel aléatoire de 16 octets. PBKDF2-HMAC-SHA256 transforme la phrase maître et ce sel en une clé de 32 octets après 600 000 itérations. Le coût de ce calcul ralentit les tentatives hors ligne sur une copie volée du fichier. Une phrase maître longue et imprévisible reste essentielle.

Les fiches et le délai de verrouillage sont sérialisés en UTF-8 en mémoire, puis chiffrés ensemble avec AES-256-GCM. Chaque sauvegarde utilise un nonce aléatoire neuf de 12 octets. Le tag de 16 octets permet de détecter un mauvais secret ou une modification du fichier. La taille maximale du coffre est de 16 Mio. Pour les volumes visés par ce projet, chiffrer toutes les fiches à chaque sauvegarde simplifie la cohérence des données.

| Octets du fichier | Signification |
|---|---|
| 0–7 | Signature et version ASCII SESAME01 |
| 8–11 | 600 000 itérations, entier 32 bits petit-boutiste |
| 12–27 | Sel aléatoire |
| 28–39 | Nonce de l’écriture |
| 40–55 | Tag d’authentification GCM |
| 56 jusqu’à la fin | Contenu chiffré |

Les 40 premiers octets sont authentifiés en tant que données associées. Le programme valide les tailles et les paramètres avant le calcul coûteux. Le fichier temporaire ne reçoit que des données déjà chiffrées. Le remplacement du fichier de destination intervient après l’écriture et la synchronisation de la copie temporaire.

## Exemple de vérification de fuite

Pour le mot public de démonstration `password`, les cinq premiers caractères de l’empreinte SHA-1 sont `5BAA6`. Le client appelle uniquement `https://api.pwnedpasswords.com/range/5BAA6` avec l’en-tête `Add-Padding: true`. Le serveur renvoie des suffixes avec leur nombre d’occurrences. Sésame compare le suffixe complet sur le PC et ignore les lignes de remplissage à zéro. SHA-1 intervient uniquement dans ce protocole de recherche. Le chiffrement du coffre repose sur AES-GCM.

| État | Interprétation et décision |
|---|---|
| Présent dans des fuites connues | Ce secret apparaît dans le corpus consulté. Le remplacer sur tous les services où il est utilisé. Le compteur concerne le secret, indépendamment du compte affiché. |
| Aucune correspondance dans la base consultée | Aucune occurrence positive n’a été trouvée au moment de la consultation. L’estimation locale de robustesse reste pertinente. |
| Vérification indisponible | Absence de connexion, erreur du service ou réponse inexploitable. Réessayer plus tard. |
| Aucune vérification pour cette saisie | Le secret est nouveau, a changé ou n’a jamais été vérifié. |

Le service distant reçoit le préfixe et les métadonnées habituelles de connexion, dont l’adresse IP. Aucune clé API n’est nécessaire. La vérification de fuite porte uniquement sur le mot de passe de la fiche sélectionnée.

## Exécuter les tests

Le lanceur de tests en C# utilise le SDK .NET 10. La suite standard crée son propre dossier temporaire et utilise des réponses HTTP contrôlées, donc elle fonctionne hors ligne après compilation. Le code de sortie vaut zéro si toute la suite réussit.

```powershell
dotnet run --project Tests/Sesame.Tests.csproj -c Release
```

Le mode suivant interroge le vrai service pour le mot public de démonstration « password ». Il exige Internet et n’accède à aucun coffre utilisateur.

```powershell
dotnet run --project Tests/Sesame.Tests.csproj -c Release -- --live-hibp
```

**Vérifications effectuées pour cette livraison**. Compilation Release de la solution avec le SDK 10.0.404, exécution des 22 scénarios hors ligne, contrôle réel du mot public ci-dessus avec résultat positif et publication de l’exécutable pour Windows x64. Le détail de la suite se trouve dans RESULTATS-TESTS.txt. Compilation et tests ont été effectués sous Linux. La recette visuelle WPF sur Windows reste à réaliser.

## Démonstration de soutenance sur le PC Windows

| Temps | Manipulation | Point à expliquer |
|---|---|---|
| 0–1 min | Créer un coffre et une fiche « Portail étudiant », identifiant etudiant.demo@example.org, mot de passe fictif « password ». Enregistrer. | La phrase maître ouvre le fichier local. La fiche est faible et figure dans les fuites connues. |
| 1–2 min | Cliquer sur « Vérifier les fuites », observer le résultat, puis enregistrer la fiche. | Montrer pourquoi seuls cinq caractères de l’empreinte quittent le PC et pourquoi le service ne révèle pas quel compte a fuité. |
| 2–3 min | Créer « Club robotique » avec le même secret. Ouvrir « Diagnostic ». | Deux fiches concernées par la réutilisation. Le diagnostic local fonctionne hors ligne. |
| 3–4 min | Depuis la seconde fiche, générer un mot de passe de 20 caractères, l’utiliser puis enregistrer. | L’alerte de réutilisation disparaît et la première fiche reste signalée. |
| 4–5 min | Sauvegarder une copie, verrouiller, tester un mauvais mot de passe maître puis rouvrir avec le bon. | Intégrité du coffre et réouverture de la sauvegarde avec la phrase maître. |

Sur Windows, vérifier également le verrouillage après une minute d’inactivité, le masquage du secret quand on change d’onglet, la coupure du réseau pendant une vérification et le nettoyage du presse-papiers. Copier un autre texte avant les 30 secondes pour vérifier que Sésame le préserve.

## Limites de la version universitaire

Sésame protège les données au repos. Pendant une session ouverte, le programme a besoin des secrets en mémoire et les chaînes gérées par .NET ne sont pas toutes effaçables à la demande. Le code efface les tableaux d’octets sensibles qu’il contrôle, retire les fiches de l’interface au verrouillage et demande à Windows d’exclure la copie de l’historique et de la synchronisation du presse-papiers. Un logiciel malveillant déjà actif sur le poste ou un gestionnaire tiers de presse-papiers pourrait néanmoins lire un secret lors de son utilisation.

L’estimation de robustesse applique des règles explicables de longueur, de motifs connus et de répétition. Les données de HIBP évoluent dans le temps. L’application n’effectue pas de surveillance en arrière-plan. Cette version universitaire n’a pas fait l’objet d’un audit de sécurité indépendant.

## Reproduire la version Windows x64

```powershell
dotnet publish Desktop/Sesame.Desktop.csproj -c Release -r win-x64 --self-contained true -p:PublishProfile=Windows-x64 -o publication
```

## Références

- [API officielle Pwned Passwords](https://haveibeenpwned.com/API/v3#PwnedPasswords)
- [Microsoft Learn — AES-GCM en .NET](https://learn.microsoft.com/en-us/dotnet/api/system.security.cryptography.aesgcm.encrypt?view=net-10.0)
- [OWASP — Paramètres PBKDF2](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html#pbkdf2)
- [Microsoft Learn — WPF](https://learn.microsoft.com/fr-fr/dotnet/desktop/wpf/overview/)
- [Microsoft Learn — Formats du presse-papiers Windows](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-formats)
