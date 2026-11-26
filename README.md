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

Open `http://localhost:3000`. OpenAI is the default intelligence provider. Development seeds the real spray-wall fixture at `test/fixtures/files/real-spray-wall.jpeg`; when no provider or API key is configured, that seed alone uses the deterministic mock so the review interface remains available. Mock outlines are illustrative and do not claim image-recognition accuracy.

To run a real local parse, configure the key in the process environment, restart the app, and retry the wall analysis:

```sh
export OPENAI_API_KEY=...
export INTELLIGENCE_PROVIDER=openai
export INTELLIGENCE_MODEL=gpt-6.2-astra
bin/rails intelligence:check
bin/dev
```

## Provider configuration

The default is OpenAI with `gpt-6.2-astra`, a vision-capable Responses API model that supports Structured Outputs. The request sends the original-resolution image and requires the hold map to match the application JSON schema. `INTELLIGENCE_REASONING_EFFORT` defaults to `high` for the dense visual task.

All provider selection lives in `Intelligence::Configuration`. Override `INTELLIGENCE_PROVIDER`, `INTELLIGENCE_MODEL`, or `INTELLIGENCE_REASONING_EFFORT` at runtime, so a model update does not require a source change. Before deployment—or after receiving a model retirement notice—run `bin/rails intelligence:check`. For OpenAI it verifies that the configured model is still available; unavailable-model errors tell the operator to update `INTELLIGENCE_MODEL`.

The `Model lifecycle` GitHub workflow runs this availability check weekly once the repository has an `OPENAI_API_KEY` Actions secret. Set the optional `INTELLIGENCE_MODEL` repository variable whenever production moves to a different model; otherwise the workflow checks the code default.

Gemini remains available as an alternate adapter by setting `INTELLIGENCE_PROVIDER=gemini`, `INTELLIGENCE_MODEL`, and `GEMINI_API_KEY`.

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
fly secrets set OPENAI_API_KEY=...
fly deploy
```

The non-secret OpenAI provider, model, and reasoning defaults live in `fly.toml`; they can be changed with Fly environment configuration when a model is updated or deprecated.

The Fly app has not been provisioned by this repository; rename the `app` field in `fly.toml` if the current name is unavailable.

## Verification

```sh
bin/rails test
bin/rails zeitwerk:check
bin/brakeman --no-pager
bin/rubocop
```
