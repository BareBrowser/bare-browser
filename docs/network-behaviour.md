# Measured network behaviour

Measured on a Pixel 3 running Android 12, by watching the sockets opened under Bare's own uid
and recording the browser's own network log. For 1.0.0 that covered a wiped profile from first
launch through the welcome screen, a network change and several minutes idle, then several
sites, a page that fails to resolve, and the Languages and Search engine settings. What follows
is what was actually observed, not what was intended. Nothing was captured again for 2.0: what changed since then
is read from the patches, and the paragraphs below say where. 2.0.5 got one capture of the same kind
(fresh profile, about nine minutes, a few pages, a search, a download and the settings pages).
It showed the hosts above and no new ones.

**Chromium's component updater contacts `update.googleapis.com`**, from the first start onwards,
and fetches the components it needs as signed packages over plain HTTP from Google's download
host `edgedl.me.gvt1.com`. It is kept deliberately. These are the components registered in
1.0.0, as `chrome://components` lists them:

| Component | Why it stays |
| --- | --- |
| CRLSet | certificate revocation |
| PKI Metadata | Certificate Transparency |
| Certificate Error Assistant | quality of the TLS interstitial |
| File Type Policies | download danger classification |
| Origin Trials | web compatibility |
| Safety Tips, Crowd Deny | lookalike-domain and abusive-notification lists, applied locally |
| Captcha Providers | left registered: its purpose is not clear enough in the tree to remove it confidently |

Certificate Transparency is enforced from 2.0.4. The list of accepted logs that ships with Chromium is good for 70 days; the PKI Metadata component keeps it current, and Bare reports nothing to Google about it. If the list ever goes stale, Bare stops checking instead of blocking sites.

Registration tells Google an install exists, along with a component id, a version, an install
date and a cohort. Twelve other components were dropped in patch 0000082 for buying nothing here:
the Privacy Sandbox set, Google's omnibox suggestion model, the optimization-hints feed, shopping
and checkout heuristics, on-device AI history strings, and two Safe Browsing lists that nothing
can consult. Actor Safety Lists, the site lists of the Gemini agent this build keeps off, was
dropped in 0000149. There is no Widevine component on Android; protected video goes through the
system's own DRM, below.

Chromium 158 adds a prediction-model component. Patch 0000388 keeps it unregistered, so the component list above is the same as in 2.0.7.

**Widevine provisioning contacts `www.googleapis.com`.** About a minute after startup on a fresh
profile, Chromium has Android's MediaDrm provision two spare Widevine origin identifiers in
advance, so that protected video can start without waiting, and the provisioning request goes to
`www.googleapis.com/certificateprovisioning`. If there is no connection then, it tries again when
the network comes back. It happens whether or not any site ever plays protected video. By the
code, a later start repeats it only once sites have used up the spare identifiers. This is Chromium's default (`kMediaDrmPreprovisioningAtStartup`), and Bare leaves it
as it is.

**On the first run of a fresh profile, most of the rest is uBlock Origin** fetching the filter
lists it ships enabled, from the list maintainers and their CDNs rather than from Google:
`pgl.yoyo.org`, `ublockorigin.github.io`, `ublockorigin.pages.dev`, `malware-filter.pages.dev`,
`malware-filter.gitlab.io`, `curbengh.github.io`, `phishing-filter.pages.dev`, `cdn.jsdelivr.net`,
`filters.adtidy.org` (the AdGuard Mobile Ads list) and `publicsuffix.org`. That happens once and then on the extension's own
schedule. uBlock Origin is installed and fetching these while the welcome screen is still asking
whether you want an ad blocker; turning the switch off removes it, with its settings.

