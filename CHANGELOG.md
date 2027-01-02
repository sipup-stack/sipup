# Changelog

## 2 Jan 2027 – New look, own 3D pictures, SMS OTP

Needs the API of the same day.

- **SMS OTP** (DiOTP through the API): new OTP sheet with the phone keyboard, checks by itself on the last digit, resend after 30 s. 4 or 6 digits, as the server says.
- **Pictures** in `assets/images/art` (bottles, 20L can, scooter, shop, pin): made for SipUp, no licence needed. Products without a shop photo show a bottle sized like the real one. Code: `common_components/art`.
- **New look**: login with a role picker and moving water, home header with search, product cards with an ADD button, banners with pictures, bottom menu with a sliding pill, supplier and partner home, order tracking with a riding scooter, splash, signup, empty screens, confetti after payment. Animations follow the phone's "Remove animations" setting.
- **Poppins** font is now in the app (`assets/fonts`).
- Fixes: the build stopped on a fresh `git clone` because `pubspec.yaml` listed the empty `assets/icons/` folder; values in bill rows sit on the right edge again; no delivery code on unpaid orders; grey bar in the partner's request pop-up; old "FSSAI certified" and "No login needed" texts removed.

## 24 Dec 2026 (night) – Client list: app part

Needs the 24 Dec API (`sipup_api.zip` of the same day).

1. **Product detail screen**: tap any product card. Photos (swipe, zoom), price / MRP / discount, stock, description, details, shop, reviews, same item at other shops, add to cart.
2. **Description** (optional) in Add / Edit product.
3. **Order cards open the full order**: customer (timeline, every item, bill, address, payment, refund), supplier and delivery partner (detail sheet). Supplier product cards too.
4. Login needs an account ("Account not found" → Sign up).
5. **Animation and look**: cards / buttons react to touch, lists fade in, skeletons instead of spinners, product photo flies into the detail screen, payment result pops in. Shared in `common_components/motion`. Follows the phone's "Remove animations" setting.
6. **Cut text**: opens in a detail screen / sheet, or expands on tap (`ExpandableText`).
8. **UPI app payment** at checkout (only when the server has `UPI_PAYEE_VPA`): opens the UPI app, then the customer enters the 12-digit UTR. My Orders shows Payment pending / Checking payment / Payment not found, with "Enter UTR". Uses a standard `upi://pay` link through `url_launcher`, no extra package.
9. **Ratings & reviews** screen for suppliers and delivery partners (Account).
10. **Full name as on Aadhaar** required for suppliers and partners; partners can change it in Account.
11. **GSTIN** (optional) in supplier registration and Shop settings.
12. **Bank details** for suppliers and partners: branch, bank-linked mobile, cancelled cheque. Partner signup has a 3rd step; Account → Bank details.

Fixes: "rider is on the way" no longer shows on a new order; opening a delivered order no longer jumps to the rating screen on refresh; long values wrap in bill rows; newer `dio` versions compile.

## 24 Dec 2026 – Login needs an account

- Login sends `mode: login`; an unregistered number gets an "Account not found" dialog with a Sign up button. The three signup screens send `mode: signup`.
- Needs the 24 Dec API. Supplier / partner registration also needs the new bank, cheque and full-name fields (next app update).

## 16 Dec 2026 – Add-product sheet gap + product photos

- **White gap above the keyboard** (Add product, "Check delivery" pincode sheet): `Get.bottomSheet` already lifts a sheet above the keyboard; the sheets added the keyboard height again. Removed the extra `viewInsets` padding.
- **Photos did not show / looked like upload failed**: the API returns links like `http://localhost:5000/uploads/x.jpg`, which a phone or emulator cannot open. `ApiConfig.fileUrl` now re-bases every `/uploads/` link on `API_BASE_URL`; `Json.url` / `Json.urls` use it for products, shop photos, brand logos and documents.
- Photo picker: keyboard closes before the picker opens, untyped bottom sheet (no crash on swipe-close), broken-image icon instead of a blank tile.
- API note: set `BASE_URL` in the API `.env` to the address the phone uses (e.g. `http://192.168.x.x:5000`), otherwise old links stay wrong outside the app.

