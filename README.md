# DormRent

DormRent is a Flutter Material 3 app for finding student boarding houses and
apartments near Bicol University Polangui. Its initial foundation includes
Supabase email/password authentication and Student, Property Owner, and
Administrator routes.

## Run locally

```sh
flutter pub get
flutter run
```

Supabase URL and the client publishable key are configured in
`lib/core/supabase_config.dart`. Never put a Supabase service-role key in the
client app.

## Supabase profile tables

The app expects profiles to use the Supabase Auth user ID as `id`:

- `students`: `id`, `full_name`, `email`, `student_number`, `contact_number`,
  and `is_active`.
- `property_owners`: `id`, `full_name`, `email`, `contact_number`, and
  `is_active`.
- `administrators`: `id`.

Student and Property Owner profiles must have `is_active` set to `true` to log
in. Configure row-level security so authenticated users can read only their
own profiles. If email confirmation is enabled, create profiles with a
controlled database trigger or another trusted server-side flow, since a
signup may not yet have an authenticated client session.
"# DormRent" 
"# DormRent" 
