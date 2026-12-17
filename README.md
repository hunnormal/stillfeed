# Stillfeed

**Social media without the slot machine.** Stillfeed is a free, open-source iPhone app that shows Instagram without Reels, Explore, suggested posts and ads, and opens the chronological "Following" feed by default. Direct messages, profiles, search and the people you follow stay.

> Status: early prototype (version 0.1). Instagram only. Expect rough edges.

*Deutsch weiter unten.*

## What it does

- **No Reels feed and no Explore grid.** Search stays, as a plain search page.
- **One Reel at a time.** A Reel someone sends you plays, but swiping on to the next one is stopped.
- **Following feed first.** Opens the chronological feed of accounts you follow instead of "For you".
- **Optional:** hide stories, comments, the whole home feed, or use messages only. Grayscale mode.
- **A quiet counter** of today's time and posts seen.
- **Nothing leaves your phone.** No account, no server, no analytics. You sign in on Instagram's own page; the session cookie stays in the app's storage on your iPhone.

## How it works

iOS does not let one app change another, so Stillfeed cannot edit the Instagram app. It shows instagram.com in a web view and applies its own style and script rules to the page. Everything lives in four files:

| File | Role |
| --- | --- |
| `Stillfeed/InstagramWebController.swift` | The one long-lived web view (never reloaded when you switch screens), navigation rules, sign-out |
| `Stillfeed/InstagramScripts.swift` | Styles injected before the page draws, and the page script that follows Instagram's changes |
| `Stillfeed/InstagramRules.swift` | Which addresses are redirected (Reels, Explore, comments, messages-only) |
| `Stillfeed/InstagramSettings.swift` | The switches, stored on the device |

When Instagram changes its website, the rules may need an update. Fixes are welcome.

## Run it on your iPhone

You need a Mac with Xcode and a free Apple ID.

1. Open `Stillfeed.xcodeproj` in Xcode.
2. Select the **Stillfeed** target → **Signing & Capabilities** → choose your **Team** (your Apple ID; add it under Xcode → Settings → Accounts if needed). If the bundle identifier is taken, change `io.github.hunnormal.stillfeed` to something of your own.
3. Connect your iPhone, select it as the run destination and press **Run**.
4. On the iPhone: Settings → General → VPN & Device Management → trust your developer certificate. Turn on Developer Mode if iOS asks.

With a free Apple ID the app runs for 7 days, then you install it again from Xcode.

**Tip:** put Stillfeed where Instagram used to be on your home screen, or delete the Instagram app, so habit opens the calm version.

## Limits

- Posting photos and videos is limited on Instagram's website. Use the Instagram app for that.
- No push notifications for new messages (there is no server to send them).
- Some message features do not exist on the web (for example sending videos or view-once photos).
- Instagram may change its website at any time; a rule can stop working until it is updated.

## Roadmap

1. Instagram prototype (this version)
2. Rules as separate files, more switches, YouTube without Shorts
3. Optional lock of the original apps through Apple's Screen Time APIs (needs a paid developer account)
4. More networks, multiple accounts

## Not affiliated

Stillfeed is an independent project. It is not affiliated with, endorsed by or connected to Instagram, Meta, or any other app it works with. Instagram is a trademark of Meta Platforms, Inc.

## License

GNU General Public License v3.0, see [LICENSE](LICENSE). You may use, change and share Stillfeed freely; copies and changed versions must stay open source under the same license.

Stillfeed is and stays free. If it helps you, a donation link will follow.

---

## Deutsch

**Social Media ohne Spielautomat.** Stillfeed ist eine kostenlose Open-Source-App für das iPhone. Sie zeigt Instagram ohne Reels, Explore, vorgeschlagene Beiträge und Werbung und öffnet standardmäßig den chronologischen Feed „Gefolgt“. Nachrichten, Profile, Suche und die Leute, denen du folgst, bleiben.

- Kein Reels-Feed, kein Explore-Raster. Die Suche bleibt.
- Ein geschicktes Reel spielt, Weiterwischen zum nächsten geht nicht.
- Optional: Storys, Kommentare, den ganzen Feed ausblenden oder nur Nachrichten. Graustufen.
- Ein ruhiger Zähler für die heutige Zeit und gesehene Beiträge.
- Kein Konto, kein Server, keine Analyse. Du meldest dich direkt auf der Seite von Instagram an, die Anmeldung bleibt auf deinem iPhone.

**Auf dem iPhone ausführen:** `Stillfeed.xcodeproj` in Xcode öffnen, unter Signing & Capabilities dein Team (Apple-ID) wählen, iPhone anschließen und auf Run tippen. Danach auf dem iPhone unter Einstellungen → Allgemein → VPN und Geräteverwaltung dem Entwicklerzertifikat vertrauen. Mit einer kostenlosen Apple-ID läuft die App 7 Tage, dann einfach neu aufspielen.

**Grenzen:** Posten ist auf der Instagram-Website eingeschränkt, es gibt keine Push-Mitteilungen für neue Nachrichten, und Änderungen an Instagrams Website können einzelne Regeln brechen.
