# SipUp – India's #1 Drinking Water Delivery Platform

One Flutter app for **Customer**, **Supplier** and **Delivery Partner** (dashboard
changes by login role) + a separate Admin web panel (`sipup_admin`). All data comes
from the SipUp Node API (`sipup_api`).

## Run

```bash
# 1. API (separate folder): npm run seed && npm run dev   → http://localhost:5000
# 2. App
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5000      # Android emulator
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:5000   # real phone (laptop's Wi-Fi IP)

# Push notifications (optional – partner request rings when the app is closed):
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:5000 \
  --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=1:...:android:... \
  --dart-define=FIREBASE_SENDER_ID=... --dart-define=FIREBASE_PROJECT_ID=sipup-xxxx
```

**Firebase (push) setup:** Firebase console → add an Android app with package
`com.example.sipup_app` (change it later with the real application id) → Project settings →
General shows the API key, App ID, Sender ID and Project ID for the `--dart-define`s above.
No `google-services.json` and no Gradle plugin are needed. On the API, put the service-account
JSON path in `FIREBASE_SERVICE_ACCOUNT`. Without these keys the app works as before: popups and
alerts come only while the app is open (Socket.IO). iOS push also needs an APNs key (later).

Without `--dart-define` the app uses `http://10.0.2.2:5000` (see `core/network/api_config.dart`).
iOS simulator: `http://localhost:5000`.

Demo logins (after `npm run seed`): customer `9876543210`, customer with a 20L plan `9876500001`,
supplier `9988877665`, delivery partners `9876501234` / `9876501235` (pincode 492007) and
`9876501236` (492001). Seed shops deliver to 492007, 492001, 492004 and 492006.

**No maps, no GPS, no live tracking (15 Dec, client decision).** Everything works on
**address + pincode**: customers see the shops that deliver to their pincode, the admin sends
a delivery request to the partners of that pincode, the partner finds the door by address,
landmark and a call. The `geolocator` package and all location permissions are removed. The
pincode autofill (city / state / areas) uses the free India Post API.
The OTP comes by SMS (DiOTP key in the API `.env`). Without a key, in local testing only, the API
returns the OTP and the OTP sheet fills it in.

> Font: the design uses **Poppins**. Put the TTFs in `assets/fonts/` and
> un-comment the `fonts:` block in `pubspec.yaml` (instructions there).

## Architecture

```
lib/
  main.dart                       init LocalStorageService → GetMaterialApp
  app/
    bindings/initial_binding.dart  ApiProvider, services, repositories, session, cart
    routes/                        Routes + GetPage table (a binding per page)
  core/
    network/
      api_config.dart              base URL (--dart-define=API_BASE_URL), timeouts
      api_endpoints.dart           every API path in one place
      api_provider.dart            Dio client: GET/POST/PUT/PATCH/DELETE/multipart,
                                   token header, {success,message,data} unwrap,
                                   error mapping, 401 → logout
      api_exception.dart           ApiException (user-safe message + type)
    storage/local_storage_service.dart
                                   token in secure storage; user id, role, mobile,
                                   selected address, recent searches, preferences
    services/
      session_service.dart         login, restore on start, role routing, addresses, logout
      location_service.dart        GPS permission, current location, live stream, area name
      realtime_service.dart        Socket.IO: order:location / order:status / requests:changed
      payment_service.dart         gateway checkout (mock until Razorpay keys)
      media_picker_service.dart    camera / gallery / file
    utils/                         Json readers, PhoneLauncher, formatters, validators…
  data/
    models/                        one model per API response (fromJson / toJson)
    repositories/                  auth, user, catalog, order, subscription, payment,
                                   supplier, partner – the only code that calls ApiProvider
  common_components/               reusable UI (+ SipUpMap)
  screens/
    customer/ supplier/ partner/   role apps (shell + tabs)
    login, signups, account_under_review, splash
```

Rules:

* Controllers call repositories only (never Dio). Repositories return typed models and throw `ApiException`.
* Every data screen shows loading / error (API message) / empty with `StateView`.
* Navigation only through `Routes` + `Get.toNamed/offAllNamed`; one controller + binding per route.
* Read observables inside the `Obx` builder.

## Login & session

Splash restores the saved session (`GET /auth/me`) and opens the right place:

* Customer → Customer app.
* Supplier / Delivery Partner → their app if approved, the signup form if not
  registered yet, or the application status screen while under review.

Signup screens verify the mobile with OTP, then upload documents (multipart).
A `401` from any API clears the session and opens Login. Logout clears token,
user data and recent searches.

## Order flow (pincode based)

Customer pays → **Order placed** → SipUp admin confirms (**Order confirmed**, supplier packs)
and sends a delivery request to the partners whose home pincode is the customer's pincode →
partner phones ring (Ola-style popup, Accept / Reject, 120 s) → first to accept gets it
(**Delivery partner assigned**) → supplier **Ready for pickup** → partner **Picked up** →
**Out for delivery** → **Delivered** with the customer's 4-digit code. No partner in the area →
admin rejects → refund.

* **Customer** – Home shows shops for the selected address pincode, or a pincode typed in
  "Check delivery in your area". `OrderTrackingScreen` shows the 7-step tracker sent by the API
  (`tracker`), partner name + call, delivery code. Live updates over Socket.IO `order:status`.
* **Supplier** – sees an order after SipUp confirms it; "Ready for pickup" or "Out of stock"
  (cancel + refund). Signup / Shop settings: delivery pincodes + bank details.
  Payments screen: total sales, pending, received.
* **Delivery Partner** – home pincode at signup (changeable in Account). Online partners get the
  request popup (`delivery:request` socket event, FCM push when closed, 20 s poll as a backup).
  Delivery screen: address, landmark, call shop / call customer, delivery code.

## Role apps

* **Customer** – Home (one API call), Catalog (+ recent searches), Cart with the
  real bill from the chosen shop, Checkout, online payment only, tracking,
  rating, Subscription (create, skip, pause, resume, change quantity / slot),
  Orders (status timeline), Account. (Bulk order and custom packaging removed.)
* **Supplier** – Dashboard, shop open/close, orders confirmed by SipUp arrive
  live, Ready for pickup / Out of stock, 20L subscription "Mark delivered",
  Products (stock, hide, add), ₹299 promotion, payments (total sales / pending / received).
* **Delivery Partner** – Home (online toggle, today's earning, delivery requests with
  Accept / Reject, current delivery + my next orders), Active delivery (address, call,
  picked up → out for delivery → delivery code), Earnings, History, Account (home pincode).

## Payments

Online only (no COD). The API creates the order and a gateway order; the app
opens the gateway and the API verifies it. `PaymentService.mockResult` lets you
test the success / failed / pending screens until Razorpay is connected.
