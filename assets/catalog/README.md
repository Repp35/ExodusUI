# assets/catalog/

Os 149 PNGs do catálogo da ExodusUi (`exodus.catalog.*`).

Cada arquivo é baixado pela biblioteca de `https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/<arquivo>` via HttpGet + writefile + getcustomasset quando o asset é usado e não tem rbxassetid registrado (ver `src/theme/assets.luau` e `docs/assets.md`). Um rbxassetid registrado via `RegisterAsset` continua tendo precedência.

A lista completa (Id, arquivo, categoria) está na tabela `CATALOG` em `src/theme/assets.luau`. Não renomeie os arquivos — o `File` de cada entrada aponta para o nome exato aqui.
