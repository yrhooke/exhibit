# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

Exhibit is a Django-based artwork inventory management tool (built on Cookiecutter Django), with an Elm frontend embedded into Django templates for interactive UI pieces (image upload, sale data editing, location gallery, dropdowns, date validation).

## Commands

### Python / Django

```bash
# Activate the project's venv first (.venv/bin/python is what VSCode is configured to use)
python manage.py runserver
python manage.py createsuperuser
python manage.py makemigrations
python manage.py migrate

# Tests (settings default to config.settings.test via pytest.ini)
# Real, tracked tests currently only exist under exhibit/users/tests/ (forms/views/models/urls).
# exhibit/catalogue has no test coverage yet (catalogue/tests.py is just the default stub).
pytest
pytest exhibit/users/tests/            # a subdirectory
pytest exhibit/users/tests/some_file.py::TestClass::test_name  # single test
coverage run -m pytest && coverage html && open htmlcov/index.html

# Type checking
mypy exhibit

# Linting
flake8       # max-line-length 120, excludes migrations/static/CACHE
pylint       # uses pylint_django plugin, see .pylintrc
```

`manage.py` defaults `DJANGO_SETTINGS_MODULE` to `config.settings.local`; pytest overrides this to `config.settings.test` (see `pytest.ini`). Settings live in `config/settings/{base,local,production,test}.py`.

### Elm

```bash
elm elm make exhibit/elm/SalesGallery.elm exhibit/elm/ImageUpload.elm exhibit/elm/DateValidator.elm exhibit/elm/InputResize.elm exhibit/elm/Dropdown.elm --output=exhibit/static/js/elm.js
elm-test    # run tests in tests/ (e.g. tests/TestDateValidator.elm), uses elm.json at repo root
```

There is no bundler/build script checked in — Elm modules under `exhibit/elm/` are compiled directly to `exhibit/static/js/elm.js`, which is loaded via `{% static 'js/elm.js' %}` in `exhibit/templates/base.html` and `saledata.html`. When editing an Elm module, recompile the relevant entrypoint and commit the resulting `elm.js`. Note `exhibit-client/` is a separate, apparently newer/parallel Elm source tree (own `elm-stuff`) not yet wired into the build — check its state before assuming it's live.

## Architecture

### Django apps

- `exhibit.catalogue` — the core domain app. Models: `artwork.py`, `activity.py` (`exhibit/catalogue/models/`). Views are split by resource under `exhibit/catalogue/views/` (`artwork.py`, `series.py`, `exhibition.py`, `location.py`, `api.py`, `utils.py`) and routed in `exhibit/catalogue/urls.py` under the `catalogue:` namespace. Forms mirror this split in `exhibit/catalogue/forms/`.
- `exhibit.users` — custom user model (`AUTH_USER_MODEL = "users.User"`), auth via `django-allauth`.
- `exhibit.contrib.sites` — houses a custom migration for `django.contrib.sites` (`MIGRATION_MODULES = {"sites": "exhibit.contrib.sites.migrations"}`).

The catalogue domain revolves around four resources with parallel CRUD view/template/URL structure: **Artwork**, **Series**, **Exhibition**, **Location** — plus supporting concepts **Activity** (e.g. sale data) and images. When adding a resource-level feature, check whether it needs to be replicated across all four (list/create/update/delete views, templates under `exhibit/templates/catalogue/`).

### API surface

`exhibit/catalogue/views/api.py` and related URL entries (`api/addworkinexhibition`, `api/exhibitionsforartwork/<pk>`, `api/saledata`, `api/imageuploadauth`) back the Elm frontend's AJAX calls (uses Django REST Framework). Image uploads authenticate directly to S3 via `S3AuthAPIView` (see `django-storages`/`boto3` in `requirements/base.txt`) rather than proxying uploads through Django.

### Elm frontend

`exhibit/elm/` holds several independent Elm entrypoints embedded as widgets inside Django templates rather than a single SPA:
- `SalesGallery.elm` / `SaleData.elm` — location gallery and sale-data editing (talks to `api/saledata`)
- `ImageUpload.elm` — direct-to-S3 image upload flow (talks to `api/imageuploadauth`)
- `DateValidator.elm`, `InputResize.elm`, `Dropdown.elm` — smaller reusable widgets/validators

`exhibit/scripts/form_fields_to_props.py` generates Elm-facing props/config from Django form fields, keeping the two in sync — check this when a catalogue form's fields change.

Elm tests live in `tests/` at the repo root (not under `exhibit/elm/`) and import modules via `elm.json`'s `source-directories`.

### Templates

Server-rendered Django templates under `exhibit/templates/`, organized by app (`catalogue/`, `users/`, `account/` for allauth). `catalogue/` is further split into `list_module/`, `detail/`, `search/`, `overview/`, `utils/` reflecting the shared list/detail page structure across the four core resources.

### Data/meta

`meta/` contains real working data (artwork spreadsheets, images, migration/import notes) used for one-off data-import scripts and planning — not part of the application runtime.
