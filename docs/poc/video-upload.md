# Video provider PoC: uploading the test video (MYP-7)

Use the **same** source file for every provider (e.g. a 1–2 min 1080p MP4 of an exercise). After each upload, paste the HLS URL into `VideoPoCStream.candidates` in `mypersonalfit/Presentation/Views/VideoPoC/VideoPoCView.swift`, run the app, and open Account → Developer → *Video playback PoC*.

Keep tokens in your shell only. **Never commit them** and never put them in the app.

## Mux

1. Create an account at mux.com and an access token (Settings → Access Tokens, permissions: Mux Video read/write).
2. Create the asset from a public URL of the file (or use a direct upload, below):

   ```bash
   curl https://api.mux.com/video/v1/assets \
     -X POST -H "Content-Type: application/json" \
     -u "$MUX_TOKEN_ID:$MUX_TOKEN_SECRET" \
     -d '{"inputs":[{"url":"https://example.com/test.mp4"}],"playback_policies":["public"],"video_quality":"basic"}'
   ```

   For a local file: `POST /video/v1/uploads` with `{"new_asset_settings":{"playback_policies":["public"],"video_quality":"basic"},"cors_origin":"*"}`, then `curl -X PUT -T test.mp4 "<url from the response>"`.
3. When the asset is `ready`, the HLS URL is `https://stream.mux.com/{PLAYBACK_ID}.m3u8`.

## Cloudflare Stream

1. In the Cloudflare dashboard enable Stream (minimum: one $5/month storage block) and create an API token with *Stream: Edit*.
2. Upload:

   ```bash
   curl -X POST "https://api.cloudflare.com/client/v4/accounts/$CF_ACCOUNT_ID/stream" \
     -H "Authorization: Bearer $CF_API_TOKEN" \
     -F file=@test.mp4
   ```

3. When `readyToStream` is true, the HLS URL is `https://customer-{CODE}.cloudflarestream.com/{VIDEO_UID}/manifest/video.m3u8` (shown in the dashboard under the video's *Settings*).

## S3 + MediaConvert + CloudFront

1. Create an S3 bucket (block public access on) and upload `test.mp4` to `input/`.
2. In MediaConvert create a job: input `s3://BUCKET/input/test.mp4`, output group **Apple HLS** to `s3://BUCKET/hls/test/`, using the system preset ladder (e.g. 1080p, 720p, 480p AVC). Give it an IAM role with S3 read/write on the bucket.
3. Create a CloudFront distribution with the bucket as origin using **Origin Access Control**, and apply the bucket policy CloudFront offers.
4. The HLS URL is `https://{DISTRIBUTION}.cloudfront.net/hls/test/test.m3u8`.

Note the time each step took — setup effort is part of the comparison.

## Checks per provider

- Plays on the simulator and on a real device (Debug build on the phone).
- Starts quickly; switching between Wi-Fi and a throttled connection (Network Link Conditioner) changes quality without stalling.
- Seeking works.
