# assets/

Arquivos de imagem da ExodusUi. Nada aqui é embutido no `dist/main.luau` — tudo é baixado por HttpGet quando usado.

- `ghost-logo.png` — o logo do fantasma (512×398). É o logo padrão da UI (`exodus.logo`); baixa de `https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/ghost-logo.png` e usa getcustomasset no executor. Sem ele no repo, o logo cai para o fantasma vetorial.
- `catalog/` — os 149 PNGs do catálogo (`exodus.catalog.*`), baixados de `https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/<arquivo>` quando usados. Ver `catalog/README.md` e `docs/assets.md`.
