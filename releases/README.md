# Releases

Esta pasta recebe o APK gerado automaticamente pelo workflow
[`.github/workflows/build-apk.yml`](../.github/workflows/build-apk.yml).

- `app-release.apk` — último APK de release compilado a partir do branch que disparou o workflow.

O APK também fica disponível como artefacto em cada execução do workflow (aba **Actions** no GitHub).
- `web-release.zip` — último build web (`flutter build web --release`), gerado por
  [`.github/workflows/build-web.yml`](../.github/workflows/build-web.yml). Descompacte e sirva o conteúdo num servidor web.
- `web/` — último build web descompactado (`flutter build web --release`), gerado por
  [`.github/workflows/build-web-files.yml`](../.github/workflows/build-web-files.yml). Pode ser publicado diretamente num servidor web (ex.: GitHub Pages, Nginx).
