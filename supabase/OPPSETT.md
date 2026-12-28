# Slik skrus profilene på

Profilene er ferdig bygget, men skrudd av. De vises først når de fire verdiene i `const SB={…}` øverst i skriptet i `index.html` er fylt ut.

1. **Prosjekt:** Lag et eget Supabase-prosjekt i regionen `eu-north-1` (Stockholm). Personvernteksten sier at opplysningene ligger i Sverige. Gratisplanen tillater to aktive prosjekter.
2. **Database:** Kjør `migrations/20261228000000_profiler.sql`. Kjør deretter sikkerhetssjekken (Advisors) i Supabase.
3. **Adresser** (Authentication → URL Configuration): Sett Site URL til `https://jthjelle.github.io/hobbyverkstedet/`, og legg den samme adressen til under Redirect URLs.
4. **E-postmaler** (Authentication → Emails): Lim inn `innlogging-epost.html` i både «Magic link or OTP» og «Confirm sign up». Førstegangsinnlogging bruker den andre malen. Emne: `Logg inn på Hobbyverkstedet`.
5. **Avsender:** Koble til egen SMTP med det nye domenet. Uten den sender Supabase bare til medlemmer av organisasjonen. Legg inn SPF og DKIM hos domeneleverandøren. SMTP-passordet skrives rett inn i Supabase, aldri i koden.
6. **Verdier:** Fyll ut `url`, `key` (den offentlige nøkkelen, `sb_publishable_…`), `eier` og `kontakt`. Bruk aldri `service_role` eller en hemmelig nøkkel her.
7. **Utlegging:** Øk `VERSION` i `sw.js`, oppdater README og flett grenen `profiler` til `main`.

## Hvordan det virker

- En voksen logger inn med lenke eller kode fra e-posten. Hvert barn har en profil med kallenavn og figur, høyst åtte per voksen.
- Alt lagres først på enheten. Kopien på nett oppdateres når enheten har nett.
- Har to enheter endret noe samtidig, slås det sammen: Det som er lagt til på en av dem, beholdes, og det som er fjernet, forsvinner.
- Databasen slipper bare en voksen til sine egne barn. Sletting av kontoen fjerner også alle profilene.
- Innloggingslenken ligger etter `#` i adressen, så den sendes ikke til webserveren.
