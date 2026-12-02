# ADR 0002: Video streaming provider

- **Status:** Accepted
- **Date:** 2026-12-02
- **Issue:** MYP-7 (spike)

## Context

Every exercise is demonstrated by one or more videos (`Video` in `docs/domain.md`, `exercise_id` → Exercise). What we need from video hosting:

- **HLS playback in `AVPlayer`** with adaptive bitrate, so videos start fast on cellular and look good on Wi-Fi.
- **Upload + transcode** without running our own encoding pipeline: trainers upload an MP4/MOV, we get back an HLS URL and a thumbnail.
- **Trainer-scoped access.** Content belongs to one trainer; playback URLs should be protectable (signed/expiring) so they can't be shared freely.
- **Works with the stack from ADR 0001:** Supabase (Postgres + Auth + Edge Functions), app talks plain HTTP with `URLSession`, **no SDKs** in the app.
- One developer, small budget.

Sizing used for the estimate (from the issue): **100 videos × 5 min = 500 stored minutes**, **1,000 users / month**.

## Options compared

| | Mux | Cloudflare Stream | S3 + MediaConvert + CloudFront |
|---|---|---|---|
| **What it is** | Video API: upload → encode → HLS + thumbnails + player analytics. | Video API on Cloudflare's network: upload → encode → HLS/DASH. | Build-your-own: S3 bucket, MediaConvert jobs, CloudFront CDN, glue (Lambda/EventBridge). |
| **Encoding** | Free (basic quality, up to 1080p). | Free. | $0.0075 per normalized min (Basic, SD 1×, HD 2×). A 3-rendition ladder ≈ 5 normalized min per source min. |
| **Storage** | $0.003 / min / month (1080p; 720p cheaper). | $5 / month per 1,000 min (prepaid blocks). | S3 Standard ≈ $0.023 / GB / month. |
| **Delivery** | $0.001 / min at 1080p, **first 100,000 min / month free**. | $1 / 1,000 min delivered, no free allowance. | CloudFront: 1 TB/month free, then $0.085/GB; **or** flat-rate Pro $15/month (50 TB, 10M requests). |
| **Other free allowances** | $20 monthly usage credit on pay-as-you-go. | — | — |
| **HLS for AVPlayer** | `https://stream.mux.com/{playback_id}.m3u8` | `https://customer-{code}.cloudflarestream.com/{uid}/manifest/video.m3u8` | Whatever MediaConvert writes to S3, served via CloudFront. |
| **Thumbnails** | URL API (`image.mux.com/{playback_id}/thumbnail.jpg?time=…`). | URL API (`…/thumbnails/thumbnail.jpg?time=…`). | Extra MediaConvert frame-capture output. |
| **Direct upload from a client** | Direct Upload URL (one-time, no key in client). | Direct Creator Upload / tus. | S3 presigned URL. |
| **Signed playback** | Signed playback IDs (JWT, RS256) — sign in a Supabase Edge Function. | Signed URLs/tokens (JWT) — same. | CloudFront signed URLs/cookies (key pairs). |
| **"Ready" notification** | Webhook `video.asset.ready` → Edge Function updates `video`. | Webhook → same. | EventBridge on MediaConvert job state → Lambda → write to Supabase. |
| **Setup effort** | Low (hours). | Low (hours). | High (days): IAM, job templates, bucket policies, CDN, signing keys, failure handling. |
| **Lock-in** | Medium: playback IDs/URLs are Mux's. Keep originals elsewhere to re-encode. | Medium, same. | Low: standard files in our bucket. |

Prices are list prices from the providers' pricing pages (Mux, Cloudflare Stream docs, AWS MediaConvert and CloudFront pay-as-you-go/flat-rate) as read on 2026-12-01. Check again before production.

## Cost estimate

**Assumption that drives everything: minutes watched.** Delivery is billed per minute watched (Mux, Cloudflare) or per GB (AWS), so the number of users matters only through how much they watch. Three scenarios for 1,000 monthly users:

| Scenario | Watched / user / month | Delivered minutes / month |
|---|---|---|
| Light | 60 min (≈ 3 workouts × 20 min) | 60,000 |
| **Expected** | **150 min** (≈ 2 workouts / week) | **150,000** |
| Heavy | 300 min | 300,000 |

For AWS, bytes per watched minute assume an average of ~4 Mbps (mix of 1080p/720p renditions) ≈ 30 MB/min.

### Monthly cost (USD)

