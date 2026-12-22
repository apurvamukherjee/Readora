import Foundation

enum PageTemplate {
    /// Scripts are off and the policy blocks everything but images, because the text may come from anywhere.
    static func html(content: String, css: String = "") -> String {
        let nonce = UUID().uuidString
        let policy = "default-src 'none'; img-src https: data:; style-src 'nonce-\(nonce)'; form-action 'none'; base-uri 'none'"
        return """
        <!doctype html><html><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <meta http-equiv="Content-Security-Policy" content="\(policy)">
        <style nonce="\(nonce)">\(baseCSS)\(css)</style></head>
        <body><article id="content">\(content)</article></body></html>
        """
    }

    private static let baseCSS = """
    :root { --bg:#12151B; --fg:#E8EAF0; --muted:#969EAD; --line:rgba(150,158,173,.25); --code:rgba(150,158,173,.14); --link:#A5B4FC;
      --font:ui-serif,Georgia,serif; --size:19px; --leading:1.65; --width:680px; --gap:1em; --top:56px; }
    * { box-sizing:border-box; }
    html { background:var(--bg); -webkit-text-size-adjust:100%; }
    body { margin:0; background:var(--bg); color:var(--fg); font:var(--size)/var(--leading) var(--font); }
    article { max-width:var(--width); margin:0 auto; padding:var(--top) 24px 160px; overflow-wrap:break-word; }
    p,ul,ol,blockquote,pre,.table { margin:0 0 var(--gap); }
    .plain { white-space:pre-wrap; }
    h1,h2,h3,h4,h5,h6 { line-height:1.25; margin:1.9em 0 .6em; font-weight:650; text-wrap:balance; }
    h1 { font-size:1.9em; letter-spacing:-.015em; } h2 { font-size:1.45em; } h3 { font-size:1.2em; } h4,h5,h6 { font-size:1em; }
    article > :first-child { margin-top:0; }
    a { color:var(--link); text-underline-offset:.15em; }
    blockquote { padding-left:1.1em; border-left:3px solid var(--line); color:var(--muted); font-style:italic; }
    code { font:.84em/1.5 ui-monospace,Menlo,monospace; background:var(--code); padding:.12em .35em; border-radius:5px; }
    pre { background:var(--code); padding:16px 18px; border-radius:12px; overflow-x:auto; } pre code { background:none; padding:0; }
    img { max-width:100%; height:auto; border-radius:10px; } hr { border:0; border-top:1px solid var(--line); margin:2.6em auto; width:30%; }
    .table { overflow-x:auto; } table { border-collapse:collapse; width:100%; font-size:.9em; }
    th,td { padding:.5em .7em; border-bottom:1px solid var(--line); text-align:left; vertical-align:top; }
    .center { text-align:center; } .right { text-align:right; }
    li { margin:.25em 0; } .task { list-style:none; margin-left:-1.3em; } .task p { display:inline; } .missing { color:var(--muted); }
    ::highlight(rd-important) { background-color:rgba(250,204,21,.38); } ::highlight(rd-idea) { background-color:rgba(96,165,250,.38); }
    ::highlight(rd-question) { background-color:rgba(192,132,252,.38); } ::highlight(rd-action) { background-color:rgba(74,222,128,.34); }
    ::highlight(rd-reference) { background-color:rgba(251,146,60,.38); }
    """
}