**uBlock Origin updates itself from its author.** Its manifest points Chromium's extension updater
at `cdn.jsdelivr.net` (`gh/gorhill/uBlock@master/dist/chromium/update.xml`), which is checked
about every five hours. That request carries what Chromium's extension updater always sends: the
extension's id and version, the browser's version, the operating system and architecture, the
interface language and the User-Agent. A newer release downloads from `github.com`, served from
`release-assets.githubusercontent.com`. Earlier releases shipped the Chrome Web Store copy, which
checked `clients2.google.com` instead.

**BareFilter makes one request a day while it is on.** uBlock Origin fetches
`https://raw.githubusercontent.com/BareBrowser/bare-browser/main/filters/BareFilter.txt` and keeps
that copy as a filter list. The first fetch happens when BareFilter is switched on or first
subscribed. The request is the plain list download uBlock Origin makes for any filter list. Switching
BareFilter off takes effect from the next start; after that nothing is requested and the copy is
removed. Bare carries no built-in copy of the list.

**The update check contacts GitHub**, and only after the welcome screen has been completed and an
update preference stored. It is at most one request a day, to a public release feed. It sends two
headers, `User-Agent: Bare/<version>` and `Accept: application/atom+xml`, so the request does say
which version is asking. The Google Play build has no update check, because Play updates it.
What it carries beyond that is nothing that identifies you or the phone:
no cookies, no installation identifier, no device model, no Android build. The platform default
User-Agent would have carried the model and the build, so it is replaced. Choosing manual means
nothing leaves the device until the Check for updates row is tapped.

**If you make Google your search engine**, more of Chromium's Google-only behaviour switches on
with it. Focusing the address bar asks `www.google.com/complete/search` for suggestions before you
type anything. By the code, Chromium also preconnects to `www.google.com` from time to time,
prefetches search results, prerenders `www.google.com/search/warmup.html` on focus (`kPrewarm`),
asks `www.google.com/async/folae` whether AI Mode is available, and sends a word you tap on a
page to `www.google.com/s` for Touch to Search. With DuckDuckGo or any other engine none of this
happens. With Google, the new tab page shows the plain Google logo; with DuckDuckGo it shows
DuckDuckGo's, from `staticcdn.duckduckgo.com`.

**Request desktop site sends a Chrome OS User-Agent** (`X11; CrOS x86_64 14541.0.0`), as
Chromium 156 does, where earlier releases said desktop Linux. Its client hints do not match: the
architecture hint says arm, and the bitness hint says 64 even on the 32-bit build. A site can
notice the difference.

**The Chrome Web Store gets that desktop User-Agent at the phone's width.** With a phone
User-Agent the store swaps "Add to Chrome" for "Add to Desktop", which sends the extension to a
signed-in desktop Chrome instead of installing it. So `chromewebstore.google.com` is asked for its
desktop pages. Extension pages then fit the phone's width; the store's front page and category
pages are still laid out for a desktop, so some rows run off the side. Earlier releases did this with a stored desktop-site
setting that covered every `google.com` site; 1.0.1 removes that setting once, on first launch.

**Developer options can change the User-Agent.** Default sends the strings described here. The
other choices are Chrome on five platforms, Edge, Firefox and Safari, or a typed string, and they
apply after a restart. Chrome and Edge send client hints that match; Firefox, Safari and a typed
string send none, as those browsers don't. While one is chosen, Request desktop site is greyed
out. Sites can still tell it isn't really that browser, from `navigator.platform` and similar signals.

**A site can have its own User-Agent.** Under By site, a listed domain and its subdomains get the
User-Agent and client hints you choose for them. The closest listed domain wins. The choice follows
the page in the tab: frames and requests to other sites inside that page get it too, and a listed
site inside another page does not. The list applies after a restart.

**Page translation sends the page's text where you point it.** Translate pages goes to the
server whose address you typed in Settings, Translate pages, after you confirm each time. The
separate Google Translate choice uses Chromium's own Translate. Quick start turns it on; with
Advanced setup it stays off until you turn it on. Both translation paths come from reading patches
0000174 and 0000195 and were not captured.