## 15 Dec 2026 (night) – Fix "setState() or markNeedsBuild() called during build" (Obx)

- Payment: the success side effects (clear cart, add the order to My Orders, set the active
  subscription) ran inside the status screen's `onInit`, i.e. while that route was being built,
  so the cart bar's `Obx` behind it was changed during build. They now run in `PaymentFlow`
  before the status screen is opened (`PaymentStatusArgs.successInfo`).
- Add product: brand text listener changes the Rx after the frame (`runAfterBuild`), and the
  sheet's controller is deleted only after the close animation (400 ms).
- Stock editor: commit on focus loss runs after the frame (focus is lost while a sheet / route
  is being built).
- New helper `core/utils/after_build.dart` → `runAfterBuild(fn)`.


## 15 Dec 2026 – Pincode delivery, partner request popup, supplier payments

Client: no Google Maps / live location; delivery by address + pincode; admin sends the
request to partners of that pincode; partner accepts / rejects (Ola-style); 7-step tracker;
supplier bank details + manual settlement by admin.

**App**
- GPS removed completely (`geolocator`, location permissions, "Use my current location",
  shop GPS, partner GPS pings, "Navigate"). Only the pincode autofill is left in `LocationService`.
- Customer: Home lists shops for the active pincode (selected address or "Check delivery in
  your area" → `PincodeSheet`). Address form: pincode required, no GPS. Checkout asks for a
  pincode instead of a map location.
- Tracker: 7 steps from the API (`CustomerOrder.tracker`) – Order placed, Order confirmed,
  Ready for pickup, Delivery partner assigned, Picked up, Out for delivery, Delivered.
- Partner: home pincode at signup / Account. New `DeliveryRequestSheet` popup with earning,
  shop → area + pincode + landmark, items, countdown, Accept / Reject. Requests also listed on
  Home. Delivery screen: call shop / call customer.
- Push: new `PushService` (Firebase Messaging, optional via `--dart-define`) + local
  notification channel `delivery_requests` with its own ring (`res/raw/delivery_request.wav`),
  shows over the lock screen. Token saved on login, removed on logout.
- Supplier: signup has "Other pincodes you deliver to" and **bank details** (holder, account
  number + confirm, IFSC, bank name, UPI optional). Shop settings: delivery pincodes + bank name.
  Payments screen: Pending, Total sales, Your earnings, Received.
- Android: desugaring on (flutter_local_notifications), `POST_NOTIFICATIONS`,
  `USE_FULL_SCREEN_INTENT`, show-when-locked; location permissions removed.

**Packages:** removed `geolocator`; added `firebase_core`, `firebase_messaging`,
`flutter_local_notifications` (^19).


## 14 Dec 2026 (night) – No maps, SipUp confirms orders, Flipkart-style status

Client request: remove the office/logo order and all maps; the admin confirms each order and
assigns a delivery partner who is within 2–4 km of the customer.

**New order flow**
Customer pays → **Ordered** → admin confirms and assigns a partner → **Confirmed** → supplier
packs → **Packed** → partner → **Picked up** → **Out for delivery** → **Delivered** (4-digit code).
If no partner is near, the admin rejects the order and the refund starts.

**App**
- All map UI removed (`common_components/sipup_map`, location picker, `live_rider`,
  `route_service`). `maplibre_gl` and `flutter_map` are removed from `pubspec.yaml`. GPS (geolocator)
  stays.
- Customer "Track order" is now a Flipkart-style **status timeline** (`OrderTimeline` widget, with
  the time of each step) plus the partner card with a call button, the delivery code and the order
  summary. New status `confirmed`.
- Address form: no map. "Use my current location" (optional) fills the fields and saves the
  exact GPS point. Without it, the area is found from area + city + pincode.
- Supplier signup / shop settings: shop location from GPS ("stand at your shop") instead of a map
  pin. If there is no GPS, the location comes from the typed address + pincode.
- Supplier: orders appear only **after SipUp confirms**. The New tab = "To pack" with "Ready for
  pickup" and "Out of stock" (cancel + refund). There is no Accept button. The Track screen is a
  status timeline.
- Partner: no open request list and no accept pop-up. Home shows the current delivery and the
  next orders assigned by SipUp. GPS keeps flowing while online (the admin needs it for the 2–4 km
  list). The delivery screen has no map; "Navigate" opens Google Maps (to the address text when
  the customer location is approximate).
- Removed: Custom packaging (office order with logo), the Bulk order screen, the home "office /
  event" card, and the Bulk / Custom filters in My Orders. Customers order a bigger quantity
  instead.

**API**
- `GET /admin/orders/:id/nearby-partners?radiusKm=2..4&includeOffline=`: approved partners
  near the customer, nearest first, with km from customer and shop, orders on hand and GPS age.
- `POST /admin/orders/:id/confirm { partnerId }`, `POST /admin/orders/:id/reject { reason }`
  (refund), `PATCH /admin/orders/:id/partner { partnerId }` (before pickup).
- `GET /partners/me/assigned`. `/partners/me/requests` now always returns an empty list, and
  `/accept` only confirms an order that is already assigned.
- The supplier list and dashboard hide unconfirmed retail / bulk orders. Supplier `/accept` is no
  longer used.
- Customer order view: `status: confirmed` and a `timeline` array. Admin stats: `ordersToConfirm`.
  The `/orders/custom-packaging` route is switched off. Notification texts are updated.

**Admin panel**
- The order modal has a "Confirm & assign a delivery partner" panel (2 / 3 / 4 km, show offline,
  call, orders on hand), "Reject · no partner nearby", and "Change partner" before pickup.
- The Orders menu badge shows orders to confirm and refreshes every 30 s. The dashboard card is now
  "Orders to confirm". The Custom packaging page has been removed.


## 14 Dec 2026 – Flipkart-style address form (map pin optional)

- **Pincode first.** Typing a 6-digit pincode fills city and state (India Post pincode API, map
  search as backup) and shows the area names as tap-to-fill chips. Anything the customer typed
  is never overwritten. If the lookup fails the customer just types city / state.
- **Map pin is optional.** The pin card is closed by default ("Pin on map"). "Use my current
  location" sits on top of the form. The GPS is no longer asked automatically on opening.
- **No pin = still works.** On save the app finds the area from area + city + pincode and stores
  approximate coordinates with `locationSource: approx`, so the nearest shop and the distance
  charge still work. Pinned / GPS addresses are `pin`. If the map cannot find the area at all,
  the address is saved without coordinates and checkout asks for a pin.
- Country field removed from the form (always India). Address list shows "Approximate location"
  and checkout no longer insists on a pin when the area was found.
- **Rider:** delivery screen shows "Approximate map location. Call the customer and use the
  landmark." when the address has no exact pin (`drop.exact` from the API).
- **API (`sipup_api`):** address has `locationSource` (`pin` | `approx`), stored on the order's
  delivery address; `partnerOrderView.drop.exact`. No other API change.
- Check once on a real phone: the pincode API call needs internet and was not testable from
  this sandbox.

## 14 Dec 2026 – Map search for small towns (Deobhog / Gariaband)

- Place search no longer fails silently: the picker now says "No place found…", "Search isn't
  working right now…" (offline / server refused) or "Showing results for …".
- Search retries with spelling variants (Gariyaband ↔ Gariaband, Deobhog ↔ Devbhog) and single
  place names, because Nominatim only matches exact words. Generic words (road, nagar …) are
  never used alone. `LocationService.searchPlaces()` returns `PlaceSearchResult`.
- "Find typed address" on the address form shows a clear message when the place is missing on the
  map: the centre pin still works for any place.

## 14 Dec 2026 – Maps on MapLibre (vector, free tiles)

- All maps now use **MapLibre** (`maplibre_gl ^0.27.1`) with **OpenFreeMap** vector tiles:
  free, no API key, no watermark, sharp at every zoom, smooth.
- Screens keep the same widgets: `SipUpMap` (tracking, partner delivery, supplier tracking,
  home / checkout / shop / settings / signup previews) and the new `PinPickerMap` +
  `PinMapController` (address form, location picker). Controllers no longer import flutter_map.
- Pins drawn as map icons (shop, home, rider arrow that turns with the heading, me dot);
  route = SipUp blue with white casing; next leg = grey dashes.
- Zoom + / − and Re-center work on both engines (`MapControls`).
- Fallback: `--dart-define=MAP_ENGINE=flutter_map` brings back the old raster engine.
  Another vector style: `--dart-define=MAP_STYLE_URL=...`.
- Works on maplibre_gl 0.27.x and 0.28.x: user drags are detected with a Listener (no
  `onCameraMoveStarted` / `CameraMoveReason`), pin icons scaled with `iconSize` (no `pixelRatio`).
- Android build config for maplibre_gl: Kotlin Gradle plugin 2.1.0 → 2.3.0 (settings.gradle.kts),
  `ndkVersion = "28.2.13676358"`, and `android { kotlinOptions }` replaced by
  `kotlin { compilerOptions { jvmTarget } }` (app/build.gradle.kts).
- Build: Android needs JDK 21 for maplibre_gl; iOS 13+ (already set).

## 14 Dec 2026 – Map zoom + new map style

- New `common_components/sipup_map/map_style.dart`:
  - `SipUpTiles`: one place for map tiles. Default is CARTO Voyager (soft colours, clear roads,
    sharp on high-DPI phones); also `light` (Positron) and `osm`. Change `SipUpTiles.style` or the
    URL here to restyle every map (switch to a keyed provider like MapTiler before launch).
  - `MapZoomButtons`: + / − buttons with a smooth zoom.
- Zoom buttons on: live tracking (customer), partner delivery, supplier order tracking,
  address form map and the location picker. Re-center sits above them.
- Route line is now SipUp blue with rounded ends.
- CARTO tiles now need a free API key: set `CARTO_KEY` (`--dart-define=CARTO_KEY=...` or in map_style.dart). Without a key the maps use plain OpenStreetMap, so the "API KEY REQUIRED" watermark never shows.
- Fix: `SipUpTiles.layer()` no longer needs a BuildContext (address form map used it inside a helper method → "Undefined name 'context'").

## 14 Dec 2026 – Hotfixes (map, address, navigation, GetX)

- Map: latlong2 `Path` clash fixed (`hide Path`, `ui.Path`).
- Navigation: `Get.toNamed<T>` cast crash fixed with `asResult<T>()` (core/utils/nav_result.dart).
- GetX "improper use of a GetX" crash fixed: `ChipGroup` now runs `isSelected` in its
  constructor, so Rx reads inside `Obx(() => ChipGroup(...))` are tracked (address label
  chips, supplier document chips; filter chips on other screens now highlight correctly).
- "Incorrect use of ParentDataWidget": `Positioned` moved outside `Obx` in the notification
  bell badge and the address map loading overlay.

## 14 Dec 2026 – Testing sheet: full customer + supplier flows, live map, admin reports

Customer
- OTP sheet: WhatsApp option removed (OTP already comes on WhatsApp); "Resend OTP" only.
- Home: detects GPS on open and shows "SipUp delivers here / not available yet" with a mini map;
  banners (admin), brand cards with **20L Can** first, ready-to-cart products (brand, shop name,
  rating, MRP), nearby 20L subscription shops, bell icon with unread badge.
- Address: Zomato-style map picker (search, drag pin, current location) → full form
  (house / building / street / area / landmark / city / state / country / pincode, receiver,
  Home / Work / Other, primary). Saved addresses: edit, delete, set primary.
- Catalog: search (brand / shop), brand cards, size and sort; one shop per cart ("Replace cart?").
- Shop page: photo, rating, address map, products, reviews, 20L prices, Subscribe.
- Orders: Active / Past tabs, each with All / Single / Bulk / Custom chips.
- Subscription tab: "No active subscription" → Explore subscriptions (shop photo, name, place,
  rating, price) → shop → plan.
- Account: profile edit + delete account, addresses, Refunds, Invoices (+ detail, copy),
  Earn with SipUp (register / open supplier or partner app with the same number),
  Help & support (banner, FAQ, emails, query form, my queries), Terms & Privacy, logout.
- Live tracking (Zomato style): full-screen map, rider glides on the road route with heading,
  dashed shop → you line before pickup, live ETA, steps, partner call, delivery code.
- Checkout uses the saved pinned address (no duplicate addresses).

Supplier
- Signup in 2 sections: business details (+ map pin with search, Aadhaar front/back) and shop
  verification (selfie, shop photo, document type + image/PDF, 20L subscription toggle,
  terms dialog). Review status refreshes itself when the admin approves.
- Dashboard: shop name / owner / location, bell, open-close toggle (customers see "Shop closed"),
  today + month earnings, 9 numbers (new, in progress, subscribers, today's cans, live products,
  low / out of stock, units, next payout), today's new orders, banners, quick actions
  (Add product, Stock update, Payouts), Monthly report card.
- Products: add / edit with brand suggestions or custom brand, custom size, MRP, price in app,
  up to 4 photos; stock with − / + and typed number; hide / delete; Stock update screen (save all).
- Payouts statement (credits, bank payouts, running balance, date ranges), Monthly reports
  (12-month picker, daily chart, by type, top products, vs last month), Shop settings
  (details, map pin, bank / UPI, 20L prices, documents).

Delivery partner
- GPS every 3 s over Socket.IO during a delivery (REST fallback), heading kept while moving;
  delivery map with road route, ETA and "Navigate" (Google Maps).

Shared
- Notifications screen (all roles), Help & support and Terms screens, new common widgets
  (BannerCarousel, BrandChipsRow, NotificationBell, StockEditor, SimpleBarChart, LiveRider,
  RouteService for road routes via OSRM with straight-line fallback).

## 8 Dec 2026 – API integration, live tracking, Delivery Partner app

- Core: `ApiProvider` (Dio, all HTTP methods + multipart, token, error mapping, 401 logout),
  `ApiEndpoints`, `ApiException`, `LocalStorageService` (secure token, user, role,
  recent searches, preferences).
- Session: real OTP login for all roles, session restore on app start, role routing
  (home / signup / under review), logout clears everything.
- Models with `fromJson` for every API response; mock repositories replaced by
  auth, user, catalog, order, subscription, payment, supplier and partner repositories.
- Customer: home, catalog (+ recent searches), cart bill from the API, checkout with GPS pin,
  payment create → verify flow, orders, rating, subscription actions, bulk order,
  custom packaging (logo upload + pay quote).
- Supplier: signup upload, dashboard, live new orders, accept / reject / ready,
  20L "Mark delivered", products, promotion payment, order tracking map.
- Delivery Partner app (new): online toggle with GPS sharing, request pop-up,
  active delivery (map, pickup → drop, delivery code), earnings, history, account.
- Maps: OpenStreetMap (`flutter_map`) – customer, supplier and partner maps; live
  partner location over Socket.IO, no simulated movement.
- Android/iOS: internet + location permissions, dev http allowed, `tel:` calls.
- Tests: model parsing and ApiProvider tests.
