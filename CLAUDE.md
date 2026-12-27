# EES Calculator

Flutter app in Arabic and English, with light and dark mode, that El Masria Electrical Solutions uses to
price copper and aluminium cable. Staff sign in, type today's material prices,
and either see the price of every saved coil or cost a customer order. Both can
be exported as branded PDF or Word reports. Web is the main target; the other
platform folders are Flutter defaults.

## Commands

Built and tested with Flutter 3.29.3.

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome                                       # real Firebase
flutter run -d chrome -t test/preview/main_preview.dart     # sample data, password "secret"
flutter build web --release                                 # output in build/web
npx firebase-tools deploy --only hosting --project eescalculator-df5ef
```

Live site: https://eescalculator-df5ef.web.app (Firebase Hosting, deployed by
hand). Always keep `--only hosting`. The README pictures are in `docs/images/`;
they use sample data and need updating when a page changes.

## Pages

| Page | File in `lib/Front End/` | What it does |
|---|---|---|
| Start | `start_page.dart` | Starts Firebase, restores a session, or offers a retry |
| Login | `log_in.dart` | Email and password |
| Home | `selectionpage.dart` | Choose copper or aluminium; sign out |
| Tasks | `functionselectionpage.dart` | Products and prices, or a customer order |
| Prices | `priceenteringpage.dart`, `pricesenteringpage.dart` | Price per kg of two materials (products) or three (new orders) |
| Price table | `pricetablepage.dart` | All products at today's prices; search, export |
| New product | `productaddingpage.dart` | Saves a product with a live price |
| Orders | `orderspage.dart` | Saved orders: open one, or select several as a template. Also used to choose orders from inside an order |
| Customer order | `customerrequests.dart` | Writes or changes an order: lines, totals, save, export |

## Where things live

- `lib/Back End/Services/pricing.dart`: **every formula**. Do not calculate
  prices in pages or reports.
- `lib/Back End/Services/order_templates.dart`: builds order lines from old
  orders or saved products.
- `lib/Back End/Services/number_parser.dart`: reads Western and Arabic digits,
  formats output. Use it instead of `double.parse`.
- `lib/Back End/Controllers/`: Firebase Auth and Firestore access.
- `lib/Back End/Reports/`: `report_data.dart` decides content;
  `pdf_report.dart` and `docx_report.dart` only lay it out.
- `lib/Front End/theme/app_theme.dart`: colours, breakpoint, component styles.
- `lib/Front End/widgets/`: shared pieces. `app_services.dart` passes services
  to pages so tests can use the fakes in `test/support/fakes.dart`.
- `lib/config/company_info.dart`: company details printed on reports.
- `lib/config/app_settings.dart`: language and dark mode, and `tr()`.

The folder names contain spaces, so imports use `%20`.

## Languages and dark mode

- Write every text people read as `tr('عربي', 'English')`. A test walks through
  all pages in English and fails if any Arabic is left. Product and customer names
  are never translated; show them with `NameText`, which keeps an Arabic name
  readable on an English page.
- `EesColors` getters follow dark mode. Texts and colours are read while building,
  and `EesApp` rebuilds every page when a setting changes, so do not store either
  of them in a field or a `const`.
- The web login form has its own colours in `web/login.css`. Keep both in step.
- Reports have their own language, chosen in the export window, and always use
  light colours. `inLanguage` sets it while a report is built.
- Settings are kept in the browser's `localStorage` directly. A plugin was tried
  and was silently missing from cached builds.

## Going back in the browser

`widgets/browser_web.dart` gives every page and dialog its own history entry, so
swiping back goes back one page. Flutter's own history is off, because it keeps one
entry for the whole app and browsers can skip it and leave the site. Open pages with
`Navigator.push` as usual. Going back from the first page leaves the site.

## Formulas

```
metal weight (kg)  = metres / 100 x ends x factor x diameter(mm)²
factor             = 0.7 copper, 0.212 aluminium   (density x pi/4)
metal cost         = metal weight x metal price
plastic cost       = plastic weight x plastic price
manufacturing      = metal weight x twisting cost per kg
coil price         = metal cost + plastic cost + manufacturing
price with invoice = coil price x 1.14             (14% VAT)

