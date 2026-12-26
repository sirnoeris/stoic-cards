# Stoic

A native SwiftUI iPhone app for one verified Stoic passage a day.

The old web prototype remains in the repository as historical source. The current product lives in `ios/`, with the shared canon in `data/canon.json`.

## Canon

Every card is a verbatim public-domain passage:

- Marcus Aurelius, *Meditations*, George Long
- Epictetus, *Enchiridion* and *Discourses*, W. A. Oldfather
- Seneca, *Moral Letters*, Richard M. Gummere

## Open the app

```bash
cd ios
xcodegen generate
open Stoic.xcodeproj
```

Bundle IDs: `com.noeris.stoic` and `com.noeris.stoic.widgets`. Signing is automatic; pass `DEVELOPMENT_TEAM` on the command line for device builds. Do not commit a team ID.

## Docs

- [Product](docs/PRODUCT.md)
- [Design](docs/DESIGN.md)
- [Security](docs/SECURITY.md)
- [Verify](docs/VERIFY.md)

## License

MIT
