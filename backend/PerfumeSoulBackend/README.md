# PerfumeSoulBackend

Backend service for Perfume Soul, built with Vapor.

## Local run

Open terminal and go to the backend folder:

```bash
cd /Users/afon.com/Desktop/iOS-разработка/Perfume_Soul/PerfumeSoul/backend/PerfumeSoulBackend
```

Build the project:

```bash
swift build
```

Configure the database connection in `.env`:

```bash
cp .env.example .env
```

Then set `DATABASE_URL`, for example:

```bash
DATABASE_URL=postgresql://postgres:your-password@localhost:5432/postgres
```

Set `FRAGELLA_API_KEY` in the backend `.env` to show Fragella bottle photos on perfume detail pages. The key stays on the server. `GET /perfumes/:id/notes` returns database details without waiting for the photo provider; iOS requests the optional photo separately through `GET /perfumes/:id/image`. Without a key, when no exact match exists, or when the provider fails, the existing image placeholder remains. The backend uses only Fragella CDN image URLs; it does not download or store the photos.

A successful image lookup without a matching photo returns HTTP 200 without `imageURL`. Provider failures return an error from `/image`, so the same details screen can retry the photo on its next appearance; the loaded details stay available.

The iOS app keeps its remote backend by default, including Debug launches in the Simulator. To use a local backend, set `PERFUME_SOUL_BACKEND_URL=http://127.0.0.1:8080` in the Xcode scheme's Run → Arguments → Environment Variables. Remove the override to return to the default server.

Schema changes for perfume profile metadata and accords are now applied by Fluent migrations during app startup.
The same migration also adds `market_segment` to `perfumes` and backfills it with `luxury`, `daily`, or `niche`.

Other seed/backfill steps remain separate and should be run manually. The 731 daily perfumery histories are bundled with the backend and inserted into `perfumery_history_entries` by a Fluent migration on its first startup. Regenerate the bundled resource after editing the editorial catalog; databases where the migration has already run need a new data migration for later content revisions:

```bash
python3 scripts/generate_perfumery_history_resource.py
```


The 731 days of RU/EN daily horoscopes are loaded into PostgreSQL automatically by a Fluent migration.

`GET /v2/perfumery-history?timeZone=Europe%2FMadrid` selects the current local publication date. The app sends its time zone and `Accept-Language: ru` or `en`; the response contains `publicationDate`, `eventYear`, `title`, and `fullStory`. Dates without a story return 404. The publication window is 2026-12-01 through 2028-11-30.

Backfill perfume profile metadata:

```bash
psql "$DATABASE_URL" -f scripts/fill_perfume_profile_metadata.sql
```

Backfill perfume accords:

```bash
psql "$DATABASE_URL" -f scripts/fill_perfume_accords.sql
```

Backfill perfume stories and English note names:

```bash
psql "$DATABASE_URL" -f scripts/fill_perfume_story_metadata.sql
psql "$DATABASE_URL" -f scripts/fill_perfume_story_english_metadata.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f scripts/fill_note_localized_names.sql
```

Run the server:

```bash
swift run PerfumeSoulBackend
```

Run tests:

```bash
swift test
```

## Docker Compose run

Docker Compose runs the backend together with PostgreSQL 18. `docker-compose.yml` is the production base file that pulls the backend image from GitHub Container Registry. `docker-compose.override.yml` is used automatically for local development, adds the local Docker build, and publishes PostgreSQL on `127.0.0.1:5433` for direct `swift run` and `psql` commands.

Create an env file from the example:

```bash
cp .env.compose.example .env
```

Set a real database password in `.env`. The same `.env` file is shared by local `swift run` and Docker Compose. Compose overrides `DATABASE_URL` for the backend container, so the local `DATABASE_URL` remains for direct Swift runs only.

```env
POSTGRES_PASSWORD=change-this-password
DATABASE_URL=postgresql://perfumesoul:change-this-password@localhost:5433/perfumesoul
```

Use an alphanumeric password because this value is interpolated into `DATABASE_URL`.

Start PostgreSQL and the backend:

```bash
docker compose up -d --build --wait
```

