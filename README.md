# Kreadabra

(Het tidligere Hobbyverkstedet.)

En gratis hobbyportal for barn fra 5 til 12 år, uten kontoer, betaling og reklame.

Bruk den her: https://jthjelle.github.io/hobbyverkstedet/

Aktivitetene er perler, rutetegning, 3D-figurer av perler, papirbretting, klipp og lim, armbånd, korssting, veving, fargelegging, tegneskole, aktivitetsark (labyrint, sudoku, kryssord, ordjakt, prikk til prikk og finn feil) og spillverksted.

Hele siden ligger i `index.html`. Biblioteket som lager PDF-er (`vendor/`) og skriften (`fonts/`) ligger også her, så siden virker uten nett. GitHub Pages legger ut nettsiden fra rotmappen på `main`. Fremgang, egne motiver og veggen lagres i nettleseren på hver enhet. Under «Voksne» kan de lagres i en sikkerhetskopi og hentes inn på en annen enhet.

## Som app

Siden kan installeres som app fra Chrome på Android (under «Voksne», eller i Chrome-menyen). På iPhone og iPad viser den samme knappen hvordan du bruker «Legg til på Hjem-skjerm» i Safari, og filer åpnes i delingsmenyen, der de kan skrives ut eller lagres. `manifest.webmanifest` styrer navn og ikon, og `sw.js` lagrer filene for bruk uten nett. Endringer i `index.html` kommer av seg selv når enheten er på nett. Endres filer i `vendor/`, `fonts/` eller `icons/`, må `VERSION` i `sw.js` økes.

Kilder og lisenser står i [KILDER.md](KILDER.md).

## Språk

Teksten er skrevet på bokmål i `index.html`. De andre språkene ligger i `sprak/`, én fil for hvert: nynorsk, engelsk, svensk, dansk, polsk og ukrainsk.
Siden følger språket på enheten. Knappen med globus på forsiden bytter språk, og valget huskes.

Nøkkelen i filene er den norske setningen, med `#` der det står et tall. Mangler en setning, vises den på norsk.
Oversettelsene er ikke lest av personer som har språkene som morsmål. Rettelser gjøres rett i språkfilen.

## Deling

Deleknappen sender en lenke til `del/<språk>/<aktivitet>.html`. Disse sidene gir forhåndsvisning i sosiale medier (tekst og bilde fra `del/bilder/`) og sender videre til riktig sted i Kreadabra. Bare aktiviteter fra samlingen kan deles, ikke det barnet har laget. Det brukes ingen skript fra Facebook eller andre.