| | Light (60k min) | **Expected (150k min)** | Heavy (300k min) |
|---|---|---|---|
| **Mux** — storage 500 × $0.003 = $1.50; delivery above 100k × $0.001; minus $20 credit | **$0** | **≈ $32** ($1.50 + $50 − $20) | ≈ $182 ($1.50 + $200 − $20) |
| **Cloudflare Stream** — $5 storage block + $1 / 1k delivered | $65 | $155 | $305 |
| **AWS, CloudFront pay-as-you-go** — S3 ≈ $2; 1.8 / 4.5 / 9 TB out, first 1 TB free, then $0.085/GB | ≈ $70 | ≈ $300 | ≈ $700 |
| **AWS, CloudFront flat-rate Pro** — $15 plan (50 TB, 10M req; HLS ≈ 10 req/min watched) + S3 ≈ $2 | ≈ $17 | ≈ $17 | ≈ $17 |

**One-time encoding** of the 500 source minutes: Mux $0, Cloudflare $0, MediaConvert ≈ $19 (500 × 5 normalized min × $0.0075).

What the numbers say:

- At our size, **Mux is the cheapest managed option** thanks to the 100k free delivery minutes. It stays under ~$35/month up to ~150 min watched per user.
- **Cloudflare Stream** is simple and predictable (no free tier, flat $1/1k min) — about 5× Mux in the expected case and 1.7× in the heavy one.
- **AWS on the flat-rate CDN plan** has the lowest bill in the expected and heavy cases (Mux is cheaper in the light one), but that saving (≈ $15/month in the expected case) does not pay for days of pipeline work and ongoing ops for one developer. Pay-as-you-go CloudFront is the most expensive.

## Decision

**Use Mux.** Its stream was tested on the simulator and on a real device. The Cloudflare Stream and AWS uploads were deliberately skipped: they need a paid plan or hours of setup, all three serve standard HLS to the same `AVPlayer`, and neither is likely to beat Mux on cost and effort at launch size (about 20 users, ≈ $0/month on Mux).

1. **Cheapest managed option at our scale** — ≈ $0–35/month for the expected range, free encoding.
2. **Least work.** Upload, adaptive HLS, thumbnails and analytics come built in; no pipeline to run.
3. **Fits ADR 0001 with no SDK in the app.** The app plays a plain HLS URL with `AVPlayer`. Mux's API (create direct upload, signed playback) is called from Supabase Edge Functions with the secret kept server-side; the `video.asset.ready` webhook writes the playback ID into the `video` row.
4. **Trainer scoping.** Use signed playback IDs: the app asks an Edge Function for a short-lived token, the function checks (via RLS/the user's trainer) that the user may see that video, and signs it.

Fallbacks: **Cloudflare Stream** if Mux pricing changes or delivery outgrows the free tier enough to matter; **S3 + MediaConvert + CloudFront flat-rate** if video volume ever makes per-minute pricing expensive (tens of millions of minutes/month).

## Consequences

- **`video.url` becomes a Mux playback ID** (or the HLS URL derived from it). MYP-9/MYP-10 should store `mux_playback_id` (+ `mux_asset_id`, `status`, `duration_seconds`) and derive `url` and `thumbnail_url`.
- **Keep the original uploads** (e.g. in Supabase Storage) so we can re-encode elsewhere — this is our exit from Mux lock-in. Costs storage; decide in the upload task.
- **Secrets stay on the server.** The Mux access token and the signing key live only in Edge Function secrets, never in the app or the repo.
- **Signed playback is untested.** The spike only played a public video. Confirm that our Mux plan includes it and prove it end to end before any real trainer content is uploaded.
- **Delivery is the cost to watch.** Set a Mux usage alert; revisit this ADR if delivered minutes pass ~300k/month or the bill passes ~$150/month.
- **Use basic quality (free encoding), 1080p max.** Exercise demos don't need 4K; this keeps encoding at $0.

## Proof of concept

- `mypersonalfit/Presentation/Views/VideoPoC/VideoPoCView.swift` — debug-only screen (Account tab → Developer → *Video playback PoC*) that plays each candidate's HLS stream in `AVPlayer` via SwiftUI `VideoPlayer`. Two public test streams are wired in as a baseline; paste each provider's URL in `VideoPoCStream.candidates` after uploading.
- `docs/poc/video-upload.md` — how to upload the same test video to each provider and get its HLS URL.

### Acceptance checklist

- [x] Test video uploaded to Mux
- Skipped (see Decision): test video uploaded to Cloudflare Stream
- Skipped (see Decision): test video uploaded to S3 + MediaConvert + CloudFront
- [x] HLS baseline plays in `AVPlayer` on the simulator (public Mux test stream; Apple's not tried yet)
- [x] Mux stream plays on the simulator (iPhone 17)
- [x] Mux stream plays on a real device
- Skipped (see Decision): Cloudflare Stream and AWS playback on the simulator and a real device
- [x] Cost estimate (above)
- [x] Decision recorded (this ADR)
