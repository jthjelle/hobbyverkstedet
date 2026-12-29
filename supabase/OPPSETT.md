# Slik skrus profilene på

Profilene er på i grenen `profiler`, som ligger på testadressen. På `kreadabra.no` kommer de når grenen flettes til `main`.

1. **Prosjekt (gjort):** `Hobbyverkstedet` (`ibtlxhtsydgfczqyjtzb`) i `eu-north-1`, Stockholm.
2. **Database (gjort):** `migrations/20261228000000_profiler.sql` er kjørt, og tilgangsreglene er prøvd. Sikkerhetssjekken varsler om `put_save` og `delete_account`. Det er med vilje: De kjører med utvidet tilgang, men sjekker selv hvem som er innlogget.
3. **Adresser (gjort)** (Authentication → URL Configuration): Site URL er `https://kreadabra.no/`. Under Redirect URLs ligger den og testadressen `https://profiler-kreadabra.jthjelle.workers.dev/`.
4. **E-postmaler** (Authentication → Emails): Lim inn `innlogging-epost.html` i både «Magic link or OTP» og «Confirm sign up». Førstegangsinnlogging bruker den andre malen. Emne: `Logg inn på Kreadabra`. På gratisplanen kan malene først endres når egen SMTP er koblet til (punkt 5). Fram til da virker standardlenken fra Supabase, men uten kode og på engelsk.
5. **Avsender:** Koble til egen SMTP med det nye domenet. Uten den sender Supabase bare til medlemmer av organisasjonen. Legg inn SPF og DKIM hos domeneleverandøren. SMTP-passordet skrives rett inn i Supabase, aldri i koden.
6. **Verdier:** `url` og `key` (den offentlige nøkkelen) er satt. `eier` og `kontakt` er fylt ut, så profilene er på i denne grenen. Bruk aldri `service_role` eller en hemmelig nøkkel her.
7. **Utlegging:** Øk `VERSION` i `sw.js`, oppdater README og flett grenen `profiler` til `main`.

8. **Database for deling (gjort):** `migrations/20261228000100_deling.sql` er kjørt, og reglene er prøvd.
9. **Deg som administrator:** Logg inn på siden én gang. Kjør så dette i SQL-editoren, med din egen adresse: `insert into public.admins select id from auth.users where email = '…';` Da får du knappen «Motiver å se på» under Profiler.

## Deling av egne motiver

- Alt er privat til barnet velger «Del med andre» og en voksen godkjenner. Godkjenning krever innlogging med e-post den siste halvtimen, og det sjekkes i databasen.
- Alle kan se delte motiver. Tommel, hjerte og stjerne krever profil: én per barn, og ikke på familiens egne motiver.
- Alle kan si fra. Da skjules motivet med en gang, til en administrator har sett på det. Er det vurdert som i orden, blir det stående ved nye meldinger, men kommer i køen igjen.
- Det delte er en kopi. Endres motivet, må den nye utgaven godkjennes.

## Hvordan det virker

- En voksen logger inn med lenke eller kode fra e-posten. Hvert barn har en profil med kallenavn og figur, høyst åtte per voksen.
- Alt lagres først på enheten. Kopien på nett oppdateres når enheten har nett.
- Har to enheter endret noe samtidig, slås det sammen: Det som er lagt til på en av dem, beholdes, og det som er fjernet, forsvinner.
- Databasen slipper bare en voksen til sine egne barn. Sletting av kontoen fjerner også alle profilene.
- Innloggingslenken ligger etter `#` i adressen, så den sendes ikke til webserveren.