**The search engine you start with depends on the setup you pick.** Quick start sets Google, and
Advanced setup starts with DuckDuckGo (No AI).

**Some things reach Google only when you do them:**

- **Settings, Help & feedback** opens Google's Chrome help centre at `support.google.com`, after
  checking connectivity against `clients4.google.com` and `www.google.com`.
- **A site you allow to send push notifications** registers with Google's push service, through
  Google Play services, as web push does in Chrome, unless you have picked a push distributor app
  in Settings, Push notifications (0000176). Without one, the subscription it gets back names
  `google.com` as its endpoint and the messages themselves are never delivered: patch 0000007 removes
  the receiver they would arrive through. With one, the subscription names the address that app
  gave out, Google is not asked, and delivery depends on that app. Only the intent actions are
  tested, with a stand-in app written for the purpose; no real distributor has been tried.
- **A payment form that asks for a shipping address** loads address formats from
  `chromium-i18n.appspot.com` when you edit the address.
- **chrome://metrics-internals** can fetch a variations seed from Google if you open it and ask
  for one.
- **An extension installed from the Chrome Web Store** checks for updates at
  `clients2.google.com`, about every five hours, like any other copy of Chromium. Chromium's daily
  request for Web Store metadata about installed extensions is not made: it needs an API key this
  build does not have.
- **A custom home page** may get its icon from Google's favicon server, `t0.gstatic.com`.

The payment form, metrics-internals, the home page icon and Touch to Search above are
read from the code and were not captured.

Extension update checks that do not go to the Chrome Web Store carry any cookies the browser
holds for that host, as upstream Chromium sends them; for uBlock Origin that is `cdn.jsdelivr.net`.
The downloads that follow go without cookies, unless the server refuses one with 401 or 403 and
Chromium tries again with them.

**What no longer happens**, each checked with a capture of the browser's network log:

- No Firebase or InstanceID registration on its own. A fresh profile previously fetched two FCM
  tokens for Chromium's cloud-policy invalidation projects and kept them in shared preferences as
  durable identifiers. Patches 0000078 and 0000083 removed both consumers; the token files are no longer
  created at all. A site you allow to send push notifications still registers, as above.
- No lookup against `accounts.google.com`, from the omnibox or at startup. Typing in the address
  bar used to reach GAIA ListAccounts to decide whether to personalise suggestions. Separately, a
  fresh profile used to POST to ListAccounts about a tenth of a second into every cold start,
  before the welcome screen had been answered. Neither the omnibox nor the account reconcilor was
  behind the startup one: two services asked for the cookie jar while the profile was still being
  built, both only to report metrics, and reading the cookie jar fetched it from Google whenever
  the cached answer was stale. Patch 0000090 stops the read from reaching the network, so the answer
  now comes from the cache. Visiting Google sites and signing in to them is unaffected.
- No Safe Browsing traffic. There was never any: see below.
- No lookup of `google.com` at Google Public DNS when a site cannot be found. Chromium resolved
  it against `8.8.8.8` over plain UDP to diagnose the failure, outside the user's Secure DNS
  setting; 0000141 turns that probe off, and the error page still says the address could not be
  found.
- No request to `translate.googleapis.com` from Settings, Languages, which fetched the list of
  languages Google can translate; 0000142 keeps the list built into Chromium.
- No icons for search engines from Google's favicon server (`t0.gstatic.com`), which Settings,
  Search engine asked for any engine without a built-in icon; 0000144 uses the icon stored from
  visiting the site, or a placeholder.
- No Discover feed and no doodle on the new tab page with Google as the engine. Each new tab
  asked `discover-pa.googleapis.com` for a feed it could not get and `www.google.com/async/ddljson`
  for the day's doodle; 0000154 turns Discover off and 0000155 keeps the built-in logo.
- No hint requests to `optimizationguide-pa.googleapis.com`, which some features sent with the
  hosts of the pages involved even though the request could only be refused; 0000148 stops them
  without an API key.
