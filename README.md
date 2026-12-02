# Handschrift

iOS-App (iPad & iPhone): Zeichne jedes Zeichen in mehreren Varianten und lass beliebige Texte in deiner Handschrift schreiben, als PDF oder Bild für GoodNotes.

## IPA herunterladen

Jeder Push auf `main` baut die App automatisch (GitHub Actions, macOS) und legt `Handschrift.ipa` unter **Releases → „Handschrift – neuester Build“** ab.

## Installieren

Die IPA ist unsigniert. Sie wird beim Installieren mit deiner eigenen Apple-ID signiert:

- **Sideloadly** (Windows/Mac): iPad per Kabel anschließen, IPA hineinziehen, Apple-ID eingeben, Start. Mit kostenloser Apple-ID läuft die App 7 Tage, danach neu signieren (Sideloadly kann das automatisch per WLAN).
- **AltStore / SideStore**: IPA in der App öffnen. SideStore erneuert die Signatur direkt auf dem Gerät.
- **TrollStore** (nur bestimmte iOS-Versionen): dauerhaft, ohne Ablauf.

Danach auf dem Gerät: Einstellungen → Allgemein → VPN & Geräteverwaltung → deiner Apple-ID vertrauen. Ab iOS 16 zusätzlich: Einstellungen → Datenschutz & Sicherheit → Entwicklermodus einschalten.

## Daten

Deine Handschrift liegt nur auf dem Gerät: Dateien → Auf meinem iPad → Handschrift → `Handschrift-Daten.json`. Nicht in diesem Repo.

## Aufbau

- `web/index.html` – die komplette Oberfläche (Zeichnen, Blatt, PDF-Erzeugung)
- `Handschrift/` – native Hülle (WKWebView, Dateispeicher, Teilen-Menü, Zwischenablage)
- `project.yml` – XcodeGen-Projektbeschreibung
