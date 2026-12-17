# me

The public profiles of the people of Schnackenburg as a small static site: `ich.schnackenburg.de/<handle>` shows who somebody is and the pictures they made. Generated from the contents data repo. (A login for residents is planned as a service of its own; this repo only shows.)

```sh
bundle install
bin/serve   # builds into _site/, serves http://localhost:4004/, rebuilds on changes; pulls the data repository every 30 s (`PULL_INTERVAL`, 0 = off)
bin/build   # build only
ruby -Ilib test/me_test.rb
```

Settings (environment variables):

| Variable         | Default                         | Purpose |
|------------------|---------------------------------|---------|
| `CONTENTS_DIR`   | `../database/dev`                | data repo to read |
| `FILES_BASE_URL` | – (required)                    | public base URL of the object storage, `https://<bucket>.<endpoint host>` |
| `BASE_URL`       | `https://ich.schnackenburg.de`   | canonical URLs, sitemap |
| `PHOTOS_BASE_URL` | `https://fotos.schnackenburg.de` | where the pictures live; every picture links to its page there |
| `SITE_NAME`      | `Schnackenburg Profile`         | title |
| `NOINDEX`        | –                               | `1`: not for search engines; the build workflow sets it for everything but the production data |

What is shown: a person has a page only with `profile: true` and a `handle` (lowercase letters, digits, single hyphens). The pictures of a person are the objects of the type `object:image` in an album (`folder:album`) that the person made: `origin.by` names them, or, without that, they are the `owner` of a picture that came in through an upload link (no `credit` set).

The loading of albums and pictures is copied from `photos` (the links to the picture pages must be computed the same way); to be unified later.

Build and deployment (`.github/workflows/build.yml`): a client of the data repository like `website`; secrets `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_ACCOUNT_ID`, variable `FILES_BASE_URL`. Cloudflare Pages project `schnackenburg-me`.