The backend listens on `127.0.0.1:8080` on the host and connects to PostgreSQL through the internal Compose service name `postgres`. Local Compose publishes PostgreSQL on `127.0.0.1:5433` for direct `swift run` and `psql` commands, so it can run alongside a native PostgreSQL server on `5432`; the VPS base compose file does not publish PostgreSQL on a host port. Database data is stored in the `postgres_data` Docker volume. Docker Compose runs the backend with `VAPOR_ENV=production` so the local container mirrors production logging and error behavior; use `swift run PerfumeSoulBackend` for a development Vapor environment.

Treat PostgreSQL major upgrades as dump/restore operations; do not point a newer major image tag at the existing `postgres_data` volume.

Check service status and logs:

```bash
docker compose ps
docker compose logs -f backend
docker compose logs -f postgres
```

Smoke check the backend and bundled quiz resources:

```bash
curl -f http://127.0.0.1:8080/health
curl -f http://127.0.0.1:8080/ready
curl -f http://127.0.0.1:8080/quiz-of-the-day
```

Stop services:

```bash
docker compose down
```

### Publish backend image to GHCR

Use GitHub Container Registry for private image delivery to the VPS:

```text
ghcr.io/afoncom/perfume-soul-backend:latest
```

GitHub Actions builds the Linux image and smoke checks the Docker Compose stack on backend pull requests. After the same checks pass on `main`, CI publishes `latest`, the short commit SHA, and the full commit SHA tags to GHCR. Runs are serialised per branch, so several merges in quick succession may skip the intermediate commits' tags — confirm a tag exists before pinning to it.

```bash
docker manifest inspect ghcr.io/afoncom/perfume-soul-backend:abc1234 > /dev/null && echo ok
```

Deploy or roll back to a specific commit tag by setting `BACKEND_IMAGE_TAG` in `.env` on the VPS:

```env
BACKEND_IMAGE_TAG=abc1234
```

### Docker seed/backfill

Fluent migrations run automatically when the backend starts, including the 731 perfumery histories. Other data seed and backfill scripts still need to be run manually.
The PostgreSQL container mounts `scripts/` and the note translation TSV read-only under `/catalog` for the localized-note backfill.

```bash
docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 < scripts/fill_perfume_profile_metadata.sql

docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 < scripts/fill_perfume_accords.sql

docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 --single-transaction < scripts/fill_perfume_story_metadata.sql

docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 --single-transaction < scripts/fill_perfume_story_english_metadata.sql

docker compose exec -T -w /catalog postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 -f scripts/fill_note_localized_names.sql
```

### VPS deployment

Target Ubuntu 22.04 LTS, 24.04 LTS, or 26.04 LTS. Install Docker and Compose from Docker's official apt repository, then install Nginx, Certbot, and Git:

```bash
apt update
apt install -y ca-certificates curl
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin nginx certbot python3-certbot-nginx git
systemctl enable docker
systemctl start docker
```

Clone the repository and create `.env`. If the repository is private, authenticate HTTPS with a GitHub personal access token that can read the repository, or use an SSH deploy key instead.

```bash
mkdir -p /opt/perfumesoul
cd /opt/perfumesoul
git clone https://github.com/afoncom/Perfume-Soul.git .
cd backend/PerfumeSoulBackend
cp .env.compose.example .env
nano .env
```

Set `COMPOSE_FILE=docker-compose.yml` in `.env` on the VPS so Compose uses the GHCR image and does not auto-merge the local build override:

```env
COMPOSE_FILE=docker-compose.yml
```

If the GHCR package is private, create a GitHub personal access token with `read:packages` and login on the VPS before pulling. Skip `docker login` if the GHCR package is public. Then pull the backend image:

```bash
read -rs GHCR_TOKEN
echo "$GHCR_TOKEN" | docker login ghcr.io -u afoncom --password-stdin
unset GHCR_TOKEN
docker compose pull
```

For the first deploy with an existing PostgreSQL database, create an import dump on the machine hosting the existing database:

```bash
set -o pipefail
pg_dump --clean --if-exists --no-owner --no-privileges \
  -U postgres postgres | gzip > perfumesoul-import.sql.gz
gunzip -c perfumesoul-import.sql.gz | tail -1
```

The final command should print `-- PostgreSQL database dump complete`.

Create the ignored backups directory on the VPS, copy `perfumesoul-import.sql.gz` to `/opt/perfumesoul/backend/PerfumeSoulBackend/backups/`, then restore it before the backend runs migrations:

```bash
mkdir -p backups
docker compose up -d --wait postgres
set -o pipefail
gunzip -c backups/perfumesoul-import.sql.gz | docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 --single-transaction
docker compose up -d --wait --wait-timeout 120
```

Smoke check the first deploy after importing a dump:

```bash
curl -f http://127.0.0.1:8080/health
curl -f http://127.0.0.1:8080/ready
curl -f http://127.0.0.1:8080/quiz-of-the-day
docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -At -c 'SELECT COUNT(*) FROM daily_horoscope_entries'
curl -fs "http://127.0.0.1:8080/perfumes?searchText=&offset=0&limit=1" | grep -q '"id"'
```

A brand-new Docker PostgreSQL volume receives `daily_horoscope_entries` through migration. The history seed script above creates `perfumery_history`, but neither it nor the horoscope migration inserts `brands`, `perfumes`, `notes`, or `perfume_notes` rows. If no dump is imported, start the stack, run the Docker seed/backfill section above, then smoke check the seed-only path:

```bash
docker compose up -d --wait --wait-timeout 120
curl -f http://127.0.0.1:8080/health
curl -f http://127.0.0.1:8080/ready
curl -f http://127.0.0.1:8080/quiz-of-the-day
docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -At -c 'SELECT COUNT(*) FROM daily_horoscope_entries'
```

Update an existing deployment:

```bash
cd /opt/perfumesoul
git pull
cd backend/PerfumeSoulBackend
docker compose pull
docker compose up -d --wait --wait-timeout 120
curl -f http://127.0.0.1:8080/health
curl -f http://127.0.0.1:8080/ready
curl -f http://127.0.0.1:8080/quiz-of-the-day
```

Back up the Docker PostgreSQL database before updates:

```bash
cd /opt/perfumesoul/backend/PerfumeSoulBackend
mkdir -p backups
set -o pipefail
BACKUP_FILE="backups/perfumesoul-$(date +%Y%m%d%H%M%S).sql.gz"
docker compose exec -T postgres \
  pg_dump --clean --if-exists -U perfumesoul perfumesoul | gzip > "$BACKUP_FILE"
gunzip -c "$BACKUP_FILE" | tail -1
```

The final command should print `-- PostgreSQL database dump complete`.

Restore a backup into the Docker PostgreSQL database:

```bash
cd /opt/perfumesoul/backend/PerfumeSoulBackend
set -o pipefail
ls backups/
BACKUP_FILE="backups/perfumesoul-<timestamp>.sql.gz"
docker compose stop backend
gunzip -c "$BACKUP_FILE" | docker compose exec -T postgres \
  psql -U perfumesoul -d perfumesoul -v ON_ERROR_STOP=1 --single-transaction
docker compose start backend
```

Deploy a pinned image tag or roll back:

```bash
cd /opt/perfumesoul/backend/PerfumeSoulBackend
nano .env
docker compose pull
docker compose up -d --wait --wait-timeout 120
```

Nginx reverse proxy example:

Create the Nginx server block:

```bash
nano /etc/nginx/sites-available/api.your-domain.com
```

