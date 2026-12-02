//
//  VideoPoCView.swift
//  mypersonalfit
//

import AVKit
import SwiftUI

/// One HLS stream to try in the video provider spike (MYP-7, docs/adr/0002-video-streaming.md).
struct VideoPoCStream: Identifiable, Hashable {
    let id: String
    let provider: String
    let note: String
    let url: URL?
}

extension VideoPoCStream {
    /// Paste each provider's playback URL here after uploading the test video
    /// (steps in docs/poc/video-upload.md). Rows without a URL show as "not uploaded yet".
    static let candidates: [VideoPoCStream] = [
        VideoPoCStream(
            id: "mux",
            provider: "Mux",
            note: "https://stream.mux.com/J9M9S3mz301iKbe02hitT297Gu3unxcZ9K5008h00cUc02rA.m3u8",
            url: URL(string: "https://stream.mux.com/J9M9S3mz301iKbe02hitT297Gu3unxcZ9K5008h00cUc02rA.m3u8")
        ),
        VideoPoCStream(
            id: "cloudflare",
            provider: "Cloudflare Stream",
            note: "https://customer-{CODE}.cloudflarestream.com/{VIDEO_UID}/manifest/video.m3u8",
            url: nil
        ),
        VideoPoCStream(
            id: "aws",
            provider: "S3 + CloudFront + MediaConvert",
            note: "https://{DISTRIBUTION}.cloudfront.net/{VIDEO}/{VIDEO}.m3u8",
            url: nil
        ),
        VideoPoCStream(
            id: "mux-test",
            provider: "Public test stream (Mux)",
            note: "Baseline: proves AVPlayer + HLS work before any upload.",
            url: URL(string: "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8")
        ),
        VideoPoCStream(
            id: "apple-test",
            provider: "Public test stream (Apple)",
            note: "Baseline: Apple's fMP4 HLS example.",
            url: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/img_bipbop_adv_example_fmp4/master.m3u8")
        )
    ]
}

/// Debug-only screen that plays each candidate's HLS stream in AVPlayer.
struct VideoPoCView: View {
    var streams: [VideoPoCStream] = VideoPoCStream.candidates

    var body: some View {
        List(streams) { stream in
            if let url = stream.url {
                NavigationLink {
                    VideoPoCPlayer(title: stream.provider, url: url)
                } label: {
                    row(for: stream, status: "Ready")
                }
            } else {
                row(for: stream, status: "Not uploaded yet")
            }
        }
        .navigationTitle("Video PoC")
    }

    private func row(for stream: VideoPoCStream, status: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text(stream.provider)
                .textStyle(.title)
                .foregroundStyle(AppColors.textPrimary)
            Text(status)
                .textStyle(.label)
                .foregroundStyle(AppColors.textSecondary)
            Text(stream.note)
                .textStyle(.caption)
                .foregroundStyle(AppColors.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct VideoPoCPlayer: View {
    let title: String
    let url: URL

    @State private var player: AVPlayer?

    var body: some View {
        VideoPlayer(player: player)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .task {
                let player = AVPlayer(url: url)
                self.player = player
                player.play()
            }
            .onDisappear { player?.pause() }
    }
}

#Preview {
    NavigationStack {
        VideoPoCView()
    }
    .background(AppColors.background)
    .padding(AppSpacing.screenHorizontal)
}