order line cost    = quantity x (sum of (weight per unit x price per kg)
                     + manufacturing per unit)
quotation price    = line cost per unit x (1 + margin %), rounded to 2 decimals
```

A saved product added to an order counts one coil as one unit and brings its
manufacturing cost, so it costs the same as in the price table. Lines typed by
hand have no manufacturing cost unless someone enters it.

## Orders from templates

- One selected order is copied as it is.
- Several orders give each product once. In one order only, it keeps its
  quantity. In more than one, the quantity is left empty, even if the orders
  agree, and the old quantities are offered as buttons.
- Products match by code, or by description when there is no code. The newest
  order's weights are used.
- An order cannot be saved or exported until every line has a quantity.

## Firestore

`Products/{code}`: `id`, `code`, `productDescription`, `wireDiameter` (mm),
`numberOfEnds`, `numberOfMeters`, `metersUnit`, `plasticWeight`, `coilWeight`,
`materialWeight` (kg), `twistingCostPerKg`, `materialType`, and a snapshot of the
costs when it was saved. The price table recalculates costs and ignores the
snapshot.

- **Metres:** documents with `metersUnit: "m"` hold real metres. Documents
  without it are older and hold hundreds (1 = 100 m). `Products.fromMap`
  converts them, so `numberOfMeters` is always real metres in code.
- **Metal:** `materialType` is stored as `النحاس` or `الومنيوم`. Keep that
  spelling in the database; people see `CableMetal.label`.

`Orders/{id}`: `customerName`, `createdAt`, `createdBy`, `copperPrice`,
`aluminiumPrice`, `plasticPrice`, `cost` (a snapshot), and `lines`, a list of
`code`, `description`, `quantity`, `copperWeight`, `aluminiumWeight`,
`plasticWeight` and `manufacturingCost`, all per unit. The list page loads the
newest 500.

`User/{id}`: `name`, `email`, `role`. Older documents also have a `password`
field. Never read or write it.

`firestore.rules` is a proposal. It is not deployed or linked in
`firebase.json`; compare it with the live rules first.

## Reports

- *Internal* shows weights and costs. *Customer* must never show material
  prices, costs, weights or the margin; `test/reports_test.dart` checks this.
- The logo's lettering is white, so it always needs a dark background.
- To add a column, change `report_data.dart`; both formats pick it up.
- The PDF library lays tables out left to right, so columns are reversed there.
- The PDF font needs the joined Arabic letter forms (U+FE80 to U+FEFC). IBM Plex
  Sans Arabic has them; Cairo and Tajawal do not.

## Design rules

- Navy header with the cable, light work area. Orange is for the one main action
  on a page.
- Use `EesColors` and the shared widgets, not raw colours or new button styles.
- Below 760 px, tables become cards. Every page must work at 360 px wide.
- `CableArt` replaces a background picture. It draws the strands once into an
  image and slides that image, which looks like turning and costs little. Keep it
  that way, because it runs on every page.
- Desktop tables must fit without scrolling sideways. The price table puts two
  values in each cell.
- Animations must check `MediaQuery.disableAnimationsOf`. `main.dart` adds the
  browser's setting, which Flutter does not read on the web.
- **Loading screen:** `web/index.html` and `web/splash.css`. It stays until
  `endSplash()` is called from `start_page.dart`, and at least until the strike
  has finished.
- **Login form:** on the web it is a real page form (`login_form_web.dart`,
  `web/login.css`), because Flutter's own fields pull the cursor back when a
  password manager or a phone keyboard moves it. A listener in `web/index.html`
  keeps its keys away from Flutter and must stay above `flutter_bootstrap.js`.
  Other platforms and the tests use `login_form_flutter.dart`, so check changes
  to the web form in a browser.
- Do not put `dir="rtl"` on `web/index.html`. It moves Flutter's real input boxes
  off the screen and breaks password managers and screen readers.
- Text is short and plain in both languages. Errors say what to do next.
- No yellow backgrounds. Notes inside a page use `EesColors.tint`.
