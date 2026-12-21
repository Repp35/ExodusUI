# assets/catalog/

Os 181 PNGs do catálogo da ExodusUi (`exodus.catalog.*`).

Cada arquivo é baixado pela biblioteca de `https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/<arquivo>` via HttpGet + writefile + getcustomasset quando o asset é usado e não tem rbxassetid registrado (ver `src/theme/assets.luau` e `docs/assets.md`). Um rbxassetid registrado via `RegisterAsset` continua tendo precedência.

A lista completa (Id, arquivo, categoria) está na tabela `CATALOG` em `src/theme/assets.luau`. Não renomeie os arquivos — o `File` de cada entrada aponta para o nome exato aqui.

Os 32 PNGs da categoria `interface` vêm do [Lucide](https://github.com/lucide-icons/lucide/tree/f5887273c1f6077cb58fc01842b26e26d3957d70/icons). O arquivo `star-outline.png` corresponde a `star`. Veja a [licença](LICENSE-Lucide.txt).
