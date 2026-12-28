# Slik skrus profilene på

Profilene er ferdig bygget, men skrudd av. De vises først når de fire verdiene i `const SB={…}` øverst i skriptet i `index.html` er fylt ut.

1. **Prosjekt (gjort):** `Hobbyverkstedet` (`ibtlxhtsydgfczqyjtzb`) i `eu-north-1`, Stockholm.
2. **Database (gjort):** `migrations/20261228000000_profiler.sql` er kjørt, og tilgangsreglene er prøvd. Sikkerhetssjekken varsler om `put_save` og `delete_account`. Det er med vilje: De kjører med utvidet tilgang, men sjekker selv hvem som er innlogget.
3. **Adresser** (Authentication → URL Configuration): Sett Site URL til `https://jthjelle.github.io/hobbyverkstedet/`, og legg den samme adressen til under Redirect URLs.
4. **E-postmaler** (Authentication → Emails): Lim inn `innlogging-epost.html` i både «Magic link or OTP» og «Confirm sign up». Førstegangsinnlogging bruker den andre malen. Emne: `Logg inn på Hobbyverkstedet`.
5. **Avsender:** Koble til egen SMTP med det nye domenet. Uten den sender Supabase bare til medlemmer av organisasjonen. Legg inn SPF og DKIM hos domeneleverandøren. SMTP-passordet skrives rett inn i Supabase, aldri i koden.
6. **Verdier:** `url` og `key` (den offentlige nøkkelen) er satt. Fyll ut `eier` og `kontakt`. Da skrus profilene på. Bruk aldri `service_role` eller en hemmelig nøkkel her.
7. **Utlegging:** Øk `VERSION` i `sw.js`, oppdater README og flett grenen `profiler` til `main`.

## Hvordan det virker

- En voksen logger inn med lenke eller kode fra e-posten. Hvert barn har en profil med kallenavn og figur, høyst åtte per voksen.
- Alt lagres først på enheten. Kopien på nett oppdateres når enheten har nett.
- Har to enheter endret noe samtidig, slås det sammen: Det som er lagt til på en av dem, beholdes, og det som er fjernet, forsvinner.
- Databasen slipper bare en voksen til sine egne barn. Sletting av kontoen fjerner også alle profilene.
- Innloggingslenken ligger etter `#` i adressen, så den sendes ikke til webserveren.
