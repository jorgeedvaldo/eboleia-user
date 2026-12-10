# eBoleia — ícones SVG
Biblioteca flat baseada em Font Awesome Free (ícones CC BY 4.0), adaptada à paleta eBoleia.
Fonte do inventário: https://github.com/jorgeedvaldo/eboleia-user/blob/main/lib/util/images.dart e estrutura lib/features. Bilhetes, avião e autocarro são complementos do Design System, não funcionalidades confirmadas.
Variantes black, yellow e white; viewBox 24 × 24; fundo transparente. Não são reproduções exactas dos PNG originais. Logótipos, fotografias, ilustrações e animações existentes não são substituídos. Ícones de marcas devem respeitar as respectivas regras de marca.
## Flutter
Adicione flutter_svg e declare os subdirectórios de assets/icons no pubspec.yaml (Flutter não inclui recursivamente subpastas). Exemplo: `assets/icons/black/navigation/`.
`SvgPicture.asset('assets/icons/black/navigation/home.svg', width: 24, height: 24)`
Para marcadores Google Maps, converta SVG em PNG/bytes antes de usar BitmapDescriptor. Não foi testado no projecto.
