# Spraymap wall parser

Spraymap turns a wall photo into a reviewed digital hold map. An intelligence provider proposes normalized hold polygons, flags ambiguous relationships such as jibs mounted on larger holds, and asks the wall administrator focused questions. The administrator replies in plain language; each answer triggers a complete corrected parse until the map is approved.

## Current scope

- Responsive desktop and mobile admin flows
- PNG, JPEG, and WebP wall uploads through Active Storage
- OpenAI, Gemini, and local demo provider adapters
- Structured hold polygons, bounding boxes, confidence, and uncertainty questions
- Iterative natural-language correction with full analysis history
- PostgreSQL and Solid Queue
- AWS S3 production storage
- Fly.io container configuration

This repository intentionally contains no custom or specialist computer-vision model.

## Local development

Requirements: Ruby 4.0.10, PostgreSQL 16+, and libvips.

```sh
bundle install
bin/rails db:prepare db:seed
bin/dev
```

Open `http://localhost:3000`. Development defaults to the deterministic `mock` provider and seeds a reviewable demo wall. Copy `.env.example` into your preferred local environment manager to exercise a live provider.

## Provider configuration

Set `INTELLIGENCE_PROVIDER` to `gemini` or `openai`, plus the matching API key. `INTELLIGENCE_MODEL` is deliberately configurable so model changes do not require a deployment.

The provider must return the schema in `Intelligence::Provider.result_schema`. Every correction request contains the source image, current map, and administrator feedback. Responses always replace the complete hold map while preserving stable hold IDs when possible.

## AWS storage

Production uses the `amazon` Active Storage service. Supply `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`, and `S3_BUCKET`. The bucket should be private; Rails serves signed blob URLs.

## Fly.io

`fly.toml` uses the production Dockerfile, runs migrations as a release command, and runs Solid Queue inside Puma for the initial single-machine deployment.

```sh
fly postgres create
fly postgres attach --app spray-wall-parser-samburgess <postgres-app-name>
fly secrets set RAILS_MASTER_KEY="$(cat config/master.key)"
fly secrets set AWS_ACCESS_KEY_ID=... AWS_SECRET_ACCESS_KEY=... AWS_REGION=... S3_BUCKET=...
fly secrets set INTELLIGENCE_PROVIDER=gemini GEMINI_API_KEY=... INTELLIGENCE_MODEL=gemini-2.5-flash
fly deploy
```

The Fly app has not been provisioned by this repository; rename the `app` field in `fly.toml` if the current name is unavailable.

## Verification

```sh
bin/rails test
bin/rails zeitwerk:check
bin/brakeman --no-pager
bin/rubocop
```