- No translate ranker model from `www.gstatic.com`. Every tab's translate client could download
  it on a fresh profile, for a decision translation without an API key never asks for; 0000160 gives
  it no URL without a key. A capture from the moment the browser starts showed no request to
  `www.gstatic.com`.
- No translations or CSS documentation for Developer tools from
  `chrome-devtools-frontend.appspot.com`, which the frontend fetched when offered the browser's
  language; 0000146 keeps it to the English files built in.

The 1.0.0 capture reached none of the hosts in this list.

**Two Google paths that earlier releases had are gone in 2.0.5** (patch 0000359).

- **The prefetch proxy.** Until 2.0.4, a Google or YouTube page that published cross-origin
  speculation rules could have Chromium prefetch the pages it names through
  `tunnel.googlezip.net`, after checking it could reach `dns-tunnel-check.googlezip.net` and
  `tls-tunnel-check.googlezip.net`. In 2.0.5 the proxy address and the check addresses are empty
  in the code, so the tunnel cannot be reached. The 2.0.5 capture shows no request to any of the
  three hosts.
- **The leaked-password check.** Chromium's credential API could reach
  `passwordsleakcheck-pa.googleapis.com` to ask whether a saved password appears in a known
  leak. In 2.0.5 the default is off and its switch is gone from the Privacy page. The capture
  shows no contact with that host, but that only means it was not contacted in a normal
  session; the check was not triggered on purpose. The host name is still in the binary
  because the code was not removed. From 2.1 (patch 0000501) the factory that
  would start the check returns nothing, so the check cannot run at all. Read from the patch, not
  captured.

Chromium 156 also started sending HEAD requests to three random hostnames after launch and after
every network change, to detect DNS interception. Patch 0000131 turns that check off.

**Bare Passwords (2.1) makes no request of its own.** Saved logins and 2FA codes live in two files
inside Bare's profile on the phone. A password is encrypted with a random 32-byte key that is itself
wrapped by an Android Keystore key. Website addresses and user names in the login file are **not**
encrypted in 2.1.0, and a 2FA code's account details are not either; only the password and the 2FA secret are.
The screen lock is asked for by Bare before it fills or shows anything (one check covers 60
seconds), but the Keystore key is not tied to your lock, so code running as Bare, or a rooted phone,
does not need the lock to read the vault. Delete my vault asks for the lock twice, deletes the
saved rows, destroys the Keystore key and the wrapped key file, and at the restart overwrites the
two files and their journals with random bytes before deleting them. On flash storage the overwrite
is best effort: the system can keep an old block where no app can reach it, which is why the key
is destroyed first and is the real protection. Tying the key to your screen lock and encrypting
website addresses, user names and 2FA account names are planned for a later release. A copied secret is cleared from the clipboard after 60 seconds, or earlier when the session
ends or the screen turns off. If Bare was closed before that, the next start removes it. Patch 0000501 cuts the Google calls the Chromium password manager
would make: the leaked-password check, the per-site password rules fetched from `gstatic.com`, and
the Safe Browsing reputation check on login pages. This is read from the patches. The 2.1.0 capture
on a Pixel 3 covered launch, the welcome screens, idle, a page load and a Wi-Fi change; it did not
save or fill a password, so it shows no password traffic but does not exercise the feature.

**Filling by an Android autofill service.** When Bare Passwords is off and Android has an autofill
service set (Settings, Passwords and autofill), Bare lets that service fill forms, as Chromium's
platform autofill setting, which Bare leaves on, does. The service receives the form's fields and
what is in them when you tap a field, and what it does next is its own and Android's business, not
Bare's. Until 2.1 Bare refused one such service, Google's own. From 2.1 Google's service still gets
nothing from Bare until you choose "Use my own password manager" on Bare's Passwords page; after
that it fills like any other service, in normal and Incognito tabs alike. Any other service you set
in Android fills as before. Bare does not switch this on or change your service for you: opening
Bare's Passwords page changes nothing, and the service is the one you picked in Android. With Bare Passwords on, forms are not handed to the service.

