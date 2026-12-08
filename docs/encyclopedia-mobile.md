# Encyclopedia mobile module

The Plants destination in the existing bottom navigation now opens the encyclopedia directory.
The module is split into `models`, `services`, `providers`, `widgets`, and `screens`, following
the structure already used by Events and Garden.

## Django API used

All encyclopedia endpoints are already implemented in the Django project under
`/encyclopedia/api/v1/`:

- `GET /encyclopedia/api/v1/plants/` — public directory; accepts `q`, `category`
  (`herbs`, `vegetables`, `flowers`) and `difficulty` (`easy`, `medium`, `hard`).
- `GET /encyclopedia/api/v1/plants/<slug>/` — plant detail.
- `GET /encyclopedia/api/v1/collections/` — current user's collections (token required).
- `POST /encyclopedia/api/v1/collections/` — create a collection (token required; JSON `name`).
- `DELETE /encyclopedia/api/v1/collections/<id>/` — delete a collection (token required).
- `POST /encyclopedia/api/v1/collections/<id>/plants/<slug>/` — add a plant (token required).

The mobile client sends `Authorization: Token <key>` for private collection operations.
It uses the existing `AuthProvider` and the same `API_BASE_URL` setting as Events and Garden.

## Run

Start Django, then run Flutter from the mobile project root. The default base URL is the
currently configured deployed GrowYourGarden backend. For an Android emulator using a local
Django server, run:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

For Chrome, use `http://localhost:8000`. The Django `ALLOWED_HOSTS` now includes `10.0.2.2`.
`android:usesCleartextTraffic="true"` is included for local HTTP development only; production
releases should use HTTPS.

The generated `models/plant.g.dart` is included so the app has the serializer code immediately.
If `plant.dart` changes, regenerate it with `dart run build_runner build --delete-conflicting-outputs`.
