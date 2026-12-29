# Kreadabra

(Het tidligere Hobbyverkstedet, og repoet har fortsatt det navnet.)

En gratis hobbyportal for barn fra 5 til 12 år, uten betaling og reklame. Alt kan brukes uten konto. Foreldre som vil, kan logge inn med e-post og lage en profil til hvert barn.

Bruk den her: https://kreadabra.no

Aktivitetene er perler, rutetegning, 3D-figurer av perler, papirbretting, klipp og lim, armbånd, korssting, veving, fargelegging, tegneskole, aktivitetsark (labyrint, sudoku, kryssord, ordjakt, prikk til prikk og finn feil) og spillverksted.

Hele siden ligger i `index.html`. Biblioteket som lager PDF-er (`vendor/`) og skriften (`fonts/`) ligger også her, så siden virker uten nett. Cloudflare legger ut `main` på kreadabra.no (se `wrangler.jsonc` og `.assetsignore`), og hver annen gren får sin egen testadresse. GitHub Pages legger fortsatt ut den gamle adressen, som bare sender folk videre og tar med det de har lagret. Fremgang, egne motiver og veggen lagres i nettleseren på hver enhet. Under «Voksne» kan de lagres i en sikkerhetskopi og hentes inn på en annen enhet.

## Som app

Siden kan installeres som app fra Chrome på Android (under «Voksne», eller i Chrome-menyen). På iPhone og iPad viser den samme knappen hvordan du bruker «Legg til på Hjem-skjerm» i Safari, og filer åpnes i delingsmenyen, der de kan skrives ut eller lagres. `manifest.webmanifest` styrer navn og ikon, og `sw.js` lagrer filene for bruk uten nett. Endringer i `index.html` kommer av seg selv når enheten er på nett. Endres filer i `vendor/`, `fonts/` eller `icons/`, må `VERSION` i `sw.js` økes.

Kilder og lisenser står i [KILDER.md](KILDER.md).

## Språk

Teksten er skrevet på bokmål i `index.html`. De andre språkene ligger i `sprak/`, én fil for hvert: nynorsk, engelsk, svensk, dansk, polsk og ukrainsk.
Siden følger språket på enheten. Står den på engelsk, men er i Norge (norsk lenger ned i språklisten, eller norsk tidssone), blir det bokmål eller nynorsk. Knappen med globus på forsiden bytter språk, og valget huskes.

Nøkkelen i filene er den norske setningen, med `#` der det står et tall. Mangler en setning, vises den på norsk.
Oversettelsene er ikke lest av personer som har språkene som morsmål. Rettelser gjøres rett i språkfilen.

## Aktivitetsheftet

«Mitt hefte» samler sider fra alle aktivitetene i én PDF med forside, innholdsliste, liste over det man trenger, og fasit bakerst. Knappen «Legg i heftet» ligger på hver aktivitet. Alle PDF-ene lages av de samme funksjonene som ellers, men tegner da i et felles dokument (`hfsub` i `index.html`). Heftet har plass til 40 ting.

## Deling

Deleknappen sender en lenke til `del/<språk>/<aktivitet>.html`. Disse sidene gir forhåndsvisning i sosiale medier (tekst og bilde fra `del/bilder/`) og sender videre til riktig sted i Kreadabra. Det barnet har laget selv, deles bare inne på Kreadabra, og bare når en forelder har godkjent det. Det brukes ingen skript fra Facebook eller andre.

## Profiler

Innlogging, profiler og delte motiver ligger i Supabase. Oppsettet står i [supabase/OPPSETT.md](supabase/OPPSETT.md). Uten `eier` og `kontakt` i `const SB={…}` er alt dette skrudd av.
