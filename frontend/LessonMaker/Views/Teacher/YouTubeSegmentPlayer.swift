import SwiftUI
import WebKit

/// Apna https domain. youtube.com NAHI (error 152), nil NAHI (error 153)
private let playerOrigin = "https://lessonmaker.app"

struct YouTubeSegmentPlayer: UIViewRepresentable {
    let videoId: String
    let parts: [YouTubeLinkUtils.Segment]

    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator { var key = "" }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true                 // fullscreen mein na jaye
        cfg.mediaTypesRequiringUserActionForPlayback = []    // autoplay
        let web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = .black
        web.scrollView.isScrollEnabled = false
        return web
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        let key = videoId + parts.map { "\($0.start ?? -1)-\($0.end ?? -1)" }.joined(separator: ",")
        guard context.coordinator.key != key else { return }
        context.coordinator.key = key
        web.loadHTMLString(Self.html(videoId, parts), baseURL: URL(string: playerOrigin))
    }

    // sheet band hone par audio bhi band ho
    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        web.loadHTMLString("", baseURL: nil)
    }

    static func html(_ videoId: String, _ parts: [YouTubeLinkUtils.Segment]) -> String {
        // [[120,180],[240,420]]  (null = start se / end tak). Parts nahi = poori video
        let partsJs = parts.isEmpty ? "[[null,null]]" :
            "[" + parts.map { "[\($0.start.map(String.init) ?? "null"),\($0.end.map(String.init) ?? "null")]" }
                       .joined(separator: ",") + "]"
        return """
        <!DOCTYPE html>
        <html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>html,body{margin:0;height:100%;background:#000}#p{width:100%;height:100%}</style>
        </head><body>
        <div id="p"></div>
        <script src="https://www.youtube.com/iframe_api"></script>
        <script>
        var VIDEO = "\(videoId)";
        var PARTS = \(partsJs);
        var i = 0, player;
        function load(n) {
          var s = PARTS[n], o = { videoId: VIDEO };
          if (s[0] !== null) o.startSeconds = s[0];
          if (s[1] !== null) o.endSeconds = s[1];
          player.loadVideoById(o);
        }
        function onYouTubeIframeAPIReady() {
          player = new YT.Player('p', {
            width: '100%', height: '100%', videoId: VIDEO,
            playerVars: { playsinline: 1, rel: 0, modestbranding: 1, autoplay: 1, origin: "\(playerOrigin)" },
            events: {
              onReady: function () { load(0); },
              onStateChange: function (e) {
                if (e.data === YT.PlayerState.ENDED && i < PARTS.length - 1) { i++; load(i); }
              },
              onError: function (e) {
                document.body.innerHTML =
                  '<p style="color:#fff;font:14px sans-serif;padding:16px">This video cannot be played here (error ' + e.data + '). ' +
                  '<a style="color:#8ab4f8" href="https://www.youtube.com/watch?v=' + VIDEO + '">Open in YouTube</a></p>';
              }
            }
          });
        }
        </script>
        </body></html>
        """
    }
}

/// Link tap par YouTube ho to in-app player sheet, warna normal browser.
/// Student ki LessonPage / preview par `.handlesYouTubeLinks()` laga dein.
struct YouTubePlay: Identifiable { let id = UUID(); let videoId: String; let parts: [YouTubeLinkUtils.Segment] }

struct YouTubeLinkHandler: ViewModifier {
    @State private var playing: YouTubePlay?
    func body(content: Content) -> some View {
        content
            .environment(\.openURL, OpenURLAction { url in
                let s = url.absoluteString
                if let id = YouTubeLinkUtils.videoId(s) {
                    playing = YouTubePlay(videoId: id, parts: YouTubeLinkUtils.segments(from: s))
                    return .handled
                }
                return .systemAction
            })
            .sheet(item: $playing) { p in
                YouTubeSegmentPlayer(videoId: p.videoId, parts: p.parts)
                    .aspectRatio(16/9, contentMode: .fit)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(Color.black)
                    .presentationDetents([.medium])
            }
    }
}
extension View { func handlesYouTubeLinks() -> some View { modifier(YouTubeLinkHandler()) } }