Traffic from Android itself and from Google Play Services is separate from all of this and is not
affected by anything Bare does.

**Safe Browsing does not work in this build, and no longer claims to.** Chromium Android performs
lookups through a handler that Google injects in its own build and that no public build has. The
settings, the Safety Hub module and the promotional cards all described protection that never
ran, so patch 0000077 removed them. Bare shows no phishing or malware interstitial of its own. Instead, uBlock Origin blocks
addresses on three lists it keeps: uBlock filters - Badware risks, the URLhaus malware list and the
Phishing URL Blocklist. From 2.2 the last two are files Bare points uBlock Origin at
(`urlhaus-filter-agh-online.txt` and `phishing-filter.txt`, both from `curbengh.github.io`), not the
entries in uBlock Origin's own catalogue, so they appear under Filter lists, Imported, and not in
the Malware domains group. Bare sets this up once per profile and leaves a list you turn off turned
off. These lists are smaller than Google's, so some dangerous sites still get through. Untick a
list in uBlock Origin, Filter lists, to turn it off; Bare does not turn it on again. The one thing
Bare does on every start is a check that a profile moved to these files still has a list: if
uBlock Origin's own bad-lists file ever names one of the two files, which makes it ignore that
file, Bare turns the catalogue list it replaced back on. Treat unknown links with care.

**Downloads and the external download manager.** With the external download manager on, a download goes to the app you chose only when you started it. Cookies go along only if you allowed it and the download goes to one named app, either the app you chose in Settings or the app you tap on the download card, and only those the browser would send on that request. They never go through Android's chooser. Incognito downloads stay in Bare.

**Exporting passwords to a CSV file writes them in plain text and does not escape spreadsheet formulas.** Bare asks for your screen lock first and warns that the file isn't encrypted. A value that starts with `=`, `+`, `-` or `@` is written as it is, so a spreadsheet may read it as a formula when you open the file. Bare doesn't change those values, because that would alter the passwords themselves and break importing the file again. Import refuses a file with two 2FA columns instead of guessing which one to use.

**Android's local network permission.** Since 2.1.0 the app's permission list includes `ACCESS_LOCAL_NETWORK`, which Chromium 159 declares for sites and extensions that talk to devices on your own network (a printer or a router page, for example). Bare does not use it by itself and makes no local-network request of its own. If a store form asks about it, that is the reason it is listed.

**Backups, automatic backup and Direct transfer make no internet request.** A backup is a file Bare writes to a folder on the phone, and an automatic backup writes the same file to the folder you picked when you leave Bare. A full backup holds settings, search engines, site settings, bookmarks, the reading list, extensions, open tabs (never Incognito), history and signed-in sessions (cookies). History means the pages and how often you visited them, not every visit. From 2.1 a full backup, and a Direct transfer, also carry the saved passwords, the sites you chose never to save and the 2FA codes. They are read out of the vault when the backup is made and saved again with the new phone's key when you restore, and they go into the same backup file as everything else; without a screen lock they are left out. Automatic backups leave passwords out. If the phone password store cannot be read when a backup is made, the backup fails with an error and no file is saved. A Direct transfer still goes ahead, without the passwords, and marks them as left behind. Full and automatic backups are encrypted. Setup files (Share my setup) are not encrypted, and their header is readable. When you restore, a row called Security settings that lower protection is off by default; in a Move it is on and locked. Direct transfer between two phones uses Wi-Fi Direct on the local radio, with a one-time certificate and a short code you compare on both screens, and sends nothing over the internet. A transfer copies your signed-in sessions; until you erase the old phone, the same sessions exist on both, and some sites will end one of them. Signing out everywhere on a site makes a copied session useless.