```nginx
server {
    listen 80;
    server_name api.your-domain.com;

    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Enable the server block and verify the proxy after DNS points to the VPS:

```bash
ln -s /etc/nginx/sites-available/api.your-domain.com /etc/nginx/sites-enabled/
nginx -t
systemctl reload nginx
curl -f http://api.your-domain.com/health
certbot --nginx -d api.your-domain.com
```

## Open in browser

After `swift run`, open:

- http://127.0.0.1:8080/perfumery-history?timeZone=Europe%2FMadrid
- http://127.0.0.1:8080/horoscope/daily
- http://127.0.0.1:8080/perfumes?searchText=dior&offset=0&limit=10
- http://127.0.0.1:8080/perfumes/1/notes
- http://127.0.0.1:8080/perfumes/recommendations?perfumeIDs=1,2,3
- `POST` http://127.0.0.1:8080/personal-perfumes

Response shape on `/perfumery-history` (story text shortened here):

```json
{
  "publicationDate": "2026-12-01",
  "eventYear": 2020,
  "title": "Кимоно, переведённое в аромат",
  "fullStory": "1 декабря 2020 года в Японии вышла коллекция DECORTÉ Kimono. …"
}
```

Expected response on `/horoscope/daily?timeZone=UTC` on 1 December 2026 with `Accept-Language: en` (two of twelve signs shown):

```json
[
  {
    "sign": "aries",
    "energyOfDay": "Start with one important task today and save your energy for what matters."
  },
  {
    "sign": "taurus",
    "energyOfDay": "A steady pace will help you notice details and finish something you have postponed."
  }
]
```

Expected response on `/perfumes/recommendations?perfumeIDs=1,2,3`:

```json
[
  {
    "id": 12,
    "perfumeName": "Eros",
    "brandName": "Versace",
    "matchingNotes": ["Бергамот", "Ветивер", "Кедр"],
    "matchPercentage": 78,
    "longevityScore": 8,
    "sillageScore": 7
  }
]
```

Example request for `/personal-perfumes`:

```json
{
  "sun": "leo",
  "moon": "cancer",
  "ascendant": "scorpio",
  "elementBalance": {
    "fire": 45,
    "earth": 15,
    "air": 10,
    "water": 30
  }
}
```

Expected response on `/personal-perfumes`:

```json
[
  {
    "id": 24,
    "perfumeName": "Ombre Leather",
    "brandName": "Tom Ford",
    "marketSegment": "luxury",
    "matchingNotes": ["Шафран", "Кожа"],
    "matchingAccords": ["leather", "amber"],
    "matchPercentage": 82,
    "longevityScore": 8,
    "sillageScore": 7
  }
]
```

## Recommendation logic

`GET /perfumes/recommendations` is no longer loaded from a JSON fixture.

The endpoint now builds recommendations from PostgreSQL perfume data:

- input: `1` to `3` selected perfume ids
- source data: brand, perfume name, top/middle/base notes, accords, profile metadata, longevity score, sillage score
- output: up to `5` similar perfumes excluding the selected ones

Current backend responsibility:

- load perfume data from PostgreSQL
- build the recommendation candidate list
- exclude the selected perfumes themselves
- calculate the final `matchPercentage`
- deduplicate close perfume clones by signature
- apply deterministic tie-breakers for equal scores
- return matching notes and wear data for the client

The backend is now the single source of truth for recommendation scoring.

## Personal perfume logic

`POST /personal-perfumes` builds a profile-based perfume selection from PostgreSQL. It does not call AI, external recommendation services, or secret API-backed services.

Input:

- `sun`
- `moon`
- `ascendant`
- `elementBalance`

Source perfume data:

- brand
- perfume name
- top, middle, and base notes
- accords
- `fragrance_family`
- `mood_profile`
- `style_profile`
- `longevity_score`
- `sillage_score`
- `market_segment`

The loader maps natal profile data into aromatic preferences:

- Sun controls the core fragrance family, accord, and note direction.
- Moon controls emotional comfort: soft, fresh, sweet, watery, calm, cozy, or intimate facets.
- Ascendant controls the outer impression: brightness, style, intensity, and sillage.
- Element balance strengthens fire, earth, air, and water perfume vectors proportionally.

Current MVP score:

```text
finalScore =
    accordsMatch * 0.35 +
    notesMatch * 0.30 +
    familyMoodStyleMatch * 0.25 +
    longevitySillageMatch * 0.10
```

The endpoint normalizes `finalScore` to `matchPercentage` and returns:

- top 3 where `market_segment = luxury`
- top 3 where `market_segment = daily`
- top 3 where `market_segment = niche`

The MVP does not rebalance between segments. If fewer than 3 perfumes exist in a segment, it returns only the available valid perfumes for that segment.

## Tests

Backend recommendation logic has focused tests for:

- duplicate signature deduplication
- empty accords / optional metadata scoring
- deterministic tie-breakers for equal scores
- personal perfume top 3 selection per market segment
- deterministic personal perfume segment ordering

## Notes for me

- Backend is separate from the iOS app and lives in `backend/PerfumeSoulBackend`.
- First build can take a long time because Swift Package Manager downloads and compiles dependencies.
- `GET /perfumery-history` reads from PostgreSQL. The `perfumery_history_entries` table is populated automatically by its Fluent migration.
- `GET /perfumes` now reads from PostgreSQL, so the local database must be running and contain `brands` and `perfumes`.
- `GET /perfumes/recommendations` also reads from PostgreSQL and depends on populated `perfumes`, `brands`, `notes`, `perfume_notes`, `accords`, and `perfume_accords`.
- `POST /personal-perfumes` depends on populated `market_segment`, profile metadata, notes, and accords.
- `GET /horoscope/daily` reads the current date from `daily_horoscope_entries` in the requested `timeZone` (UTC by default). The migration loads 12 RU/EN entries for every date from 2026-12-01 through 2028-11-30. Outside that range it returns 404; `Accept-Language: ru` selects Russian, otherwise English.
- The legacy quiz uses `Requests/quiz-of-the-day/Resources/quiz-of-the-day.json`; the bank and calendar use `Sources/PerfumeSoulBackend/Resources`.
- `GET /horoscope/daily` now reads from PostgreSQL, so `daily_horoscopes` must be seeded before local run.
- `GET /quiz-of-the-day` preserves the original 15 questions (IDs 1–15) for existing clients and same-day sessions.
- `GET /v3/quiz-of-the-day?dayKey=2026-12-01` returns the 15 ordered question IDs assigned to that local day, localized using `Accept-Language` (Russian by default). No server time zone conversion is performed. The same date retains the same IDs/order across languages, reopenings and deployments. Invalid dates return 400; unpublished dates return 404.
- `quiz-bank.json` and `quiz-calendar.json` are bundled under `Sources/PerfumeSoulBackend/Resources` and imported by Fluent migrations. Calendar inserts use `ON CONFLICT DO NOTHING` to preserve published dates on replay.
- The calendar contains two consecutive **365-day cycles** starting December 1, 2026 (through November 29, 2028, including leap day). Every question ID occurs once per cycle. Each day has 9–10 easy, 4–5 medium and 0–1 hard questions, at least five topics and at most three questions per topic. Topics alternate; a hard question is last. The first 30 days of cycle two exclude IDs from the last 30 days of cycle one. For every second-cycle slot, the oldest previously shown eligible ID is selected across all remaining questions of the same topic/difficulty, including both boundary groups. This is validated for the entire cycle.
- Regenerate and validate both cycles with `python3 scripts/generate_quiz_calendar.py`. The fixed seed makes generation reproducible; the script refuses to change existing published dates. `--regenerate-second-cycle` explicitly permits correcting only the second cycle before it starts and verifies that cycle one is unchanged. `RefreshSecondQuizCycleMigration` applies this correction to existing databases only before December 1, 2027, leaving cycle one untouched. Future cycles must be generated and published before the current calendar ends; do not wrap dates modulo 365 or reshuffle published sets.
- The original and v2 endpoints always preserve their existing sets (v2 ignores `dayKey`): IDs 1–15 on `/quiz-of-the-day`, first 15 bank IDs on `/v2/quiz-of-the-day`. iOS persists the set version and keeps any same-day legacy/bank session (including completion) until the next local day. New sessions from December 1, 2026 use `/v3/quiz-of-the-day` with the same local `dayKey` that is stored with the session. This route requires `dayKey` (400 if absent) and is absent on older backends (404), so bank questions cannot be saved as a calendar session. A failed calendar request leaves saved answers/completion untouched.
- If the server is running, stop it with `Control + C`.

### Catalog product images

Set `FRAGELLA_API_KEY` in the backend environment to enable product photos. The key is never sent to iOS. `GET /catalog/perfumes/:perfumeID/image` returns `{ "imageURL": "https://cdn.fragella.com/images/..." }` for an exact brand/name/concentration match; an unavailable match or missing configuration returns an empty optional URL. Unknown perfume IDs return 404; invalid IDs return 400. Provider/network errors remain errors so the client can retry.

Catalog and detail image endpoints share one Fragella adapter and backend URL cache, injected in `configure`. Concurrent requests for the same perfume share one lookup. Provider errors are not cached, allowing the next request through either endpoint to retry. Successful matches remain in a bounded server memory cache for seven days; missing matches are cached for one hour. iOS separately caches decoded images (32 MiB), downloaded files and resolved URLs (100 MiB, seven days); missing matches expire after five minutes. Cache files live in `Library/Caches` and may be removed by the OS. The catalog fetches photos when cards appear, without loading the full catalog's images upfront.


## Perfume note identity and localization

Details expose `topNoteKeys`, `middleNoteKeys` and `baseNoteKeys`; recommendations and personal perfumes expose `matchingNoteKeys`. These are stable identities, independent of `Accept-Language`. Recognized notes share the existing personal-perfume keys (including `orange_blossom` and `marine_notes`); uncatalogued notes use `note:<database ID>`. `PerfumeNoteKey` is the common identity/alias registry used by matching and scoring. English database names do not participate in scoring.

The iOS `PerfumeNoteFormatter` resolves these keys exclusively through the existing `perfumeNote.*` localization catalog, shared by all three response mappings. Missing translations fall back for that single note, never for the entire list. The old note-name arrays and `notesLanguage` remain compatibility fields for older clients. Details return the entire legacy pyramid in English only when every note has a nonblank English name; otherwise they return the Russian pyramid with `notesLanguage: ru`. Stable key arrays remain available in either case. Details additionally return `topNoteItems`, `middleNoteItems` and `baseNoteItems`: each entry contains its stable `key`, per-note fallback `name` and actual `language`. For an English request, an available nonblank `name_en` is used for that entry; otherwise its Russian name is retained with `language: ru`, independently of neighboring notes. The updated client localizes each key first and then uses that entry's fallback, matching recommendations. Notes-section availability follows resolved entries, not the legacy language flag; generated descriptions use notes only when every resolved name matches the app language. Recommendation profiles retain the key and display name on each pyramid entry, preserving different note IDs even when Russian names are equal; scoring and duplicate signatures use those keys. `name_en` supplies display fallbacks only and never affects identity. Clients connecting to older servers without keys retain the old name-array fallback. The personal-perfume response already contains note keys; iOS now decodes and localizes them through the same formatter without adding a new notes section to that screen.

## Shared perfume card contract

Every search/catalog item, detail response, similar recommendation, personal recommendation,
and daily/recommended candidate contains the same catalog identity:
`perfume: {id: Int, name: String, brand: String, brandID: Int}`. `name` is the catalog perfume
name without a client-generated brand prefix. `brandID` is the real `perfumes.brand_id` foreign
key. No migration, synthetic brand identity, or separate recommendation identity is needed.

Existing flat fields remain temporarily for deployed clients. In particular, search `name`
keeps its existing brand-prefixed display format, catalog keeps `id/name/brand/brandID`, and
recommendations keep `id/perfumeName/brandName`. New clients should read identity from
`perfume`. Scores, matching keys and explanations remain siblings. Existing response wrappers
are unchanged. Lists omit full note pyramids, accords and story; scoring still reads these
internally. Details keep localized notes, stable note keys, per-note language and metadata.

The examples below use the same illustrative catalog row (`id: 42`, `brand_id: 17`).

`GET /perfumes?searchText=Velvet`:

```json
{"items":[{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"name":"House Velvet"}],"hasMore":false}
```

`GET /catalog/perfumes?brandID=17`:

```json
{"items":[{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"name":"Velvet","brand":"House","brandID":17}],"hasMore":false}
```

`GET /perfumes/recommendations?perfumeIDs=1` (optional nil scores are omitted):

```json
[{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"perfumeName":"Velvet","brandName":"House","matchingNotes":["Bergamot"],"matchingNoteKeys":["bergamot"],"matchPercentage":72}]
```

`POST /personal-perfumes`:

```json
[{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"perfumeName":"Velvet","brandName":"House","marketSegment":"daily","matchingNoteKeys":["bergamot"],"matchingAccordKeys":["fresh"],"matchPercentage":72}]
```

Both `POST /daily-perfume/candidates` and `POST /recommended-perfumes/candidates`:

```json
[{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"perfumeName":"Velvet","brandName":"House","natalScore":0.72}]
```

`GET /perfumes/42/notes` with `Accept-Language: en` (example with no optional metadata):

```json
{"perfume":{"id":42,"name":"Velvet","brand":"House","brandID":17},"id":42,"brand":"House","perfumeName":"Velvet","accords":[],"notesLanguage":"en","topNotes":["Bergamot"],"middleNotes":[],"baseNotes":[],"topNoteKeys":["bergamot"],"middleNoteKeys":[],"baseNoteKeys":[],"topNoteItems":[{"key":"bergamot","name":"Bergamot","language":"en"}],"middleNoteItems":[],"baseNoteItems":[]}
```
